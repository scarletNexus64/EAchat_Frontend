import 'dart:async';
import 'dart:io';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import 'package:eachat/app/data/models/ngoma_category.dart' as cat;
import 'package:eachat/app/data/models/ngoma_subcategory.dart' as sub;
import 'package:eachat/app/data/models/ngoma_product.dart';
import 'package:eachat/app/data/models/ngoma_location.dart';
import 'package:eachat/app/data/provider/category_provider.dart';
import 'package:eachat/app/data/provider/product_provider.dart';
import 'package:eachat/app/data/provider/location_provider.dart';
import 'package:eachat/app/data/services/app_lifecycle_service.dart';
import 'package:eachat/app/data/services/localization_service.dart';
import 'package:eachat/app/data/storage/temp_storage_service.dart';
import 'package:eachat/app/data/core/api_constants.dart';
import 'package:eachat/app/modules/profile/controllers/profile_controller.dart';
import 'package:eachat/app/routes/app_pages.dart';
import 'package:eachat/app/utils/image_crop_page.dart';
import 'package:eachat/app/utils/widgets/error_snackbar.dart';
import 'package:path_provider/path_provider.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

class EditProductController extends GetxController {
  final formKey = GlobalKey<FormState>();
  final ProductProvider _productProvider = Get.find<ProductProvider>();
  final CategoryProvider _categoryProvider = Get.find<CategoryProvider>();
  final LocationProvider _locationProvider = Get.find<LocationProvider>();
  final _tempStorage = Get.find<TempStorageService>();
  late final AppLifecycleService _lifecycleService;
  final isLoading = false.obs;
  final ImagePicker _picker = ImagePicker();

  // Controllers de texte
  TextEditingController? nameController;
  TextEditingController? priceController;
  TextEditingController? descriptionController;

  // Catégories
  var selectedCategory = "".obs;
  var categories = <cat.Category>[].obs;
  var subcategories = <sub.Subcategory>[].obs;
  var selectedSubCategory = Rxn<sub.Subcategory>();

  // Prix
  final hidePrice = false.obs;
  final priceTypeOptions = <Map<String, String>>[].obs;
  final selectedPriceType = 'unspecified'.obs;

  // Locations
  final locations = <Location>[].obs;
  final selectedLocation = Rxn<Location>();
  final location = ''.obs;
  final userLatitude = 0.0.obs;
  final userLongitude = 0.0.obs;

  final isDataLoaded = false.obs;
  final categoriesLoaded = false.obs;
  final certificationLoaded = false.obs;

  // Propagation aux autres stores
  final publishToOtherStores = false.obs;
  final isAccountCertified = false.obs;
  final maxLocations = 3;
  final locationsLoaded = false.obs;

  // Images
  var images = <String>[].obs;
  var newImageFiles = <File>[].obs;

  // Changement de late à nullable pour éviter l'erreur null check
  Product? product;

  @override
  void onInit() {
    super.onInit();

    if (kDebugMode) {
      print('🚀 EditProductController.onInit() - Démarrage');
      print('📋 Arguments reçus: ${Get.arguments}');
      print('📋 Type des arguments: ${Get.arguments.runtimeType}');
    }

    // Vérifier que les arguments sont présents
    if (Get.arguments == null) {
      if (kDebugMode) {
        print('❌ Erreur: Aucun argument fourni pour EditProductController');
      }
      _showErrorAndGoBack('Aucun produit spécifié');
      return;
    }

    // Nouvelle approche : accepter soit un Product, soit un int (ID)
    if (Get.arguments is Product) {
      if (kDebugMode) {
        print('✅ Produit reçu directement');
      }
      product = Get.arguments as Product;
      _initializeWithProduct();
    } else if (Get.arguments is int) {
      if (kDebugMode) {
        print('🔄 ID de produit reçu: ${Get.arguments}');
      }
      _loadProductById(Get.arguments as int);
    } else {
      if (kDebugMode) {
        print('❌ Type d\'argument non supporté: ${Get.arguments.runtimeType}');
      }
      _showErrorAndGoBack('Type de données invalide');
      return;
    }
  }

  void _waitForAllDataLoaded() {
    if (kDebugMode) {
      print('⏳ EditProductController: Démarrage de l\'attente des données...');
    }

    Timer.periodic(const Duration(milliseconds: 100), (timer) {
      if (kDebugMode) {
        print('🔄 EditProductController: Vérification des données...');
        print('   - Catégories chargées: ${categoriesLoaded.value}');
        print('   - Locations chargées: ${locationsLoaded.value}');
        print('   - Certification chargée: ${certificationLoaded.value}');
      }

      if (categoriesLoaded.value &&
          locationsLoaded.value &&
          certificationLoaded.value) {
        isDataLoaded.value = true;
        timer.cancel();

        if (kDebugMode) {
          print('✅ EditProductController: Toutes les données sont chargées');
          print('📍 Locations: ${locations.length}');
          print('🏷️ Catégories: ${categories.length}');
          print('🎖️ Certifié: ${isAccountCertified.value}');
          print('🔍 Conditions pour checkbox publish to other stores:');
          print('   - Certifié: ${isAccountCertified.value}');
          print('   - Locations chargées: ${locationsLoaded.value}');
          print('   - Nombre de locations: ${locations.length}');
          print('   - Locations > 1: ${locations.length > 1}');
          print(
              '   - Devrait afficher checkbox: ${isAccountCertified.value && locationsLoaded.value && locations.length > 1}');
        }

        // Maintenant qu'on a toutes les données, configurer les sélections
        _setupInitialSelections();

        // Restaurer l'état si nécessaire
        Future.delayed(const Duration(milliseconds: 500), () {
          _restoreStateIfNeeded();
        });

        // 🆕 FORCER la mise à jour de l'UI après que toutes les données soient chargées
        Future.delayed(const Duration(milliseconds: 200), () {
          if (kDebugMode) {
            print('🔄 EditProductController: Forçage de la mise à jour UI...');
            print('🔍 État final pour checkbox:');
            print('   - isDataLoaded: ${isDataLoaded.value}');
            print('   - isAccountCertified: ${isAccountCertified.value}');
            print('   - locationsLoaded: ${locationsLoaded.value}');
            print('   - locations.length: ${locations.length}');
            print(
                '   - DOIT afficher checkbox: ${isAccountCertified.value && locationsLoaded.value && locations.length > 1}');
          }
          // Déclencher une mise à jour de l'affichage en notifiant les observateurs
          update();

          // 🔥 FORCER une deuxième mise à jour pour être sûr
          Future.delayed(const Duration(milliseconds: 100), () {
            if (kDebugMode) {
              print(
                  '🔥 EditProductController: Deuxième forçage de mise à jour UI...');
            }
            update();
          });
        });
      }
    });
  }

  void _setupInitialSelections() {
    if (product == null) return;

    // Configurer la catégorie sélectionnée
    if (categories.isNotEmpty) {
      // Trouver la catégorie parente de la sous-catégorie du produit
      _findAndSetProductCategory();
    }
  }

  void _showErrorAndGoBack(String message) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Get.snackbar(
        'Erreur',
        'Impossible de charger les informations du produit: $message',
        backgroundColor: Colors.red,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
      Get.back();
    });
  }

  Future<void> _loadProductById(int productId) async {
    try {
      if (kDebugMode) {
        print('🔄 Chargement du produit ID: $productId');
      }

      isLoading.value = true;

      final response = await _productProvider.getProductById(productId);

      if (kDebugMode) {
        print('📥 Réponse getProductById: ${response.statusCode}');
      }

      if (response.statusCode == 200 && response.body != null) {
        final responseData = response.body as Map<String, dynamic>;

        try {
          product = Product.fromJson(responseData);

          if (kDebugMode) {
            print('✅ Produit chargé avec succès: ${product?.name}');
          }
          _initializeWithProduct();
        } catch (e) {
          if (kDebugMode) {
            print('❌ Erreur lors du parsing du Product: $e');
          }
          _showErrorAndGoBack('Erreur de traitement des données produit');
        }
      } else {
        if (kDebugMode) {
          print('❌ Erreur lors du chargement: ${response.statusCode}');
        }
        _showErrorAndGoBack('Produit non trouvé');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Exception lors du chargement: $e');
      }
      _showErrorAndGoBack('Erreur de chargement: $e');
    } finally {
      isLoading.value = false;
    }
  }

  /// Nettoie et valide les données JSON du produit avant de créer le modèle Product
  /// Inspiré de la méthode similaire dans post_controller.dart
  Map<String, dynamic> _cleanProductData(Map<String, dynamic> rawData) {
    final cleanedData = Map<String, dynamic>.from(rawData);

    try {
      // Nettoyer les translations si elles existent
      if (cleanedData.containsKey('category') &&
          cleanedData['category'] != null) {
        final categoryData = cleanedData['category'] as Map<String, dynamic>;
        categoryData['translations'] =
            _cleanTranslations(categoryData['translations']);

        // Nettoyer les sous-catégories
        if (categoryData.containsKey('subcategories') &&
            categoryData['subcategories'] != null) {
          final subcategories = categoryData['subcategories'] as List;
          for (var subcat in subcategories) {
            if (subcat is Map<String, dynamic>) {
              subcat['translations'] =
                  _cleanTranslations(subcat['translations']);
            }
          }
        }
      }

      // Nettoyer les données utilisateur
      if (cleanedData.containsKey('user') && cleanedData['user'] != null) {
        final userData = cleanedData['user'] as Map<String, dynamic>;
        // Gérer le cas où location est un objet au lieu d'une string
        if (userData.containsKey('location') && userData['location'] is Map) {
          final locationData = userData['location'] as Map<String, dynamic>;
          userData['location'] = locationData['name'] ?? '';
        }
      }

      // S'assurer que les champs requis existent avec des valeurs par défaut
      cleanedData['id'] = cleanedData['id'] ?? 0;
      cleanedData['name'] = cleanedData['name'] ?? '';
      cleanedData['price'] = cleanedData['price'] ?? '0';
      cleanedData['active'] = cleanedData['active'] ?? true;
      cleanedData['status'] = cleanedData['status'] ?? 'available';
      cleanedData['images'] = cleanedData['images'] ?? [];
      cleanedData['packages'] = cleanedData['packages'] ?? [];
      cleanedData['is_certified_eco'] =
          cleanedData['is_certified_eco'] ?? false;
      cleanedData['is_certified_vip'] =
          cleanedData['is_certified_vip'] ?? false;
      cleanedData['is_certified_classic'] =
          cleanedData['is_certified_classic'] ?? false;
      cleanedData['is_premium'] = cleanedData['is_premium'] ?? false;
      cleanedData['price_type'] = cleanedData['price_type'] ?? 'fixed';

      // Gérer les dates
      cleanedData['date_id'] =
          cleanedData['date_id'] ?? DateTime.now().toIso8601String();
      cleanedData['created_at'] =
          cleanedData['created_at'] ?? DateTime.now().toIso8601String();
      cleanedData['updated_at'] =
          cleanedData['updated_at'] ?? DateTime.now().toIso8601String();

      if (kDebugMode) {
        print('✅ Données produit nettoyées avec succès');
      }

      return cleanedData;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors du nettoyage des données: $e');
      }
      return rawData; // Retourner les données brutes en cas d'erreur
    }
  }

  /// Nettoie les données de traduction
  dynamic _cleanTranslations(dynamic translations) {
    if (translations == null) return null;

    if (translations is Map<String, dynamic>) {
      // Convertir en Map<String, String> si possible
      try {
        return Map<String, String>.from(translations);
      } catch (e) {
        if (kDebugMode) {
          print('⚠️ Impossible de convertir les traductions: $e');
        }
        return null;
      }
    }

    if (translations is String) {
      return translations;
    }

    return null;
  }

  void _initializeWithProduct() async {
    if (product == null) {
      if (kDebugMode) {
        print('❌ Produit null dans _initializeWithProduct');
      }
      _showErrorAndGoBack('Produit null');
      return;
    }

    if (kDebugMode && product != null) {
      print('🔍 Debug structure catégorie du produit:');
      print('- Catégorie ID: ${product!.category.id}');
      print('- Catégorie Nom: ${product!.category.name}');
      print(
          '- Nombre de sous-catégories: ${product!.category.subcategories.length}');

      for (var subcat in product!.category.subcategories) {
        print(
            '  - Sous-cat: ${subcat.name} (ID: ${subcat.id}, is_product_category: ${subcat.is_product_category})');
      }
    }

    if (kDebugMode) {
      print('🔧 Initialisation avec produit: ${product?.name}');
    }

    // Initialiser AppLifecycleService
    _lifecycleService = Get.find<AppLifecycleService>();

    // Obtenir le service de localisation
    final localizationService = Get.find<LocalizationService>();

    // Initialiser les options de prix avec localisation
    priceTypeOptions.value = [
      {'value': 'unspecified', 'label': 'price_type.unspecified'.tr()},
      {'value': 'discover', 'label': 'price_type.discover'.tr()},
      {'value': 'visit', 'label': 'price_type.visit'.tr()},
    ];

    // Écouter les changements de langue pour recharger les catégories
    debounce(localizationService.currentLanguage, (String language) {
      if (kDebugMode) {
        print(
            '🌍 EditProductController: Changement de langue détecté vers $language - Rechargement des catégories');
      }
      // Recharger les options de prix avec la nouvelle langue
      priceTypeOptions.value = [
        {'value': 'unspecified', 'label': 'price_type.unspecified'.tr()},
        {'value': 'discover', 'label': 'price_type.discover'.tr()},
        {'value': 'visit', 'label': 'price_type.visit'.tr()},
      ];
      loadCategories();
    }, time: const Duration(milliseconds: 500));

    // Initialiser les contrôleurs de texte
    nameController = TextEditingController(text: product?.name ?? '');
    priceController = TextEditingController(
        text: (product?.price ?? 0) > 0 ? product?.price.toString() ?? '' : '');
    descriptionController =
        TextEditingController(text: product?.description ?? '');

    // Pré-remplir le prix et les options de prix
    if ((product?.price ?? 0) == 0 && product?.priceType != 'fixed') {
      hidePrice.value = true;
      selectedPriceType.value = product?.priceType ?? 'unspecified';
    } else {
      hidePrice.value = false;
    }

    // Ajouter les images existantes
    images.addAll(product?.images.map((img) => img.imageUrl) ?? []);

    // 🆕 IMPORTANT: Charger les données de manière synchronisée
    if (kDebugMode) {
      print('🔧 Début du chargement des données...');
    }

    // 🆕 IMPORTANT: Charger les données en séquentiel pour éviter les problèmes de timing
    if (kDebugMode) {
      print(
          '💪 EditProductController: Début chargement séquentiel des données...');
    }

    // 1. Charger les catégories en premier
    await loadCategories();

    // 2. Charger les locations
    await _loadUserLocations();

    // 3. Charger le statut de certification
    await loadCertificationStatus();

    if (kDebugMode) {
      print('🏁 EditProductController: Fin du chargement séquentiel');
    }

    // 🆕 Attendre que toutes les données soient chargées et configurées
    _waitForAllDataLoaded();

    if (kDebugMode) {
      print('✅ Initialisation terminée');
    }
  }

  @override
  void onReady() {
    super.onReady();

    // Ajouter des listeners sur les controllers de texte pour la sauvegarde automatique
    nameController?.addListener(_saveCurrentState);
    priceController?.addListener(_saveCurrentState);
    descriptionController?.addListener(_saveCurrentState);
  }

  Future<void> loadCertificationStatus() async {
    try {
      if (kDebugMode) {
        print(
            '🎖️ EditProductController: Début du chargement du statut de certification...');
      }

      final token = _tempStorage.getAuthToken();
      final userId = _tempStorage.getUserId();

      if (token == null || userId == null) {
        if (kDebugMode) {
          print('⚠️ EditProductController: Token ou userId manquant');
        }
        isAccountCertified.value = false;
        certificationLoaded.value = true;
        return;
      }

      if (kDebugMode) {
        print(
            '🔄 EditProductController: Appel API certification pour userId: $userId');
      }

      // Utiliser le endpoint profilePayment pour récupérer les abonnements
      final response = await http.get(
        Uri.parse('${ApiConstants.profilePayment}$userId/'),
        headers: {
          'Authorization': token,
          'Accept': 'application/json',
        },
      );

      if (kDebugMode) {
        print(
            '📥 EditProductController: Réponse API certification: ${response.statusCode}');
      }

      if (response.statusCode == 200) {
        final Map<String, dynamic> responseData = json.decode(response.body);

        if (kDebugMode) {
          print(
              '📊 EditProductController: Données reçues: ${responseData.keys.toList()}');
        }

        if (responseData.containsKey('subscriptions') &&
            responseData['subscriptions'] is List &&
            responseData['subscriptions'].isNotEmpty) {
          bool hasCertification = false;

          if (kDebugMode) {
            print(
                '🔍 EditProductController: Vérification de ${responseData['subscriptions'].length} abonnements...');
          }

          for (var subscription in responseData['subscriptions']) {
            if (subscription.containsKey('package') &&
                subscription['package'] != null) {
              final package = subscription['package'];

              if (kDebugMode) {
                print('   📦 Package: ${package['name'] ?? 'Sans nom'}');
                print('   🎖️ Certif eco: ${package['is_certif_eco']}');
                print('   🎖️ Certif vip: ${package['is_certif_vip']}');
                print('   🎖️ Certif classic: ${package['is_certif_classic']}');
                print('   ⏰ Expiré: ${subscription['is_expired']}');
                print('   ❄️ Gelé: ${subscription['is_freezed']}');
              }

              if ((package.containsKey('is_certif_eco') &&
                      package['is_certif_eco'] == true) ||
                  (package.containsKey('is_certif_vip') &&
                      package['is_certif_vip'] == true) ||
                  (package.containsKey('is_certif_classic') &&
                      package['is_certif_classic'] == true)) {
                // CORRECTION ICI - Vérifier que la subscription n'est pas expirée ou gelée
                if (!(subscription['is_expired'] == true ||
                    subscription['is_freezed'] == true)) {
                  hasCertification = true;
                  if (kDebugMode) {
                    print(
                        '✅ EditProductController: Certification valide trouvée!');
                  }
                  break;
                } else {
                  if (kDebugMode) {
                    print(
                        '⚠️ EditProductController: Certification trouvée mais expirée/gelée');
                  }
                }
              }
            }
          }

          isAccountCertified.value = hasCertification;
        } else {
          if (kDebugMode) {
            print('⚠️ EditProductController: Aucun abonnement trouvé');
          }
          isAccountCertified.value = false;
        }
      } else {
        if (kDebugMode) {
          print(
              '❌ EditProductController: Erreur API certification: ${response.statusCode}');
        }
        isAccountCertified.value = false;
      }
    } catch (e) {
      if (kDebugMode) {
        print(
            "❌ EditProductController: Exception dans loadCertificationStatus: $e");
      }
      isAccountCertified.value = false;
    } finally {
      certificationLoaded.value = true;
      if (kDebugMode) {
        print(
            '🎖️ EditProductController: Certification chargée - Résultat: ${isAccountCertified.value}');
        print('🏁 EditProductController: certificationLoaded = true');

        // Vérifier si on peut maintenant afficher le checkbox
        final canShow = isAccountCertified.value &&
            locationsLoaded.value &&
            locations.length > 1;
        print('🔍 Après certification - Peut afficher checkbox: $canShow');
        print('   - Certifié: ${isAccountCertified.value}');
        print('   - Locations chargées: ${locationsLoaded.value}');
        print('   - Locations count: ${locations.length}');
      }
    }
  }

  Future<void> _loadUserLocations() async {
    try {
      if (kDebugMode) {
        print('📍 EditProductController: Début du chargement des locations...');
      }

      final userId = _tempStorage.getUserId();
      if (userId == null) {
        if (kDebugMode) {
          print('❌ EditProductController: ID utilisateur non disponible');
        }
        throw 'ID utilisateur non disponible';
      }

      if (kDebugMode) {
        print(
            '🔄 EditProductController: Appel API locations pour userId: $userId');
      }

      final response = await _locationProvider.getUserLocations(userId);
      if (response.statusCode != 200) {
        if (kDebugMode) {
          print(
              '❌ EditProductController: Erreur API locations: ${response.statusCode}');
        }
        throw 'Erreur lors de la récupération des locations';
      }

      final List<dynamic> locationsData = response.body;
      locations.value =
          locationsData.map((data) => Location.fromJson(data)).toList();

      if (kDebugMode) {
        print('📍 EditProductController: ${locations.length} locations reçues');
        for (var loc in locations) {
          print('   - ${loc.name} (ID: ${loc.id}, défaut: ${loc.isDefault})');
        }
      }

      if (locations.isNotEmpty) {
        // Chercher la location actuelle du produit
        Location? productLocation;

        // Vérifier si le produit a une location valide avec un ID
        try {
          if (product?.location.id != null) {
            if (kDebugMode) {
              print(
                  '🔍 EditProductController: Recherche de la location du produit ID: ${product?.location.id}');
            }
            productLocation = locations.firstWhereOrNull(
              (loc) => loc.id == product?.location.id,
            );
            if (productLocation != null && kDebugMode) {
              print(
                  '✅ EditProductController: Location du produit trouvée: ${productLocation.name}');
            }
          }
        } catch (e) {
          if (kDebugMode) {
            print(
                '⚠️ EditProductController: Erreur lors de la recherche de la location du produit: $e');
          }
        }

        // Si pas de location trouvée, utiliser la location par défaut
        if (productLocation == null) {
          productLocation = locations.firstWhereOrNull(
                (loc) => loc.isDefault,
              ) ??
              locations.first;
          if (kDebugMode) {
            print(
                '🌐 EditProductController: Utilisation de la location par défaut: ${productLocation.name}');
          }
        }

        selectedLocation.value = productLocation;
        location.value = productLocation.name;
        userLatitude.value = productLocation.latitude;
        userLongitude.value = productLocation.longitude;

        if (kDebugMode) {
          print(
              '✅ EditProductController: Location sélectionnée: ${productLocation.name}');
        }
      }

      if (kDebugMode) {
        print(
            '✅ EditProductController: ${locations.length} locations chargées avec succès');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ EditProductController: Erreur chargement locations: $e');
      }
    } finally {
      // Marquer les locations comme chargées même en cas d'erreur
      locationsLoaded.value = true;
      if (kDebugMode) {
        print('🏁 EditProductController: locationsLoaded = true');
      }
    }
  }

  Future<void> loadCategories() async {
    try {
      if (kDebugMode) {
        print(
            '🏷️ EditProductController: Début du chargement des catégories...');
      }

      isLoading.value = true;
      final response = await _categoryProvider.getAllCategories();

      if (kDebugMode) {
        print(
            '📥 EditProductController: Réponse API catégories: ${response.statusCode}');
      }

      if (response.statusCode == 200 && response.body != null) {
        final Map<String, dynamic> data = response.body!;

        if (data.containsKey('categories')) {
          final List<dynamic> categoriesData = data['categories'];
          categories.value = categoriesData
              .map(
                  (data) => cat.Category.fromJson(data as Map<String, dynamic>))
              .toList();

          if (kDebugMode) {
            print(
                '✅ EditProductController: ${categories.length} catégories principales chargées');
          }
        } else {
          if (kDebugMode) {
            print(
                '⚠️ EditProductController: Aucune catégorie trouvée dans la réponse');
          }
        }
      } else {
        if (kDebugMode) {
          print(
              '❌ EditProductController: Erreur API catégories: ${response.statusCode}');
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ EditProductController: Exception chargement catégories: $e');
      }
    } finally {
      isLoading.value = false;
      categoriesLoaded.value = true;
      if (kDebugMode) {
        print('🏁 EditProductController: categoriesLoaded = true');
      }
    }
  }

  void _findAndSetProductCategory() {
    if (product == null) return;

    if (kDebugMode) {
      print('🔍 Configuration de la catégorie du produit...');
      print(
          '📦 Catégorie principale: ${product!.category.name} (ID: ${product!.category.id})');
    }

    // La catégorie du produit contient déjà la structure complète
    final productCategory = product!.category;

    // Trouver la catégorie principale dans la liste des catégories chargées
    final mainCategory =
        categories.firstWhereOrNull((cat) => cat.id == productCategory.id);

    if (mainCategory != null) {
      // Configurer la catégorie principale
      selectedCategory.value = mainCategory.id.toString();
      subcategories.value = mainCategory.subcategories ?? [];

      // Trouver la sous-catégorie active du produit
      sub.Subcategory? productSubcategory;

      // D'abord chercher dans les sous-catégories du produit celle qui est marquée
      for (var subcat in productCategory.subcategories) {
        if (subcat.is_product_category) {
          // IMPORTANT: Utiliser l'objet de la liste subcategories, pas celui du produit
          productSubcategory =
              subcategories.firstWhereOrNull((s) => s.id == subcat.id);
          if (productSubcategory != null) {
            break;
          }
        }
      }

      if (productSubcategory != null) {
        selectedSubCategory.value = productSubcategory;
        if (kDebugMode) {
          print(
              '✅ Catégorie configurée: ${mainCategory.name} -> Sous-catégorie: ${productSubcategory.name} (ID: ${productSubcategory.id})');
        }
      } else {
        if (kDebugMode) {
          print('⚠️ Aucune sous-catégorie trouvée pour ce produit');
        }
      }
    } else {
      if (kDebugMode) {
        print(
            '❌ Catégorie principale ${productCategory.id} non trouvée dans la liste');
      }
    }
  }

  void setCategory(cat.Category? category) {
    if (category == null) return;

    selectedCategory.value = category.id.toString();
    subcategories.value = category.subcategories ?? [];
    selectedSubCategory.value = null; // Réinitialiser la sous-catégorie

    if (kDebugMode) {
      print('📋 Catégorie sélectionnée: ${category.name}');
      print('📋 ${subcategories.length} sous-catégories disponibles');
    }
  }

  void setSubCategory(sub.Subcategory? subcategory) {
    selectedSubCategory.value = subcategory;
    if (kDebugMode) {
      print('📋 Sous-catégorie sélectionnée: ${subcategory?.name}');
    }
  }

  void setLocation(Location loc) {
    selectedLocation.value = loc;
    location.value = loc.name;
    userLatitude.value = loc.latitude;
    userLongitude.value = loc.longitude;
    _saveCurrentState();
  }

  void setPriceType(String type) {
    selectedPriceType.value = type;
  }

  void toggleHidePrice(bool value) {
    hidePrice.value = value;
    if (!value) {
      selectedPriceType.value = 'fixed';
    }
  }

  /// Supprimer une image
  void removeImage(String imageUrl) {
    // Si c'est une URL (image existante)
    if (imageUrl.startsWith('http')) {
      images.remove(imageUrl);
    }
    // Si c'est un chemin de fichier local (nouvelle image)
    else {
      // Trouver le fichier correspondant
      final fileIndex =
          newImageFiles.indexWhere((file) => file.path == imageUrl);
      if (fileIndex != -1) {
        newImageFiles.removeAt(fileIndex);
      }
      images.remove(imageUrl);
    }
    _saveCurrentState();
  }

  Future<void> pickImages() async {
    try {
      final List<XFile> pickedImages =
          await _picker.pickMultiImage(imageQuality: 80);

      if (pickedImages.isEmpty) return;

      // Check image limit
      if (images.length + pickedImages.length > 2) {
        Get.snackbar(
          'Limite atteinte',
          'Vous ne pouvez ajouter que deux images maximum.',
          backgroundColor: Colors.red,
          colorText: Colors.white,
        );
        return;
      }

      // Process each image
      for (var image in pickedImages) {
        try {
          final croppedImage = await Get.to(() => ImageCropPage(
                imagePath: image.path,
                showEditOptions: false,
              ));

          if (croppedImage != null) {
            // Ajouter le fichier à la liste des nouveaux fichiers
            final file = File(croppedImage.path);
            newImageFiles.add(file);

            // Ajouter le chemin à la liste des images pour l'affichage
            images.add(croppedImage.path);
          } else {
            // Si le recadrage est annulé, ajouter l'image originale
            final file = File(image.path);
            newImageFiles.add(file);
            images.add(image.path);

            Get.snackbar(
              'Attention',
              'L\'image a été ajoutée sans recadrage',
              backgroundColor: Colors.orange,
              colorText: Colors.white,
              duration: const Duration(seconds: 2),
            );
          }
        } catch (cropError) {
          if (kDebugMode) {
            print('Erreur lors du rognage: $cropError');
          }
          // Si le rognage échoue, ajouter l'image originale
          final file = File(image.path);
          newImageFiles.add(file);
          images.add(image.path);

          Get.snackbar(
            'Attention',
            'L\'image a été ajoutée sans rognage',
            backgroundColor: Colors.orange,
            colorText: Colors.white,
            duration: const Duration(seconds: 2),
          );
        }
      }
      _saveCurrentState();
    } catch (e) {
      if (kDebugMode) {
        print('Erreur lors de la sélection des images: $e');
      }
      Get.snackbar(
        'Erreur',
        'Impossible de sélectionner les images',
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    }
  }

  /// Mettre à jour le produit
  Future<void> updateProduct() async {
    // Vérifier que product n'est pas null
    if (product == null) {
      Get.snackbar(
        'Erreur',
        'Aucun produit à mettre à jour',
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
      return;
    }

    logCurrentSelection();
    if (!formKey.currentState!.validate()) return;

    if (selectedSubCategory.value == null) {
      ErrorSnackbar.showValidationError(
        message: 'validation_errors.no_category'.tr(),
      );
      return;
    }

    if (selectedLocation.value == null) {
      ErrorSnackbar.showValidationError(
        message: 'validation_errors.no_location'.tr(),
      );
      return;
    }

    isLoading.value = true;

    try {
      // Préparer les images
      List<File> finalImages = [];

      // 1. Ajouter les nouvelles images
      finalImages.addAll(newImageFiles);

      // 2. Télécharger et convertir les images existantes qui n'ont pas été supprimées
      List<ProductImage> existingImages = [];
      if (product?.images != null) {
        for (var originalImage in product!.images) {
          if (images.contains(originalImage.imageUrl)) {
            existingImages.add(originalImage);
          }
        }
      }

      if (existingImages.isNotEmpty) {
        List<File> convertedFiles = await convertImagesToFile(existingImages);
        finalImages.addAll(convertedFiles);
      }

      // Récupérer explicitement les valeurs de catégorie et sous-catégorie
      final int categoryId = int.parse(selectedCategory.value);
      final int subcategoryId = selectedSubCategory.value?.id ?? categoryId;

      if (kDebugMode) {
        print('📤 Mise à jour du produit:');
        print('- ID: ${product?.id}');
        print('- Nom: ${nameController?.text.trim() ?? ''}');
        print('- Catégorie ID: $categoryId');
        print('- Sous-catégorie ID: $subcategoryId');
        print('- Sous-catégorie Nom: ${selectedSubCategory.value?.name}');
        print('- Prix: ${hidePrice.value ? 0 : priceController?.text ?? ''}');
        print(
            '- Price Type: ${hidePrice.value ? selectedPriceType.value : "fixed"}');
        print('- Location ID: ${selectedLocation.value?.id}');
        print('- Publish to other stores: ${publishToOtherStores.value}');
        print(
            '- Images: ${finalImages.length} (${newImageFiles.length} nouvelles, ${existingImages.length} existantes)');
      }

      final response = await _productProvider.updateProduct(
        productId: product?.id ?? 0,
        name: nameController?.text.trim() ?? '',
        categoryId: categoryId,
        subcategoryId: subcategoryId,
        description: descriptionController?.text.trim() ?? '',
        price: hidePrice.value
            ? 0
            : (double.tryParse(priceController?.text ?? '') ?? 0.0),
        priceType: hidePrice.value ? selectedPriceType.value : 'fixed',
        status: product?.status ?? 'available',
        locationId: selectedLocation.value!.id,
        isPublishToOthersStores: publishToOtherStores.value,
        images: finalImages,
      );

      if (response.statusCode == 200) {
        // Vérifier si la réponse contient des informations sur la duplication
        if (response.body is Map &&
            response.body['updated_in_locations'] != null) {
          final totalUpdated = response.body['total_locations_updated'] ?? 1;

          Get.snackbar(
            'Succès',
            'Produit mis à jour dans $totalUpdated localisation(s)',
            backgroundColor: Colors.green,
            colorText: Colors.white,
            duration: const Duration(seconds: 3),
          );
        } else {
          ErrorSnackbar.showSuccess(
            message: 'post_view.product_updated'.tr(),
            title: 'post_view.success_article_updated'.tr(),
          );
        }

        // 🆕 AMÉLIORATION UX: Rediriger vers le profil avec rechargement
        await _navigateToProfileWithRefresh();
      } else {
        ErrorSnackbar.show(
          error: Exception("Erreur ${response.statusCode}"),
          title: 'error_titles.update_failed'.tr(),
        );
      }
    } catch (e) {
      ErrorSnackbar.show(
        error: e as Exception,
        title: 'error_titles.update_error'.tr(),
      );
      if (kDebugMode) {
        print("❌ Erreur lors de la mise à jour: $e");
      }
    } finally {
      isLoading.value = false;
    }
  }

  Future<List<File>> convertImagesToFile(List<ProductImage> images) async {
    List<File> fileImages = [];
    for (var image in images) {
      try {
        // Télécharge l'image et convertis-la en fichier
        File file = await downloadImageToFile(image.imageUrl);
        fileImages.add(file);
      } catch (e) {
        if (kDebugMode) {
          print("❌ Erreur lors de la conversion de l'image en fichier: $e");
        }
      }
    }
    return fileImages;
  }

  Future<File> downloadImageToFile(String imageUrl) async {
    try {
      final response = await http.get(Uri.parse(imageUrl));
      if (response.statusCode == 200) {
        // Sauvegarde temporaire du fichier
        final tempDir = await getTemporaryDirectory();
        final file = File('${tempDir.path}/${imageUrl.split('/').last}');
        await file.writeAsBytes(response.bodyBytes);
        return file;
      } else {
        throw Exception("Erreur téléchargement image: ${response.statusCode}");
      }
    } catch (e) {
      throw Exception("Exception downloadImageToFile: $e");
    }
  }

  /// Méthode pour vérifier l'état actuel de la sélection
  void logCurrentSelection() {
    if (kDebugMode) {
      print('\n--- ÉTAT ACTUEL DE LA SÉLECTION ---');
      print('Catégorie sélectionnée: ${selectedCategory.value}');

      // Trouver et afficher le nom de la catégorie
      try {
        final cat = categories
            .firstWhere((c) => c.id.toString() == selectedCategory.value);
        print('Nom de la catégorie: ${cat.name}');
      } catch (e) {
        print('Nom de la catégorie: Non trouvé');
      }

      // Informations sur la sous-catégorie
      if (selectedSubCategory.value != null) {
        print(
            'Sous-catégorie sélectionnée ID: ${selectedSubCategory.value!.id}');
        print(
            'Sous-catégorie sélectionnée Nom: ${selectedSubCategory.value!.name}');
        print(
            'Sous-catégorie sélectionnée ParentId: ${selectedSubCategory.value!.parentId}');
      } else {
        print('Aucune sous-catégorie sélectionnée');
      }

      // Nombre de sous-catégories disponibles
      print('Nombre de sous-catégories chargées: ${subcategories.length}');
      print('-----------------------------------\n');
    }
  }

  /// Restaure l'état si l'utilisateur revient d'un changement d'application récent
  void _restoreStateIfNeeded() {
    try {
      if (_lifecycleService.hasRecentlySwitchedApps) {
        // Restaurer le nom du produit
        final savedName =
            _lifecycleService.getState<String>('edit_product_name');
        if (savedName != null &&
            savedName.isNotEmpty &&
            nameController != null) {
          nameController!.text = savedName;
        }

        // Restaurer la description
        final savedDescription =
            _lifecycleService.getState<String>('edit_product_description');
        if (savedDescription != null &&
            savedDescription.isNotEmpty &&
            descriptionController != null) {
          descriptionController!.text = savedDescription;
        }

        // Restaurer le prix
        final savedPrice =
            _lifecycleService.getState<String>('edit_product_price');
        if (savedPrice != null &&
            savedPrice.isNotEmpty &&
            priceController != null) {
          priceController!.text = savedPrice;
        }

        // Restaurer les images existantes
        final savedImages =
            _lifecycleService.getState<List<String>>('edit_product_images');
        if (savedImages != null && savedImages.isNotEmpty) {
          images.clear();
          images.addAll(savedImages);
        }

        // Restaurer les nouveaux fichiers d'images
        final savedNewImagePaths =
            _lifecycleService.getState<List<String>>('edit_product_new_images');
        if (savedNewImagePaths != null && savedNewImagePaths.isNotEmpty) {
          newImageFiles.clear();
          for (final imagePath in savedNewImagePaths) {
            final file = File(imagePath);
            if (file.existsSync()) {
              newImageFiles.add(file);
            }
          }
        }

        // Restaurer la catégorie sélectionnée
        final savedCategoryId =
            _lifecycleService.getState<String>('edit_product_category_id');
        if (savedCategoryId != null && savedCategoryId.isNotEmpty) {
          selectedCategory.value = savedCategoryId;
        }

        // Restaurer la sous-catégorie sélectionnée
        final savedSubcategoryId =
            _lifecycleService.getState<int>('edit_product_subcategory_id');
        if (savedSubcategoryId != null) {
          // Attendre que les sous-catégories soient chargées
          Future.delayed(const Duration(milliseconds: 500), () {
            if (subcategories.isNotEmpty) {
              final foundSubcategory = subcategories
                  .firstWhereOrNull((s) => s.id == savedSubcategoryId);
              if (foundSubcategory != null) {
                selectedSubCategory.value = foundSubcategory;
              }
            }
          });
        }

        if (kDebugMode) {
          print(
              '✅ État du produit en édition restauré depuis AppLifecycleService');
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors de la restauration de l\'état: $e');
      }
    }
  }

  /// Sauvegarde l'état actuel dans AppLifecycleService
  void _saveCurrentState() {
    try {
      // Sauvegarder les champs textuels
      _lifecycleService.saveState(
          'edit_product_name', nameController?.text ?? '');
      _lifecycleService.saveState(
          'edit_product_description', descriptionController?.text ?? '');
      _lifecycleService.saveState(
          'edit_product_price', priceController?.text ?? '');

      // Sauvegarder les images existantes (URLs)
      _lifecycleService.saveState('edit_product_images', images.toList());

      // Sauvegarder les chemins des nouveaux fichiers d'images
      final newImagePaths = newImageFiles.map((file) => file.path).toList();
      _lifecycleService.saveState('edit_product_new_images', newImagePaths);

      // Sauvegarder les sélections
      _lifecycleService.saveState(
          'edit_product_category_id', selectedCategory.value);
      if (selectedSubCategory.value != null) {
        _lifecycleService.saveState(
            'edit_product_subcategory_id', selectedSubCategory.value!.id);
      }

      if (kDebugMode) {
        print(
            '💾 État actuel du produit en édition sauvegardé dans AppLifecycleService');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors de la sauvegarde de l\'état: $e');
      }
    }
  }

  /// 🆕 Méthode pour naviguer vers le profil avec rechargement
  Future<void> _navigateToProfileWithRefresh() async {
    try {
      if (kDebugMode) {
        print(
            '🔄 EditProductController: Début navigation vers profil avec rechargement...');
        print('📍 Route actuelle: ${Get.currentRoute}');
      }

      // Court délai pour laisser le message de succès s'afficher
      await Future.delayed(const Duration(milliseconds: 800));

      // 🆕 STRATÉGIE AMÉLIORÉE: Toujours fermer et retourner au profil
      // Cela garantit un rechargement propre des données

      // 1. Fermer la page d'édition
      Get.back();

      // 2. Court délai pour la transition
      await Future.delayed(const Duration(milliseconds: 300));

      // 3. Vérifier la route actuelle après fermeture
      final currentRoute = Get.currentRoute;
      if (kDebugMode) {
        print('📍 Route après Get.back(): $currentRoute');
      }

      // 4. Si on n'est pas sur le profil, y naviguer
      if (!currentRoute.startsWith('/profile')) {
        if (kDebugMode) {
          print('📍 Navigation vers la page profil...');
        }

        Get.offAllNamed(Routes.PROFILE);

        // Attendre le chargement de la nouvelle page
        await Future.delayed(const Duration(milliseconds: 600));
      }

      // 5. Forcer le rechargement du profil
      if (kDebugMode) {
        print('🔄 Forçage du rechargement du profil...');
      }

      try {
        // Essayer de trouver le ProfileController
        final profileController = Get.find<ProfileController>();

        if (kDebugMode) {
          print('✅ ProfileController trouvé, rechargement en cours...');
        }

        // Lancer le rechargement (refreshProfile est void, pas Future)
        profileController.refreshProfile();

        // Petit délai pour laisser le rechargement se déclencher
        await Future.delayed(const Duration(milliseconds: 300));

        if (kDebugMode) {
          print('✅ Rechargement du profil déclenché!');
        }

        // Message de confirmation pour l'utilisateur
        Get.snackbar(
          '✅ Mise à jour réussie',
          'Votre profil a été automatiquement rechargé',
          backgroundColor: Colors.green.withValues(alpha: 0.8),
          colorText: Colors.white,
          duration: const Duration(seconds: 2),
          margin: const EdgeInsets.all(16),
          borderRadius: 8,
          snackPosition: SnackPosition.BOTTOM,
        );
      } catch (e) {
        if (kDebugMode) {
          print('⚠️ ProfileController non disponible: $e');
          print(
              '🔄 Le profil se rechargera automatiquement lors de l\'initialisation');
        }

        // Même si le controller n'est pas disponible,
        // le profil se rechargera automatiquement quand on y navigue
        Get.snackbar(
          '✅ Mise à jour réussie',
          'Retour au profil...',
          backgroundColor: Colors.green.withValues(alpha: 0.8),
          colorText: Colors.white,
          duration: const Duration(seconds: 2),
          margin: const EdgeInsets.all(16),
          borderRadius: 8,
          snackPosition: SnackPosition.BOTTOM,
        );
      }

      if (kDebugMode) {
        print(
            '✅ EditProductController: Navigation vers profil terminée avec succès!');
      }
    } catch (e) {
      if (kDebugMode) {
        print(
            '❌ EditProductController: Erreur lors de la navigation vers le profil: $e');
      }

      // Fallback en cas d'erreur: retour simple avec message d'erreur
      Get.back(result: "success");

      Get.snackbar(
        '⚠️ Problème de navigation',
        'Produit mis à jour avec succès. Veuillez rafraîchir manuellement votre profil.',
        backgroundColor: Colors.orange.withValues(alpha: 0.8),
        colorText: Colors.white,
        duration: const Duration(seconds: 3),
        margin: const EdgeInsets.all(16),
        borderRadius: 8,
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  @override
  void onClose() {
    // Nettoyer les listeners
    nameController?.removeListener(_saveCurrentState);
    priceController?.removeListener(_saveCurrentState);
    descriptionController?.removeListener(_saveCurrentState);

    // Disposer les controllers
    nameController?.dispose();
    priceController?.dispose();
    descriptionController?.dispose();

    super.onClose();
  }
}
