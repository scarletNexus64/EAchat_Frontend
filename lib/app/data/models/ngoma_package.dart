import 'package:flutter/foundation.dart';

class Package {
  final int packageId;
  final String name;
  final DateTime validFrom;
  final double price;
  final double? priceUsd;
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
    required this.packageId,
    required this.name,
    required this.validFrom,
    required this.price,
    this.priceUsd,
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
    try {
      return Package(
        packageId: json['package_id'],
        name: json['name'],
        validFrom: DateTime.parse(json['valid_from']),
        price: double.parse(json['price']),
        priceUsd: json['price_usd'] != null 
            ? (json['price_usd'] is double 
                ? json['price_usd'] 
                : double.tryParse(json['price_usd'].toString()))
            : null,
        description: json['description'],
        summary: json['summary'],
        nbrDay: json['nbrday'],
        storage: json['storage'],
        isStorage: json['is_storage'],
        isPremium: json['is_premium'],
        isCertifEco: json['is_certif_eco'],
        isCertifVip: json['is_certif_vip'],
        isCertifClassic: json['is_certif_classic'],
        active: json['active'],
      );
    } catch (e, stackTrace) {
      if (kDebugMode) {
        print('❌ Error parsing Package: $e');
        print('🔍 JSON received: $json');
        print('📍 Stack trace: $stackTrace');
      }
      rethrow;
    }
  }

  Map<String, dynamic> toJson() {
    return {
      'package_id': packageId,
      'name': name,
      'valid_from': validFrom.toIso8601String(),
      'price': price.toString(),
      'price_usd': priceUsd?.toString(),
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
