import 'package:flutter/foundation.dart';

class Package {
  final int id;
  final String name;
  final double price;
  final String description;
  final String summary;
  final int nbrDay;
  final int storage;
  final bool isStorage;
  final bool isPremium;
  final bool isCertifEco;
  final bool isCertifVip;
  final bool isCertifClassic;
  final bool active;

  Package({
    required this.id,
    required this.name,
    required this.price,
    required this.description,
    required this.summary,
    required this.nbrDay,
    required this.storage,
    required this.isStorage,
    required this.isPremium,
    required this.isCertifEco,
    required this.isCertifVip,
    required this.isCertifClassic,
    required this.active,
  });

  factory Package.fromJson(Map<String, dynamic> json) {
    return Package(
      id: json['id'] ?? json['package_id'] ?? 0,
      name: json['name'] ?? '',
      price: json['price'] is String
          ? double.tryParse(json['price']) ?? 0.0
          : (json['price'] ?? 0.0).toDouble(),
      description: json['description'] ?? '',
      summary: json['summary'] ?? '',
      nbrDay: json['nbrday'] ?? 0,
      storage: json['storage'] ?? 0,
      isStorage: json['is_storage'] ?? false,
      isPremium: json['is_premium'] ?? false,
      isCertifEco: json['is_certif_eco'] ?? false,
      isCertifVip: json['is_certif_vip'] ?? false,
      isCertifClassic: json['is_certif_classic'] ?? false,
      active: json['active'] ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'price': price,
      'description': description,
      'summary': summary,
      'nbrday': nbrDay,
      'storage': storage,
      'is_storage': isStorage,
      'is_premium': isPremium,
      'is_certif_eco': isCertifEco,
      'is_certif_vip': isCertifVip,
      'is_certif_classic': isCertifClassic,
      'active': active,
    };
  }
}

class Subscription {
  final int id;
  final String? label;
  final bool isFreeTrial;
  final bool isFreezed;
  final bool isExpired;
  final DateTime? expiredDate;
  final double storageUsed;
  final double storageAvailable;
  final int productsCount;
  final DateTime createdAt;
  final DateTime updatedAt;
  final Package? package;

  Subscription({
    required this.id,
    this.label,
    required this.isFreeTrial,
    required this.isFreezed,
    required this.isExpired,
    this.expiredDate,
    required this.storageUsed,
    required this.storageAvailable,
    required this.productsCount,
    required this.createdAt,
    required this.updatedAt,
    this.package,
  });

  factory Subscription.fromJson(Map<String, dynamic> json) {
    try {
      DateTime createdAt;
      DateTime updatedAt;

      try {
        createdAt = json['created_at'] != null
            ? DateTime.parse(json['created_at'].toString())
            : DateTime.now();
      } catch (_) {
        createdAt = DateTime.now();
      }

      try {
        updatedAt = json['updated_at'] != null
            ? DateTime.parse(json['updated_at'].toString())
            : createdAt;
      } catch (_) {
        updatedAt = createdAt;
      }

      final productsCount = json['post_count'] ??
          json['products_count'] ??
          json['number_of_free_trial_post'] ??
          0;

      return Subscription(
        id: json['id'] ?? 0,
        label: json['label'],
        isFreeTrial: json['is_freetrial'] ?? false,
        isFreezed: json['is_freezed'] ?? false,
        isExpired: json['is_expired'] ?? false,
        expiredDate: json['expired_date'] != null
            ? DateTime.parse(json['expired_date'].toString())
            : null,
        storageUsed: json['storage_used'] is int
            ? json['storage_used'].toDouble()
            : (json['storage_used'] ?? 0.0),
        storageAvailable: json['storage_available'] is int
            ? json['storage_available'].toDouble()
            : (json['storage_available'] ?? 0.0),
        productsCount: productsCount,
        createdAt: createdAt,
        updatedAt: updatedAt,
        package:
            json['package'] != null ? Package.fromJson(json['package']) : null,
      );
    } catch (e, stackTrace) {
      if (kDebugMode) {
        print('❌ Error parsing Subscription: $e');
        print('🔍 JSON received: $json');
        print('📍 Stack trace: $stackTrace');
      }
      rethrow;
    }
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'is_freetrial': isFreeTrial,
      'is_freezed': isFreezed,
      'is_expired': isExpired,
      'expired_date': expiredDate?.toIso8601String(),
      'storage_used': storageUsed,
      'storage_available': storageAvailable,
      'products_count': productsCount,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      'package': package?.toJson(),
    };
  }

  bool get isActive => !isExpired && !isFreezed;
  bool get isStorageLocked => isFreeTrial;
  double get storagePercentage =>
      storageAvailable > 0 ? (storageUsed / storageAvailable) * 100 : 0;
}
