import 'dart:async';
import 'dart:convert';
//import 'package:flutter/foundation.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart' as geo;
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import 'package:eachat/app/data/core/api_constants.dart';
import 'package:eachat/app/data/models/ngoma_category.dart' as cat;
import 'package:eachat/app/data/models/ngoma_product.dart';
import 'package:eachat/app/data/models/ngoma_productFilters.dart';
import 'package:eachat/app/data/provider/category_provider.dart';
import 'package:eachat/app/data/services/category_service.dart';
import 'package:eachat/app/data/services/event_bus_service.dart';
import 'package:eachat/app/data/services/localization_service.dart';
import 'package:eachat/app/data/services/user_preference_service.dart';
import 'package:eachat/app/data/provider/product_provider.dart';
import 'package:eachat/app/data/provider/product_provider_paginated.dart';
import 'package:eachat/app/data/storage/temp_storage_service.dart';
import 'package:eachat/app/data/services/home_cache_service.dart';
import 'package:eachat/app/modules/explorer/controllers/explorer_controller.dart';
import 'package:eachat/app/modules/notification/controllers/notification_controller.dart';
import 'package:eachat/app/routes/app_pages.dart';
import 'package:http/http.dart' as http;
import 'package:eachat/app/utils/theme/app_theme_system.dart';
import 'package:eachat/app/modules/index/services/home_lifecycle_service.dart';
import 'package:eachat/app/data/models/ngoma_location.dart';
import 'package:eachat/app/data/models/ngoma_user.dart';

// Constantes pour les limites
const int MAX_DISPLAYED_CATEGORIES = 100;
const int MAX_DISPLAYED_PRODUCTS = 6; // Limité à 6 produits par section

class HomeController extends GetxController {
  // Variables pour le banner slider
  var currentBannerIndex = 0.obs;
  late PageController pageController;
  Timer? bannerTimer;
  Timer? loadingTimer;
  var currentIndex = 0.obs;
  bool _isDisposed = false;
  final filters = Rx<ProductFilters>(ProductFilters());

  final CategoryService _categoryService = Get.find<CategoryService>();
  final TempStorageService _tempStorage = Get.find<TempStorageService>();
  late final UserPreferenceService _preferenceService;
  late final HomeCacheService _homeCacheService;

  //final AuthService _authService = Get.find<AuthService>();

  final RxList<cat.Category> userCategories = <cat.Category>[].obs;
  final RxList<Product> filteredProducts = <Product>[].obs;
  final RxString username = ''.obs;
  final RxString userProfileImage = ''.obs;
  final RxBool _isLoggedIn = false.obs;
  final Rx<User?> user = Rx<User?>(null);

  final RxList<Product> nearbyProducts = <Product>[].obs;
  final RxList<Product> recentProducts = <Product>[].obs;
  final RxBool isLoading = true.obs;
  final CategoryProvider _categoryProvider = Get.find<CategoryProvider>();
  final ProductProvider _productProvider = Get.find<ProductProvider>();
  final ProductProviderPaginated _productProviderPaginated =
      Get.find<ProductProviderPaginated>();

  final RxList<cat.Category> allCategories = <cat.Category>[].obs;
  final RxList<cat.Category> categories = <cat.Category>[].obs; // ✅ Correct

  // Lazy loading for categories
  final RxBool isLoadingMoreCategories = false.obs;
  final RxBool hasMoreCategories = true.obs;
  final RxInt categoriesPage = 1.obs;
  static const int categoriesPerPage = 10;

  final isLoadingLocation = false.obs;
  final currentLocation = ''.obs;
  final currentLatitude = 0.0.obs;
  final currentLongitude = 0.0.obs;

  final RxList<Product> searchSuggestions = <Product>[].obs;
  final RxBool isLoadingAutocomplete = false.obs;
  final RxBool showAutocomplete = false.obs;
  final FocusNode searchFocusNode = FocusNode();
  Timer? _debounceTimer;

  final RxDouble userLatitude = 0.0.obs;
  final RxDouble userLongitude = 0.0.obs;

  final RxList<Product> allProduct = <Product>[].obs;
  final wishlistItemCount = 0.obs; // Observable pour suivre la wishlist
  final RxInt selectedCategoryId = 0.obs; // 0 représente "Tous"

  final RxList<Product> favoriteProducts = <Product>[].obs;
  final RxList<cat.Category> mainCategories = <cat.Category>[].obs;
  final RxInt selectedMainCategoryId = 0.obs; // 0 pour "Tous"

  final RxBool isLoadingFavorites = false.obs;

  // final LocationProvider _locationProvider = Get.find<LocationProvider>();
  final locations = <Location>[].obs;
  final selectedLocation = Rxn<Location>();
  final location = ''.obs;

  final TextEditingController searchController = TextEditingController();
  final RxBool isSearching = false.obs;

  // Scroll controller for category lazy loading
  final ScrollController categoriesScrollController = ScrollController();

  // Lifecycle service (public pour accès depuis la vue)
  late final HomeLifecycleService lifecycleService;

  // Ajoutez ces variables à la classe HomeController
  final RxBool isCategoriesLoading = true.obs;
  final RxBool isFavoritesLoading = true.obs;
  final RxBool isNearbyLoading = true.obs;
  final RxBool isRecentLoading = true.obs;

  final RxList<Product> premiumProducts = <Product>[].obs;
  final RxBool isPremiumProductsLoading = true.obs;

  // Ajouter ce getter dans la classe HomeController
  bool get isControllerDisposed => _isDisposed;

  @override
  void onInit() async {
    super.onInit();

    // Reset disposed flag
    _isDisposed = false;

    // Charger le username en premier - différé pour éviter setState pendant build
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_isDisposed) {
        loadUserData();
      }
    });

    // Initialize preference service
    _preferenceService = Get.put(UserPreferenceService());
    _homeCacheService = Get.find<HomeCacheService>();

    // Initialize lifecycle service avec callbacks
    lifecycleService = HomeLifecycleService();
    lifecycleService.onCacheValidityChanged = (isValid) {
      if (!isValid && !_isDisposed) {
        // Cache invalide, forcer un refresh des données
        _refreshDataInBackground();
      }
    };
    _setupLifecycleCallbacks();

    // NOUVEAU: Charger d'abord les données depuis le cache immédiatement - différé pour éviter setState pendant build
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!_isDisposed) {
        await _loadInitialDataFromCache();
      }
    });

    // Initialiser les états de chargement intelligemment - différé pour éviter setState pendant build
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!_isDisposed) {
        await _initializeLoadingStates();
      }
    });

    // Obtenir le service de localisation
    final localizationService = Get.find<LocalizationService>();

    // Écouter les changements de langue pour recharger les catégories
    debounce(localizationService.currentLanguage, (String language) {
      if (kDebugMode) {
        print('🌍 HomeController: Changement de langue détecté vers $language');
      }

      // Charger d'abord toutes les catégories (pour avoir les traductions)
      loadAllCategories().then((_) {
        // Puis charger les préférences utilisateur avec les nouvelles traductions
        Future.delayed(Duration(milliseconds: 300), () {
          loadUserCategories(isRefresh: true);
        });
      });
    }, time: const Duration(milliseconds: 500));

    // Initialiser les contrôleurs
    pageController = PageController(viewportFraction: 0.93);

    // Setup categories scroll listener
    categoriesScrollController.addListener(() {
      if (categoriesScrollController.position.pixels >=
          categoriesScrollController.position.maxScrollExtent * 0.8) {
        loadMoreCategories();
      }
    });

    // Setup search debouncing with safety check
    if (!_isDisposed && isSearchSafe) {
      searchController.addListener(_debouncedSearch);
    }

    // Initialiser le NotificationController
    if (Get.isRegistered<NotificationController>()) {
      notificationController = Get.find<NotificationController>();
    } else {
      notificationController = Get.put(NotificationController());
    }

    // Setup EventBus service (for removeCategory functionality)
    if (!Get.isRegistered<EventBusService>()) {
      Get.put(EventBusService(), permanent: true);
    }

    // Écouter les événements de mise à jour des catégories
    final eventBus = Get.find<EventBusService>();

    // Écouter les mises à jour de catégories
    eventBus.onCategoriesUpdated.listen((_) async {
      if (kDebugMode) {
        print(
            '🔔 HomeController: Événement de mise à jour des catégories reçu');
      }
      // Recharger les catégories de l'utilisateur
      await loadUserCategories(isRefresh: true);

      // Forcer IMMÉDIATEMENT un rafraîchissement de l'UI
      categories.refresh();
      update();
      update(['categories_list']);

      if (kDebugMode) {
        print('✅ HomeController: UI forcée à se rafraîchir immédiatement');
        print(
            '📋 Categories après EventBus: ${categories.map((c) => c.name).join(", ")}');
      }
    });

    // Écouter les suppressions de catégories
    eventBus.onCategoryRemoved.listen((categoryId) {
      if (categoryId != null && selectedCategoryId.value == categoryId) {
        if (kDebugMode) {
          print(
              '🔔 HomeController: Catégorie sélectionnée supprimée, retour à "Tous"');
        }
        // Revenir à "Tous" si la catégorie actuelle est supprimée
        selectedCategoryId.value = 0;
        filterProductsByCategory(0); // 0 pour "Tous"
      }
    });

    // Vérifier si on est en warm start ou cold start - différé pour éviter setState pendant build
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_isDisposed) {
        if (lifecycleService.isWarmStart) {
          if (kDebugMode) {
            print('🔥 Warm start détecté - pas de shimmer nécessaire');
          }
          // Charger les catégories sans shimmer
          loadUserCategories(isRefresh: false);
        } else {
          if (kDebugMode) {
            print('🥶 Cold start détecté - initialisation complète');
          }
          // Charger les catégories avec shimmer
          loadUserCategories(isRefresh: true);
        }

        // Initialisation séquentielle (utilise le cache si disponible)
        _initializeSequentially();
      }
    });

    // Force rebuild search field after initialization
    Future.delayed(const Duration(milliseconds: 100), () {
      rebuildSearchField();
    });
  }

  // NOUVELLE MÉTHODE: Charger les données depuis le cache immédiatement
  Future<void> _loadInitialDataFromCache() async {
    try {
      if (kDebugMode) {
        print('🚀 Chargement initial des données depuis le cache...');
      }

      // Essayer de charger depuis le cache Hive
      final cacheData = await _homeCacheService.getCachedHomeData();

      if (cacheData != null) {
        if (kDebugMode) {
          print('✅ Cache trouvé - chargement immédiat des données');
        }

        // Charger IMMÉDIATEMENT les données depuis le cache
        if (!_isDisposed) {
          // Capturer les données du cache
          final recentFromCache = cacheData.recentProducts
              .map((cached) => cached.toProduct())
              .toList();
          final favoritesFromCache = cacheData.favoriteProducts
              .map((cached) => cached.toProduct())
              .toList();
          final premiumFromCache = cacheData.premiumProducts
              .map((cached) => cached.toProduct())
              .toList();
          final nearbyFromCache = cacheData.nearbyProducts
              .map((cached) => cached.toProduct())
              .toList();

          // Éviter setState pendant build - utiliser WidgetsBinding.instance.addPostFrameCallback
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!_isDisposed) {
              // Désactiver tous les shimmers car on a des données
              isCategoriesLoading.value = false;
              isFavoritesLoading.value = false;
              isNearbyLoading.value = false;
              isRecentLoading.value = false;
              isPremiumProductsLoading.value = false;
              isBannerLoading.value = false;
              isLoading.value = false;

              // Charger les données depuis le cache
              recentProducts.value = recentFromCache;
              favoriteProducts.value = favoritesFromCache;
              premiumProducts.value = premiumFromCache;
              nearbyProducts.value = nearbyFromCache;
            }
          });

          if (kDebugMode) {
            print('✅ Données chargées depuis le cache:');
            print('   - Récents: ${recentProducts.length}');
            print('   - Favoris: ${favoriteProducts.length}');
            print('   - Premium: ${premiumProducts.length}');
            print('   - Proximité: ${nearbyProducts.length}');
          }

          // Si le cache est expiré, faire un refresh en arrière-plan
          if (!cacheData.isValid()) {
            if (kDebugMode) {
              print('⏰ Cache expiré - refresh en arrière-plan');
            }
            // Refresh en arrière-plan sans toucher aux états de chargement
            _refreshDataInBackground();
          }
        }
      } else {
        if (kDebugMode) {
          print('❌ Aucun cache trouvé - chargement initial nécessaire');
        }
        // Pas de cache, on devra afficher les shimmers
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors du chargement depuis le cache: $e');
      }
    }
  }

  // Nouvelle méthode pour initialiser les états de chargement intelligemment
  Future<void> _initializeLoadingStates() async {
    try {
      if (kDebugMode) {
        print('🔍 Vérification des états de chargement...');
      }

      // Si on a déjà des données, pas besoin de shimmer
      if (recentProducts.isNotEmpty ||
          favoriteProducts.isNotEmpty ||
          premiumProducts.isNotEmpty ||
          nearbyProducts.isNotEmpty) {
        if (kDebugMode) {
          print('✅ Données déjà présentes - pas de shimmer nécessaire');
        }
        return;
      }

      // Vérifier pour chaque type de données si on doit afficher le shimmer
      final shouldShowCategoryShimmer =
          await lifecycleService.shouldShowShimmers(dataType: 'Categories');
      final shouldShowFavoritesShimmer =
          await lifecycleService.shouldShowShimmers(dataType: 'Favorites');
      final shouldShowNearbyShimmer =
          await lifecycleService.shouldShowShimmers(dataType: 'Nearby');
      final shouldShowRecentShimmer =
          await lifecycleService.shouldShowShimmers(dataType: 'Recent');
      final shouldShowPremiumShimmer =
          await lifecycleService.shouldShowShimmers(dataType: 'Premium');

      // Appliquer les états seulement si le controller n'est pas disposed
      if (!_isDisposed) {
        // Capturer les valeurs à assigner
        final categoriesLoadingValue =
            shouldShowCategoryShimmer && categories.isEmpty;
        final favoritesLoadingValue =
            shouldShowFavoritesShimmer && favoriteProducts.isEmpty;
        final nearbyLoadingValue =
            shouldShowNearbyShimmer && nearbyProducts.isEmpty;
        final recentLoadingValue =
            shouldShowRecentShimmer && recentProducts.isEmpty;
        final premiumLoadingValue =
            shouldShowPremiumShimmer && premiumProducts.isEmpty;
        final bannerLoadingValue =
            lifecycleService.isColdStart && premiumProducts.isEmpty;

        // Éviter setState pendant build - utiliser WidgetsBinding.instance.addPostFrameCallback
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!_isDisposed) {
            isCategoriesLoading.value = categoriesLoadingValue;
            isFavoritesLoading.value = favoritesLoadingValue;
            isNearbyLoading.value = nearbyLoadingValue;
            isRecentLoading.value = recentLoadingValue;
            isPremiumProductsLoading.value = premiumLoadingValue;
            isBannerLoading.value = bannerLoadingValue;
          }
        });

        if (kDebugMode) {
          print('✅ États de chargement initialisés:');
          print('   - Categories: ${isCategoriesLoading.value}');
          print('   - Favorites: ${isFavoritesLoading.value}');
          print('   - Nearby: ${isNearbyLoading.value}');
          print('   - Recent: ${isRecentLoading.value}');
          print('   - Premium: ${isPremiumProductsLoading.value}');
          print('   - Banner: ${isBannerLoading.value}');
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors de l\'initialisation des états de chargement: $e');
      }
      // En cas d'erreur, on met les shimmers seulement si pas de données
      if (!_isDisposed) {
        // Capturer les valeurs à assigner
        final categoriesEmpty = categories.isEmpty;
        final favoritesEmpty = favoriteProducts.isEmpty;
        final nearbyEmpty = nearbyProducts.isEmpty;
        final recentEmpty = recentProducts.isEmpty;
        final premiumEmpty = premiumProducts.isEmpty;

        // Éviter setState pendant build - utiliser WidgetsBinding.instance.addPostFrameCallback
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!_isDisposed) {
            isCategoriesLoading.value = categoriesEmpty;
            isFavoritesLoading.value = favoritesEmpty;
            isNearbyLoading.value = nearbyEmpty;
            isRecentLoading.value = recentEmpty;
            isPremiumProductsLoading.value = premiumEmpty;
            isBannerLoading.value = premiumEmpty;
          }
        });
      }
    }
  }

  /// Restaure l'état de la page d'accueil depuis le stockage
  void _restoreHomeState(Map<String, dynamic> state) {
    try {
      if (kDebugMode) {
        print('🔄 HomeController: Restauration de l\'état...');
        print('   - isWarmStart: ${state['isWarmStart'] ?? false}');
      }

      // Vérifier si c'est un warm start
      final isWarmStart = state['isWarmStart'] == true;
      final forceRefresh = state['forceRefresh'] == true;

      // Si warm start, ne pas réinitialiser les loading states
      if (isWarmStart && !forceRefresh) {
        // Désactiver immédiatement tous les shimmers
        isCategoriesLoading.value = false;
        isRecentLoading.value = false;
        isNearbyLoading.value = false;
        isFavoritesLoading.value = false;
        isPremiumProductsLoading.value = false;
        isBannerLoading.value = false;

        if (kDebugMode) {
          print('🔥 Warm start - shimmers désactivés');
        }
      }

      // 1. Restaurer la catégorie sélectionnée (seulement si elle existe encore)
      final savedCategoryId = state['selectedCategoryId'] as int? ?? 0;

      // Attendre que les catégories soient chargées avant de restaurer la sélection
      if (savedCategoryId != 0) {
        // Vérifier si la catégorie existe toujours dans les catégories actuelles
        // Note: On ne vérifie PAS immédiatement car les catégories peuvent ne pas être encore chargées
        // On garde juste la valeur pour l'appliquer plus tard
        _pendingCategoryId = savedCategoryId;

        if (kDebugMode) {
          print('📌 Catégorie sélectionnée à restaurer: $savedCategoryId');
        }
      }

      // 2. Restaurer l'index de la bannière
      final savedBannerIndex = state['currentBannerIndex'] as int? ?? 0;
      if (savedBannerIndex >= 0 && savedBannerIndex < banners.length) {
        currentBannerIndex.value = savedBannerIndex;

        // Mettre à jour le PageController si disponible
        if (pageController.hasClients) {
          pageController.jumpToPage(savedBannerIndex);
        }
      }

      // 3. Restaurer le texte de recherche (seulement s'il n'est pas vide)
      final savedSearchText = state['searchText'] as String? ?? '';
      if (savedSearchText.isNotEmpty && searchController.text.isEmpty) {
        searchController.text = savedSearchText;
        isSearching.value = true;

        if (kDebugMode) {
          print('🔍 Recherche restaurée: "$savedSearchText"');
        }
      }

      // 4. Restaurer la position de scroll des catégories
      final savedScrollPosition = state['scrollPosition'] as double? ?? 0.0;
      if (savedScrollPosition > 0) {
        // Attendre que le ScrollController soit attaché
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (categoriesScrollController.hasClients) {
            categoriesScrollController.jumpTo(savedScrollPosition);
          }
        });
      }

      // 5. Restaurer les catégories si warm start
      if (isWarmStart && state['categories'] != null) {
        final savedCategories = (state['categories'] as List)
            .map((catJson) => cat.Category.fromJson(catJson))
            .toList();

        if (savedCategories.isNotEmpty) {
          categories.value = savedCategories;
          userCategories.value =
              savedCategories.where((c) => c.id != 0).toList();

          if (kDebugMode) {
            print(
                '✅ ${savedCategories.length} catégories restaurées depuis le cache');
          }
        }
      }

      // 6. Restaurer les données additionnelles si nécessaire
      final additionalData = state['additionalData'] as Map<String, dynamic>?;
      if (additionalData != null) {
        // Restaurer le username s'il n'est pas déjà chargé
        if (username.value.isEmpty || username.value == 'Utilisateur') {
          final savedUsername = additionalData['username'] as String?;
          if (savedUsername != null && savedUsername.isNotEmpty) {
            username.value = savedUsername;
          }
        }

        // Restaurer la location si elle n'est pas déjà chargée
        if (location.value.isEmpty) {
          final savedLocation = additionalData['location'] as String?;
          if (savedLocation != null && savedLocation.isNotEmpty) {
            location.value = savedLocation;
          }
        }

        // Restaurer le compteur wishlist
        final savedWishlistCount = additionalData['wishlistCount'] as int?;
        if (savedWishlistCount != null && savedWishlistCount >= 0) {
          wishlistItemCount.value = savedWishlistCount;
        }
      }

      // 7. Si warm start, désactiver progressivement les loading states restants
      if (isWarmStart && !forceRefresh) {
        Future.delayed(const Duration(milliseconds: 100), () {
          if (!_isDisposed) {
            isLoading.value = false;
          }
        });
      }

      // 8. Si forceRefresh, lancer un refresh en arrière-plan
      if (forceRefresh) {
        if (kDebugMode) {
          print('🔄 Force refresh demandé - rafraîchissement en arrière-plan');
        }
        _refreshDataInBackground();
      }

      if (kDebugMode) {
        print('✅ HomeController: État restauré avec succès');
        print('   - Catégorie en attente: $_pendingCategoryId');
        print('   - Bannière: $currentBannerIndex');
        print(
            '   - Recherche: ${searchController.text.isNotEmpty ? "Oui" : "Non"}');
        print('   - Username: ${username.value}');
        print('   - Location: ${location.value}');
        print('   - Warm start: $isWarmStart');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ HomeController: Erreur lors de la restauration: $e');
      }

      // En cas d'erreur, s'assurer que l'état est cohérent
      _resetToDefaultState();
    }
  }

  // Sauvegarde l'état actuel de la page d'accueil avec le nouveau service
  Future<void> saveCurrentHomeState() async {
    try {
      // Obtenir la position de scroll actuelle
      double scrollPosition = 0.0;
      if (categoriesScrollController.hasClients) {
        scrollPosition = categoriesScrollController.position.pixels;
      }

      // Préparer les états de chargement actuels
      final loadingStates = {
        'isCategoriesLoading': isCategoriesLoading.value,
        'isRecentLoading': isRecentLoading.value,
        'isNearbyLoading': isNearbyLoading.value,
        'isFavoritesLoading': isFavoritesLoading.value,
        'isPremiumProductsLoading': isPremiumProductsLoading.value,
        'isBannerLoading': isBannerLoading.value,
      };

      await lifecycleService.saveCompleteHomeState(
        selectedCategoryId: selectedCategoryId.value,
        currentBannerIndex: currentBannerIndex.value,
        scrollPosition: scrollPosition,
        searchText: searchController.text,
        recentProducts: recentProducts,
        nearbyProducts: nearbyProducts,
        favoriteProducts: favoriteProducts,
        premiumProducts: premiumProducts,
        categories: categories,
        loadingStates: loadingStates,
        additionalData: {
          'username': username.value,
          'location': location.value,
          'wishlistCount': wishlistItemCount.value,
          'userLatitude': userLatitude.value,
          'userLongitude': userLongitude.value,
        },
        isDataRefresh: true, // Marquer comme un refresh de données
      );

      // Rafraîchir le timestamp du cache
      await lifecycleService.refreshCacheTimestamp();

      if (kDebugMode) {
        print('💾 Home state saved successfully with complete data');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error saving home state: $e');
      }
    }
  }

  Future<void> loadProducts({bool forceShimmer = false}) async {
    try {
      // Vérifier si on doit afficher le shimmer
      final shouldShowShimmer = forceShimmer ||
          await lifecycleService.shouldShowShimmers(dataType: 'Recent') ||
          lifecycleService.isColdStart;

      if (shouldShowShimmer) {
        isRecentLoading.value = true;
      }

      if (kDebugMode) {
        print(
            '📦 Chargement des produits récents (shimmer: $shouldShowShimmer)...');
      }

      // Charger les produits récents via le nouveau endpoint
      final response = await _productProviderPaginated.getRecent6Products();

      if (response.statusCode == 200) {
        final recentData = response.body as Map<String, dynamic>;
        final recentProductsList = recentData['products'] as List<Product>;

        // Traitement des produits récents (limité à 6)
        recentProducts.value = recentProductsList.take(6).toList();

        if (kDebugMode) {
          print('✅ ${recentProducts.length} produits récents chargés');
        }

        // Pour la compatibilité, charger aussi tous les produits si nécessaire
        if (allProduct.isEmpty) {
          try {
            final allProductsResponse = await _categoryProvider.getProducts();
            if (allProductsResponse.statusCode == 200) {
              final List<dynamic> productsData =
                  allProductsResponse.body as List;
              allProduct.value =
                  productsData.map((data) => Product.fromJson(data)).toList();

              if (kDebugMode) {
                print(
                    '✅ ${allProduct.length} produits chargés au total (compatibilité)');
              }
            }
          } catch (e) {
            if (kDebugMode) {
              print('⚠️ Erreur lors du chargement de tous les produits: $e');
            }
          }
        }

        // Sauvegarder l'état après le chargement réussi
        if (!forceShimmer) {
          Future.delayed(const Duration(milliseconds: 500), () {
            saveCurrentHomeState();
          });
        }
      } else {
        if (kDebugMode) {
          print(
              '⚠️ Échec du chargement des produits récents: ${response.statusCode}');
        }
        recentProducts.clear();
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors du chargement des produits: $e');
      }
    } finally {
      // Toujours désactiver le loading à la fin
      isRecentLoading.value = false;
    }
  }

  // Add getter to check if search components are safe to use
  bool get isSearchSafe {
    if (_isDisposed) return false;
    try {
      // Check if controllers exist and are not disposed
      return !_isDisposed;
    } catch (e) {
      return false;
    }
  }

  // Check if search listener is attached
  bool get hasSearchListener {
    try {
      // Simple check to see if we can access the controller
      return !_isDisposed &&
          searchController.text.isNotEmpty == searchController.text.isNotEmpty;
    } catch (e) {
      return false;
    }
  }

  // Force rebuild search field when needed
  void rebuildSearchField() {
    if (!_isDisposed) {
      update(['search_field']);
    }
  }

  // Méthode sécurisée pour changer showAutocomplete
  void _setShowAutocompleteSafely(bool value) {
    if (_isDisposed) return;

    // Utiliser WidgetsBinding pour éviter setState during build
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_isDisposed) {
        showAutocomplete.value = value;
      }
    });
  }

  // Ensure search listener is attached
  void ensureSearchListenerAttached() {
    // Vérifications de sécurité
    if (_isDisposed || !isSearchSafe) return;

    try {
      if (!hasSearchListener) {
        if (kDebugMode) {
          print('🔍 Search listener missing, re-attaching...');
        }
        searchController.addListener(_debouncedSearch);
        if (kDebugMode) {
          print('✅ Search listener attached');
        }
      } else {
        if (kDebugMode) {
          print('✅ Search listener already attached');
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error in ensureSearchListenerAttached: $e');
      }
    }
  }

  // Handle login state changes
  void onLoginStateChanged() {
    // Vérifications de sécurité
    if (_isDisposed) return;

    try {
      if (kDebugMode) {
        print('🔐 Login state changed, reinitializing search...');
      }

      // Force reinitialize when login state changes
      reinitialize();

      // Also reload user data and products with safety checks
      if (!_isDisposed) {
        loadUserData();
        loadProducts();
        loadFavoriteProducts();
      }

      if (kDebugMode) {
        print('✅ Login state change handled');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error in onLoginStateChanged: $e');
      }
    }
  }

  // Public method to call when user logs in (can be called from login controller)
  void notifyUserLoggedIn() {
    if (kDebugMode) {
      print('🔐 External notification: User logged in');
    }
    _isLoggedIn.value = true;
    onLoginStateChanged();
  }

  // Reinitialize controller when view comes back
  void reinitialize() {
    // Vérifications de sécurité
    if (_isDisposed) return;

    try {
      if (kDebugMode) {
        print('🔄 Reinitializing HomeController...');
      }

      // Reset disposed flag
      _isDisposed = false;

      // Remove existing listener first to avoid duplicates
      try {
        searchController.removeListener(_debouncedSearch);
      } catch (e) {
        // Ignore if already removed
      }

      // Re-add search listener with safety check
      if (isSearchSafe && !_isDisposed) {
        searchController.addListener(_debouncedSearch);
        if (kDebugMode) {
          print('✅ Search listener re-attached');
        }
      }

      // Clear any existing autocomplete state with safety check
      if (!_isDisposed) {
        searchSuggestions.clear();
        _setShowAutocompleteSafely(false);
      }

      // Restart banner timer
      _initializeBanner();

      // Rebuild search field
      rebuildSearchField();

      if (kDebugMode) {
        print('✅ HomeController reinitialized');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error in reinitialize: $e');
      }
    }
  }

  // Banner loading state
  final RxBool isBannerLoading = true.obs;

  // Bannières
  List<Map<String, String>> get banners => [
        {
          'title': 'banner_new_arrivals_title'.tr(),
          'description': 'banner_new_arrivals_description'.tr(),
          'image': 'assets/images/bann1.png'
        },
        {
          'title': 'banner_premium_sellers_title'.tr(),
          'description': 'banner_premium_sellers_description'.tr(),
          'image': 'assets/images/bann2.png'
        },
        {
          'title': 'banner_special_offers_title'.tr(),
          'description': 'banner_special_offers_description'.tr(),
          'image': 'assets/images/bann3.png'
        },
      ];

  late NotificationController notificationController;

  // Méthode d'initialisation séquentielle optimisée
  Future<void> _initializeSequentially() async {
    try {
      if (kDebugMode) {
        print('🚀 Initialisation séquentielle optimisée...');
      }

      // 1. Vérifier si on a déjà des données depuis le cache
      bool hasDataFromCache = recentProducts.isNotEmpty ||
          favoriteProducts.isNotEmpty ||
          premiumProducts.isNotEmpty ||
          nearbyProducts.isNotEmpty;

      if (hasDataFromCache) {
        if (kDebugMode) {
          print(
              '✅ Données déjà chargées depuis le cache - pas de shimmer nécessaire');
        }

        // Juste charger les éléments manquants
        final futures = <Future>[];

        // Charger le compteur wishlist
        futures.add(fetchWishlistCount());

        // Précharger les images
        _preloadBannerImages();

        // Charger toutes les catégories pour la hiérarchie
        futures.add(loadAllCategories());

        await Future.wait(futures);
      } else {
        // Pas de cache, utiliser l'ancienne méthode
        await _initializeDataComplete();
      }

      // Initialiser la bannière
      _initializeBanner();

      // Rafraîchir les notifications
      notificationController.refreshNotifications();

      if (kDebugMode) {
        print('✅ Initialisation terminée');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors de l\'initialisation: $e');
      }
    }
  }

  // Charger les données depuis l'API (premier lancement)
  Future<void> _loadFromAPI() async {
    try {
      if (kDebugMode) {
        print('🌐 Premier lancement - Chargement depuis l\'API...');
      }

      // Charger les catégories depuis l'API
      //await _loadCategoriesFromAPI();

      // Charger les produits depuis le cache d'abord
      await _loadProductsFromCache();

      if (kDebugMode) {
        print('✅ Données chargées depuis l\'API et sauvegardées en cache');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors du chargement depuis l\'API: $e');
      }
    }
  }

  // Nouvelle méthode d'initialisation complète et unifiée
  Future<void> _initializeDataComplete() async {
    try {
      if (kDebugMode) {
        print('🚀 Initialisation unifiée démarrée...');
      }

      // 1. Charger les données utilisateur en premier (rapide)
      loadUserData();
      _loadUserLocation();

      // 2. Désactiver rapidement le loading des bannières (pour affichage immédiat)
      Future.delayed(const Duration(milliseconds: 200), () {
        isBannerLoading.value = false;
        if (kDebugMode) {
          print('✅ Bannières prêtes à l\'affichage');
        }
      });

      // 3. Charger les catégories utilisateur (prioritaire)
      await loadUserCategories(isRefresh: true);

      // 4. Lancer tous les chargements de produits en parallèle
      final productFutures = <Future>[];

      // Produits récents
      productFutures
          .add(_productProviderPaginated.getRecent6Products().then((response) {
        if (response.statusCode == 200) {
          final data = response.body as Map<String, dynamic>;
          final productsList = data['products'] as List<Product>;
          recentProducts.value = productsList.take(6).toList();
          isRecentLoading.value = false;
        }
      }).catchError((e) {
        if (kDebugMode) print('⚠️ Erreur produits récents: $e');
        isRecentLoading.value = false;
      }));

      // Produits premium (pour les bannières)
      productFutures
          .add(_productProviderPaginated.getPremium6Products().then((response) {
        if (response.statusCode == 200) {
          final data = response.body as Map<String, dynamic>;
          final productsList = data['products'] as List<Product>;
          premiumProducts.value = productsList.take(6).toList();

          // Précharger les images des produits premium pour les bannières
          _preloadProductImages(premiumProducts.take(3).toList());
        }
        isPremiumProductsLoading.value = false;
      }).catchError((e) {
        if (kDebugMode) print('⚠️ Erreur produits premium: $e');
        isPremiumProductsLoading.value = false;
      }));

      // Produits favoris
      productFutures.add(
          _productProviderPaginated.getFavorite6Products().then((response) {
        if (response.statusCode == 200) {
          final data = response.body as Map<String, dynamic>;
          final productsList = data['products'] as List<Product>;
          favoriteProducts.value = productsList.take(6).toList();
        }
        isFavoritesLoading.value = false;
      }).catchError((e) {
        if (kDebugMode) print('⚠️ Erreur produits favoris: $e');
        isFavoritesLoading.value = false;
      }));

      // 5. Charger la localisation et les produits nearby
      productFutures.add(getCurrentLocation().then((_) async {
        if (currentLatitude.value != 0.0 && currentLongitude.value != 0.0) {
          await loadNearbyProducts();
        }
        isNearbyLoading.value = false;
      }).catchError((e) {
        if (kDebugMode) print('⚠️ Erreur localisation: $e');
        isNearbyLoading.value = false;
      }));

      // 6. Charger le compteur wishlist
      productFutures.add(fetchWishlistCount());

      // 7. Précharger les images des bannières statiques immédiatement
      _preloadBannerImages();

      // 8. Attendre tous les chargements en parallèle
      await Future.wait(productFutures).catchError((e) {
        if (kDebugMode) {
          print('⚠️ Certains chargements ont échoué: $e');
        }
      });

      // 9. Charger toutes les catégories pour la hiérarchie complète
      loadAllCategories().catchError((e) {
        if (kDebugMode) print('⚠️ Erreur chargement hiérarchie catégories: $e');
      });

      if (kDebugMode) {
        print('✅ Initialisation complète terminée');
        print('📊 Résumé:');
        print('   - Catégories: ${categories.length}');
        print('   - Produits récents: ${recentProducts.length}');
        print('   - Produits premium: ${premiumProducts.length}');
        print('   - Produits favoris: ${favoriteProducts.length}');
        print('   - Produits nearby: ${nearbyProducts.length}');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur critique lors de l\'initialisation: $e');
      }
    } finally {
      // 10. S'assurer que tous les états de chargement sont désactivés
      Future.delayed(const Duration(milliseconds: 500), () {
        isBannerLoading.value = false;
        isCategoriesLoading.value = false;
        isPremiumProductsLoading.value = false;
        isRecentLoading.value = false;
        isFavoritesLoading.value = false;
        isNearbyLoading.value = false;
        isLoading.value = false;

        if (kDebugMode) {
          print('🏁 Tous les indicateurs de chargement désactivés');
        }
      });
    }
  }

// Nouvelle méthode pour précharger les images des bannières statiques
  void _preloadBannerImages() {
    if (Get.context == null) return;

    Future.microtask(() async {
      try {
        // Précharger les 3 bannières statiques
        final bannerFutures = banners.map((banner) {
          if (banner['image'] != null) {
            return precacheImage(AssetImage(banner['image']!), Get.context!);
          }
          return Future.value();
        }).toList();

        await Future.wait(bannerFutures);

        if (kDebugMode) {
          print('✅ Images des bannières préchargées');
        }
      } catch (e) {
        if (kDebugMode) {
          print('⚠️ Erreur préchargement bannières: $e');
        }
      }
    });
  }

// Méthode pour précharger les images de produits (appelée pour les premium)
  void _preloadProductImages(List<Product> products) {
    if (Get.context == null || products.isEmpty) return;

    Future.delayed(const Duration(milliseconds: 300), () {
      for (var product in products) {
        if (product.images.isNotEmpty) {
          precacheImage(NetworkImage(product.images[0].imageUrl), Get.context!)
              .catchError((e) {
            // Ignorer les erreurs silencieusement
          });
        }
      }
    });
  }

  // Charger les produits depuis l'API et sauvegarder en cache
  /// Ajouter une méthode pour charger les produits récents depuis le cache ou l'API
  Future<void> loadRecentProducts() async {
    try {
      isRecentLoading.value = true;

      if (kDebugMode) {
        print('📈 Chargement des produits récents...');
      }

      // Essayer d'abord de charger depuis le cache
      final cacheData = await _homeCacheService.getCachedHomeData();

      if (cacheData != null && cacheData.isValid()) {
        recentProducts.value = cacheData.recentProducts
            .map((cached) => cached.toProduct())
            .toList();

        if (kDebugMode) {
          print(
              '✅ ${recentProducts.length} produits récents chargés depuis le cache');
        }
        return;
      }

      // Cache invalide, charger depuis l'API
      if (kDebugMode) {
        print('🌐 Cache invalide - chargement depuis l\'API...');
      }

      final response = await _productProviderPaginated.getRecent6Products();

      if (response.statusCode == 200) {
        final recentData = response.body as Map<String, dynamic>;
        final recentProductsList = recentData['products'] as List<Product>;

        if (kDebugMode) {
          print(
              '✅ ${recentProductsList.length} produits récents chargés depuis l\'API');
        }

        // Update the recent products list (limité à 6)
        recentProducts.value = recentProductsList.take(6).toList();

        // Précharger les images
        _preloadProductImages(recentProducts.take(6).toList());
      } else {
        if (kDebugMode) {
          print(
              '⚠️ Échec du chargement des produits récents: ${response.statusCode}');
        }
        recentProducts.clear();
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors du chargement des produits récents: $e');
      }
      recentProducts.clear();
    } finally {
      // S'assurer que l'état de chargement est toujours mis à jour
      isRecentLoading.value = false;
    }
  }

  /// Charge les produits depuis le cache en priorité, puis depuis l'API si nécessaire
  Future<void> _loadProductsFromCache() async {
    try {
      if (kDebugMode) {
        print('💾 Tentative de chargement des produits depuis le cache...');
      }

      // Essayer de charger depuis le cache
      final cacheData = await _homeCacheService.getCachedHomeData();

      if (cacheData != null) {
        if (kDebugMode) {
          print(
              '✅ Cache trouvé - chargement des données (valide: ${cacheData.isValid()})');
        }

        // Charger les données depuis le cache même s'il est expiré
        // On affichera les données immédiatement et on rafraîchira en arrière-plan
        if (!_isDisposed) {
          recentProducts.value = cacheData.recentProducts
              .map((cached) => cached.toProduct())
              .toList();
          favoriteProducts.value = cacheData.favoriteProducts
              .map((cached) => cached.toProduct())
              .toList();
          premiumProducts.value = cacheData.premiumProducts
              .map((cached) => cached.toProduct())
              .toList();
          nearbyProducts.value = cacheData.nearbyProducts
              .map((cached) => cached.toProduct())
              .toList();

          // Désactiver immédiatement les états de chargement
          isPremiumProductsLoading.value = false;
          isRecentLoading.value = false;
          isFavoritesLoading.value = false;
          isNearbyLoading.value = false;

          if (kDebugMode) {
            print('✅ Données chargées depuis le cache:');
            print('   - Récents: ${recentProducts.length}');
            print('   - Favoris: ${favoriteProducts.length}');
            print('   - Premium: ${premiumProducts.length}');
            print('   - Proximité: ${nearbyProducts.length}');
          }

          // Si le cache est expiré, rafraîchir en arrière-plan
          if (!cacheData.isValid()) {
            if (kDebugMode) {
              print('⏰ Cache expiré - refresh en arrière-plan');
            }
            _refreshDataInBackground();
          }
        }
        return;
      }

      if (kDebugMode) {
        print('⚠️ Aucun cache trouvé - chargement depuis l\'API');
      }

      // Pas de cache, charger depuis l'API
      await _loadProductsFromAPI();
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors du chargement depuis le cache: $e');
      }
      // En cas d'erreur, fallback vers l'API
      await _loadProductsFromAPI();
    }
  }

  Future<void> _loadProductsFromAPI() async {
    try {
      isPremiumProductsLoading.value = true;
      isRecentLoading.value = true;
      isFavoritesLoading.value = true;
      isNearbyLoading.value = true;

      if (kDebugMode) {
        print(
            '🌐 Chargement des produits via les nouveaux endpoints spécialisés...');
      }

      // Appeler tous les endpoints -6 en parallèle
      final futures = await Future.wait([
        _productProviderPaginated.getRecent6Products(),
        _productProviderPaginated.getPremium6Products(),
        _productProviderPaginated.getFavorite6Products(),
        // Nearby sera appelé avec géolocalisation si disponible
      ]);

      // Traiter les produits récents
      final recentResponse = futures[0];
      if (recentResponse.statusCode == 200) {
        final recentData = recentResponse.body as Map<String, dynamic>;
        final recentProductsList = recentData['products'] as List<Product>;
        recentProducts.value = recentProductsList.take(6).toList();

        if (kDebugMode) {
          print('✅ ${recentProducts.length} produits récents chargés');
        }
      }

      // Traiter les produits premium
      final premiumResponse = futures[1];
      if (premiumResponse.statusCode == 200) {
        final premiumData = premiumResponse.body as Map<String, dynamic>;
        final premiumProductsList = premiumData['products'] as List<Product>;
        premiumProducts.value = premiumProductsList.take(6).toList();

        if (kDebugMode) {
          print('✅ ${premiumProducts.length} produits premium chargés');
        }
      }

      // Traiter les produits favoris
      final favoriteResponse = futures[2];
      if (favoriteResponse.statusCode == 200) {
        final favoriteData = favoriteResponse.body as Map<String, dynamic>;
        final favoriteProductsList = favoriteData['products'] as List<Product>;
        favoriteProducts.value = favoriteProductsList.take(6).toList();

        if (kDebugMode) {
          print('✅ ${favoriteProducts.length} produits favoris chargés');
        }
      }

      // Charger les produits nearby si on a la géolocalisation
      await loadNearbyProducts();

      if (kDebugMode) {
        print('🌐 Tous les produits chargés depuis les endpoints spécialisés');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors du chargement des produits depuis l\'API: $e');
      }
    } finally {
      isPremiumProductsLoading.value = false;
      isRecentLoading.value = false;
      isFavoritesLoading.value = false;
      isNearbyLoading.value = false;
    }
  }

  /// Charge les produits à proximité avec vérification de permissions
  Future<void> loadNearbyProducts() async {
    try {
      isNearbyLoading.value = true;

      if (kDebugMode) {
        print('📍 Chargement des produits à proximité...');
      }

      // Vérifier si on a accès à la géolocalisation
      bool hasLocationPermission = await checkLocationPermission();

      if (!hasLocationPermission) {
        if (kDebugMode) {
          print(
              '⚠️ Pas de permission de localisation - affichage UI alternative');
        }
        nearbyProducts.clear();
        return;
      }

      // Obtenir les coordonnées actuelles
      double latitude = userLatitude.value;
      double longitude = userLongitude.value;

      // Si on n'a pas encore les coordonnées, essayer de les obtenir
      if (latitude == 0.0 && longitude == 0.0) {
        await getCurrentLocation();
        latitude = currentLatitude.value;
        longitude = currentLongitude.value;
      }

      if (latitude == 0.0 && longitude == 0.0) {
        if (kDebugMode) {
          print('⚠️ Pas de coordonnées disponibles');
        }
        nearbyProducts.clear();
        return;
      }

      // Essayer d'abord de charger depuis le cache (si la localisation n'a pas changé)
      final cacheData = await _homeCacheService.getCachedHomeData();

      if (cacheData != null &&
          cacheData.isValid() &&
          cacheData.isLocationValid(latitude, longitude)) {
        nearbyProducts.value = cacheData.nearbyProducts
            .map((cached) => cached.toProduct())
            .toList();

        if (kDebugMode) {
          print(
              '✅ ${nearbyProducts.length} produits à proximité chargés depuis le cache');
        }
        return;
      }

      // Cache invalide ou localisation différente, charger depuis l'API
      if (kDebugMode) {
        print(
            '🌐 Cache invalide ou localisation différente - chargement depuis l\'API...');
      }

      // Appeler l'endpoint nearby avec coordonnées
      final response = await _productProviderPaginated.getNearby6Products(
        latitude: latitude,
        longitude: longitude,
      );

      if (response.statusCode == 200) {
        final nearbyData = response.body as Map<String, dynamic>;
        final nearbyProductsList = nearbyData['products'] as List<Product>;
        nearbyProducts.value = nearbyProductsList.take(6).toList();

        if (kDebugMode) {
          print(
              '✅ ${nearbyProducts.length} produits à proximité chargés depuis l\'API');
        }
      } else {
        if (kDebugMode) {
          print(
              '⚠️ Erreur lors du chargement des produits nearby: ${response.statusCode}');
        }
        nearbyProducts.clear();
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur _loadNearbyProducts: $e');
      }
      nearbyProducts.clear();
    } finally {
      isNearbyLoading.value = false;
    }
  }

  /// Vérifie les permissions de localisation
  Future<bool> checkLocationPermission() async {
    try {
      // Vérifier si le service de localisation est activé
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        // Demander à l'utilisateur d'activer les services de localisation
        await Get.dialog(
          Builder(
            builder: (context) => Dialog(
              backgroundColor: Colors.transparent,
              elevation: 0,
              child: Container(
                padding: EdgeInsets.all(context.horizontalPadding),
                decoration: BoxDecoration(
                  color: context.surfaceColor,
                  borderRadius: context.borderRadius(BorderRadiusType.large),
                  boxShadow: [
                    BoxShadow(
                      color: AppThemeSystem.primaryColor.withValues(alpha: 0.2),
                      blurRadius: 15,
                      spreadRadius: 5,
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color:
                            AppThemeSystem.primaryColor.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.location_off,
                        color: AppThemeSystem.primaryColor,
                        size: context.deviceType == DeviceType.mobile
                            ? 40
                            : context.deviceType == DeviceType.tablet
                                ? 45
                                : context.deviceType == DeviceType.largeTablet
                                    ? 50
                                    : context.deviceType == DeviceType.iPadPro13
                                        ? 55
                                        : 50,
                      ),
                    ),
                    SizedBox(height: context.elementSpacing * 1.3),
                    Text(
                      'location_required'.tr(),
                      style: context.textStyle(
                        FontSizeType.h5,
                        fontWeight: FontWeight.bold,
                        color: context.primaryTextColor,
                        shadows: [],
                      ),
                      textAlign: TextAlign.center,
                    ),
                    SizedBox(height: context.elementSpacing),
                    Text(
                      'location_required_content'.tr(),
                      style: context.textStyle(
                        FontSizeType.body2,
                        color: context.secondaryTextColor,
                        shadows: [],
                      ),
                      textAlign: TextAlign.center,
                    ),
                    SizedBox(height: context.sectionSpacing * 0.8),
                    Row(
                      children: [
                        Expanded(
                          child: TextButton(
                            onPressed: () => Get.back(),
                            style: TextButton.styleFrom(
                              padding: EdgeInsets.symmetric(
                                  vertical: context.elementSpacing),
                              backgroundColor: Theme.of(context).brightness ==
                                      Brightness.dark
                                  ? AppThemeSystem.grey800
                                  : AppThemeSystem.grey200,
                              shape: RoundedRectangleBorder(
                                borderRadius: context
                                    .borderRadius(BorderRadiusType.medium),
                              ),
                            ),
                            child: Text(
                              'cancel'.tr(),
                              style: context.textStyle(
                                FontSizeType.button,
                                fontWeight: FontWeight.w600,
                                color: context.primaryTextColor,
                                shadows: [],
                              ),
                            ),
                          ),
                        ),
                        SizedBox(width: context.horizontalPadding * 0.5),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () {
                              Get.back();
                              Geolocator.openLocationSettings();
                            },
                            style: ElevatedButton.styleFrom(
                              padding: EdgeInsets.symmetric(
                                  vertical: context.elementSpacing),
                              backgroundColor: AppThemeSystem.primaryColor,
                              shape: RoundedRectangleBorder(
                                borderRadius: context
                                    .borderRadius(BorderRadiusType.medium),
                              ),
                            ),
                            child: Text(
                              'settings'.tr(),
                              style: context.textStyle(
                                FontSizeType.button,
                                fontWeight: FontWeight.w600,
                                color: AppThemeSystem.whiteColor,
                                shadows: [],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        return false;
      }

      // Vérifier les permissions
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          return false;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        // Demander à l'utilisateur d'aller dans les paramètres
        await Get.dialog(
          Builder(
            builder: (context) => Dialog(
              backgroundColor: Colors.transparent,
              elevation: 0,
              child: Container(
                padding: EdgeInsets.all(context.horizontalPadding),
                decoration: BoxDecoration(
                  color: context.surfaceColor,
                  borderRadius: context.borderRadius(BorderRadiusType.large),
                  boxShadow: [
                    BoxShadow(
                      color: AppThemeSystem.primaryColor.withValues(alpha: 0.2),
                      blurRadius: 15,
                      spreadRadius: 5,
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppThemeSystem.errorColor.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.location_disabled,
                        color: AppThemeSystem.errorColor,
                        size: context.deviceType == DeviceType.mobile
                            ? 40
                            : context.deviceType == DeviceType.tablet
                                ? 45
                                : context.deviceType == DeviceType.largeTablet
                                    ? 50
                                    : context.deviceType == DeviceType.iPadPro13
                                        ? 55
                                        : 50,
                      ),
                    ),
                    SizedBox(height: context.elementSpacing * 1.3),
                    Text(
                      'location_permission_denied'.tr(),
                      style: context.textStyle(
                        FontSizeType.h5,
                        fontWeight: FontWeight.bold,
                        color: context.primaryTextColor,
                        shadows: [],
                      ),
                      textAlign: TextAlign.center,
                    ),
                    SizedBox(height: context.sectionSpacing * 0.8),
                    Row(
                      children: [
                        Expanded(
                          child: TextButton(
                            onPressed: () => Get.back(),
                            style: TextButton.styleFrom(
                              padding: EdgeInsets.symmetric(
                                  vertical: context.elementSpacing),
                              backgroundColor: Theme.of(context).brightness ==
                                      Brightness.dark
                                  ? AppThemeSystem.grey800
                                  : AppThemeSystem.grey200,
                              shape: RoundedRectangleBorder(
                                borderRadius: context
                                    .borderRadius(BorderRadiusType.medium),
                              ),
                            ),
                            child: Text(
                              'cancel'.tr(),
                              style: context.textStyle(
                                FontSizeType.button,
                                fontWeight: FontWeight.w600,
                                color: context.primaryTextColor,
                                shadows: [],
                              ),
                            ),
                          ),
                        ),
                        SizedBox(width: context.horizontalPadding * 0.5),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () {
                              Get.back();
                              Geolocator.openAppSettings();
                            },
                            style: ElevatedButton.styleFrom(
                              padding: EdgeInsets.symmetric(
                                  vertical: context.elementSpacing),
                              backgroundColor: AppThemeSystem.primaryColor,
                              shape: RoundedRectangleBorder(
                                borderRadius: context
                                    .borderRadius(BorderRadiusType.medium),
                              ),
                            ),
                            child: Text(
                              'settings'.tr(),
                              style: context.textStyle(
                                FontSizeType.button,
                                fontWeight: FontWeight.w600,
                                color: AppThemeSystem.whiteColor,
                                shadows: [],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        return false;
      }

      return true;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur vérification permission location: $e');
      }
      return false;
    }
  }

  // Méthode pour le pull-to-refresh
  Future<void> onRefreshWithCache() async {
    try {
      if (kDebugMode) {
        print('🔄 Pull-to-refresh déclenché - actualisation du cache');
      }

      // Forcer l'actualisation du cache avec de nouvelles données
      await _homeCacheService.refreshCache(
        userLat: userLatitude.value,
        userLng: userLongitude.value,
      );

      // Charger les nouvelles données depuis le cache actualisé
      await _loadProductsFromCache();

      // Recharger le reste des données
      await Future.wait([
        loadUserCategories(),
        fetchWishlistCount(),
        getCurrentLocation(),
      ]);

      if (kDebugMode) {
        print('✅ Pull-to-refresh terminé - cache actualisé');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors du pull-to-refresh: $e');
      }
      // En cas d'erreur, fallback vers l'API directement
      await _loadProductsFromAPI();
    }
  }

  Future<void> loadPremiumProducts() async {
    try {
      isPremiumProductsLoading.value = true;

      if (kDebugMode) {
        print('🌟 Chargement des produits premium...');
      }

      // Essayer d'abord de charger depuis le cache
      final cacheData = await _homeCacheService.getCachedHomeData();

      if (cacheData != null && cacheData.isValid()) {
        premiumProducts.value = cacheData.premiumProducts
            .map((cached) => cached.toProduct())
            .toList();

        if (kDebugMode) {
          print(
              '✅ ${premiumProducts.length} produits premium chargés depuis le cache');
        }
        return;
      }

      // Cache invalide, charger depuis l'API
      if (kDebugMode) {
        print('🌐 Cache invalide - chargement depuis l\'API...');
      }

      final response = await _productProviderPaginated.getPremium6Products();

      if (response.statusCode == 200) {
        final premiumData = response.body as Map<String, dynamic>;
        final premiumProductsList = premiumData['products'] as List<Product>;

        if (kDebugMode) {
          print(
              '✅ ${premiumProductsList.length} produits premium chargés depuis l\'API');
        }

        // Update the premium products list (limité à 6)
        premiumProducts.value = premiumProductsList.take(6).toList();

        // Précharger seulement les 6 premiers produits premium
        _preloadProductImages(premiumProducts.take(6).toList());
      } else {
        if (kDebugMode) {
          print(
              '⚠️ Échec du chargement des produits premium: ${response.statusCode}');
        }
        premiumProducts.clear();
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors du chargement des produits premium: $e');
      }
      premiumProducts.clear();
    } finally {
      // S'assurer que l'état de chargement est toujours mis à jour
      isPremiumProductsLoading.value = false;
    }
  }

  void _debouncedSearch() {
    if (kDebugMode) {
      print('🔍 _debouncedSearch called');
    }

    if (_isDisposed || !isSearchSafe) {
      if (kDebugMode) {
        print(
            '⚠️ Search not safe - disposed: $_isDisposed, searchSafe: $isSearchSafe');
      }
      return;
    }

    String currentText = '';
    try {
      currentText = searchController.text;
    } catch (e) {
      if (kDebugMode) {
        print('⚠️ Error accessing searchController.text: $e');
      }
      return;
    }

    if (kDebugMode) {
      print('🔍 Debouncing search for: "$currentText"');
    }

    // Cancel existing timer if active
    if (_debounceTimer?.isActive ?? false) {
      _debounceTimer!.cancel();
    }

    // Update the text clear button state
    if (!_isDisposed) {
      update(['search_text']);
    }

    // Clear suggestions if text is empty
    if (currentText.isEmpty) {
      if (!_isDisposed) {
        searchSuggestions.clear();
        _setShowAutocompleteSafely(false);
        update(['autocomplete']);
      }
      if (kDebugMode) {
        print('🔍 Cleared suggestions - empty query');
      }
      return;
    }

    // Show autocomplete immediately if we have 2+ characters
    if (currentText.length >= 2 && !_isDisposed) {
      try {
        if (canUseFocusNode && searchFocusNode.hasFocus) {
          _setShowAutocompleteSafely(true);
          update(['autocomplete']);
          if (kDebugMode) {
            print('🔍 Setting showAutocomplete to true immediately');
          }
        }
      } catch (e) {
        if (kDebugMode) {
          print('⚠️ Error checking focus state: $e');
        }
      }
    }

    // Shorter debounce for better responsiveness
    _debounceTimer = Timer(const Duration(milliseconds: 300), () {
      if (_isDisposed || !isSearchSafe) return;

      // Only search if there's enough text and search field is focused
      if (currentText.length >= 2) {
        try {
          if (canUseFocusNode && searchFocusNode.hasFocus) {
            getAutocompleteSuggestions(currentText);
            if (kDebugMode) {
              print('🔍 Fetching suggestions for: "$currentText"');
            }
          } else {
            if (kDebugMode) {
              print('🔍 Skip showing autocomplete - field not focused');
            }
          }
        } catch (e) {
          if (kDebugMode) {
            print('⚠️ Error in debounce timer: $e');
          }
        }
      } else {
        if (!_isDisposed) {
          searchSuggestions.clear();
          if (currentText.length < 2) {
            _setShowAutocompleteSafely(false);
            update(['autocomplete']);
            if (kDebugMode) {
              print(
                  '🔍 Not showing autocomplete - text too short: "$currentText"');
            }
          }
        }
      }
    });
  }

  Future<void> getAutocompleteSuggestions(String query) async {
    if (query.trim().length < 2) return;

    try {
      if (kDebugMode) {
        print('🔍 Getting autocomplete suggestions for: "$query"');
      }

      isLoadingAutocomplete.value = true;
      update(['search_loading', 'autocomplete']);

      // Ensure allProducts is already loaded
      if (allProduct.isEmpty) {
        if (kDebugMode) {
          print('⚠️ Warning: allProduct is empty, trying to load products');
        }
        // Quick load products if not already loaded
        await loadProducts();

        if (allProduct.isEmpty) {
          if (kDebugMode) {
            print('❌ Failed to load products for autocomplete');
          }
          return;
        }
      }

      // Start with all products
      final List<Product> suggestions = [];
      final normalizedQuery = query.toLowerCase().trim();

      if (kDebugMode) {
        print(
            '🔍 Searching for autocomplete matches for: "$normalizedQuery" in ${allProduct.length} products');
      }

      // Search in allProduct
      for (final product in allProduct) {
        // Skip after we have enough suggestions
        if (suggestions.length >= 6) break;

        // Simple contains matching for speed
        final productName = product.name.toLowerCase();
        final categoryName = product.category.name.toLowerCase();
        final locationName = product.location.name.toLowerCase();

        if (productName.contains(normalizedQuery) ||
            categoryName.contains(normalizedQuery) ||
            locationName.contains(normalizedQuery) ||
            (product.description != null &&
                product.description
                    .toString()
                    .toLowerCase()
                    .contains(normalizedQuery))) {
          suggestions.add(product);

          if (kDebugMode) {
            print('  ✓ Match: "${product.name}" (${product.id})');
          }
        }
      }

      // Update the suggestions list
      searchSuggestions.value = suggestions;

      // Ensure dropdown is shown when we have results
      if (suggestions.isNotEmpty &&
          canUseFocusNode &&
          searchFocusNode.hasFocus) {
        _setShowAutocompleteSafely(true);
      }

      if (kDebugMode) {
        print(
            '🔍 Found ${suggestions.length} autocomplete suggestions for "$query"');
        print('🔍 showAutocomplete: ${showAutocomplete.value}');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error fetching autocomplete suggestions: $e');
      }
    } finally {
      isLoadingAutocomplete.value = false;
      update(['search_loading', 'autocomplete']);
    }
  }

  void selectSearchSuggestion(Product product) {
    if (_isDisposed || !isSearchSafe) return;

    try {
      // Set the search text to the product name
      searchController.text = product.name;
      update(['search_text']);

      // Hide the autocomplete dropdown
      _setShowAutocompleteSafely(false);
      update(['autocomplete']);

      if (canUseFocusNode) {
        searchFocusNode.unfocus();
      }

      // Navigate to product detail
      navigateToProductDetail(product);
    } catch (e) {
      if (kDebugMode) {
        print('⚠️ Error in selectSearchSuggestion: $e');
      }
    }
  }

  // Make dismissAutocomplete more robust

  void dismissAutocomplete() {
    if (_isDisposed || !isSearchSafe) return;

    try {
      if (kDebugMode && showAutocomplete.value) {
        print('🔍 Explicitly dismissing autocomplete dropdown');
      }
      _setShowAutocompleteSafely(false);
      update(['autocomplete']);
    } catch (e) {
      if (kDebugMode) {
        print('⚠️ Error in dismissAutocomplete: $e');
      }
    }
  }

  // Focus listener method to handle focus changes safely
  void _onFocusChanged() {
    if (_isDisposed) return;

    try {
      if (kDebugMode) {
        print(
            '🔎 Search focus changed: ${searchFocusNode.hasFocus} - text length: ${searchController.text.length}');
      }

      if (searchFocusNode.hasFocus) {
        // Show autocomplete immediately if there's already text
        if (searchController.text.isNotEmpty &&
            searchController.text.length >= 2) {
          getAutocompleteSuggestions(searchController.text);
          _setShowAutocompleteSafely(true);
          update();
          if (kDebugMode) {
            print('🔍 Immediately showing autocomplete on focus');
          }
        }
      } else {
        // Delay hiding to allow for interactions with the dropdown
        Timer(const Duration(milliseconds: 200), () {
          if (!_isDisposed) {
            try {
              if (!searchFocusNode.hasFocus) {
                _setShowAutocompleteSafely(false);
                update();
                if (kDebugMode) {
                  print('🔍 Hiding autocomplete due to focus loss');
                }
              }
            } catch (e) {
              if (kDebugMode) {
                print('⚠️ FocusNode error in delayed callback: $e');
              }
            }
          }
        });
      }
    } catch (e) {
      if (kDebugMode) print('⚠️ FocusNode error: $e');
    }
  }

  Future<void> _initializeData() async {
    try {
      // Initialiser les états de chargement
      isCategoriesLoading.value = true;
      isFavoritesLoading.value = true;
      isNearbyLoading.value = true;
      isRecentLoading.value = true;
      isPremiumProductsLoading.value = true;

      // Chargement synchrone des données utilisateur (nécessaire avant tout)
      loadUserData();
      _loadUserLocation();
      ensureLocationIsLoaded();

      // Phase 1: Chargement prioritaire (données critiques)
      await Future.wait([
        // Charger les catégories principales d'abord
        loadAllCategories(),

        // Charger les catégories utilisateur
        loadUserCategories(isRefresh: true),

        // Charger les produits premium en priorité (pour les bannières)
        loadPremiumProducts(),
      ]);

      // Phase 2: Chargement des contenus (après un délai coordonné)
      await Future.delayed(const Duration(milliseconds: 800)); // Timing unifié

      await Future.wait([
        // Charger tous les produits et les traiter
        loadProducts(),

        // Charger les produits favoris
        loadFavoriteProducts(),

        // Wishlist count
        fetchWishlistCount(),

        // Localisation GPS en arrière-plan
        getCurrentLocation(),
      ]);

      // Phase 3: Finalisation avec apparition séquentielle douce
      await _finalizeLateLoading();

      // Précharger les images après le chargement
      _preloadCriticalImages();
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error during initialization: $e');
      }
    } finally {
      isLoading.value = false;
    }
  }

  /// Finalize loading states with smooth sequential appearance
  Future<void> _finalizeLateLoading() async {
    // Délais pour les données venant de l'API
    // Categories appear first
    await Future.delayed(const Duration(milliseconds: 200));
    isCategoriesLoading.value = false;
    if (kDebugMode) {
      print('✅ Categories loaded and displayed');
    }

    // Products sections appear in sequence
    await Future.delayed(const Duration(milliseconds: 400));
    isFavoritesLoading.value = false;
    if (kDebugMode) {
      print('✅ Favorite products loaded and displayed');
    }

    await Future.delayed(const Duration(milliseconds: 300));
    isRecentLoading.value = false;
    if (kDebugMode) {
      print('✅ Recent products loaded and displayed');
    }

    await Future.delayed(const Duration(milliseconds: 300));
    isNearbyLoading.value = false;
    if (kDebugMode) {
      print('✅ Nearby products loaded and displayed');
    }

    // Banner will handle its own timing through _initializeBanner
    if (kDebugMode) {
      print('🎬 All content loading orchestration completed');
    }
  }

// Update the performSearch method in HomeController:

  void performSearch(String query) {
    if (query.trim().isEmpty) return;

    if (kDebugMode) {
      print('🔍 Performing search for: "$query"');
    }

    // Récupérer ou créer une instance d'ExplorerController (comme avant)
    final ExplorerController explorerController;
    if (Get.isRegistered<ExplorerController>()) {
      explorerController = Get.find<ExplorerController>();
    } else {
      explorerController = Get.put(ExplorerController());
    }

    // Préparer Explorer avant la navigation
    explorerController.searchText.value = query;

    // Get the currently selected category
    final currentSelectedCategoryId = selectedCategoryId.value;
    final selectedCategory = categories.firstWhere(
        (c) => c.id == currentSelectedCategoryId,
        orElse: () => cat.Category(id: 0, name: 'all'.tr(), logo: ''));

    // Naviguer vers Explorer avec les arguments
    Get.toNamed(Routes.EXPLORER, arguments: {
      'search': query,
      'categoryId': selectedCategory.id,
      'categoryName': selectedCategory.name
    });
  }

  // Nouvelle méthode pour charger les catégories principales
  Future<void> loadMainCategories() async {
    try {
      if (kDebugMode) {
        print('🏢 Chargement des catégories principales...');
      }

      // Filtrer les catégories avec id > 0 pour exclure "Tous"
      mainCategories.value = allCategories.where((cat) => cat.id > 0).toList();

      // Ajouter "Tous" en première position
      mainCategories.insert(
          0, cat.Category(id: 0, name: 'all'.tr(), active: true));

      if (kDebugMode) {
        print('✅ ${mainCategories.length} catégories principales chargées');
        print(
            '📋 Catégories principales: ${mainCategories.map((c) => "${c.id}:${c.name}").join(", ")}');
      }

      // Charger les produits favoris initiaux (toutes catégories)
      loadFavoriteProducts();
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors du chargement des catégories principales: $e');
      }
    }
  }

  void _loadUserLocation() {
    try {
      final user = _tempStorage.getCurrentUser();
      if (user != null) {
        // Get settings from user
        final settings = user.settings;
        if (settings != null && settings.isNotEmpty) {
          final defaultLocation = settings[0]['default_location'];
          if (defaultLocation != null) {
            // Set the location value with detailed logging
            final locationName = defaultLocation['name'];
            if (locationName != null) {
              String finalLocationName = '';
              if (locationName is String) {
                finalLocationName = locationName;
              } else if (locationName is Map) {
                // Si c'est un objet de traduction, extraire la valeur appropriée
                final nameMap = locationName as Map<String, dynamic>;
                finalLocationName = nameMap['fr'] ??
                    nameMap['en'] ??
                    nameMap.values.first?.toString() ??
                    '';
              } else {
                finalLocationName = locationName.toString();
              }

              if (finalLocationName.isNotEmpty) {
                location.value = finalLocationName;

                if (kDebugMode) {
                  print(
                      '✅ User location loaded from profile: "${location.value}"');
                }

                // Also set latitude and longitude if available
                if (defaultLocation.containsKey('latitude') &&
                    defaultLocation.containsKey('longitude')) {
                  userLatitude.value = defaultLocation['latitude'];
                  userLongitude.value = defaultLocation['longitude'];
                }

                return; // Successfully loaded location
              }
            }
          }
        }

        // If we get here, we couldn't find a valid location in settings
        if (kDebugMode) {
          print('⚠️ No valid location found in user settings');
        }
      }

      // Try to get location from _tempStorage directly
      final storedLocation = _tempStorage.getLocation();
      if (storedLocation != null && storedLocation.isNotEmpty) {
        location.value = storedLocation;
        if (kDebugMode) {
          print(
              '✅ Fallback: User location loaded from storage: "${location.value}"');
        }
        return;
      }

      // Alternative: Try to get locations from the storage service
      final userLocations = _tempStorage.getUserLocations();
      if (userLocations != null && userLocations.isNotEmpty) {
        location.value = userLocations.first.name;
        userLatitude.value = userLocations.first.latitude;
        userLongitude.value = userLocations.first.longitude;
        if (kDebugMode) {
          print(
              '✅ Fallback: User location loaded from locations list: "${location.value}"');
        }
        return;
      }

      // If we get here, we still don't have a valid location
      // Check if currentLocation has a value
      if (currentLocation.value.isNotEmpty &&
          currentLocation.value != 'Localisation inconnue' &&
          currentLocation.value != 'Erreur de localisation') {
        location.value = currentLocation.value;
        if (kDebugMode) {
          print('✅ Fallback: Using current location: "${location.value}"');
        }
        return;
      }

      // Last resort, set a default location
      location.value = 'Yaoundé'; // Default to a common location in your area

      if (kDebugMode) {
        print('ℹ️ Using default location: "${location.value}"');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error loading user location: $e');
      }
      // Set a default location name that's likely to match products in your database
      location.value = 'Yaoundé';
      if (kDebugMode) {
        print('ℹ️ Error recovery: Using default location: "${location.value}"');
      }
    }
  }

  void ensureLocationIsLoaded() {
    if (location.value.isEmpty ||
        location.value == 'N/A' ||
        location.value == 'Localisation inconnue' ||
        location.value == 'Localisation indisponible') {
      if (kDebugMode) {
        print(
            '⚠️ Location value is invalid: "${location.value}" - attempting to load location');
      }

      _loadUserLocation();

      if (kDebugMode) {
        print('👉 Location after loading attempt: "${location.value}"');
      }

      // If still empty after loading attempt, set a default
      if (location.value.isEmpty ||
          location.value == 'N/A' ||
          location.value == 'Localisation inconnue' ||
          location.value == 'Localisation indisponible') {
        location.value = 'Yaoundé'; // Use a common location in your region
        if (kDebugMode) {
          print('ℹ️ Set default location as fallback: "${location.value}"');
        }
      }
    }
  }

  @override
  void onClose() {
    // Since the controller is permanent, we should not dispose resources
    // but we should clean up timers and listeners

    // Annuler les timers
    bannerTimer?.cancel();
    loadingTimer?.cancel();
    _debounceTimer?.cancel();

    // Supprimer les écouteurs
    try {
      searchController.removeListener(_debouncedSearch);
    } catch (e) {
      if (kDebugMode) {
        print(
            '⚠️ Erreur lors de la suppression de l\'écouteur du searchController: $e');
      }
    }

    // Since controller is permanent, don't dispose controllers
    // They will be reused when the view is recreated

    if (kDebugMode) {
      print(
          '🧹 HomeController timers and listeners cleaned up (permanent controller)');
    }

    // Don't call super.onClose() for permanent controllers
    // super.onClose();
  }

// Également corrigé
  bool get canUseFocusNode {
    if (_isDisposed || !isSearchSafe) return false;

    try {
      // More defensive checking
      return searchFocusNode != null;
    } catch (e) {
      if (kDebugMode) {
        print('⚠️ Error in canUseFocusNode: $e');
      }
      return false;
    }
  }

  List<int> getUserPreferredSubcategoryIds() {
    final savedSubcategories = _tempStorage.getUserSubcategories();
    if (savedSubcategories == null || savedSubcategories.isEmpty) {
      return [];
    }
    return savedSubcategories.map((subcat) => subcat.id).toList();
  }

  Future<void> loadFavoriteProducts() async {
    try {
      // Guard condition to prevent infinite recursion
      if (isLoadingFavorites.value) {
        return; // Already loading, so exit
      }

      if (kDebugMode) {
        print('🌟 Chargement des produits favoris...');
      }

      isLoadingFavorites.value = true; // Set flag before starting

      // Check if a specific category is selected
      if (selectedCategoryId.value != 0) {
        // Filter by the selected main category only
        await _filterFavoritesByCategoryDirectly(selectedCategoryId.value);
        return;
      }

      // For "All" selection, try cache first
      final cacheData = await _homeCacheService.getCachedHomeData();

      if (cacheData != null && cacheData.isValid()) {
        favoriteProducts.value = cacheData.favoriteProducts
            .map((cached) => cached.toProduct())
            .toList();

        if (kDebugMode) {
          print(
              '✅ ${favoriteProducts.length} produits favoris chargés depuis le cache');
        }
        return;
      }

      // Cache invalide, charger depuis l'API
      if (kDebugMode) {
        print('🌐 Cache invalide - chargement depuis l\'API...');
      }

      favoriteProducts.clear();

      // For "All" selection, use the new paginated endpoint
      int? userId;
      if (_tempStorage.isUserLoggedIn()) {
        final user = _tempStorage.getCurrentUser();
        if (user?.id != null) {
          userId = int.tryParse(user!.id.toString());
        }
      }

      final response = await _productProviderPaginated.getFavorite6Products(
        userId: userId,
      );

      if (response.statusCode == 200) {
        final favoriteData = response.body as Map<String, dynamic>;
        final favoriteProductsList = favoriteData['products'] as List<Product>;
        final basedOnPreferences =
            favoriteData['based_on_preferences'] ?? false;

        // Limiter à 6 produits favoris maximum
        favoriteProducts.value = favoriteProductsList.take(6).toList();

        if (kDebugMode) {
          print(
              '✅ ${favoriteProducts.length} produits favoris chargés depuis l\'API');
          print('📊 Basé sur les préférences: $basedOnPreferences');
        }
      } else {
        if (kDebugMode) {
          print(
              '⚠️ Échec du chargement des produits favoris: ${response.statusCode}');
        }
        favoriteProducts.clear();
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors du chargement des favoris: $e');
      }
      favoriteProducts.clear();
    } finally {
      isLoadingFavorites.value = false; // Always reset the flag
    }
  }

// Ajouter ces méthodes dans HomeController

// Vérifier si l'utilisateur est connecté
  bool isUserLoggedIn() {
    return _tempStorage.isUserLoggedIn();
  }

// Afficher le dialogue de connexion
  void showLoginDialog() {
    Get.dialog(
      PopScope(
        canPop: false,
        onPopInvoked: (didPop) {
          if (!didPop) {
            Get.back();
          }
        },
        child: Builder(
          builder: (context) => Dialog(
            backgroundColor: Colors.transparent,
            elevation: 0,
            child: Container(
              padding: EdgeInsets.all(context.horizontalPadding),
              decoration: BoxDecoration(
                color: context.surfaceColor,
                borderRadius: context.borderRadius(BorderRadiusType.large),
                boxShadow: [
                  BoxShadow(
                    color: AppThemeSystem.primaryColor.withValues(alpha: 0.2),
                    blurRadius: 15,
                    spreadRadius: 5,
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppThemeSystem.primaryColor.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.lock_outline,
                      color: AppThemeSystem.primaryColor,
                      size: context.deviceType == DeviceType.mobile
                          ? 40
                          : context.deviceType == DeviceType.tablet
                              ? 45
                              : context.deviceType == DeviceType.largeTablet
                                  ? 50
                                  : context.deviceType == DeviceType.iPadPro13
                                      ? 55
                                      : 50,
                    ),
                  ),
                  SizedBox(height: context.elementSpacing * 1.5),
                  Text(
                    'connection_required'.tr(),
                    style: context.textStyle(
                      FontSizeType.h5,
                      fontWeight: FontWeight.bold,
                      color: context.primaryTextColor,
                      shadows: [],
                    ),
                  ),
                  SizedBox(height: context.elementSpacing),
                  Text(
                    'connection_required_message'.tr(),
                    textAlign: TextAlign.center,
                    style: context.textStyle(
                      FontSizeType.body1,
                      color: context.secondaryTextColor,
                      shadows: [],
                    ),
                  ),
                  SizedBox(height: context.sectionSpacing * 0.8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () {
                            Get.back();
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor:
                                Theme.of(context).brightness == Brightness.dark
                                    ? AppThemeSystem.grey800
                                    : AppThemeSystem.grey200,
                            foregroundColor: context.primaryTextColor,
                            shape: RoundedRectangleBorder(
                              borderRadius:
                                  context.borderRadius(BorderRadiusType.medium),
                            ),
                            padding: EdgeInsets.symmetric(
                                vertical: context.elementSpacing),
                          ),
                          child: Text(
                            'cancel'.tr(),
                            style: context.textStyle(
                              FontSizeType.button,
                              fontWeight: FontWeight.w600,
                              shadows: [],
                            ),
                          ),
                        ),
                      ),
                      SizedBox(width: context.horizontalPadding * 0.6),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () {
                            Get.back();
                            Get.toNamed(Routes.LOGIN);
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppThemeSystem.primaryColor,
                            foregroundColor: AppThemeSystem.whiteColor,
                            shape: RoundedRectangleBorder(
                              borderRadius:
                                  context.borderRadius(BorderRadiusType.medium),
                            ),
                            padding: EdgeInsets.symmetric(
                                vertical: context.elementSpacing),
                          ),
                          child: Text(
                            'sign_in'.tr(),
                            style: context.textStyle(
                              FontSizeType.button,
                              fontWeight: FontWeight.w600,
                              color: AppThemeSystem.whiteColor,
                              shadows: [],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      barrierDismissible: false,
    );
  }

// Afficher le dialogue de recherche vocale non disponible
  void showVoiceSearchUnavailableDialog() {
    Get.dialog(
      Builder(
        builder: (context) => Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          child: Container(
            padding: EdgeInsets.all(context.horizontalPadding * 1.2),
            decoration: BoxDecoration(
              color: context.surfaceColor,
              borderRadius: context.borderRadius(BorderRadiusType.large),
              boxShadow: [
                BoxShadow(
                  color: AppThemeSystem.primaryColor.withValues(alpha: 0.2),
                  blurRadius: 15,
                  spreadRadius: 5,
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Animation d'onde sonore (effet visuel)
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: AppThemeSystem.primaryColor.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Cercles animés pour effet d'onde
                      for (int i = 0; i < 3; i++)
                        TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0.0, end: 1.0),
                          duration: Duration(milliseconds: 1500 + (i * 300)),
                          curve: Curves.easeOutQuart,
                          builder: (context, value, child) {
                            return Opacity(
                              opacity: (1.0 - value).clamp(0.0, 1.0),
                              child: Transform.scale(
                                scale: 0.5 + (value * 0.5),
                                child: Container(
                                  width: 80,
                                  height: 80,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: AppThemeSystem.primaryColor
                                          .withValues(alpha: 0.5),
                                      width: 2,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      // Icône de microphone au centre
                      Icon(
                        Icons.mic,
                        color: AppThemeSystem.primaryColor,
                        size: 36,
                      ),
                    ],
                  ),
                ),
                SizedBox(height: context.sectionSpacing * 0.8),
                Text(
                  'voice_search_title'.tr(),
                  style: context.textStyle(
                    FontSizeType.h5,
                    fontWeight: FontWeight.bold,
                    color: context.primaryTextColor,
                    shadows: [],
                  ),
                ),
                SizedBox(height: context.elementSpacing),
                Text(
                  'voice_search_not_available'.tr(),
                  textAlign: TextAlign.center,
                  style: context.textStyle(
                    FontSizeType.body1,
                    color: context.secondaryTextColor,
                    shadows: [],
                  ),
                ),
                SizedBox(height: context.sectionSpacing * 0.8),
                ElevatedButton(
                  onPressed: () => Get.back(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppThemeSystem.primaryColor,
                    foregroundColor: AppThemeSystem.whiteColor,
                    minimumSize: Size(double.infinity, context.buttonHeight),
                    shape: RoundedRectangleBorder(
                      borderRadius:
                          context.borderRadius(BorderRadiusType.medium),
                    ),
                  ),
                  child: Text(
                    'understood'.tr(),
                    style: context.textStyle(
                      FontSizeType.button,
                      fontWeight: FontWeight.w600,
                      color: AppThemeSystem.whiteColor,
                      shadows: [],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _filterFavoritesByCategoryDirectly(int categoryId) async {
    try {
      if (kDebugMode) {
        print(
            '🔍 Filtrage des favoris par catégorie $categoryId via le nouveau provider...');
      }

      // Obtenir l'userId si connecté
      int? userId;
      if (_tempStorage.isUserLoggedIn()) {
        final user = _tempStorage.getCurrentUser();
        if (user?.id != null) {
          userId = int.tryParse(user!.id.toString());
        }
      }

      // Utiliser le nouveau endpoint par catégorie
      final response = await _productProviderPaginated.getFavorite6ByCategory(
        categoryId,
        userId: userId,
      );

      if (response.statusCode == 200) {
        final data = response.body as Map<String, dynamic>;
        final categoryProducts = data['products'] as List<Product>;
        final basedOnPreferences = data['based_on_preferences'] ?? false;

        // Limiter à 6 produits favoris
        favoriteProducts.value = categoryProducts.take(6).toList();

        if (kDebugMode) {
          print(
              '✅ ${favoriteProducts.length} produits favoris filtrés par catégorie');
          print('📊 Basé sur les préférences: $basedOnPreferences');
        }
      } else {
        if (kDebugMode) {
          print(
              '⚠️ Erreur lors du filtrage des favoris: ${response.statusCode}');
        }
        favoriteProducts.clear();
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors du filtrage des favoris: $e');
      }
      favoriteProducts.clear();
    }
  }

  void filterFavoritesByCategory(int categoryId) {
    if (kDebugMode) {
      print('🔍 Filtrage des favoris par catégorie ID: $categoryId');
    }

    // Si categoryId est 0 ("Tous"), afficher tous les favoris
    if (categoryId == 0) {
      // Pas besoin de filtrer, tous les favoris restent visibles
      if (kDebugMode) {
        print('📊 Affichage de tous les favoris: ${favoriteProducts.length}');
      }
      return;
    }

    // Sinon, filtrer les favoris pour cette catégorie
    // Utiliser la même logique que filterProductsByCategory
    if (isMainCategory(categoryId)) {
      // Pour une catégorie principale, inclure ses sous-catégories
      final subcategoryIds = getSubcategoryIds(categoryId);

      // Garder seulement les favoris qui correspondent à cette catégorie ou ses sous-catégories
      final filteredFavorites = favoriteProducts.where((p) {
        // Vérifier si le produit appartient directement à la catégorie principale
        if (p.category.id == categoryId) return true;

        // Ou à l'une de ses sous-catégories
        return subcategoryIds.contains(p.category.id);
      }).toList();

      favoriteProducts.value = filteredFavorites;

      if (kDebugMode) {
        print(
            '📊 Favoris après filtrage par catégorie: ${favoriteProducts.length}');
      }
    } else {
      // Pour une sous-catégorie, filtrer directement par son ID
      final filteredFavorites =
          favoriteProducts.where((p) => p.category.id == categoryId).toList();
      favoriteProducts.value = filteredFavorites;

      if (kDebugMode) {
        print(
            '📊 Favoris après filtrage par sous-catégorie: ${favoriteProducts.length}');
      }
    }
  }

  bool isProductInPreferredSubcategory(
      Product product, List<int> preferredSubcategoryIds) {
    return product.isInAnySubcategory(preferredSubcategoryIds);
  }

  List<String> getUniqueCities() {
    return allProduct.map((p) => p.location.name).toSet().toList();
  }

  Future<void> initializeLocationAndData() async {
    try {
      // D'abord obtenir la localisation
      await getCurrentLocation();
      if (kDebugMode) {
        print("Location obtenue: ${currentLocation.value}");
      }

      // Ensuite charger les catégories et produits
      await loadUserCategories(isRefresh: true);
    } catch (e) {
      if (kDebugMode) {
        print('Erreur lors de l\'initialisation: $e');
      }
    }
  }

  /// Charge les catégories utilisateur avec priorisation BD > LocalStorage
  Future<void> loadUserCategories({bool isRefresh = false}) async {
    try {
      if (kDebugMode) {
        print('🔄 HomeController: Chargement des catégories utilisateur...');
      }

      // Définir l'indicateur de chargement
      if (isRefresh) {
        isCategoriesLoading.value = true;
        categoriesPage.value = 1;
        hasMoreCategories.value = true;
      }

      // Toujours créer la catégorie "Tous"
      final allCategory =
          cat.Category(id: 0, name: 'all'.tr(), logo: '', active: true);

      List<cat.Category>? savedCategories;

      // PRIORITÉ 1: Charger depuis la BD si connecté
      if (_tempStorage.isUserLoggedIn()) {
        try {
          final preferencesData = await _preferenceService.getUserPreferences();
          final categoriesData = preferencesData['categories'];

          if (categoriesData != null &&
              categoriesData is List &&
              categoriesData.isNotEmpty) {
            savedCategories = categoriesData
                .map((catData) => cat.Category.fromJson(catData))
                .toList();

            if (kDebugMode) {
              print(
                  '✅ Home: ${savedCategories.length} catégories chargées depuis la BD');
            }

            // Synchroniser avec LocalStorage pour cohérence
            await _tempStorage.saveUserCategories(savedCategories);
          }
        } catch (e) {
          if (kDebugMode) {
            print('⚠️ Home: Erreur BD, fallback vers LocalStorage: $e');
          }
        }
      }

      // PRIORITÉ 2: Fallback vers LocalStorage
      if (savedCategories == null || savedCategories.isEmpty) {
        savedCategories = _tempStorage.getUserCategories();
        if (kDebugMode) {
          if (savedCategories!.isNotEmpty) {
            print(
                '📱 Home: ${savedCategories.length} catégories chargées depuis LocalStorage');
          } else {
            print('🆕 Home: Aucune catégorie utilisateur trouvée');
          }
        }
      }

      // Mise à jour de l'interface
      if (isRefresh) {
        // Toujours commencer avec "Tous"
        categories.value = [allCategory];
        categories.refresh();
      }

      // Gérer les catégories utilisateur
      if (savedCategories!.isNotEmpty) {
        // Implémentation du lazy loading avec pagination
        final startIndex = (categoriesPage.value - 1) * categoriesPerPage;
        final endIndex = startIndex + categoriesPerPage;

        final categoriesToLoad = savedCategories.length > endIndex
            ? savedCategories.sublist(startIndex, endIndex)
            : savedCategories.sublist(startIndex);

        if (isRefresh) {
          // Créer une nouvelle liste pour forcer la mise à jour
          categories.value = [allCategory, ...categoriesToLoad];
        } else {
          // Ajouter aux catégories existantes
          final currentCategories = List<cat.Category>.from(categories);
          currentCategories.addAll(categoriesToLoad);
          categories.value = currentCategories;
        }

        userCategories.value = savedCategories;
        hasMoreCategories.value = endIndex < savedCategories.length;

        if (kDebugMode) {
          print(
              '✅ Home: ${categoriesToLoad.length} catégories chargées (page ${categoriesPage.value})');
          print(
              '📋 Home: Catégories affichées: ${categories.map((c) => c.name).join(", ")}');
        }
      } else {
        // Aucune catégorie utilisateur
        if (isRefresh) {
          categories.value = [allCategory];
        }
        userCategories.value = [];
        hasMoreCategories.value = false;

        if (kDebugMode) {
          print(
              '📱 Home: Aucune catégorie préférée, affichage de "Tous" uniquement');
        }
      }

      // Forcer le rafraîchissement immédiat de l'UI
      categories.refresh();
      userCategories.refresh();

      // Utiliser WidgetsBinding pour garantir le rafraîchissement après le frame actuel
      WidgetsBinding.instance.addPostFrameCallback((_) {
        update(); // Force GetBuilder widgets to rebuild
        update(['categories_list']); // Update spécifique pour les catégories
        if (kDebugMode) {
          print('🔄 HomeController: Post-frame UI update triggered');
        }
      });

      // Vérifier la validité de la catégorie sélectionnée
      if (!categories.any((c) => c.id == selectedCategoryId.value)) {
        selectedCategoryId.value = 0; // Revenir à "Tous"
      }

      // Appliquer le filtrage seulement si on a des produits
      if (allProduct.isNotEmpty) {
        filterProductsByCategory(selectedCategoryId.value);
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Home: Erreur lors du chargement des catégories: $e');
      }

      // En cas d'erreur, s'assurer qu'on a au moins "Tous"
      if (categories.isEmpty) {
        categories.value = [cat.Category(id: 0, name: 'all'.tr(), logo: '')];
      }
    } finally {
      // Toujours désactiver le loading
      isCategoriesLoading.value = false;

      // Dernier rafraîchissement pour être sûr
      categories.refresh();
      update();
      update(['categories_list']);

      if (kDebugMode) {
        print('✅ HomeController: loadUserCategories terminé');
        print(
            '📋 Catégories finales: ${categories.map((c) => "${c.id}:${c.name}").join(", ")}');
      }
    }
  }

  // Load more categories for lazy loading
  Future<void> loadMoreCategories() async {
    if (isLoadingMoreCategories.value || !hasMoreCategories.value) {
      return;
    }

    try {
      // Éviter setState pendant build - utiliser WidgetsBinding.instance.addPostFrameCallback
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_isDisposed) {
          isLoadingMoreCategories.value = true;
          categoriesPage.value++;
        }
      });

      if (kDebugMode) {
        print('📄 Loading more categories - page ${categoriesPage.value + 1}');
      }

      await loadUserCategories();
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error loading more categories: $e');
      }
      // Éviter setState pendant build - utiliser WidgetsBinding.instance.addPostFrameCallback
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_isDisposed) {
          categoriesPage.value--; // Revert page on error
        }
      });
    } finally {
      // Éviter setState pendant build - utiliser WidgetsBinding.instance.addPostFrameCallback
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_isDisposed) {
          isLoadingMoreCategories.value = false;
        }
      });
    }
  }

  List<int> getMainCategoryIds() {
    // Récupérer les IDs de toutes les catégories principales
    Set<int> mainCategoryIds = {};

    for (var category in allCategories) {
      mainCategoryIds.add(category.id);
    }

    if (kDebugMode) {
      print(
          '🏷️ Catégories principales identifiées: ${mainCategoryIds.join(', ')}');
    }

    return mainCategoryIds.toList();
  }

  // Vérifier si un ID est une catégorie principale (et non une sous-catégorie)
  bool isMainCategory(int categoryId) {
    // 0 est toujours considéré comme une catégorie principale (Tous)
    if (categoryId == 0) return true;

    // Vérifier dans notre liste de catégories principales
    return getMainCategoryIds().contains(categoryId);
  }

  // Obtenir les sous-catégories d'une catégorie principale
  List<int> getSubcategoryIds(int mainCategoryId) {
    // Trouver la catégorie correspondante
    var category = allCategories.firstWhere((cat) => cat.id == mainCategoryId,
        orElse: () => cat.Category(id: 0, name: 'Non trouvé'));

    // Retourner la liste des IDs de sous-catégories
    return category.subcategoryIds;
  }

  Future<void> loadAllCategories() async {
    try {
      // Charger la hiérarchie complète
      final result = await _categoryService.getCategoriesHierarchy();
      allCategories.value = result['categories'] as List<cat.Category>;

      if (kDebugMode) {
        print(
            '✅ ${allCategories.length} catégories principales chargées avec hiérarchie');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors du chargement de toutes les catégories: $e');
      }
    }
  }

  void loadUserData() {
    user.value = _tempStorage.getCurrentUser();
    if (user.value != null) {
      username.value = user.value!.username;
      _isLoggedIn.value = true;
    } else {
      username.value = 'Utilisateur';
      _isLoggedIn.value = false;
    }
  }

  Future<void> loadCategories() async {
    try {
      final response = await _categoryProvider.getAllCategories();
      if (response.statusCode == 200 && response.body != null) {
        final Map<String, dynamic> data = response.body!;

        if (data.containsKey('categories')) {
          final List<dynamic> categoriesData = data['categories'];
          allCategories.value = categoriesData
              .map((data) => cat.Category.fromJson(data))
              .toList();
        }

        if (userCategories.isEmpty) {
          userCategories.value = allCategories;
          await _tempStorage.saveUserCategories(allCategories);
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('Erreur lors du chargement des catégories: $e');
      }
    }
  }

  Future<void> fetchWishlistCount() async {
    try {
      final token = _tempStorage.getAuthToken();
      final response = await http.get(
        Uri.parse('${ApiConstants.baseUrl}/wishlists/'),
        headers: {
          'Authorization': token ?? '',
          'Accept': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final wishlistItems = data['wishlists'] as List<dynamic>;
        wishlistItemCount.value = wishlistItems.length;
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur fetchWishlistCount: $e');
      }
    }
  }

  // Fonction à appeler lorsque la wishlist est mise à jour
  void updateWishlistCount(int count) {
    wishlistItemCount.value = count;
  }

  /// Force un rafraîchissement complet des catégories et de l'UI
  void _forceRefreshCategories() {
    if (kDebugMode) {
      print('🔄 HomeController: Force refresh categories UI');
    }

    // Créer une nouvelle liste pour déclencher la réactivité
    final currentCategories = List<cat.Category>.from(categories);
    categories.value = currentCategories;

    // Forcer tous les types de mise à jour
    categories.refresh();
    update();
    update(['categories_list']);

    // Forcer aussi un rebuild après le frame actuel
    WidgetsBinding.instance.addPostFrameCallback((_) {
      update(['categories_list']);
    });
  }

  /// Ouvre la page de sélection des catégories (TagView) - Version corrigée
  void openTagView() async {
    if (kDebugMode) {
      print('🏷️ Opening TagView...');
    }
    // Navigation avec attente du retour
    await Get.toNamed(Routes.TAG, arguments: {'allCategories': allCategories});

    // Après le retour, forcer un rafraîchissement immédiat
    if (kDebugMode) {
      print(
          '🔄 HomeController: Retour de TagView détecté, rafraîchissement forcé');
    }

    // Petit délai pour s'assurer que les données sont bien sauvegardées
    await Future.delayed(const Duration(milliseconds: 100));

    // Recharger les catégories
    await loadUserCategories(isRefresh: true);

    // Forcer le rafraîchissement complet
    _forceRefreshCategories();
  }

  /// Méthode appelée quand le contrôleur est réactivé (ex: retour depuis TagView)
  void onResumed() {
    if (kDebugMode) {
      print('🔄 HomeController: onResumed - Rechargement des catégories');
    }
    // Cette méthode sera appelée par le lifecycle mais les catégories
    // seront déjà mises à jour via l'EventBus
    loadUserCategories(isRefresh: true);
  }

  /// Rafraîchit toutes les données après retour de TagView
  Future<void> _refreshAllDataAfterTagView() async {
    try {
      if (kDebugMode) {
        print('🔄 Home: Rafraîchissement après TagView...');
      }

      // Recharger les catégories (force le rechargement depuis BD/LocalStorage)
      await loadUserCategories(isRefresh: true);

      // Recharger tous les produits
      await loadProducts();
      await loadFavoriteProducts();

      // Ensure loading states are properly reset
      isCategoriesLoading.value = false;

      // Force UI rebuild to show new categories immediately
      update();

      if (kDebugMode) {
        print(
            '✅ Home: Rafraîchissement après TagView terminé avec update() UI');
        print(
            '📋 Home: Categories finales: ${categories.map((c) => c.name).join(", ")}');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Home: Erreur rafraîchissement après TagView: $e');
      }
    }
  }

  void selectCategory(int categoryId) {
    // Activer les shimmers pour les produits uniquement
    isFavoritesLoading.value = true;
    isRecentLoading.value = true;
    isNearbyLoading.value = true;

    // Mettre à jour la catégorie sélectionnée
    selectedCategoryId.value = categoryId;

    // Sauvegarder l'état partiel après la sélection
    _savePartialState();

    if (kDebugMode) {
      print('🔍 Category selected: ID=$categoryId');
    }

    // Charger les produits et précharger les images
    Future.microtask(() async {
      // Filtrer les produits favoris par la catégorie principale
      await filterFavoritesByMainCategory(categoryId).then((_) {
        // Précharger les 3 premières images des favoris
        _preloadProductImages(favoriteProducts.take(3).toList());
        isFavoritesLoading.value = false;
      });

      // Filtrer les produits récents et à proximité
      await filterRecentAndNearbyBySubcategory(categoryId, null).then((_) {
        // Précharger les 3 premières images des produits récents
        _preloadProductImages(recentProducts.take(3).toList());
        isRecentLoading.value = false;

        // Précharger les 3 premières images des produits à proximité
        _preloadProductImages(nearbyProducts.take(3).toList());
        isNearbyLoading.value = false;
      });
    });
  }

  Future<void> filterProductsBySubCategory(int subCategoryId) async {
    try {
      isLoading.value = true;

      if (kDebugMode) {
        print('🔎 Filtering by subcategory ID: $subCategoryId');
      }

      // Utiliser les nouveaux endpoints par catégorie pour obtenir 6 produits de chaque type
      // Recent products par catégorie
      final recentResponse =
          await _productProviderPaginated.getRecent6ByCategory(subCategoryId);
      if (recentResponse.statusCode == 200) {
        final recentData = recentResponse.body as Map<String, dynamic>;
        final recentProductsData =
            recentData['products'] as List<Product>? ?? [];
        recentProducts.value = recentProductsData;

        if (kDebugMode) {
          print(
              '📊 ${recentProductsData.length} recent products retrieved for subcategory $subCategoryId');
        }
      } else {
        recentProducts.clear();
      }

      // Nearby products par catégorie (avec géolocalisation)
      if (userLatitude.value != 0.0 && userLongitude.value != 0.0) {
        final nearbyResponse =
            await _productProviderPaginated.getNearby6ByCategory(
          subCategoryId,
          latitude: userLatitude.value,
          longitude: userLongitude.value,
        );
        if (nearbyResponse.statusCode == 200) {
          final nearbyData = nearbyResponse.body as Map<String, dynamic>;
          final nearbyProductsData =
              nearbyData['products'] as List<Product>? ?? [];
          nearbyProducts.value = nearbyProductsData;

          if (kDebugMode) {
            print(
                '📍 ${nearbyProductsData.length} nearby products retrieved for subcategory $subCategoryId');
          }
        } else {
          nearbyProducts.clear();
        }
      } else {
        nearbyProducts.clear();
        if (kDebugMode) {
          print('⚠️ No location available for nearby products');
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error filterProductsBySubCategory: $e');
      }
      nearbyProducts.clear();
      recentProducts.clear();
    } finally {
      isLoading.value = false;
      update();
    }
  }

  void selectSubcategory(int subcategoryId) {
    if (kDebugMode) {
      print('🔍 Subcategory selected: ID=$subcategoryId');
    }

    // Utiliser les nouveaux endpoints paginés par catégorie
    // Les favoris et premium restent filtrés par catégorie principale
    // Seuls recent et nearby sont filtrés par sous-catégorie
    filterProductsBySubCategory(subcategoryId);
  }

  void selectMainCategory(int mainCategoryId) {
    if (kDebugMode) {
      print('🏢 Catégorie principale sélectionnée: ID=$mainCategoryId');
    }

    // Vérifiez si l'ID est valide
    final exists = mainCategories.any((cat) => cat.id == mainCategoryId);
    if (!exists && mainCategoryId != 0) {
      if (kDebugMode) {
        print(
            '⚠️ Avertissement: Catégorie principale ID=$mainCategoryId non trouvée');
      }
      return;
    }

    loadFavoriteProducts();
  }

// Correction finale de filterProductsByCategory pour n'utiliser que les méthodes du modèle Product

  Future<void> filterProductsByCategory(int categoryId) async {
    try {
      if (kDebugMode) {
        print('🔍 Main filtering by category ID: $categoryId');
      }

      isLoading.value = true;

      // Filter favorites by main category
      await filterFavoritesByMainCategory(categoryId);

      // Filter recent/nearby by main category initially
      await filterRecentAndNearbyBySubcategory(categoryId, null);
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error filtering by category: $e');
      }
      nearbyProducts.clear();
      recentProducts.clear();
    } finally {
      isLoading.value = false;
      update();
    }
  }

  Future<void> filterFavoritesByMainCategory(int categoryId) async {
    try {
      if (kDebugMode) {
        print(
            '🌟 Filtering favorite products by main category ID: $categoryId');
      }

      // Si "All" est sélectionné, montrer les favoris de toutes les catégories préférées
      if (categoryId == 0) {
        await loadFavoriteProducts(); // Cette méthode gère déjà le flag de chargement
        return;
      }

      // Pour les catégories principales, utiliser notre méthode directe
      await _filterFavoritesByCategoryDirectly(categoryId);
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error filtering favorites by main category: $e');
      }
    }
  }

  Future<void> filterRecentAndNearbyBySubcategory(
      int categoryId, int? subcategoryId) async {
    try {
      if (kDebugMode) {
        print(
            '🔍 Filtrage récents/proximité - catégorie: $categoryId, sous-catégorie: $subcategoryId');
      }

      // Cas 1: Catégorie "Tous" est sélectionnée
      if (categoryId == 0) {
        await loadProducts(); // Charge les récents avec le nouveau provider
        await loadNearbyProducts(); // Charge les nearby avec le nouveau provider
        return;
      }

      // Cas 2: Seulement une catégorie principale est sélectionnée (pas de sous-catégorie)
      if (subcategoryId == null || subcategoryId == 0) {
        // Charger les récents par catégorie
        final recentResponse =
            await _productProviderPaginated.getRecent6ByCategory(categoryId);
        if (recentResponse.statusCode == 200) {
          final recentData = recentResponse.body as Map<String, dynamic>;
          final recentCategoryProducts =
              recentData['products'] as List<Product>;
          recentProducts.value = recentCategoryProducts.take(6).toList();

          if (kDebugMode) {
            print(
                '✅ ${recentProducts.length} produits récents chargés pour catégorie $categoryId');
          }
        }

        // Charger les nearby par catégorie avec géolocalisation
        if (await checkLocationPermission()) {
          double latitude = userLatitude.value;
          double longitude = userLongitude.value;

          if (latitude == 0.0 && longitude == 0.0) {
            await getCurrentLocation();
            latitude = currentLatitude.value;
            longitude = currentLongitude.value;
          }

          if (latitude != 0.0 && longitude != 0.0) {
            final nearbyResponse =
                await _productProviderPaginated.getNearby6ByCategory(
              categoryId,
              latitude: latitude,
              longitude: longitude,
            );

            if (nearbyResponse.statusCode == 200) {
              final nearbyData = nearbyResponse.body as Map<String, dynamic>;
              final nearbyCategoryProducts =
                  nearbyData['products'] as List<Product>;
              nearbyProducts.value = nearbyCategoryProducts.take(6).toList();

              if (kDebugMode) {
                print(
                    '✅ ${nearbyProducts.length} produits à proximité chargés pour catégorie $categoryId');
              }
            }
          } else {
            nearbyProducts.clear();
          }
        } else {
          nearbyProducts.clear();
        }
      }
      // Cas 3: Une sous-catégorie spécifique est sélectionnée
      else {
        await filterProductsBySubCategory(subcategoryId);
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors du filtrage des produits récents/proximité: $e');
      }
      nearbyProducts.clear();
      recentProducts.clear();
    }
  }

  /// Ajoute une catégorie avec synchronisation complète (Version corrigée)
  Future<void> addCategory(cat.Category category) async {
    try {
      if (kDebugMode) {
        print(
            '➕ Home: Ajout de la catégorie: ${category.name} (ID: ${category.id})');
      }

      // 1. Ajouter en BD si connecté
      if (_tempStorage.isUserLoggedIn()) {
        try {
          await _preferenceService.addCategoryPreference(category.id);
          if (kDebugMode) {
            print('✅ Home: Catégorie ajoutée en BD');
          }
        } catch (e) {
          if (kDebugMode) {
            print('⚠️ Home: Erreur BD, continuation en local: $e');
          }
        }
      }

      // 2. Ajouter en local via le service
      await _categoryService.addUserCategory(category);

      // 3. Recharger les catégories
      await loadUserCategories(isRefresh: true);

      if (kDebugMode) {
        print('✅ Home: Catégorie ${category.name} ajoutée avec succès');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Home: Erreur ajout catégorie: $e');
      }
      Get.snackbar(
        'Erreur',
        'Impossible d\'ajouter la catégorie',
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    }
  }

  /// Supprime une catégorie avec synchronisation complète (Version corrigée)
  Future<void> removeCategory(cat.Category category) async {
    try {
      if (kDebugMode) {
        print(
            '🗑️ Home: Suppression de la catégorie: ${category.name} (ID: ${category.id})');
      }

      // 1. Supprimer de la BD si connecté
      if (_tempStorage.isUserLoggedIn()) {
        try {
          await _preferenceService.removeCategoryPreference(category.id);
          if (kDebugMode) {
            print('✅ Home: Catégorie supprimée de la BD');
          }
        } catch (e) {
          if (kDebugMode) {
            print('⚠️ Home: Erreur suppression BD, continuation en local: $e');
          }
        }
      }

      // 2. Supprimer des données locales
      await _removeCategoryFromLocalData(category);

      // 3. Recharger les catégories
      await loadUserCategories(isRefresh: true);

      // 5. Réinitialiser la sélection si nécessaire
      if (selectedCategoryId.value == category.id) {
        selectedCategoryId.value = 0;
        filterProductsByCategory(0);
      }

      if (kDebugMode) {
        print('✅ Home: Catégorie ${category.name} supprimée avec succès');
      }

      if (Get.isRegistered<EventBusService>()) {
        final eventBus = Get.find<EventBusService>();
        // Émettre à la fois la mise à jour générale et la suppression spécifique
        eventBus.emitCategoriesUpdated();
        eventBus.emitCategoryRemoved(category.id);
        if (kDebugMode) {
          print(
              '🔔 Home: Événements de suppression de catégorie émis pour id=${category.id}');
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Home: Erreur suppression catégorie: $e');
      }
      Get.snackbar(
        'Erreur',
        'Impossible de supprimer la catégorie',
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    }
  }

  /// Supprime une catégorie des données locales
  Future<void> _removeCategoryFromLocalData(cat.Category category) async {
    try {
      // Supprimer de userCategories
      final updatedUserCategories =
          userCategories.where((c) => c.id != category.id).toList();
      userCategories.value = updatedUserCategories;

      // Supprimer de categories (en gardant "Tous")
      final updatedCategories =
          categories.where((c) => c.id == 0 || c.id != category.id).toList();
      categories.value = updatedCategories;

      // Supprimer les sous-catégories associées
      final currentSubcategories = _tempStorage.getUserSubcategories() ?? [];
      final updatedSubcategories = currentSubcategories
          .where((subcat) => subcat.parentId != category.id)
          .toList();

      // Sauvegarder en LocalStorage
      await _tempStorage.saveUserCategories(updatedUserCategories);
      await _tempStorage.saveUserSubcategories(updatedSubcategories);

      if (kDebugMode) {
        print('💾 Home: Données locales mises à jour');
        print('   - ${updatedUserCategories.length} catégories restantes');
        print('   - ${updatedSubcategories.length} sous-catégories restantes');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Home: Erreur suppression données locales: $e');
      }
      rethrow;
    }
  }

  void _initializeBanner() {
    if (_isDisposed) return;

    // Démarrer le timer de rotation après un court délai
    Future.delayed(const Duration(milliseconds: 500), () {
      if (!_isDisposed && Get.isRegistered<HomeController>()) {
        startBannerTimer();
      }
    });

    // Listener pour sauvegarder l'index de la bannière
    ever(currentBannerIndex, (_) => _savePartialState());
  }

  void startBannerTimer() {
    // Don't start if already disposed
    if (_isDisposed) return;

    // Cancel existing timer if any
    bannerTimer?.cancel();

    bannerTimer = Timer.periodic(const Duration(seconds: 3), (timer) {
      // Safety check: ensure controller hasn't been disposed
      if (_isDisposed || !Get.isRegistered<HomeController>()) {
        timer.cancel();
        return;
      }

      // Get current items count (premium products or banners)
      final hasPremiumProducts = premiumProducts.isNotEmpty;
      final totalItems =
          hasPremiumProducts ? premiumProducts.length : banners.length;

      if (totalItems <= 1) return; // Don't animate if only one item

      if (currentBannerIndex.value < totalItems - 1) {
        currentBannerIndex.value++;
      } else {
        currentBannerIndex.value = 0;
      }

      // Triple safety check for PageController
      try {
        if (!_isDisposed &&
            pageController.hasClients &&
            pageController.positions.isNotEmpty) {
          // Additional check to ensure the page controller is attached to a view
          final position = pageController.position;
          if (position.hasContentDimensions &&
              position.hasPixels &&
              !position.outOfRange) {
            pageController.animateToPage(
              currentBannerIndex.value,
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeInOut,
            );
          }
        }
      } catch (e) {
        if (kDebugMode) {
          print('⚠️ PageController error in timer: $e');
        }
        // Don't cancel timer, just skip this animation
      }
    });
  }

  Future<void> onRefresh() async {
    try {
      if (kDebugMode) {
        print('🔄 Refresh standard déclenché');
      }

      // Rebuild search field to ensure it's in a valid state
      rebuildSearchField();

      // Forcer l'actualisation du cache
      await _homeCacheService.refreshCache(
        userLat: userLatitude.value,
        userLng: userLongitude.value,
      );

      // Charger les données depuis le cache actualisé
      await _loadProductsFromCache();

      // Autres refreshes
      await Future.wait([
        loadUserCategories(),
        fetchWishlistCount(),
      ]);

      notificationController.refreshNotifications();
      update();

      if (kDebugMode) {
        print('✅ Refresh standard terminé');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors du refresh standard: $e');
      }
      // Fallback vers l'ancienne méthode
      loadProducts();
      loadPremiumProducts();
      notificationController.refreshNotifications();
      update();
    }
  }

  void updateFilters(ProductFilters newFilters) {
    filters.value = newFilters;
    loadProducts();
  }

  void applyFilters() {
    loadProducts();
  }

  String formatPrice(double price) {
    if (price <= 0) {
      return 'price_type.unspecified'.tr();
    }
    final formatter = NumberFormat('#,##0', 'fr_FR');
    return '${formatter.format(price)} FCFA';
  }

  String formatDistance(double distance) {
    return '${distance.toStringAsFixed(1)}km';
  }

  void navigateToProductDetail(Product product) {
    Get.toNamed(
      Routes.PRODUCTDETAIL,
      arguments: product,
    );
  }

  Widget buildCertificationBadge(Product product) {
    if (!product.showCertification) return const SizedBox.shrink();

    String tooltipMessage;
    IconData iconData;

    switch (product.accountType) {
      case AccountType.premium_gold:
        tooltipMessage = "Vendeur Premium Gold";
        iconData = Icons.verified;
        break;
      case AccountType.premium_silver:
        tooltipMessage = "Vendeur Premium Silver";
        iconData = Icons.verified_outlined;
        break;
      case AccountType.basic:
        tooltipMessage = "Vendeur Vérifié";
        iconData = Icons.check_circle_outline;
        break;
      default:
        return const SizedBox.shrink();
    }

    return Tooltip(
      message: tooltipMessage,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: const BoxDecoration(
          color: Colors.black26,
          shape: BoxShape.circle,
        ),
        child: Icon(
          iconData,
          color: product.getCertificationColor(),
          size: 25,
        ),
      ),
    );
  }

  // Note: _updateNearbyProductsByLocationName() supprimée car remplacée par loadNearbyProducts()
  // qui utilise directement l'endpoint server-side avec géolocalisation GPS

  Future<void> getCurrentLocation() async {
    try {
      isLoadingLocation.value = true;

      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        currentLocation.value = 'Service de localisation désactivé';
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          currentLocation.value = 'Permission de localisation refusée';
          return;
        }
      }

      Position position = await Geolocator.getCurrentPosition();
      // Sauvegarder les coordonnées
      currentLatitude.value = position.latitude;
      currentLongitude.value = position.longitude;

      List<geo.Placemark> placemarks = await geo.placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );

      if (placemarks.isNotEmpty) {
        geo.Placemark place = placemarks[0];
        currentLocation.value = place.locality ?? 'Localisation inconnue';
      }
    } catch (e) {
      currentLocation.value = 'Erreur de localisation';
    } finally {
      isLoadingLocation.value = false;
    }
  }

  // Note: _decodeString() et _normalizeLocationName() supprimées car plus nécessaires
  // avec les nouveaux endpoints server-side qui gèrent la géolocalisation directement

// Méthode optimisée pour précharger les images critiques
  void _preloadCriticalImages() {
    if (Get.context == null) return;

    // Précharger les images des bannières EN PREMIER
    Future.microtask(() async {
      try {
        // Précharger les bannières statiques
        for (var banner in banners) {
          if (banner['image'] != null) {
            await precacheImage(AssetImage(banner['image']!), Get.context!);
          }
        }

        // Désactiver le loading des bannières dès que les images sont prêtes
        isBannerLoading.value = false;

        if (kDebugMode) {
          print('✅ Bannières préchargées et prêtes');
        }
      } catch (e) {
        if (kDebugMode) {
          print('⚠️ Erreur préchargement bannières: $e');
        }
        // En cas d'erreur, désactiver quand même le loading
        isBannerLoading.value = false;
      }
    });

    // Précharger les images des produits en arrière-plan (sans bloquer)
    Future.delayed(const Duration(milliseconds: 500), () {
      final criticalProducts = <Product>[];

      if (premiumProducts.isNotEmpty) {
        criticalProducts.addAll(premiumProducts.take(3));
      }
      if (recentProducts.isNotEmpty) {
        criticalProducts.addAll(recentProducts.take(3));
      }

      for (var product in criticalProducts.take(6)) {
        if (product.images.isNotEmpty) {
          precacheImage(NetworkImage(product.images[0].imageUrl), Get.context!)
              .catchError((e) {
            // Ignorer les erreurs de préchargement pour ne pas bloquer
          });
        }
      }
    });
  }

  void preloadImages() {
    // Méthode legacy - remplacée par _preloadCriticalImages
    _preloadCriticalImages();
  }

  // Setup lifecycle callbacks
  void _setupLifecycleCallbacks() {
    lifecycleService.onStateRestored = (state) => _restoreHomeState(state);
    lifecycleService.onAppResumed = () => _onAppResumed();
    lifecycleService.onAppPaused = () => _onAppPaused();
  }

  /// Variable pour stocker temporairement l'ID de catégorie à restaurer
  int? _pendingCategoryId;

  /// Applique la catégorie en attente après le chargement des catégories
  void _applyPendingCategorySelection() {
    if (_pendingCategoryId != null && categories.isNotEmpty) {
      // Vérifier si la catégorie existe dans la liste actuelle
      if (categories.any((c) => c.id == _pendingCategoryId)) {
        selectedCategoryId.value = _pendingCategoryId!;
        filterProductsByCategory(_pendingCategoryId!);

        if (kDebugMode) {
          print('✅ Catégorie restaurée: $_pendingCategoryId');
        }
      } else {
        if (kDebugMode) {
          print(
              '⚠️ Catégorie $_pendingCategoryId n\'existe plus, retour à "Tous"');
        }
        selectedCategoryId.value = 0;
      }

      // Réinitialiser
      _pendingCategoryId = null;
    }
  }

  /// Réinitialise l'état aux valeurs par défaut
  void _resetToDefaultState() {
    selectedCategoryId.value = 0;
    currentBannerIndex.value = 0;
    searchController.clear();
    isSearching.value = false;

    if (categoriesScrollController.hasClients) {
      categoriesScrollController.jumpTo(0);
    }
  }

  // Appelé quand l'app reprend
  void _onAppResumed() {
    if (kDebugMode) {
      print('🔄 Home: App resumed');
    }

    // Réactiver les timers
    if (!_isDisposed) {
      _initializeBanner();
    }

    // Vérifier si on doit rafraîchir les notifications
    if (notificationController.unreadCount.value > 0) {
      notificationController.refreshNotifications();
    }
  }

  // Appelé quand l'app est mise en pause
  void _onAppPaused() {
    if (kDebugMode) {
      print('⏸️ Home: App paused');
    }

    // Arrêter les timers pour économiser les ressources
    bannerTimer?.cancel();
    _debounceTimer?.cancel();
  }

  // Rafraîchir les données en arrière-plan
  Future<void> _refreshDataInBackground() async {
    try {
      if (kDebugMode) {
        print(
            '🔄 Refreshing data in background (sans toucher aux loading states)...');
      }

      // Obtenir l'userId si l'utilisateur est connecté
      int? userId;
      if (_tempStorage.isUserLoggedIn()) {
        userId = _tempStorage.getUserId();
      }

      // Obtenir la localisation actuelle
      double? userLat = userLatitude.value != 0.0 ? userLatitude.value : null;
      double? userLng = userLongitude.value != 0.0 ? userLongitude.value : null;

      // Précharger les nouvelles données dans le cache
      // Cela mettra à jour le cache Hive sans toucher à l'UI
      await _homeCacheService.preloadHomeData(
        userLat: userLat,
        userLng: userLng,
        userId: userId,
      );

      // Après le refresh, charger les nouvelles données depuis le cache
      final newCacheData = await _homeCacheService.getCachedHomeData();

      if (newCacheData != null && !_isDisposed) {
        // Mettre à jour les listes SANS toucher aux états de chargement
        recentProducts.value = newCacheData.recentProducts
            .map((cached) => cached.toProduct())
            .toList();
        favoriteProducts.value = newCacheData.favoriteProducts
            .map((cached) => cached.toProduct())
            .toList();
        premiumProducts.value = newCacheData.premiumProducts
            .map((cached) => cached.toProduct())
            .toList();
        nearbyProducts.value = newCacheData.nearbyProducts
            .map((cached) => cached.toProduct())
            .toList();

        if (kDebugMode) {
          print(
              '✅ Background refresh completed - données mises à jour silencieusement');
        }
      }

      // Rafraîchir aussi le compteur wishlist
      await fetchWishlistCount();
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error in background refresh: $e');
      }
    }
  }

  // Sauvegarder l'état partiel quand certaines données changent
  void _savePartialState() {
    lifecycleService.savePartialState(
      selectedCategoryId: selectedCategoryId.value,
      currentBannerIndex: currentBannerIndex.value,
      searchText: searchController.text,
    );
  }
}
