import 'package:hive/hive.dart';
import 'package:eachat/app/data/models/ngoma_product.dart';
import 'package:eachat/app/data/models/ngoma_category.dart' as cat;
import 'package:eachat/app/data/models/ngoma_location.dart';
import 'package:eachat/app/data/models/ngoma_user.dart';

part 'cached_product.g.dart';

@HiveType(typeId: 102)
class CachedProduct extends HiveObject {
  @HiveField(0)
  int id;

  @HiveField(1)
  String name;

  @HiveField(2)
  double price;

  @HiveField(3)
  String? description;

  @HiveField(4)
  DateTime dateId;

  @HiveField(5)
  bool active;

  @HiveField(6)
  String status;

  @HiveField(7)
  List<CachedProductImage> images;

  @HiveField(8)
  CachedUser user;

  @HiveField(9)
  CachedLocation location;

  @HiveField(10)
  DateTime createdAt;

  @HiveField(11)
  DateTime updatedAt;

  @HiveField(12)
  String accountType;

  @HiveField(13)
  double distance;

  @HiveField(14)
  bool isCertifiedEco;

  @HiveField(15)
  bool isCertifiedVip;

  @HiveField(16)
  bool isCertifiedClassic;

  @HiveField(17)
  String priceType;

  @HiveField(18)
  CachedCategory category;

  CachedProduct({
    required this.id,
    required this.name,
    required this.price,
    this.description,
    required this.dateId,
    required this.active,
    required this.status,
    required this.images,
    required this.user,
    required this.location,
    required this.createdAt,
    required this.updatedAt,
    required this.accountType,
    this.distance = 0.0,
    this.isCertifiedEco = false,
    this.isCertifiedVip = false,
    this.isCertifiedClassic = false,
    this.priceType = 'fixed',
    required this.category,
  });

  // Convertir depuis Product original
  factory CachedProduct.fromProduct(Product product) {
    return CachedProduct(
      id: product.id,
      name: product.name,
      price: product.price,
      description: product.description,
      dateId: product.dateId,
      active: product.active,
      status: product.status,
      images: product.images
          .map((img) => CachedProductImage.fromProductImage(img))
          .toList(),
      user: CachedUser.fromUser(product.user),
      location: CachedLocation.fromLocation(product.location),
      createdAt: product.createdAt,
      updatedAt: product.updatedAt,
      accountType: product.accountType.toString(),
      distance: product.distance,
      isCertifiedEco: product.isCertifiedEco,
      isCertifiedVip: product.isCertifiedVip,
      isCertifiedClassic: product.isCertifiedClassic,
      priceType: product.priceType,
      category: CachedCategory.fromCategory(product.category),
    );
  }

  // Convertir vers Product original (pour compatibilité)
  Product toProduct() {
    // Conversion simplifiée pour l'affichage
    // Nous créons un Product avec les données essentielles du cache
    return Product(
      id: id,
      name: name,
      category: category.toCategory(),
      price: price,
      description: description,
      dateId: dateId,
      active: active,
      status: status,
      images: images.map((img) => img.toProductImage()).toList(),
      user: user.toUser(),
      location: location.toLocation(),
      createdAt: createdAt,
      updatedAt: updatedAt,
      accountType: _parseAccountType(accountType),
      distance: distance,
      packages: [], // Les packages ne sont pas critiques pour l'affichage home
      isCertifiedEco: isCertifiedEco,
      isCertifiedVip: isCertifiedVip,
      isCertifiedClassic: isCertifiedClassic,
      priceType: priceType,
    );
  }

  AccountType _parseAccountType(String type) {
    switch (type) {
      case 'AccountType.premium_gold':
        return AccountType.premium_gold;
      case 'AccountType.premium_silver':
        return AccountType.premium_silver;
      case 'AccountType.basic':
        return AccountType.basic;
      default:
        return AccountType.free;
    }
  }
}

@HiveType(typeId: 103)
class CachedProductImage extends HiveObject {
  @HiveField(0)
  int id;

  @HiveField(1)
  String imageUrl;

  @HiveField(2)
  DateTime uploadedAt;

  @HiveField(3)
  DateTime createdAt;

  @HiveField(4)
  DateTime updatedAt;

  CachedProductImage({
    required this.id,
    required this.imageUrl,
    required this.uploadedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  factory CachedProductImage.fromProductImage(ProductImage image) {
    return CachedProductImage(
      id: image.id,
      imageUrl: image.imageUrl,
      uploadedAt: image.uploadedAt,
      createdAt: image.createdAt,
      updatedAt: image.updatedAt,
    );
  }

  ProductImage toProductImage() {
    return ProductImage(
      id: id,
      imageUrl: imageUrl,
      uploadedAt: uploadedAt,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}

@HiveType(typeId: 104)
class CachedUser extends HiveObject {
  @HiveField(0)
  String id;

  @HiveField(1)
  String username;

  @HiveField(2)
  String firstname;

  @HiveField(3)
  String lastname;

  @HiveField(4)
  String? profile;

  @HiveField(5)
  String accountType;

  CachedUser({
    required this.id,
    required this.username,
    required this.firstname,
    required this.lastname,
    this.profile,
    required this.accountType,
  });

  factory CachedUser.fromUser(User user) {
    return CachedUser(
      id: user.id ?? '0',
      username: user.username,
      firstname: user.firstname,
      lastname: user.lastname,
      profile: user.profile,
      accountType: user.accountType,
    );
  }

  User toUser() {
    return User(
      id: id,
      username: username,
      firstname: firstname,
      lastname: lastname,
      mobileNumber: '', // Valeur par défaut
      birthday: DateTime.now(), // Valeur par défaut
      gender: '', // Valeur par défaut
      profile: profile,
      accountType: accountType,
      createdAt: DateTime.now(), // Valeur par défaut
    );
  }
}

@HiveType(typeId: 105)
class CachedLocation extends HiveObject {
  @HiveField(0)
  int id;

  @HiveField(1)
  String name;

  @HiveField(2)
  double latitude;

  @HiveField(3)
  double longitude;

  CachedLocation({
    required this.id,
    required this.name,
    required this.latitude,
    required this.longitude,
  });

  factory CachedLocation.fromLocation(Location location) {
    return CachedLocation(
      id: location.id ?? 0, // Valeur par défaut si id est null
      name: location.name,
      latitude: location.latitude,
      longitude: location.longitude,
    );
  }

  Location toLocation() {
    return Location(
      id: id,
      name: name,
      latitude: latitude,
      longitude: longitude,
      userId: 0, // Valeur par défaut
      isDefault: false,
    );
  }
}

@HiveType(typeId: 106)
class CachedCategory extends HiveObject {
  @HiveField(0)
  int id;

  @HiveField(1)
  String name;

  @HiveField(2)
  String? logo;

  CachedCategory({
    required this.id,
    required this.name,
    this.logo,
  });

  factory CachedCategory.fromCategory(cat.Category category) {
    return CachedCategory(
      id: category.id,
      name: category.name,
      logo: category.logo,
    );
  }

  cat.Category toCategory() {
    return cat.Category(
      id: id,
      name: name,
      logo: logo ?? '',
    );
  }
}
