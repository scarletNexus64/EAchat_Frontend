import 'package:eachat/app/data/core/api_constants.dart';
import 'package:eachat/app/utils/string_utils.dart';
import 'package:eachat/app/data/models/ngoma_subscription.dart';

class ProfileResponse {
  final String profileImage;
  final String username;
  final String firstname;
  final String lastname;
  final String email;
  final String mobileNumber;
  final String accountType;
  final String birthday;
  final String memberSince;
  final String bio;
  final int postCount;
  final List<UserPackage> packages;
  final List<GalleryItem> gallery;
  final List<SubscriptionWithGallery> subscriptions;
  final Map<String, dynamic>? location;
  final bool emailVerified;
  final bool mobileVerified;

  ProfileResponse({
    required this.profileImage,
    required this.username,
    required this.firstname,
    required this.lastname,
    required this.email,
    required this.mobileNumber,
    required this.accountType,
    required this.birthday,
    required this.memberSince,
    required this.bio,
    required this.postCount,
    required this.packages,
    required this.gallery,
    required this.subscriptions,
    this.location,
    this.emailVerified = false,
    this.mobileVerified = false,
  });

  factory ProfileResponse.fromJson(Map<String, dynamic> json) {
    List<SubscriptionWithGallery> subsWithGallery = [];
    if (json['subscriptions'] != null) {
      subsWithGallery = (json['subscriptions'] as List)
          .map((s) => SubscriptionWithGallery.fromJson(s))
          .toList();
    }

    List<UserPackage> packagesFromSubs = [];
    for (var sub in subsWithGallery) {
      if (sub.subscriptionInfo.package != null) {
        packagesFromSubs.add(UserPackage.fromSubscription(
            sub.subscriptionInfo, sub.subscriptionInfo.package!));
      } else if (sub.subscriptionInfo.isFreeTrial) {
        packagesFromSubs
            .add(UserPackage.createFreeTrialPackage(sub.subscriptionInfo));
      }
    }

    List<GalleryItem> galleryItems = [];
    for (var sub in subsWithGallery) {
      for (var product in sub.productsGallery) {
        galleryItems
            .add(GalleryItem.fromProduct(product, sub.subscriptionInfo));
      }
    }

    return ProfileResponse(
      profileImage: json['profile_image'] ?? '',
      username: json['username'] ?? '',
      firstname: json['firstname'] ?? '',
      lastname: json['lastname'] ?? '',
      email: json['email'] ?? '',
      mobileNumber: json['mobile_number'] ?? '',
      birthday: json['birthday'] ?? '',
      accountType: json['accountType'] ?? '',
      memberSince: json['member_since'] ?? '',
      bio: json['bio'] ?? '',
      postCount: json['total_products'] ?? json['post_count'] ?? 0,
      packages: packagesFromSubs.isNotEmpty
          ? packagesFromSubs
          : (json['packages'] as List? ?? [])
              .map((p) => UserPackage.fromJson(p))
              .toList(),
      gallery: galleryItems.isNotEmpty
          ? galleryItems
          : (json['gallery'] as List? ?? [])
              .map((g) => GalleryItem.fromJson(g))
              .toList(),
      subscriptions: subsWithGallery,
      location: json['location'] != null
          ? Map<String, dynamic>.from(json['location'])
          : null,
      emailVerified: json['email_verified'] ?? false,
      mobileVerified: json['mobile_verified'] ?? false,
    );
  }
}

class UserPackage {
  final int packageId;
  final String name;
  final String? label;
  final DateTime validFrom;
  final double price;
  final String description;
  final String summary;
  final int nbrday;
  final int storage;
  final bool active;
  final int subscriptionId;

  bool get isStoragePackage =>
      storage > 0 || name.toLowerCase().contains('storage');

  bool get isCertificationPackage =>
      name.toLowerCase().contains('certif') ||
      name.toLowerCase().contains('certification');

  bool get isFreeTrialPackage => name.toLowerCase() == 'espace free';

  UserPackage({
    required this.packageId,
    required this.name,
    this.label,
    required this.validFrom,
    required this.price,
    required this.description,
    required this.summary,
    required this.nbrday,
    required this.storage,
    required this.active,
    this.subscriptionId = 0,
  });

  factory UserPackage.fromJson(Map<String, dynamic> json) {
    return UserPackage(
      packageId: json['package_id'] ?? 0,
      name: json['name'] ?? '',
      label: json['label'],
      validFrom: DateTime.parse(
          json['valid_from'] ?? DateTime.now().toIso8601String()),
      price: double.tryParse(json['price'].toString()) ?? 0.0,
      description: StringUtils.decodeString(json['description'] ?? ''),
      summary: json['summary'] ?? '',
      nbrday: json['nbrday'] ?? 0,
      storage: json['storage'] ?? 0,
      active: json['active'] ?? false,
      subscriptionId: json['subscription_id'] ?? 0,
    );
  }

  factory UserPackage.fromSubscription(
      Subscription subscription, Package package) {
    return UserPackage(
      packageId: package.id,
      name: package.name,
      label: subscription.label,
      validFrom: subscription.createdAt,
      price: package.price,
      description: package.description,
      summary: package.summary,
      nbrday: package.nbrDay,
      storage: package.storage,
      active: !subscription.isExpired && !subscription.isFreezed,
      subscriptionId: subscription.id,
    );
  }

  factory UserPackage.createFreeTrialPackage(Subscription subscription) {
    return UserPackage(
      packageId: 0,
      name: "Espace FREE",
      label: subscription.label,
      validFrom: subscription.createdAt,
      price: 0.0,
      description: "Essai gratuit",
      summary: "Espace d'essai gratuit",
      nbrday: 0,
      storage: 0,
      active: !subscription.isExpired && !subscription.isFreezed,
      subscriptionId: subscription.id,
    );
  }
}

class GalleryItem {
  final int id;
  final List<GalleryImage> images;
  final DateTime createdAt;
  final List<UserPackage> packages;
  final int? subscriptionId;
  final String? name;
  final String? price;
  final String? description;

  GalleryItem(
      {required this.id,
      required this.images,
      required this.createdAt,
      required this.packages,
      this.subscriptionId,
      this.name,
      this.price,
      this.description});

  factory GalleryItem.fromJson(Map<String, dynamic> json) {
    return GalleryItem(
      id: json['id'],
      images: (json['images'] as List)
          .map((img) => GalleryImage.fromJson(img))
          .toList(),
      createdAt: DateTime.parse(json['created_at']),
      packages: (json['packages'] as List? ?? [])
          .map((p) => UserPackage.fromJson(p))
          .toList(),
    );
  }

  factory GalleryItem.fromProduct(
      ProductGallery product, Subscription subscription) {
    return GalleryItem(
      id: product.id,
      images: product.images,
      createdAt: product.createdAt,
      packages: [],
      subscriptionId: subscription.id,
      name: product.name,
      price: product.price,
      description: product.description,
    );
  }

  bool hasSubscription(int subId) {
    return subscriptionId == subId;
  }

  bool hasPackage(int packageId) {
    return packages.any((package) => package.packageId == packageId) ||
        packages.any((package) => package.subscriptionId == packageId);
  }
}

class GalleryImage {
  final int id;
  String imageUrl;
  final DateTime uploadedAt;

  GalleryImage({
    required this.id,
    required this.imageUrl,
    required this.uploadedAt,
  });

  factory GalleryImage.fromJson(Map<String, dynamic> json) {
    String url = json['image_url'] ?? '';
    if (url.isNotEmpty && !url.startsWith('http')) {
      url = '${ApiConstants.mediaBaseUrl}$url';
    }

    return GalleryImage(
      id: json['id'],
      imageUrl: url,
      uploadedAt: DateTime.parse(json['uploaded_at']),
    );
  }
}

class SubscriptionWithGallery {
  final Subscription subscriptionInfo;
  final List<ProductGallery> productsGallery;

  SubscriptionWithGallery({
    required this.subscriptionInfo,
    required this.productsGallery,
  });

  factory SubscriptionWithGallery.fromJson(Map<String, dynamic> json) {
    return SubscriptionWithGallery(
      subscriptionInfo: Subscription.fromJson(json['subscription_info']),
      productsGallery: (json['products_gallery'] as List? ?? [])
          .map((p) => ProductGallery.fromJson(p))
          .toList(),
    );
  }
}

class ProductGallery {
  final int id;
  final String name;
  final String? price;
  final bool isPremium;
  final DateTime? dateExpirePremium;
  final List<GalleryImage> images;
  final DateTime createdAt;
  final String? description;

  ProductGallery({
    required this.id,
    required this.name,
    this.price,
    required this.isPremium,
    this.dateExpirePremium,
    required this.images,
    required this.createdAt,
    this.description,
  });

  factory ProductGallery.fromJson(Map<String, dynamic> json) {
    return ProductGallery(
      id: json['id'],
      name: json['name'] ?? '',
      price: json['price']?.toString(),
      isPremium: json['is_premium'] ?? false,
      dateExpirePremium: json['date_expire_premium'] != null
          ? DateTime.parse(json['date_expire_premium'])
          : null,
      images: (json['images'] as List)
          .map((img) => GalleryImage.fromJson(img))
          .toList(),
      createdAt: DateTime.parse(json['created_at']),
    );
  }
}
