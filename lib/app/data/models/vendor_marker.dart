import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:eachat/app/utils/string_utils.dart';

enum CertificationType {
  none,
  classic,
  eco,
  vip,
}

class VendorMarker {
  final String id;
  final String name;
  final String category;
  final LatLng location;
  final bool isOpen;
  final String? imageUrl;
  final double rating;
  final int totalReviews;
  final bool isFreeTrial;
  final CertificationType certificationType;

  VendorMarker({
    required this.id,
    required this.name,
    required this.category,
    required this.location,
    this.isOpen = true,
    this.imageUrl,
    this.rating = 0.0,
    this.totalReviews = 0,
    required this.isFreeTrial,
    this.certificationType = CertificationType.none,
  });

  Color get markerColor {
    switch (certificationType) {
      case CertificationType.classic:
        return Colors.green;
      case CertificationType.eco:
        return Colors.blue;
      case CertificationType.vip:
        return Colors.amber;
      case CertificationType.none:
        return Colors.grey.shade600;
    }
  }

  String? get certificationLabel {
    switch (certificationType) {
      case CertificationType.classic:
        return 'Classique';
      case CertificationType.eco:
        return 'ECO';
      case CertificationType.vip:
        return 'VIP';
      case CertificationType.none:
        return null;
    }
  }

  bool get isCertified => certificationType != CertificationType.none;

  factory VendorMarker.fromJson(Map<String, dynamic> json) {
    CertificationType certType = CertificationType.none;

    final bool isOldCertified = json['isCertified'] as bool? ?? false;

    if (json.containsKey('certificationType')) {
      final String certTypeStr = json['certificationType'] as String? ?? 'none';
      switch (certTypeStr.toLowerCase()) {
        case 'classic':
          certType = CertificationType.classic;
          break;
        case 'eco':
          certType = CertificationType.eco;
          break;
        case 'vip':
          certType = CertificationType.vip;
          break;
        default:
          certType = CertificationType.none;
      }
    } else if (isOldCertified) {
      certType = CertificationType.classic;
    }

    return VendorMarker(
      id: json['id'] as String,
      name: StringUtils.decodeString(json['name']),
      category: StringUtils.decodeString(json['category']),
      location: LatLng(
        json['latitude'] as double,
        json['longitude'] as double,
      ),
      isOpen: json['isOpen'] as bool? ?? true,
      imageUrl: json['imageUrl'] as String?,
      rating: (json['rating'] as num?)?.toDouble() ?? 0.0,
      totalReviews: json['totalReviews'] as int? ?? 0,
      isFreeTrial: json['isFreeTrial'] as bool? ?? true,
      certificationType: certType,
    );
  }

  Map<String, dynamic> toJson() {
    String certTypeStr;
    switch (certificationType) {
      case CertificationType.classic:
        certTypeStr = 'classic';
        break;
      case CertificationType.eco:
        certTypeStr = 'eco';
        break;
      case CertificationType.vip:
        certTypeStr = 'vip';
        break;
      case CertificationType.none:
        certTypeStr = 'none';
    }

    return {
      'id': id,
      'name': StringUtils.decodeString(name),
      'category': StringUtils.decodeString(category),
      'latitude': location.latitude,
      'longitude': location.longitude,
      'isOpen': isOpen,
      'imageUrl': imageUrl,
      'rating': rating,
      'totalReviews': totalReviews,
      'isFreeTrial': isFreeTrial,
      'isCertified': isCertified,
      'certificationType': certTypeStr,
    };
  }
}
