import 'package:flutter/foundation.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:eachat/app/data/models/ngoma_productFilters.dart';
import 'package:eachat/app/data/models/ngoma_product.dart';
import 'package:eachat/app/data/provider/product_provider.dart';
import 'package:eachat/app/data/provider/product_provider_paginated.dart';
import 'package:eachat/app/data/provider/wishlist_provider.dart';
import 'package:eachat/app/data/services/event_bus_service.dart';
import 'package:eachat/app/data/storage/temp_storage_service.dart';
import 'package:eachat/app/data/services/user_preference_service.dart';
import 'package:eachat/app/data/services/app_lifecycle_service.dart';
import 'package:eachat/app/routes/app_pages.dart';
import 'package:eachat/app/utils/string_utils.dart';
import 'package:eachat/app/utils/theme/ngoma_theme.dart';
import 'package:eachat/app/utils/translation_helper.dart';
import 'package:eachat/app/data/models/ngoma_category.dart' as cat;
import 'package:eachat/app/data/provider/category_provider.dart';
import 'dart:async';

class ExplorerController extends GetxController {
  final _tempStorage = Get.find<TempStorageService>();
  late final AppLifecycleService _lifecycleService;
  final filters = Rx<ProductFilters>(ProductFilters());
  final products = <Product>[].obs;
  final isLoading = false.obs;
  final isLoadingMore =
      false.obs; // Pour différencier chargement initial vs plus de produits
  final page = 1.obs;
  final limit = 6;
  final hasMore = true.obs;
  final ProductProvider _productProvider = Get.find();
  final ProductProviderPaginated _productProviderPaginated = Get.find();
  final CategoryProvider _categoryProvider = Get.find();
  final allProducts = <Product>[].obs;
  final searchText = ''.obs;
  final allCities = <String>[].obs; // ✅ Liste dynamique des villes
  final WishlistProvider _wishlistProvider = Get.find();
  late final UserPreferenceService _preferenceService;

  // Selected category
  final selectedCategory = RxString('All');

  // Liste des catégories
  final RxList<cat.Category> categories = <cat.Category>[].obs; // ✅ Correct

  // Stockage des sous-catégories par catégorie parent
  final RxMap<int, List<Map<String, dynamic>>> subcategoriesMap = <int, List<Map<String, dynamic>>>{}.obs;

  var premiumProducts = <Product>[].obs;
  final RxBool isCategoriesLoading = true.obs;
  final RxBool isOfflineMode = false.obs;

  // Flag to open filter on view ready
  bool _shouldOpenFilterOnReady = false;

  // Protection contre les appels multiples rapides
  bool _isLoadingMore = false;
  Timer? _loadingDebounceTimer;

  @override
  void onInit() async {
    super.onInit();

    if (kDebugMode) {
      print('🚀 Explorer: Initialisation démarrée');
    }

    // Initialiser AppLifecycleService
    _lifecycleService = Get.find<AppLifecycleService>();

    isOfflineMode.value = !_tempStorage.isUserLoggedIn();

    // Initialize preference service
    _preferenceService = Get.find<UserPreferenceService>();

    // Ajouter listeners pour la sauvegarde automatique
    ever(searchText, (_) => _saveCurrentState());
    ever(selectedCategory, (_) => _saveCurrentState());
    ever(filters, (_) => _saveCurrentState());

    // Load categories first
    await loadUserCategories();

    if (Get.isRegistered<EventBusService>()) {
      final eventBus = Get.find<EventBusService>();

      // Écouter les mises à jour de catégories
      eventBus.onCategoriesUpdated.listen((_) {
        if (kDebugMode) {
          print('🔔 Explorer: Événement de mise à jour des catégories reçu');
        }
        loadUserCategories();
      });

      // Écouter les suppressions de catégories
      eventBus.onCategoryRemoved.listen((categoryId) {
        if (categoryId != null) {
          final selectedCat = categories.firstWhere(
            (c) => c.name == selectedCategory.value,
            orElse: () => cat.Category(id: 0, name: 'All', logo: ""),
          );
          if (categoryId == selectedCat.id) {
            if (kDebugMode) {
              print(
                  '🔔 Explorer: Catégorie sélectionnée supprimée, retour à "Tous"');
            }
            // Revenir à "Tous" si la catégorie actuelle est supprimée
            selectedCategory.value = 'Tous';
            filterProducts();
          }
        }
      });
    }

    // Now handle navigation arguments after products are loaded
    await _handleNavigationArguments();

    await loadProducts();
    preloadImages();
    loadPremiumProducts();

    // Restaurer l'état si nécessaire
    _restoreStateIfNeeded();

    if (kDebugMode) {
      print('🏁 Explorer: Initialisation terminée');
    }
  }

  /// Traite les arguments de navigation après que les produits soient chargés
  Future<void> _handleNavigationArguments() async {
    if (Get.arguments == null || Get.arguments is! Map<String, dynamic>) {
      if (kDebugMode) {
        print('📋 Explorer: Aucun argument de navigation');
      }
      return;
    }

    final args = Get.arguments as Map<String, dynamic>;
    bool hasSearchQuery = false;
    String? searchQuery;
    bool shouldOpenFilter = false;

    if (kDebugMode) {
      print('📋 Explorer: Traitement des arguments de navigation: $args');
    }

    // Handle search query
    if (args.containsKey('search')) {
      searchQuery = args['search'] as String;
      searchText.value = searchQuery;
      hasSearchQuery = true;

      if (kDebugMode) {
        print('🔍 Explorer: Recherche détectée - "$searchQuery"');
      }
    }

    // Handle filter opening request
    if (args.containsKey('openFilter') && args['openFilter'] == true) {
      shouldOpenFilter = true;
      if (kDebugMode) {
        print('🔍 Explorer: Demande d\'ouverture des filtres détectée');
      }
    }

    // Handle filter type (nearby, recent, recommended)
    // Ces filtres mènent simplement à l'explorer pour voir tous les produits
    // L'utilisateur peut ensuite utiliser les filtres disponibles dans l'explorer
    if (args.containsKey('filterType')) {
      final filterType = args['filterType'] as String;

      if (kDebugMode) {
        print('🔍 Explorer: Navigation depuis section "$filterType"');
      }
    }

    // Handle category selection
    if (args.containsKey('categoryId') && args.containsKey('categoryName')) {
      final categoryId = args['categoryId'] as int;
      final categoryName = args['categoryName'] as String;

      if (kDebugMode) {
        print(
            '🏷️ Explorer: Catégorie détectée - $categoryName (ID: $categoryId)');
        print(
            '🏷️ Catégories disponibles: ${categories.map((c) => '${c.name}(${c.id})').join(', ')}');
      }

      // Find and set the corresponding category
      bool categoryFound = false;
      for (var category in categories) {
        if (category.id == categoryId) {
          selectedCategory.value =
              TranslationHelper.getCategoryDisplayName(category);
          categoryFound = true;
          if (kDebugMode) {
            print(
                '✅ Catégorie sélectionnée: ${TranslationHelper.getCategoryDisplayName(category)}');
          }
          break;
        }
      }

      if (!categoryFound && kDebugMode) {
        print('⚠️ Catégorie non trouvée, utilisation de "Tous"');
      }
    }

    // Apply search or filters after everything is set up
    if (hasSearchQuery &&
        searchQuery != null &&
        searchQuery.trim().isNotEmpty) {
      if (kDebugMode) {
        print('🔍 Application de la recherche: "$searchQuery"');
      }
      searchProducts(searchQuery);
    } else {
      if (kDebugMode) {
        print('🔍 Application des filtres de catégorie');
      }
      filterProducts();
    }

    // Open filter bottom sheet if requested
    if (shouldOpenFilter) {
      // Store the flag to open filter after the view is ready
      _shouldOpenFilterOnReady = true;
    }

    if (kDebugMode) {
      print('✅ Traitement des arguments terminé');
    }
  }

  void openTagView() {
    if (kDebugMode) {
      print('🏷️ Explorer: Ouverture de TagView avec les catégories locales');
    }

    // Utiliser directement nos propres catégories
    final allMainCategories = categories;

    // Navigation simple sans callback
    Get.toNamed(Routes.TAG, arguments: {'allCategories': allMainCategories});

    // La mise à jour se fera automatiquement au retour grâce à onResumed
  }

  void onResumed() {
    if (kDebugMode) {
      print('🔄 ExplorerController: onResumed - Rechargement des catégories');
    }
    loadUserCategories();
  }

  Future<void> loadUserCategories() async {
    try {
      isCategoriesLoading.value = true;

      if (kDebugMode) {
        print('🔄 Explorer: Chargement des catégories depuis l\'API');
      }

      List<cat.Category> apiCategories = [];

      // Mode normal - utiliser l'API d'abord
      if (!isOfflineMode.value) {
        try {
          if (kDebugMode) {
            print('🌐 Appel API getCategoriesHierarchy()...');
          }

          final response = await _categoryProvider.getCategoriesHierarchy();

          if (kDebugMode) {
            print('📡 Réponse API reçue - Status: ${response.statusCode}');
            print('📡 Body is null: ${response.body == null}');
          }

          if (response.statusCode == 200 && response.body != null) {
            final data = response.body!;

            if (kDebugMode) {
              print('📊 Clés dans la réponse: ${data.keys.join(', ')}');
              print('📊 Contient "categories": ${data.containsKey('categories')}');
              if (data.containsKey('categories')) {
                print('📊 Type de "categories": ${data['categories'].runtimeType}');
                if (data['categories'] is List) {
                  print('📊 Nombre de catégories dans la réponse: ${(data['categories'] as List).length}');
                }
              }
            }

            if (data.containsKey('categories') && data['categories'] is List) {
              final List<dynamic> categoriesData = data['categories'];

              if (kDebugMode) {
                print('🔄 Traitement de ${categoriesData.length} catégories...');
              }

              // Charger les catégories ET leurs sous-catégories
              for (var categoryData in categoriesData) {
                if (kDebugMode) {
                  print('🏷️ Traitement catégorie: ${categoryData['name']} (ID: ${categoryData['id']})');
                }

                final category = cat.Category.fromJson(categoryData);
                apiCategories.add(category);

                // Stocker les sous-catégories pour cette catégorie
                if (categoryData.containsKey('subcategories') && categoryData['subcategories'] is List) {
                  final List<dynamic> subcategoriesData = categoryData['subcategories'];
                  subcategoriesMap[category.id] = subcategoriesData
                      .map<Map<String, dynamic>>((subcat) => Map<String, dynamic>.from(subcat))
                      .toList();

                  if (kDebugMode) {
                    print('   ↳ ${category.name} a ${subcategoriesData.length} sous-catégories');
                  }
                }
              }

              if (kDebugMode) {
                print('✅ Explorer: ${apiCategories.length} catégories chargées depuis l\'API');
                for (var cat in apiCategories) {
                  final subCount = subcategoriesMap[cat.id]?.length ?? 0;
                  print('   - ${cat.name} (ID: ${cat.id}) - $subCount sous-catégories');
                }
              }
            } else {
              if (kDebugMode) {
                print('⚠️ Pas de clé "categories" ou format invalide dans la réponse');
              }
            }
          } else {
            if (kDebugMode) {
              print('⚠️ Explorer: Erreur API: ${response.statusCode}');
              print('⚠️ Message: ${response.statusText}');
            }
          }
        } catch (e, stackTrace) {
          if (kDebugMode) {
            print('❌ Explorer: Erreur lors de l\'appel API des catégories: $e');
            print('📍 Stack trace: $stackTrace');
          }
        }
      }

      // Fallback vers localStorage si API échoue ou mode hors ligne
      if (apiCategories.isEmpty) {
        final userCategories = _tempStorage.getUserCategories();
        if (userCategories != null && userCategories.isNotEmpty) {
          apiCategories = userCategories;
          if (kDebugMode) {
            print('📱 Explorer: ${apiCategories.length} catégories chargées depuis localStorage (fallback)');
          }
        }
      }

      // Mise à jour des catégories avec "All" en premier
      if (apiCategories.isNotEmpty) {
        categories.value = [
          cat.Category(id: 0, name: 'All', logo: ""), // Catégorie "All" en dur
          ...apiCategories
        ];
      } else {
        // Valeur par défaut si aucune catégorie trouvée
        categories.value = [
          cat.Category(id: 0, name: 'All', logo: ""),
          cat.Category(id: 1, name: 'Electronics', logo: ""),
          cat.Category(id: 2, name: 'Fashion', logo: ""),
          cat.Category(id: 3, name: 'Home', logo: ""),
        ];
        if (kDebugMode) {
          print('🔧 Explorer: Utilisation des catégories par défaut');
        }
      }

      // Vérifier la validité de la catégorie sélectionnée
      final categoryNames = categories.map((c) => TranslationHelper.getCategoryDisplayName(c)).toList();
      if (!categoryNames.contains(selectedCategory.value)) {
        selectedCategory.value = 'All';
      }

      if (kDebugMode) {
        print('📋 Explorer: ${categories.length} catégories finales chargées');
        print('📋 Explorer: Catégorie sélectionnée: ${selectedCategory.value}');
      }

      // Éviter update() pendant build
      WidgetsBinding.instance.addPostFrameCallback((_) {
        update();
      });
    } catch (e) {
      if (kDebugMode) {
        print('❌ Explorer: Erreur lors du chargement des catégories: $e');
      }
    } finally {
      isCategoriesLoading.value = false;
    }
  }

  // Méthode pour récupérer les sous-catégories d'une catégorie donnée
  List<Map<String, dynamic>> getSubcategoriesForCategory(int categoryId) {
    return subcategoriesMap[categoryId] ?? [];
  }

  Future<void> loadProducts() async {
    await loadMoreProducts(reset: true);
  }

  // Méthode avec debounce pour éviter les appels trop rapides depuis le scroll
  void loadMoreProductsDebounced() {
    // Annuler le timer précédent s'il existe
    _loadingDebounceTimer?.cancel();

    // Créer un nouveau timer de 300ms
    _loadingDebounceTimer = Timer(const Duration(milliseconds: 300), () {
      if (!_isLoadingMore && hasMore.value) {
        loadMoreProducts();
      }
    });
  }

  Future<void> loadMoreProducts({bool reset = false}) async {
    // Éviter les chargements multiples simultanés
    if (_isLoadingMore && !reset) {
      if (kDebugMode) {
        print('🚫 Chargement déjà en cours, abandon');
      }
      return;
    }

    // Si on a déjà tous les produits, ne pas charger plus
    if (!hasMore.value && !reset) return;

    try {
      _isLoadingMore = true;

      // Pour le chargement initial, utiliser isLoading
      // Pour charger plus, utiliser isLoadingMore
      if (reset || allProducts.isEmpty) {
        isLoading.value = true;
      } else {
        isLoadingMore.value = true;
      }

      // Si reset, réinitialiser la pagination
      if (reset) {
        page.value = 1;
        hasMore.value = true;
        allProducts.clear();
      }

      if (kDebugMode) {
        print(
            '📦 Explorer: Chargement produits page ${page.value} (reset: $reset)');
      }

      // Utiliser le bon endpoint selon les filtres actifs
      Response response;
      if (filters.value.onlyPremium) {
        if (kDebugMode) {
          print(
              '🎯 Utilisation de l\'endpoint premium pour page ${page.value}');
        }
        response = await _productProviderPaginated.getPremiumProductsPaginated(
            page: page.value, pageSize: limit);
      } else {
        if (kDebugMode) {
          print(
              '🎯 Utilisation de l\'endpoint standard pour page ${page.value}');
        }
        response = await _productProviderPaginated.getAllProductsPaginated(
            page: page.value, pageSize: limit);
      }

      if (response.statusCode == 200) {
        final paginatedResponse = response.body;

        if (reset) {
          allProducts.value = paginatedResponse.products;
        } else {
          // Ajouter les nouveaux produits à la liste existante
          allProducts.addAll(paginatedResponse.products);
        }

        // Vérifier s'il y a encore des produits à charger
        hasMore.value = paginatedResponse.products.length == limit;

        // Incrémenter la page pour le prochain chargement
        if (hasMore.value) {
          page.value++;
        }

        if (kDebugMode) {
          print('✅ Produits chargés: ${paginatedResponse.products.length}');
          print('📊 Total en mémoire: ${allProducts.length}');
          print('📊 Total disponible: ${paginatedResponse.totalProducts}');
          print('📄 Prochaine page: ${page.value}');
          print('📄 A encore des produits: ${hasMore.value}');
        }

        // ✅ Mise à jour de products après récupération
        filterProducts();

        // ✅ Extraire toutes les villes uniques (seulement si reset)
        if (reset) {
          allCities.value =
              allProducts.map((p) => p.location.name).toSet().toList();

          if (kDebugMode) {
            print('🏙️ Villes extraites: ${allCities.length}');
          }
        }
      }
    } catch (e, stackTrace) {
      if (kDebugMode) {
        print('❌ Erreur loadMoreProducts: $e');
        print('📍 Stack trace: $stackTrace');
      }
    } finally {
      _isLoadingMore = false;
      isLoading.value = false;
      isLoadingMore.value = false;
      if (kDebugMode) {
        print('📦 Explorer: Fin du chargement des produits');
      }
    }
  }

  Future<void> loadPremiumProducts() async {
    try {
      isLoading.value = true;

      if (kDebugMode) {
        print('🌟 Chargement des produits premium paginés');
      }

      // Utiliser l'endpoint paginé pour les produits premium
      final response =
          await _productProviderPaginated.getPremiumProductsPaginated(
              page: 1,
              pageSize: 50 // Charger suffisamment pour l'affichage initial
              );

      if (response.statusCode == 200) {
        final paginatedResponse = response.body;
        premiumProducts.value = paginatedResponse.products;

        if (kDebugMode) {
          print(
              '✅ Produits premium paginés chargés: ${premiumProducts.length}');
          print(
              '📊 Total premium disponible: ${paginatedResponse.totalProducts}');

          // Log some details about the first few premium products
          for (int i = 0; i < premiumProducts.length && i < 3; i++) {
            final p = premiumProducts[i];
            print(
                '  Product ${i + 1}: "${p.name}" - accountType: ${p.accountType}, packages: ${p.packages.length}');
          }
        }
      } else {
        if (kDebugMode) {
          print('⚠️ Erreur endpoint premium paginé: ${response.statusCode}');
        }
        premiumProducts.clear();
      }
    } catch (e, stackTrace) {
      if (kDebugMode) {
        print('❌ Erreur chargement produits premium paginés: $e');
        print('📋 Stack trace: $stackTrace');
      }
      premiumProducts.clear();
    } finally {
      isLoading.value = false;
    }
  }

  /// ✅ Vérifier si un produit est en favoris
  Future<bool> isProductInWishlist(int productId) {
    return _wishlistProvider.isProductInWishlist(productId);
  }

  /// ✅ Ajouter ou retirer un produit des favoris
  Future<void> toggleFavorite(Product product) async {
    if (await isProductInWishlist(product.id)) {
      _wishlistProvider.removeFromWishlist(product.id);
    } else {
      _wishlistProvider.addToWishlist(product.id);
    }
    update(); // ✅ Mettre à jour l'UI immédiatement
  }

  /// ✅ Ouvrir la page détail produit
  void viewProductDetail(Product product) {
    Get.toNamed('/product-detail', arguments: product);
  }

  void searchProducts(String query) {
    searchText.value = query;

    if (kDebugMode) {
      print('🔍 Recherche appliquée pour: "$query"');
    }

    // Appliquer directement les filtres
    filterProducts();

    if (kDebugMode) {
      print('✅ Recherche terminée - résultats: ${products.length}');
    }
  }

// Méthode filterProducts améliorée pour explorer_controller.dart
  void filterProducts() {
    if (kDebugMode) {
      print('🔍 Filtrage des produits dans Explorer');
      print('📊 Total produits: ${allProducts.length}');
      print('🏷️ Catégorie sélectionnée: ${selectedCategory.value}');
      print('🔎 Texte de recherche: "${searchText.value}"');
    }

    var filteredProducts = List<Product>.from(allProducts);

    // 1. Filtrage par catégorie - utiliser l'ID au lieu du nom
    // Trouver la catégorie sélectionnée par son nom traduit
    final selectedCat = categories.firstWhere(
        (c) =>
            TranslationHelper.getCategoryDisplayName(c) ==
            selectedCategory.value,
        orElse: () => cat.Category(id: 0, name: 'All', logo: ""));

    if (kDebugMode) {
      print('🏷️ Catégorie trouvée: ${selectedCat.name} (ID: ${selectedCat.id})');
    }

    // Filtrer uniquement si ce n'est pas la catégorie "All" (id != 0)
    if (selectedCat.id != 0) {
      bool isMain = isMainCategory(selectedCat.id);

      if (isMain) {
        List<int> subcategoryIds = getSubcategoryIds(selectedCat.id);

        if (kDebugMode) {
          print('🏷️ Catégorie principale détectée avec ${subcategoryIds.length} sous-catégories');
          print('🏷️ IDs des sous-catégories: ${subcategoryIds.join(', ')}');
        }

        filteredProducts = filteredProducts.where((p) {
          // Inclure les produits de la catégorie principale
          if (p.category.id == selectedCat.id) return true;
          // Inclure les produits des sous-catégories
          return subcategoryIds.contains(p.category.id);
        }).toList();
      } else {
        // Pour les sous-catégories, filtrer directement par ID
        if (kDebugMode) {
          print('🏷️ Sous-catégorie détectée');
        }

        filteredProducts = filteredProducts
            .where((p) => p.category.id == selectedCat.id)
            .toList();
      }

      if (kDebugMode) {
        print('📊 Après filtrage par catégorie: ${filteredProducts.length}');
      }
    } else {
      if (kDebugMode) {
        print('📊 Catégorie "All" sélectionnée - pas de filtrage par catégorie');
      }
    }

    // 2. Filtrage par recherche (amélioré)
    if (searchText.value.trim().isNotEmpty) {
      final query = searchText.value.trim().toLowerCase();

      filteredProducts = filteredProducts.where((p) {
        // Recherche dans le nom du produit
        if (StringUtils.decodeString(p.name).toLowerCase().contains(query)) {
          return true;
        }

        // Recherche dans la description
        if (p.description != null &&
            p.description.toString().toLowerCase().contains(query)) {
          return true;
        }

        // Recherche dans le nom de la catégorie
        if (StringUtils.decodeString(p.category.name)
            .toLowerCase()
            .contains(query)) {
          return true;
        }

        // Recherche dans l'emplacement
        if (StringUtils.decodeString(p.location.name)
            .toLowerCase()
            .contains(query)) {
          return true;
        }

        return false;
      }).toList();

      if (kDebugMode) {
        print(
            '🔍 Après filtrage par recherche "$query": ${filteredProducts.length}');
      }
    }

    // [Reste du code inchangé]
    // Filtrer par prix si un filtre de prix est défini
    if (filters.value.priceRange.start > 0 ||
        filters.value.priceRange.end < 500000) {
      final beforeCount = filteredProducts.length;
      filteredProducts = filteredProducts
          .where((p) =>
              p.price >= filters.value.priceRange.start &&
              p.price <= filters.value.priceRange.end)
          .toList();

      if (kDebugMode) {
        print(
            '💰 Filtrage par prix: ${filters.value.priceRange.start} - ${filters.value.priceRange.end}');
        print(
            '📊 Produits avant/après filtrage par prix: $beforeCount -> ${filteredProducts.length}');
      }
    }

    // Filtrer par villes si des villes sont sélectionnées
    if (filters.value.selectedCities.isNotEmpty) {
      final beforeCount = filteredProducts.length;
      filteredProducts = filteredProducts.where((p) {
        final productCityName = StringUtils.decodeString(p.location.name);
        return filters.value.selectedCities.any((selectedCity) =>
            productCityName
                .toLowerCase()
                .contains(selectedCity.toLowerCase()) ||
            selectedCity
                .toLowerCase()
                .contains(productCityName.toLowerCase()) ||
            productCityName == selectedCity);
      }).toList();

      if (kDebugMode) {
        print(
            '🏙️ Filtrage par villes: ${filters.value.selectedCities.join(", ")}');
        print(
            '📊 Produits avant/après filtrage par villes: $beforeCount -> ${filteredProducts.length}');
      }
    }

    // Filtrer par certification si demandé
    if (filters.value.onlyCertified) {
      final beforeCount = filteredProducts.length;

      if (kDebugMode) {
        print('🔍 DEBUG CERTIFICATION - Analyse des produits:');
        for (int i = 0; i < filteredProducts.take(5).length; i++) {
          final p = filteredProducts[i];
          print('  Product "${p.name}":');
          print('    - isCertifiedEco: ${p.isCertifiedEco}');
          print('    - isCertifiedVip: ${p.isCertifiedVip}');
          print('    - isCertifiedClassic: ${p.isCertifiedClassic}');
          print('    - isCertified: ${p.isCertified}');
          print('    - packages.length: ${p.packages.length}');
          if (p.packages.isNotEmpty) {
            print(
                '    - packages certification: ${p.packages.map((pkg) => pkg.isCertif).join(', ')}');
          }
        }
      }

      filteredProducts = filteredProducts
          .where((p) =>
              p.isCertified || // Produits avec certifications (eco, vip, classic)
              p.packages.any((pkg) => pkg.isCertif)) // Packages avec certification
          .toList();

      if (kDebugMode) {
        print('✅ Filtrage par certification');
        print(
            '📊 Produits avant/après filtrage par certification: $beforeCount -> ${filteredProducts.length}');
      }
    }

    // Note: Le filtrage premium se fait désormais côté backend via l'endpoint dédié
    // Pas besoin de filtrer côté frontend si le filtre premium est actif
    if (filters.value.onlyPremium) {
      if (kDebugMode) {
        print(
            '✨ Filtre premium actif - utilisation de l\'endpoint backend dédié');
        print(
            '📊 Produits déjà filtrés côté backend: ${filteredProducts.length}');
      }
    }

    products.value = filteredProducts;

    // Logging final result
    if (kDebugMode) {
      print('📊 Résultat final - produits affichés: ${products.length}');
    }
  }

  List<int> getMainCategoryIds() {
    // Récupérer les IDs des catégories (sauf 'Tous')
    Set<int> mainCategoryIds = {};

    for (var category in categories) {
      if (category.id != 0) {
        // Ignorer "Tous" (id=0)
        mainCategoryIds.add(category.id);
      }
    }

    if (kDebugMode) {
      print(
          '🏷️ Explorer - Catégories principales identifiées: ${mainCategoryIds.join(', ')}');
    }

    return mainCategoryIds.toList();
  }

  bool isMainCategory(int categoryId) {
    // 0 est toujours considéré comme une catégorie principale (Tous)
    if (categoryId == 0) return true;

    // Vérifier dans notre liste de catégories principales
    return getMainCategoryIds().contains(categoryId);
  }

  List<int> getSubcategoryIds(int mainCategoryId) {
    // Dans le nouveau modèle, on cherche directement la catégorie correspondante
    var category = categories.firstWhere((cat) => cat.id == mainCategoryId,
        orElse: () => cat.Category(id: 0, name: 'All', logo: ''));

    // Si c'est le filtre "Tous" ou si la catégorie n'a pas de sous-catégories, renvoyer une liste vide
    if (category.id == 0 || category.subcategoryIds.isEmpty) {
      return [];
    }

    // Renvoyer les IDs des sous-catégories
    return category.subcategoryIds;
  }

  void changeCategory(String category) {
    // Log the category change
    if (kDebugMode) {
      print(
          '🔄 Changing category from "${selectedCategory.value}" to "$category"');
    }

    // Update the selected category immediately
    selectedCategory.value = category;

    // Apply the filter
    filterProducts();

    // Force UI update immediately with GetBuilder
    update();

    if (kDebugMode) {
      print('✅ Category changed to: ${selectedCategory.value}');
    }
  }

  void updateFilters(ProductFilters newFilters) {
    // Vérifier si le filtre premium a changé
    bool premiumFilterChanged =
        filters.value.onlyPremium != newFilters.onlyPremium;

    filters.value = newFilters;

    // Si le filtre premium a changé, recharger depuis l'API
    if (premiumFilterChanged) {
      if (kDebugMode) {
        print('🔄 Filtre premium changé, rechargement depuis l\'API...');
      }
      loadProducts(); // Recharge depuis l'API avec le bon endpoint
    } else {
      // Sinon, filtrer côté frontend
      filterProducts();
    }

    _saveCurrentState();
  }

  Future<void> refreshProducts() async {
    await loadProducts();
  }

  void applyFilters() {
    resetAndReload();
  }

  void resetAndReload() {
    products.clear();
    page.value = 1;
    hasMore.value = true;
    loadProducts();
  }

  String formatPrice(double price) {
    final formatter = NumberFormat('#,##0', 'fr_FR');
    return '${formatter.format(price)} FCFA';
  }

  String formatDistance(double distance) {
    return '${distance.toStringAsFixed(1)}km';
  }

  double getMaxPrice() {
    if (allProducts.isEmpty) return 500000.0;
    return allProducts.map((p) => p.price).reduce((a, b) => a > b ? a : b);
  }

  bool isUserLoggedIn() {
    return _tempStorage.isUserLoggedIn();
  }

  void navigateToProductDetail(Product product) {
    Get.toNamed(
      Routes.PRODUCTDETAIL,
      arguments: product,
    );
  }

// Dans explorer_controller.dart
  Widget buildCertificationBadge(Product product) {
    if (!product.isCertified) return const SizedBox.shrink();

    String tooltipMessage;
    Color badgeColor;

    switch (product.getCertificationType()) {
      case 'eco':
        tooltipMessage = "Certification Eco";
        badgeColor = Colors.green;
        break;
      case 'vip':
        tooltipMessage = "Certification VIP";
        badgeColor = Colors.amber;
        break;
      case 'classic':
        tooltipMessage = "Certification Classic";
        badgeColor = Colors.blue;
        break;
      default:
        return const SizedBox.shrink();
    }

    return Tooltip(
      message: tooltipMessage,
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: Colors.black54,
          shape: BoxShape.circle,
        ),
        child: Icon(
          Icons.verified,
          color: badgeColor,
          size: 16,
        ),
      ),
    );
  }

  void contactSeller(Product product) {
    if (!_tempStorage.isUserLoggedIn()) {
      Get.snackbar(
        'connection_required'.tr(),
        'login_required_to_contact_seller'.tr(),
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
      Get.toNamed(Routes.LOGIN);
      return;
    }

    final seller = product.user;
    Get.toNamed(Routes.MESSAGES, arguments: {
      'userId': seller.id,
      'user': seller,
    });
  }

  void preloadImages() {
    for (var product in allProducts) {
      if (product.images.isNotEmpty) {
        precacheImage(NetworkImage(product.images[0].imageUrl), Get.context!);
      }
    }
  }

  void showLoginDialog() {
    Get.dialog(
      PopScope(
        canPop: false,
        onPopInvoked: (didPop) {
          if (!didPop) {
            Get.back();
            Get.offAllNamed(Routes.MAIN);
          }
        },
        child: Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.grey[900],
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: ngoma.primaryColor.withValues(alpha: 0.2),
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
                    color: ngoma.primaryColor.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.lock_outline,
                    color: ngoma.primaryColor,
                    size: 40,
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'explorer_page.login_required'.tr(),
                  style: TextStyle(
                    color: ngoma.tertiaryColor,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'explorer_page.login_to_access_feature'.tr(),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: ngoma.tertiaryColor.withValues(alpha: 0.7),
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 30),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Get.back(),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: ngoma.tertiaryColor,
                          side: BorderSide(
                              color:
                                  ngoma.tertiaryColor.withValues(alpha: 0.3)),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text('Annuler'),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          Get.back();
                          Get.toNamed(Routes.LOGIN);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: ngoma.primaryColor,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 2,
                        ),
                        child: const Text('Se connecter'),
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
  }

  // Method to check if filter should be opened
  bool shouldOpenFilterOnReady() {
    if (_shouldOpenFilterOnReady) {
      _shouldOpenFilterOnReady = false; // Reset the flag
      return true;
    }
    return false;
  }

  void showVoiceSearchUnavailableDialog() {
    Get.dialog(
      Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.grey[900],
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: ngoma.primaryColor.withValues(alpha: 0.2),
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
                  color: ngoma.primaryColor.withValues(alpha: 0.1),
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
                                    color: ngoma.primaryColor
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
                      color: ngoma.primaryColor,
                      size: 32,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'voice_search_title'.tr(),
                style: TextStyle(
                  color: ngoma.tertiaryColor,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'voice_search_coming_soon'.tr(),
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: ngoma.tertiaryColor.withValues(alpha: 0.8),
                  fontSize: 16,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'voice_search_working_message'.tr(),
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: ngoma.tertiaryColor.withValues(alpha: 0.6),
                  fontSize: 14,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Get.back(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: ngoma.primaryColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 2,
                  ),
                  child: Text(
                    'understood'.tr(),
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Restaure l'état si l'utilisateur revient d'un changement d'application récent
  void _restoreStateIfNeeded() {
    try {
      if (_lifecycleService.hasRecentlySwitchedApps) {
        // Restaurer le terme de recherche
        final savedSearchText =
            _lifecycleService.getState<String>('explorer_search_text');
        if (savedSearchText != null && savedSearchText.isNotEmpty) {
          searchText.value = savedSearchText;
        }

        // Restaurer la catégorie sélectionnée
        final savedCategory =
            _lifecycleService.getState<String>('explorer_selected_category');
        if (savedCategory != null && savedCategory.isNotEmpty) {
          selectedCategory.value = savedCategory;
        }

        // Restaurer les filtres
        final savedFiltersData = _lifecycleService
            .getState<Map<String, dynamic>>('explorer_filters');
        if (savedFiltersData != null) {
          // Reconstituer l'objet ProductFilters
          final savedFilters = ProductFilters();

          // Restaurer la plage de prix
          if (savedFiltersData.containsKey('priceStart') &&
              savedFiltersData.containsKey('priceEnd')) {
            savedFilters.priceRange = RangeValues(
              savedFiltersData['priceStart'] as double,
              savedFiltersData['priceEnd'] as double,
            );
          }

          // Restaurer les villes sélectionnées
          if (savedFiltersData.containsKey('selectedCities')) {
            savedFilters.selectedCities =
                List<String>.from(savedFiltersData['selectedCities'] ?? []);
          }

          // Restaurer le filtre certification
          if (savedFiltersData.containsKey('onlyCertified')) {
            savedFilters.onlyCertified =
                savedFiltersData['onlyCertified'] as bool;
          }

          // Restaurer le filtre premium
          if (savedFiltersData.containsKey('onlyPremium')) {
            savedFilters.onlyPremium = savedFiltersData['onlyPremium'] as bool;
          }

          filters.value = savedFilters;
        }

        // Appliquer les filtres restaurés
        filterProducts();

        if (kDebugMode) {
          print('✅ État Explorer restauré depuis AppLifecycleService');
          print('   - Recherche: "${searchText.value}"');
          print('   - Catégorie: ${selectedCategory.value}');
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors de la restauration de l\'état Explorer: $e');
      }
    }
  }

  /// Sauvegarde l'état actuel dans AppLifecycleService
  void _saveCurrentState() {
    try {
      // Sauvegarder le terme de recherche
      _lifecycleService.saveState('explorer_search_text', searchText.value);

      // Sauvegarder la catégorie sélectionnée
      _lifecycleService.saveState(
          'explorer_selected_category', selectedCategory.value);

      // Sauvegarder les filtres sous forme de Map
      final filtersData = {
        'priceStart': filters.value.priceRange.start,
        'priceEnd': filters.value.priceRange.end,
        'selectedCities': filters.value.selectedCities,
        'onlyCertified': filters.value.onlyCertified,
        'onlyPremium': filters.value.onlyPremium,
      };
      _lifecycleService.saveState('explorer_filters', filtersData);

      if (kDebugMode) {
        print('💾 État Explorer sauvegardé dans AppLifecycleService');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors de la sauvegarde de l\'état Explorer: $e');
      }
    }
  }

  @override
  void onClose() {
    try {
      if (kDebugMode) {
        print('🧹 ExplorerController: Nettoyage en cours...');
      }

      // Annuler le timer de debounce s'il existe
      _loadingDebounceTimer?.cancel();

      if (kDebugMode) {
        print('✅ ExplorerController: Nettoyage terminé');
      }
    } catch (e) {
      if (kDebugMode) {
        print('⚠️ ExplorerController: Erreur lors du nettoyage: $e');
      }
    }

    super.onClose();
  }
}
