import 'package:flutter/foundation.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import 'package:eachat/app/data/models/ngoma_product.dart';
import 'package:eachat/app/data/provider/product_provider_paginated.dart';
import 'package:eachat/app/data/storage/temp_storage_service.dart';
import 'package:eachat/app/modules/index/controllers/home_controller.dart';
import 'package:flutter/material.dart';
import 'package:eachat/app/modules/index/views/product_bottom_sheet.dart';

/// Extensions pour ajouter des fonctionnalités de bottom sheet au HomeController
extension BottomSheetExtensions on HomeController {
  /// Affiche le bottom sheet des produits récents
  void showRecentProductsBottomSheet(BuildContext context) {
    if (kDebugMode) {
      print('🔍 Ouverture du bottom sheet des produits récents');
    }

    Get.bottomSheet(
      isScrollControlled: true,
      ProductsBottomSheet(
        title: 'recent_products'.tr(),
        initialProducts: recentProducts,
        controller: this,
        type: 'recent',
      ),
      backgroundColor: Colors.transparent,
      elevation: 0,
    );
  }

  /// Affiche le bottom sheet des produits à proximité
  void showNearbyProductsBottomSheet(BuildContext context) {
    if (kDebugMode) {
      print('🔍 Ouverture du bottom sheet des produits à proximité');
    }

    Get.bottomSheet(
      isScrollControlled: true,
      ProductsBottomSheet(
        title: 'nearby_products'.tr(),
        initialProducts: nearbyProducts,
        controller: this,
        type: 'nearby',
      ),
      backgroundColor: Colors.transparent,
      elevation: 0,
    );
  }

  /// Affiche le bottom sheet des produits favoris
  void showFavoriteProductsBottomSheet(BuildContext context) {
    if (kDebugMode) {
      print('🔍 Ouverture du bottom sheet des produits favoris');
    }

    Get.bottomSheet(
      isScrollControlled: true,
      ProductsBottomSheet(
        title: 'favorite_products'.tr(),
        initialProducts: favoriteProducts,
        controller: this,
        type: 'favorite',
      ),
      backgroundColor: Colors.transparent,
      elevation: 0,
    );
  }

  /// Charge plus de produits récents avec pagination
  Future<List<Product>> loadMoreRecentProducts(int page) async {
    try {
      if (kDebugMode) {
        print('📃 Chargement des produits récents - page $page');
      }

      isRecentLoading.value = true;

      final ProductProviderPaginated productProviderPaginated =
          Get.find<ProductProviderPaginated>();

      // Utiliser l'endpoint paginé pour les produits récents
      final response = await productProviderPaginated
          .getRecentProductsPaginated(page: page, pageSize: 20);

      if (response.statusCode == 200) {
        final paginatedResponse = response.body;
        final List<Product> pageProducts = paginatedResponse.products;

        if (kDebugMode) {
          print(
              '✅ ${pageProducts.length} produits récents chargés pour la page $page');
        }

        return pageProducts;
      } else {
        if (kDebugMode) {
          print('❌ Erreur API récents: ${response.statusCode}');
        }
        return [];
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors du chargement des produits récents: $e');
      }
      return [];
    } finally {
      isRecentLoading.value = false;
    }
  }

  /// Charge plus de produits à proximité avec pagination
  Future<List<Product>> loadMoreNearbyProducts(int page) async {
    try {
      if (kDebugMode) {
        print('📃 Chargement des produits à proximité - page $page');
      }

      isNearbyLoading.value = true;

      final ProductProviderPaginated productProviderPaginated =
          Get.find<ProductProviderPaginated>();

      // Vérifier si nous avons les coordonnées GPS
      if (userLatitude.value == 0.0 || userLongitude.value == 0.0) {
        if (kDebugMode) {
          print('⚠️ Coordonnées GPS non disponibles');
        }
        return [];
      }

      // Utiliser l'endpoint paginé pour les produits à proximité
      final response =
          await productProviderPaginated.getNearbyProductsPaginated(
              latitude: userLatitude.value,
              longitude: userLongitude.value,
              page: page,
              pageSize: 20);

      if (response.statusCode == 200) {
        final paginatedResponse = response.body;
        final List<Product> pageProducts = paginatedResponse.products;

        if (kDebugMode) {
          print(
              '✅ ${pageProducts.length} produits à proximité chargés pour la page $page');
        }

        return pageProducts;
      } else {
        if (kDebugMode) {
          print('❌ Erreur API proximité: ${response.statusCode}');
        }
        return [];
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors du chargement des produits à proximité: $e');
      }
      return [];
    } finally {
      isNearbyLoading.value = false;
    }
  }

  /// Charge plus de produits favoris avec pagination
  Future<List<Product>> loadMoreFavoriteProducts(int page) async {
    final TempStorageService tempStorage = Get.find<TempStorageService>();
    final ProductProviderPaginated productProviderPaginated =
        Get.find<ProductProviderPaginated>();

    try {
      if (kDebugMode) {
        print('📃 Chargement des produits favoris - page $page');
      }

      isFavoritesLoading.value = true;

      // Obtenir l'ID utilisateur pour les favoris
      int? userId;
      if (tempStorage.isUserLoggedIn()) {
        userId = tempStorage.getUserId();
      }

      // Utiliser l'endpoint paginé pour les produits favoris
      final response =
          await productProviderPaginated.getFavoriteProductsPaginated(
              userId: userId, page: page, pageSize: 20);

      if (response.statusCode == 200) {
        final paginatedResponse = response.body;
        final List<Product> pageProducts = paginatedResponse.products;

        if (kDebugMode) {
          print(
              '✅ ${pageProducts.length} produits favoris chargés pour la page $page');
          if (paginatedResponse.basedOnPreferences != null) {
            print(
                '🎯 Basé sur les préférences: ${paginatedResponse.basedOnPreferences}');
          }
        }

        return pageProducts;
      } else {
        if (kDebugMode) {
          print('❌ Erreur API favoris: ${response.statusCode}');
        }
        return [];
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors du chargement des produits favoris: $e');
      }
      return [];
    } finally {
      isFavoritesLoading.value = false;
    }
  }
}
