import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:eachat/app/data/models/home_cache_model.dart';
import 'package:eachat/app/data/models/cached_product.dart';
import 'package:eachat/app/data/models/ngoma_product.dart';
import 'package:eachat/app/data/provider/product_provider_paginated.dart';
import 'package:eachat/app/data/storage/temp_storage_service.dart';

class HomeCacheService extends GetxService {
  static const String _boxName = 'home_cache';
  static const String _cacheKey = 'home_data';

  late Box<HomeCacheModel> _cacheBox;
  final ProductProviderPaginated _productProvider =
      Get.find<ProductProviderPaginated>();
  final TempStorageService _tempStorage = Get.find<TempStorageService>();

  // État réactif du cache
  final RxBool isCacheLoading = false.obs;
  final Rx<CacheStatus> cacheStatus = CacheStatus.loading.obs;
  final Rxn<HomeCacheModel> cachedData = Rxn<HomeCacheModel>();

  @override
  Future<void> onInit() async {
    super.onInit();
    await _initHive();
    await _loadCachedData();
  }

  /// Initialise Hive et ouvre la box de cache
  Future<void> _initHive() async {
    try {
      if (kDebugMode) {
        print('🗂️ Initialisation du cache Hive...');
      }

      _cacheBox = await Hive.openBox<HomeCacheModel>(_boxName);

      if (kDebugMode) {
        print('✅ Cache Hive initialisé avec succès');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur initialisation cache: $e');
      }
      cacheStatus.value = CacheStatus.error;
    }
  }

  /// Charge les données depuis le cache local
  Future<void> _loadCachedData() async {
    try {
      final cached = _cacheBox.get(_cacheKey);

      if (cached != null) {
        cachedData.value = cached;

        // Vérifier si le cache est encore valide
        if (cached.isValid()) {
          cacheStatus.value = CacheStatus.cached;
          if (kDebugMode) {
            print('✅ Cache valide chargé: ${cached.toString()}');
          }
        } else {
          cacheStatus.value = CacheStatus.expired;
          if (kDebugMode) {
            print('⏰ Cache expiré, rechargement nécessaire');
          }
        }
      } else {
        cacheStatus.value = CacheStatus.loading;
        if (kDebugMode) {
          print('ℹ️ Aucun cache trouvé, chargement initial nécessaire');
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur chargement cache: $e');
      }
      cacheStatus.value = CacheStatus.error;
    }
  }

  /// Précharge toutes les données du home pendant le splashscreen
  Future<bool> preloadHomeData({
    double? userLat,
    double? userLng,
    int? userId,
  }) async {
    try {
      isCacheLoading.value = true;
      cacheStatus.value = CacheStatus.loading;

      if (kDebugMode) {
        print('🚀 Début du préchargement des données home...');
      }

      // Charger toutes les données en parallèle
      final results = await Future.wait([
        _loadRecentProducts(),
        _loadFavoriteProducts(userId: userId),
        _loadPremiumProducts(),
        _loadNearbyProducts(lat: userLat, lng: userLng),
      ]);

      final recentProducts = results[0];
      final favoriteProducts = results[1];
      final premiumProducts = results[2];
      final nearbyProducts = results[3];

      // Créer et sauvegarder le cache
      final cacheModel = HomeCacheModel(
        recentProducts: recentProducts,
        favoriteProducts: favoriteProducts,
        premiumProducts: premiumProducts,
        nearbyProducts: nearbyProducts,
        lastUpdated: DateTime.now(),
        userLatitude: userLat,
        userLongitude: userLng,
      );

      await _saveCacheData(cacheModel);

      if (kDebugMode) {
        print('✅ Préchargement terminé avec succès');
        print('📊 Données chargées:');
        print('   - Récents: ${recentProducts.length}');
        print('   - Favoris: ${favoriteProducts.length}');
        print('   - Premium: ${premiumProducts.length}');
        print('   - Proximité: ${nearbyProducts.length}');
      }

      return true;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur préchargement: $e');
      }
      cacheStatus.value = CacheStatus.error;
      return false;
    } finally {
      isCacheLoading.value = false;
    }
  }

  /// Récupère les données du cache
  Future<HomeCacheModel?> getCachedHomeData() async {
    try {
      if (!_cacheBox.isOpen) {
        await _initHive();
      }

      final cached = _cacheBox.get(_cacheKey);

      if (cached != null) {
        if (kDebugMode) {
          print('💾 Cache trouvé - validité: ${cached.isValid()}');
        }
        return cached;
      }

      return null;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors de la récupération du cache: $e');
      }
      return null;
    }
  }

  /// Force l'actualisation du cache
  Future<void> refreshCache({
    double? userLat,
    double? userLng,
  }) async {
    try {
      if (kDebugMode) {
        print('🔄 Actualisation forcée du cache...');
      }

      // Obtenir l'userId depuis TempStorageService
      int? userId;
      final tempStorage = Get.find<TempStorageService>();
      if (tempStorage.isUserLoggedIn()) {
        userId = tempStorage.getUserId();
      }

      // Recharger toutes les données
      await preloadHomeData(
        userLat: userLat,
        userLng: userLng,
        userId: userId,
      );

      if (kDebugMode) {
        print('✅ Cache actualisé avec succès');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors de l\'actualisation du cache: $e');
      }
      rethrow;
    }
  }

  /// Charge les produits récents
  Future<List<CachedProduct>> _loadRecentProducts() async {
    try {
      final response = await _productProvider.getRecent6Products();

      if (response.statusCode == 200 && response.body != null) {
        final products = response.body!['products'] as List<Product>;
        return products.map((p) => CachedProduct.fromProduct(p)).toList();
      }

      return [];
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur chargement produits récents: $e');
      }
      return [];
    }
  }

  /// Charge les produits favoris
  Future<List<CachedProduct>> _loadFavoriteProducts({int? userId}) async {
    try {
      final response =
          await _productProvider.getFavorite6Products(userId: userId);

      if (response.statusCode == 200 && response.body != null) {
        final products = response.body!['products'] as List<Product>;
        return products.map((p) => CachedProduct.fromProduct(p)).toList();
      }

      return [];
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur chargement produits favoris: $e');
      }
      return [];
    }
  }

  /// Charge les produits premium
  Future<List<CachedProduct>> _loadPremiumProducts() async {
    try {
      final response = await _productProvider.getPremium6Products();

      if (response.statusCode == 200 && response.body != null) {
        final products = response.body!['products'] as List<Product>;
        return products.map((p) => CachedProduct.fromProduct(p)).toList();
      }

      return [];
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur chargement produits premium: $e');
      }
      return [];
    }
  }

  /// Charge les produits à proximité
  Future<List<CachedProduct>> _loadNearbyProducts(
      {double? lat, double? lng}) async {
    try {
      if (lat == null || lng == null) {
        if (kDebugMode) {
          print('⚠️ Coordonnées manquantes pour les produits à proximité');
        }
        return [];
      }

      final response = await _productProvider.getNearby6Products(
        latitude: lat,
        longitude: lng,
      );

      if (response.statusCode == 200 && response.body != null) {
        final products = response.body!['products'] as List<Product>;
        return products.map((p) => CachedProduct.fromProduct(p)).toList();
      }

      return [];
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur chargement produits proximité: $e');
      }
      return [];
    }
  }

  /// Sauvegarde les données dans le cache
  Future<void> _saveCacheData(HomeCacheModel data) async {
    try {
      await _cacheBox.put(_cacheKey, data);
      cachedData.value = data;
      cacheStatus.value = CacheStatus.cached;

      if (kDebugMode) {
        print('💾 Cache sauvegardé avec succès');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur sauvegarde cache: $e');
      }
      cacheStatus.value = CacheStatus.error;
    }
  }

  /// Récupère les données en cache ou déclenche un rechargement
  Future<HomeCacheModel?> getHomeData({
    bool forceRefresh = false,
    double? userLat,
    double? userLng,
  }) async {
    // Si on force le refresh ou si le cache est expiré
    if (forceRefresh || cacheStatus.value != CacheStatus.cached) {
      final userId = _tempStorage.getUserId();
      await preloadHomeData(
        userLat: userLat,
        userLng: userLng,
        userId: userId,
      );
    }

    return cachedData.value;
  }

  /// Vide le cache
  Future<void> clearCache() async {
    try {
      await _cacheBox.clear();
      cachedData.value = null;
      cacheStatus.value = CacheStatus.loading;

      if (kDebugMode) {
        print('🧹 Cache vidé avec succès');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur vidage cache: $e');
      }
    }
  }

  /// Vérifie si les données sont disponibles en cache
  bool get hasCachedData =>
      cachedData.value != null && cacheStatus.value == CacheStatus.cached;

  /// Vérifie si le cache est en cours de chargement
  bool get isLoading =>
      isCacheLoading.value || cacheStatus.value == CacheStatus.loading;

  @override
  void onClose() {
    _cacheBox.close();
    super.onClose();
  }
}
