import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:eachat/app/data/models/ngoma_category.dart' as cat;
import 'package:eachat/app/data/models/ngoma_location.dart';
import 'package:eachat/app/data/models/ngoma_user.dart';
import 'package:eachat/app/utils/string_utils.dart';

enum AccountType { premium_gold, premium_silver, basic, free }

class Product {
  final int id;
  final String name;
  final cat.Category category;
  final double price;
  final String? description;
  final DateTime dateId;
  final bool active;
  final String status;
  final List<ProductImage> images;
  final User user;
  final Location location;
  final DateTime createdAt;
  final DateTime updatedAt;
  final AccountType accountType;
  final double distance;
  final List<Package> packages;
  final bool isCertifiedEco;
  final bool isCertifiedVip;
  final bool isCertifiedClassic;
  final bool isPremium;
  final String priceType;

  Product({
    required this.id,
    required this.name,
    required this.category,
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
    this.accountType = AccountType.free,
    this.distance = 0.0,
    this.packages = const [],
    this.isCertifiedEco = false,
    this.isCertifiedVip = false,
    this.isCertifiedClassic = false,
    this.isPremium = false,
    this.priceType = 'fixed',
  });

  bool get isCertified =>
      isCertifiedEco || isCertifiedVip || isCertifiedClassic;

  String getCertificationType() {
    if (isCertifiedVip) return 'vip';
    if (isCertifiedEco) return 'eco';
    if (isCertifiedClassic) return 'classic';
    return 'none';
  }

  Color getCertificationColor() {
    switch (getCertificationType()) {
      case 'eco':
        return Colors.blue;
      case 'vip':
        return Colors.amber;
      case 'classic':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  bool get showCertification => accountType != AccountType.free;

  factory Product.fromJson(Map<String, dynamic> json) {
    final name = StringUtils.decodeString(json['name'] ?? '');
    final description = StringUtils.decodeString(json['description'] ?? '');

    try {
      // Gérer le cas où location est null
      Location productLocation;
      if (json['location'] != null) {
        productLocation = Location.fromJson(json['location']);
      } else {
        // Créer une location par défaut si elle est null
        // Vérifier si l'utilisateur a une location par défaut
        if (json['user'] != null &&
            json['user']['settings'] != null &&
            json['user']['settings'] is List &&
            (json['user']['settings'] as List).isNotEmpty) {
          final settings = json['user']['settings'][0];
          final defaultLocation = settings['default_location'];

          if (defaultLocation != null) {
            productLocation = Location.fromJson(defaultLocation);
            if (kDebugMode) {
              print(
                  '✅ Utilisation de la location par défaut de l\'utilisateur: ${defaultLocation['name']}');
            }
          } else {
            // Créer une location temporaire
            productLocation = Location(
              id: 0,
              name: 'Non définie',
              latitude: 0.0,
              longitude: 0.0,
              userId: json['user']?['id'] ?? 0,
              isDefault: false,
            );
            if (kDebugMode) {
              print(
                  '⚠️ Création d\'une location temporaire car aucune location trouvée');
            }
          }
        } else {
          // Créer une location temporaire
          productLocation = Location(
            id: 0,
            name: 'Non définie',
            latitude: 0.0,
            longitude: 0.0,
            userId: json['user']?['id'] ?? 0,
            isDefault: false,
          );
          if (kDebugMode) {
            print(
                '⚠️ Création d\'une location temporaire (pas de settings utilisateur)');
          }
        }
      }

      return Product(
        id: json['id'] ?? 0,
        name: name,
        category: cat.Category.fromJson(json['category'] ?? {}),
        price: double.tryParse(json['price']?.toString() ?? '0') ?? 0.0,
        priceType: json['price_type'] ?? 'fixed',
        description: description,
        dateId:
            DateTime.parse(json['date_id'] ?? DateTime.now().toIso8601String()),
        active: json['active'] ?? false,
        status: json['status'] ?? 'unavailable',
        images: (json['images'] as List?)
                ?.map((img) => ProductImage.fromJson(img))
                .toList() ??
            [],
        user: User.fromJson(json['user'] ?? {}),
        location: productLocation,
        createdAt: DateTime.parse(
            json['created_at'] ?? DateTime.now().toIso8601String()),
        updatedAt: DateTime.parse(
            json['updated_at'] ?? DateTime.now().toIso8601String()),
        distance: 0.0,
        packages: (json['packages'] as List<dynamic>?)
                ?.map((pkg) => Package.fromJson(pkg))
                .toList() ??
            [],
        isCertifiedEco: json['is_certified_eco'] ?? false,
        isCertifiedVip: json['is_certified_vip'] ?? false,
        isCertifiedClassic: json['is_certified_classic'] ?? false,
        isPremium: json['is_premium'] ?? false,
      );
    } catch (e, stackTrace) {
      if (kDebugMode) {
        print('❌ Erreur parsing Product: $e');
        print('🔍 JSON reçu: $json');
        print('📍 Stack trace: $stackTrace');
      }
      rethrow;
    }
  }

  bool isInSubcategory(int subcategoryId) {
    if (category.subcategories.isEmpty) {
      return false;
    }

    for (var subcategory in category.subcategories) {
      if (subcategory.id == subcategoryId && subcategory.is_product_category) {
        return true;
      }
    }
    return false;
  }

  bool isInAnySubcategory(List<int> subcategoryIds) {
    if (subcategoryIds.isEmpty) {
      return true;
    }

    for (var subcategoryId in subcategoryIds) {
      if (isInSubcategory(subcategoryId)) {
        return true;
      }
    }
    return false;
  }

  String getPriceDisplay() {
    if (priceType == 'fixed' && price > 0) {
      final formatter = NumberFormat('#,##0', 'fr_FR');
      return '${formatter.format(price)} FCFA';
    }

    switch (priceType) {
      case 'unspecified':
        return 'price_type.unspecified'.tr();
      case 'discover':
        return 'price_type.discover'.tr();
      case 'visit':
        return 'price_type.visit'.tr();
      default:
        return 'price_type.unspecified'.tr();
    }
  }
}

class ProductImage {
  final int id;
  final String imageUrl;
  final DateTime uploadedAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  ProductImage({
    required this.id,
    required this.imageUrl,
    required this.uploadedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  factory ProductImage.fromJson(Map<String, dynamic> json) {
    try {
      return ProductImage(
        id: json['id'],
        imageUrl: json['image'] ?? '',
        uploadedAt: DateTime.parse(
            json['uploaded_at'] ?? DateTime.now().toIso8601String()),
        createdAt: DateTime.parse(
            json['created_at'] ?? DateTime.now().toIso8601String()),
        updatedAt: DateTime.parse(
            json['updated_at'] ?? DateTime.now().toIso8601String()),
      );
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur parsing ProductImage: $e');
        print('🔍 JSON reçu: $json');
      }
      rethrow;
    }
  }
}

class Package {
  final int packageId;
  final String name;
  final DateTime validFrom;
  final double price;
  final String description;
  final String summary;
  final int nbrDay;
  final int storage;
  final bool isStorage;
  final bool isPremium;
  final bool isCertif;
  final bool active;

  Package({
    required this.packageId,
    required this.name,
    required this.validFrom,
    required this.price,
    required this.description,
    required this.summary,
    required this.nbrDay,
    required this.storage,
    required this.isStorage,
    required this.isPremium,
    required this.isCertif,
    required this.active,
  });

  factory Package.fromJson(Map<String, dynamic> json) {
    return Package(
      packageId: json['package_id'] ?? 0,
      name: json['name'] ?? '',
      validFrom: DateTime.tryParse(json['valid_from'] ?? '') ?? DateTime.now(),
      price: double.tryParse(json['price']?.toString() ?? '0') ?? 0.0,
      description: json['description'] ?? '',
      summary: json['summary'] ?? '',
      nbrDay: json['nbrday'] ?? 0,
      storage: json['storage'] ?? 0,
      isStorage: json['is_storage'] ?? false,
      isPremium: json['is_premium'] ?? false,
      isCertif: json['is_certif'] ?? false,
      active: json['active'] ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'package_id': packageId,
      'name': name,
      'valid_from': validFrom.toIso8601String(),
      'price': price.toString(),
      'description': description,
      'summary': summary,
      'nbrday': nbrDay,
      'storage': storage,
      'is_storage': isStorage,
      'is_premium': isPremium,
      'is_certif': isCertif,
      'active': active,
    };
  }
}
