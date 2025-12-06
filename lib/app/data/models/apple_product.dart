import 'package:in_app_purchase/in_app_purchase.dart';

class AppleProduct {
  final String id;
  final String title;
  final String description;
  final String price;
  final double rawPrice;
  final String currencyCode;
  final ProductDetails? productDetails;
  
  AppleProduct({
    required this.id,
    required this.title,
    required this.description,
    required this.price,
    required this.rawPrice,
    required this.currencyCode,
    this.productDetails,
  });
  
  factory AppleProduct.fromProductDetails(ProductDetails details) {
    return AppleProduct(
      id: details.id,
      title: details.title,
      description: details.description,
      price: details.price,
      rawPrice: details.rawPrice,
      currencyCode: details.currencyCode,
      productDetails: details,
    );
  }
  
  // Map product ID to package type
  String get packageType {
    if (id.startsWith('STORAGE')) return 'storage';
    if (id.startsWith('CERTIFICATION')) return 'certification';
    if (id == 'PREMIUM') return 'premium';
    return 'unknown';
  }
  
  // Get storage size for storage packages
  String? get storageSize {
    if (!id.startsWith('STORAGE')) return null;
    switch (id) {
      case 'STORAGE_S':
        return '1 GB';
      case 'STORAGE_M':
        return '700 MB';
      case 'STORAGE_L':
        return '300 MB';
      default:
        return null;
    }
  }
  
  // Get certification level
  String? get certificationLevel {
    if (!id.startsWith('CERTIFICATION')) return null;
    switch (id) {
      case 'CERTIFICATION_ECO':
        return 'ECO';
      case 'CERTIFICATION_CLASSIC':
        return 'CLASSIC';
      case 'CERTIFICATION_VIP':
        return 'VIP';
      default:
        return null;
    }
  }
  
  // Check if product is premium boost
  bool get isPremiumBoost => id == 'PREMIUM';
  
  // Get display icon based on product type
  String get displayIcon {
    switch (packageType) {
      case 'storage':
        return '💾';
      case 'certification':
        return '✓';
      case 'premium':
        return '⭐';
      default:
        return '📦';
    }
  }
  
  // Get display name
  String get displayName {
    if (packageType == 'storage') {
      return 'Storage ${storageSize ?? ""}';
    } else if (packageType == 'certification') {
      return 'Certification ${certificationLevel ?? ""}';
    } else if (isPremiumBoost) {
      return 'Premium Boost';
    }
    return title;
  }
}