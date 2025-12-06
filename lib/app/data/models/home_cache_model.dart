import 'package:hive/hive.dart';
import 'package:eachat/app/data/models/cached_product.dart';

part 'home_cache_model.g.dart';

@HiveType(typeId: 100)
class HomeCacheModel extends HiveObject {
  @HiveField(0)
  List<CachedProduct> recentProducts;

  @HiveField(1)
  List<CachedProduct> favoriteProducts;

  @HiveField(2)
  List<CachedProduct> premiumProducts;

  @HiveField(3)
  List<CachedProduct> nearbyProducts;

  @HiveField(4)
  DateTime lastUpdated;

  @HiveField(5)
  String cacheVersion;

  @HiveField(6)
  double? userLatitude;

  @HiveField(7)
  double? userLongitude;

  HomeCacheModel({
    required this.recentProducts,
    required this.favoriteProducts,
    required this.premiumProducts,
    required this.nearbyProducts,
    required this.lastUpdated,
    this.cacheVersion = '1.0',
    this.userLatitude,
    this.userLongitude,
  });

  // Méthode pour vérifier si le cache est encore valide
  bool isValid({Duration maxAge = const Duration(hours: 2)}) {
    final now = DateTime.now();
    return now.difference(lastUpdated) < maxAge;
  }

  // Méthode pour vérifier si la localisation a changé significativement
  bool isLocationValid(double? currentLat, double? currentLng,
      {double threshold = 1.0}) {
    if (userLatitude == null ||
        userLongitude == null ||
        currentLat == null ||
        currentLng == null) {
      return false;
    }

    // Calcul simple de distance (en degrés)
    final latDiff = (userLatitude! - currentLat).abs();
    final lngDiff = (userLongitude! - currentLng).abs();

    return latDiff < threshold && lngDiff < threshold;
  }

  // Méthode pour mettre à jour le cache
  HomeCacheModel updateCache({
    List<CachedProduct>? recent,
    List<CachedProduct>? favorites,
    List<CachedProduct>? premium,
    List<CachedProduct>? nearby,
    double? lat,
    double? lng,
  }) {
    return HomeCacheModel(
      recentProducts: recent ?? recentProducts,
      favoriteProducts: favorites ?? favoriteProducts,
      premiumProducts: premium ?? premiumProducts,
      nearbyProducts: nearby ?? nearbyProducts,
      lastUpdated: DateTime.now(),
      cacheVersion: cacheVersion,
      userLatitude: lat ?? userLatitude,
      userLongitude: lng ?? userLongitude,
    );
  }

  @override
  String toString() {
    return 'HomeCacheModel(recent: ${recentProducts.length}, favorites: ${favoriteProducts.length}, premium: ${premiumProducts.length}, nearby: ${nearbyProducts.length}, updated: $lastUpdated)';
  }
}

@HiveType(typeId: 101)
enum CacheStatus {
  @HiveField(0)
  loading,

  @HiveField(1)
  cached,

  @HiveField(2)
  expired,

  @HiveField(3)
  error,
}
