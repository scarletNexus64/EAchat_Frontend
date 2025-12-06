import 'dart:convert';
import 'dart:io';
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import 'package:image_picker/image_picker.dart';
import 'package:eachat/app/data/core/api_constants.dart';
import 'package:eachat/app/data/core/ngoma_exception.dart';
import 'package:eachat/app/data/models/ngoma_location.dart';
import 'package:eachat/app/data/models/ngoma_profile.dart';
import 'package:eachat/app/data/models/ngoma_subscription.dart';
import 'package:eachat/app/data/provider/category_provider.dart';
import 'package:eachat/app/data/provider/location_provider.dart';
import 'package:eachat/app/data/provider/product_provider.dart';
import 'package:eachat/app/data/provider/subscriptionProvider.dart';
import 'package:eachat/app/data/services/profile_service.dart';
import 'package:eachat/app/data/storage/temp_storage_service.dart';
import 'package:eachat/app/data/services/app_lifecycle_service.dart';
import 'package:eachat/app/data/services/localization_service.dart';
import 'package:eachat/app/data/services/home_cache_service.dart';
import 'package:eachat/app/routes/app_pages.dart';
import 'package:eachat/app/utils/image_crop_page.dart';
import 'package:eachat/app/utils/theme/app_theme_system.dart';
import 'package:eachat/app/utils/theme/ngoma_theme.dart';
import 'package:eachat/app/utils/widgets/error_snackbar.dart';
import 'package:eachat/app/data/models/ngoma_category.dart' as cat;
import 'package:eachat/app/data/models/ngoma_subcategory.dart' as cat;
import 'package:http/http.dart' as http;

class PostController extends GetxController {
  final _categoryProvider = Get.find<CategoryProvider>();
  final _tempStorage = Get.find<TempStorageService>();
  late final AppLifecycleService _lifecycleService;
  late final HomeCacheService _homeCacheService;

  // Variable pour suivre l'état de disposal du contrôleur
  bool _isDisposed = false;
  // Form key
  final formKey = GlobalKey<FormState>();
  final isLoading = false.obs;
  final ImagePicker _picker = ImagePicker();
  final images = <File>[].obs;

  // ScrollController pour faire défiler vers la section des packages
  final ScrollController scrollController = ScrollController();

  final LocationProvider _locationProvider = Get.find<LocationProvider>();
  final locations = <Location>[].obs;
  final selectedLocation = Rxn<Location>();

  final publishToOtherStores = false.obs;

  // Form fields
  var itemName = '';
  final category = Rxn<cat.Category>();
  final subCategory = Rxn<cat.Subcategory>();
  final location = ''.obs;
  var description = '';
  var price = 0.0;
  final hidePrice = false.obs;
  final priceTypeOptions = [
    {'value': 'unspecified', 'label': 'price_type.unspecified'.tr()},
    {'value': 'discover', 'label': 'price_type.discover'.tr()},
    {'value': 'visit', 'label': 'price_type.visit'.tr()},
  ].obs;
  final selectedPriceType = 'unspecified'.obs;

  // Categories et subcategories
  final categories = <cat.Category>[].obs;
  final subcategories = <cat.Subcategory>[].obs;

  // Location coordinates
  final userLatitude = 0.0.obs;
  final userLongitude = 0.0.obs;

  final isAccountCertified = false.obs;
  final maxLocations = 3;

  // Categories and subcategories
  final categoriesMap = <String, List<String>>{}.obs;

  final _productProvider = Get.find<ProductProvider>();
  final _subscriptionProvider = Get.put(SubscriptionProvider());

  // Pour les packages
  final userPackages = <UserPackage>[].obs;
  final selectedPackageIds = <int>[].obs;

  // Pour les souscriptions
  final userSubscriptions = <Subscription>[].obs;
  final selectedSubscription = Rxn<Subscription>();
  final isLoadingSubscriptions = false.obs;
  final hasMultipleSubscriptions = false.obs;

  // 🆕 TextEditingControllers persistants
  late final TextEditingController nameController;
  late final TextEditingController descriptionController;
  late final TextEditingController priceController;

  // 🆕 Variables pour suivre l'état de chargement
  final isDataLoaded = false.obs;
  final categoriesLoaded = false.obs;
  final locationsLoaded = false.obs;
  final subscriptionsLoaded = false.obs;

  // Animation pour la section des packages
  final highlightPackages = false.obs;

  // suivre si un brouillon a été chargé
  final draftLoaded = false.obs;

  // Timer pour la sauvegarde automatique
  Timer? _autoSaveTimer;

  // Un observateur pour savoir si des modifications ont été effectuées
  final hasChanges = false.obs;

  // Variable pour arrêter la sauvegarde pendant la publication
  final isSubmitting = false.obs;

  @override
  void onInit() {
    super.onInit();

    // Initialiser AppLifecycleService
    _lifecycleService = Get.find<AppLifecycleService>();
    _homeCacheService = Get.find<HomeCacheService>();

    // Obtenir le service de localisation
    final localizationService = Get.find<LocalizationService>();

    // Écouter les changements de langue pour recharger les catégories
    debounce(localizationService.currentLanguage, (String language) {
      if (kDebugMode) {
        print(
            '🌍 PostController: Changement de langue détecté vers $language - Rechargement des catégories');
      }
      _loadCategories();
    }, time: const Duration(milliseconds: 500));

    // 🆕 Initialiser les controllers persistants
    nameController = TextEditingController();
    descriptionController = TextEditingController();
    priceController = TextEditingController();

    // 🆕 Écouter les changements pour la sauvegarde automatique
    nameController.addListener(() {
      itemName = nameController.text;
      markChanged();
    });

    descriptionController.addListener(() {
      description = descriptionController.text;
      markChanged();
    });

    priceController.addListener(() {
      price = double.tryParse(priceController.text) ?? 0.0;
      markChanged();
    });

    checkAuthAndInit();

    // Restaurer l'état si nécessaire
    _restoreStateIfNeeded();

    // Le reste de l'initialisation reste pareil...
    loadUserPackages();
    _loadUserLocations();
    loadUserSubscriptions();
    loadCertificationStatus();

    // 🆕 Surveiller quand toutes les données sont chargées
    _waitForAllDataLoaded();
  }

  @override
  void onReady() {
    super.onReady();

    // Ajouter des listeners sur les controllers de texte pour la sauvegarde automatique
    nameController.addListener(_saveCurrentState);
    descriptionController.addListener(_saveCurrentState);
    priceController.addListener(_saveCurrentState);
  }

  void _waitForAllDataLoaded() {
    // Vérifier périodiquement si toutes les données sont chargées
    Timer.periodic(const Duration(milliseconds: 100), (timer) {
      if (categoriesLoaded.value &&
          locationsLoaded.value &&
          subscriptionsLoaded.value) {
        isDataLoaded.value = true;
        timer.cancel();

        // 🆕 Maintenant qu'on a toutes les données, charger le brouillon
        Future.delayed(const Duration(milliseconds: 500), () {
          loadDraft();
          _setupAutoSave();
        });
      }
    });
  }

  Future<void> loadCertificationStatus() async {
    try {
      final token = _tempStorage.getAuthToken();
      final userId = _tempStorage.getUserId();

      if (token == null || userId == null) {
        isAccountCertified.value = false;
        return;
      }

      // Utiliser le endpoint profilePayment pour récupérer les abonnements
      final response = await http.get(
        Uri.parse('${ApiConstants.profilePayment}$userId/'),
        headers: {
          'Authorization': token,
          'Accept': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> responseData = jsonDecode(response.body);

        // Vérifier si l'utilisateur a des abonnements
        if (responseData.containsKey('subscriptions') &&
            responseData['subscriptions'] is List &&
            responseData['subscriptions'].isNotEmpty) {
          // Vérifier chaque abonnement pour une certification
          bool hasCertification = false;

          for (var subscription in responseData['subscriptions']) {
            // Vérifier si l'abonnement a un package
            if (subscription.containsKey('package') &&
                subscription['package'] != null) {
              final package = subscription['package'];

              // Vérifier si le package a une certification
              if ((package.containsKey('is_certif_eco') &&
                      package['is_certif_eco'] == true) ||
                  (package.containsKey('is_certif_vip') &&
                      package['is_certif_vip'] == true) ||
                  (package.containsKey('is_certif_classic') &&
                      package['is_certif_classic'] == true)) {
                // Vérifier si l'abonnement n'est pas expiré ou gelé
                if (!(subscription['is_expired'] == true ||
                    subscription['is_freezed'] == true)) {
                  hasCertification = true;
                  break;
                }
              }
            }
          }

          isAccountCertified.value = hasCertification;
        } else {
          isAccountCertified.value = false;
        }
      } else {
        isAccountCertified.value = false;
      }
    } catch (e) {
      if (kDebugMode) {
        print("❌ Exception dans loadCertificationStatus: $e");
      }
      isAccountCertified.value = false;
    }
  }

  Future<void> _loadUserLocations() async {
    try {
      final userId = _tempStorage.getUserId();
      if (userId == null) {
        throw 'ID utilisateur non disponible';
      }

      final response = await _locationProvider.getUserLocations(userId);
      if (response.statusCode != 200) {
        throw 'Erreur lors de la récupération des locations';
      }

      final List<dynamic> locationsData = response.body;
      locations.value =
          locationsData.map((data) => Location.fromJson(data)).toList();

      if (locations.isNotEmpty) {
        final defaultLocation = locations.firstWhere(
          (loc) => loc.isDefault,
          orElse: () => locations.first,
        );

        selectedLocation.value = defaultLocation;
        location.value = defaultLocation.name;
        userLatitude.value = defaultLocation.latitude;
        userLongitude.value = defaultLocation.longitude;
      } else {
        await getCurrentLocation();
      }

      // 🆕 Marquer les locations comme chargées
      locationsLoaded.value = true;

      if (kDebugMode) {
        print('✅ ${locations.length} locations chargées');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur chargement locations: $e');
      }
      // Même en cas d'erreur, essayer getCurrentLocation puis marquer comme chargé
      await getCurrentLocation();
      locationsLoaded.value = true;
    }
  }

  // Aucun changement pour ces méthodes
  Future<void> getCurrentLocation() async {
    // Code existant
    try {
      final userLocation = await _locationProvider.getCurrentLocation();
      final userId = _tempStorage.getUserId();
      if (userLocation != null) {
        selectedLocation.value = Location(
          id: 0, // Id temporaire
          name: userLocation['name'],
          latitude: userLocation['latitude'],
          longitude: userLocation['longitude'],
          userId: userId!.toInt(),
          isDefault: false,
        );

        location.value = userLocation['name'];
        userLatitude.value = userLocation['latitude'];
        userLongitude.value = userLocation['longitude'];
      } else {
        location.value = 'post_view.location_error_generic'.tr();
      }
    } catch (e) {
      if (kDebugMode) {
        print('Erreur lors de la récupération de la localisation actuelle: $e');
      }
      location.value = 'post_view.location_error_generic'.tr();
    }
  }

  void setLocation(Location loc) {
    selectedLocation.value = loc;
    location.value = loc.name;
    userLatitude.value = loc.latitude;
    userLongitude.value = loc.longitude;
    markChanged();
    _saveCurrentState();
  }

  Future<void> loadUserPackages() async {
    try {
      final profileService = Get.find<ProfileService>();
      final response = await profileService.getUserProfile();
      if (response != null) {
        // Filtrer pour n'avoir que les packages actifs
        userPackages.value = response.packages.where((p) => p.active).toList();
      }
    } catch (e) {
      if (kDebugMode) {
        print('Erreur chargement packages: $e');
      }
    }
  }

  void togglePackageSelection(int packageId) {
    if (selectedPackageIds.contains(packageId)) {
      selectedPackageIds.remove(packageId);
    } else {
      selectedPackageIds.add(packageId);
    }
  }

  void checkAuthAndInit() {
    if (!_tempStorage.isUserLoggedIn()) {
      // Vérifier qu'aucun dialogue n'est déjà ouvert
      if (Get.isDialogOpen != true) {
        // Programmer l'affichage du dialogue après la construction du cadre actuel
        WidgetsBinding.instance.addPostFrameCallback((_) {
          // Double vérification avant d'afficher le dialogue
          if (Get.isDialogOpen != true && Get.currentRoute == '/post') {
            _showLoginDialog();
          }
        });
      }
      return;
    }
    _loadCategories();
    _loadUserLocation();
  }

  void _showLoginDialog() {
    // Vérification finale avant d'ouvrir le dialogue
    if (Get.isDialogOpen == true) {
      return;
    }

    Get.dialog(
      PopScope(
        // Utilise PopScope pour gérer le bouton retour physique
        canPop: false, // Empêche le retour automatique
        onPopInvoked: (didPop) {
          // Si le bouton retour physique est pressé
          if (!didPop) {
            // Fermer le dialogue et retourner à l'accueil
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
                  'post_view.login_required_title'.tr(),
                  style: TextStyle(
                    color: ngoma.tertiaryColor,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'post_view.login_required_message'.tr(),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.grey[400],
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          // Navigation sécurisée - vérifier qu'on peut naviguer
                          if (Get.isDialogOpen == true) {
                            Get.back();
                          }
                          // Attendre un peu avant la navigation principale
                          Future.delayed(const Duration(milliseconds: 100), () {
                            if (Get.currentRoute != '/main') {
                              Get.offAllNamed(Routes.MAIN);
                            }
                          });
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.grey[800],
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        child: Text('cancel'.tr()),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          // Navigation sécurisée vers la page de connexion
                          if (Get.isDialogOpen == true) {
                            Get.back();
                          }
                          // Attendre un peu avant la navigation
                          Future.delayed(const Duration(milliseconds: 100), () {
                            if (Get.currentRoute != '/login') {
                              Get.offNamed(Routes.LOGIN);
                            }
                          });
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: ngoma.primaryColor,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        child: Text('post_view.login_button'.tr()),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
      barrierDismissible: false, // Empêche la fermeture en touchant en dehors
    );
  }

  Future<void> _loadCategories() async {
    try {
      isLoading.value = true;
      final response = await _categoryProvider.getAllCategories();

      if (response.statusCode == 200 && response.body != null) {
        final Map<String, dynamic> data = response.body!;

        if (data.containsKey('categories')) {
          final List<dynamic> categoriesData = data['categories'];
          categories.value = categoriesData
              .map(
                  (data) => cat.Category.fromJson(data as Map<String, dynamic>))
              .toList();

          if (kDebugMode) {
            print('✅ ${categories.length} catégories principales chargées');
          }

          // 🆕 Marquer les catégories comme chargées
          categoriesLoaded.value = true;
        } else {
          if (kDebugMode) {
            print('⚠️ Aucune catégorie trouvée dans la réponse API');
          }
          // Même en cas d'erreur, marquer comme "chargé" pour éviter l'attente infinie
          categoriesLoaded.value = true;
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur chargement catégories: $e');
      }
      // Marquer comme chargé même en cas d'erreur
      categoriesLoaded.value = true;
    } finally {
      isLoading.value = false;
    }
  }

  void _loadUserLocation() {
    try {
      final user = _tempStorage.getCurrentUser();
      if (user != null) {
        // Récupérer les settings de l'utilisateur
        final settings = user.settings;
        if (settings != null && settings.isNotEmpty) {
          final defaultLocation = settings[0]['default_location'];
          if (defaultLocation != null) {
            location.value = defaultLocation['name'] ?? 'N/A';
          }
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors du chargement de la localisation: $e');
      }
      location.value = 'N/A';
    }
  }

  Future<void> setCategory(cat.Category? selectedCategory) async {
    try {
      category.value = selectedCategory;
      subCategory.value = null; // Réinitialiser la sous-catégorie sélectionnée

      if (selectedCategory != null) {
        if (kDebugMode) {
          print(
              '📋 Catégorie sélectionnée: ${selectedCategory.name} (ID: ${selectedCategory.id})');
        }

        // Charger les sous-catégories appartenant à cette catégorie parent
        final response = await _categoryProvider.getAllCategories();
        if (response.statusCode == 200 && response.body != null) {
          final Map<String, dynamic> data = response.body!;

          if (data.containsKey('subcategories')) {
            final List<dynamic> allSubcategoriesData = data['subcategories'];

            // Déboggage des sous-catégories
            if (kDebugMode) {
              print(
                  '📋 Nombre total de sous-catégories: ${allSubcategoriesData.length}');
            }

            // Filtrer les sous-catégories qui appartiennent à la catégorie sélectionnée
            subcategories.value = allSubcategoriesData.where((sub) {
              // Vérifier le parent_id dans le nouveau modèle
              bool matches = false;

              if (sub is Map<String, dynamic>) {
                if (sub.containsKey('parent_id')) {
                  matches = sub['parent_id'] == selectedCategory.id;
                }
                // Fallback pour l'ancien format si nécessaire
                else if (sub.containsKey('category') &&
                    sub['category'] is Map<String, dynamic>) {
                  matches = sub['category']['id'] == selectedCategory.id;
                }

                if (kDebugMode && matches) {
                  print(
                      '✅ Sous-catégorie trouvée: ${sub['name']} (ID: ${sub['id']}, parent_id: ${sub['parent_id'] ?? "N/A"})');
                }
              }

              return matches;
            }).map((sub) {
              // Créer une copie modifiable du JSON pour les sous-catégories
              final Map<String, dynamic> subJson =
                  Map<String, dynamic>.from(sub);

              // Assurer que parent_id est correctement défini
              subJson['parent_id'] = selectedCategory.id;

              // Utiliser fromJson pour créer la sous-catégorie et récupérer les traductions
              return cat.Subcategory.fromJson(subJson);
            }).toList();

            if (kDebugMode) {
              print(
                  '✅ ${subcategories.length} sous-catégories chargées pour la catégorie ${selectedCategory.id}');
            }
          }
        }
      } else {
        // Si aucune catégorie n'est sélectionnée, vider la liste des sous-catégories
        subcategories.clear();
      }
      markChanged();
      _saveCurrentState();
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur chargement sous-catégories: $e');
      }
      // En cas d'erreur, vider la liste des sous-catégories
      subcategories.clear();
    }
  }

  void setSubCategory(cat.Subcategory? value) {
    subCategory.value = value;
    markChanged();
    _saveCurrentState();
  }

  Future<void> submitProduct() async {
    try {
      // Validation du formulaire
      if (!formKey.currentState!.validate()) {
        ErrorSnackbar.showValidationError(
          message: 'validation_errors.form_errors'.tr(),
        );
        return;
      }

      // Validation des images
      if (images.isEmpty) {
        ErrorSnackbar.showValidationError(
          message: 'validation_errors.no_images'.tr(),
        );
        return;
      }

      // Vérifier que tous les fichiers images existent
      List<File> validImages = [];
      for (File image in images) {
        if (await image.exists()) {
          validImages.add(image);
        } else {
          if (kDebugMode) {
            print('⚠️ Image manquante: ${image.path}');
          }
        }
      }

      if (validImages.isEmpty) {
        ErrorSnackbar.showValidationError(
          message: 'validation_errors.images_missing'.tr(),
        );
        return;
      }

      if (validImages.length != images.length) {
        // Mettre à jour la liste avec les images valides
        images.value = validImages;
        if (kDebugMode) {
          print(
              '⚠️ ${images.length - validImages.length} image(s) manquante(s) supprimée(s)');
        }
      }

      // Validation des catégories
      if (category.value == null || subCategory.value == null) {
        ErrorSnackbar.showValidationError(
          message: 'validation_errors.no_category'.tr(),
        );
        return;
      }

      // Validation de l'abonnement
      if (selectedSubscription.value == null) {
        ErrorSnackbar.showValidationError(
          message: 'validation_errors.no_subscription'.tr(),
        );
        return;
      }

      // Validation de la localisation
      if (selectedLocation.value == null) {
        ErrorSnackbar.showValidationError(
          message: 'validation_errors.no_location'.tr(),
        );
        return;
      }

      // Validation du nom du produit
      if (itemName.trim().isEmpty) {
        ErrorSnackbar.showValidationError(
          message: 'validation_errors.no_name'.tr(),
        );
        return;
      }

      // Validation de la description
      if (description.trim().isEmpty) {
        ErrorSnackbar.showValidationError(
          message: 'validation_errors.no_description'.tr(),
        );
        return;
      }

      formKey.currentState!.save();
      isLoading.value = true;
      isSubmitting.value = true; // Arrêter la sauvegarde automatique

      // Annuler le timer de sauvegarde automatique pendant la publication
      _autoSaveTimer?.cancel();

      // Récupérer les IDs corrects
      final parentCategoryId = category.value!.id;
      final subcategoryId = subCategory.value!.id;
      final subscriptionId = selectedSubscription.value!.id;
      final currentLocation = selectedLocation.value!;

      if (kDebugMode) {
        print('📝 Soumission du produit:');
        print('- Nom: $itemName');
        print(
            '- Catégorie ID: $parentCategoryId, Nom: ${category.value!.name}');
        print(
            '- Sous-catégorie ID: $subcategoryId, Nom: ${subCategory.value!.name}');
        print('- Abonnement ID: $subscriptionId');
        print(
            '- Localisation: ${currentLocation.name} (ID: ${currentLocation.id})');
        print('- Nombre d\'images: ${images.length}');
      }

      // Vérifier que les IDs correspondent à la relation parent-enfant
      if (subCategory.value!.parentId != parentCategoryId) {
        if (kDebugMode) {
          print(
              '⚠️ ATTENTION: La sous-catégorie n\'appartient pas à la catégorie sélectionnée!');
          print(
              'ParentId attendu: $parentCategoryId, reçu: ${subCategory.value!.parentId}');
        }
        throw NgomaException(
          message: 'validation_errors.category_mismatch'.tr(),
          code: ErrorCodes.validationError,
        );
      }

      // Ajouter un timeout à la création du produit
      final response = await _productProvider
          .createProduct(
            name: itemName.trim(),
            categoryId: parentCategoryId,
            subcategoryId: subcategoryId,
            description: description.trim(),
            images: images,
            price: hidePrice.value ? 0 : price,
            priceType: hidePrice.value ? selectedPriceType.value : 'fixed',
            status: 'available',
            subscriptionId: subscriptionId,
            locationId: currentLocation.id,
            isPublishToOthersStores: publishToOtherStores.value,
          )
          .timeout(
            const Duration(seconds: 60), // Timeout plus long pour les images
            onTimeout: () => throw NgomaException(
              message: 'api_errors.timeout'.tr(),
              code: ErrorCodes.timeout,
            ),
          );

      // Supprimer le brouillon pour tous les cas de succès ou d'erreurs définitives
      final shouldDeleteDraft = response.statusCode == 201 || // Succès
          response.statusCode == 200 || // Succès alternatif
          response.statusCode ==
              400 || // Données invalides (pas la peine de réessayer)
          response.statusCode == 409 || // Conflit (produit déjà existant)
          response.statusCode == 422; // Entité non traitable

      if (response.statusCode == 201 || response.statusCode == 200) {
        // Cas de succès
        if (response.body is Map &&
            response.body['duplicated_to_locations'] != null) {
          final duplications = response.body['duplicated_to_locations'] as List;
          final totalPublished =
              response.body['total_locations_published'] ?? 1;

          Get.snackbar(
            'Succès',
            'Produit publié dans $totalPublished localisation(s)',
            backgroundColor: Colors.green,
            colorText: Colors.white,
            duration: const Duration(seconds: 3),
          );
        }

        // Suppression du brouillon après publication réussie
        await _tempStorage.deleteProductDraft();

        if (kDebugMode) {
          print('✅ Produit publié avec succès');
        }

        ErrorSnackbar.showSuccess(
          message: 'success_messages.product_published'.tr(),
          title: 'success_messages.publication_successful'.tr(),
          duration: const Duration(seconds: 3),
        );

        // Actualiser le cache du home pour inclure le nouveau produit
        try {
          if (kDebugMode) {
            print('🔄 Actualisation du cache après publication du produit...');
          }

          await _homeCacheService.refreshCache(
            userLat: userLatitude.value,
            userLng: userLongitude.value,
          );

          if (kDebugMode) {
            print('✅ Cache actualisé après publication');
          }
        } catch (e) {
          if (kDebugMode) {
            print('⚠️ Erreur lors de l\'actualisation du cache: $e');
          }
          // Ne pas empêcher la navigation en cas d'erreur de cache
        }

        // Délai plus long pour permettre l'affichage du message de succès
        await Future.delayed(const Duration(milliseconds: 1500));

        // Navigation sécurisée avec vérification d'état et délai supplémentaire
        if (!_isDisposed) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            // Ajouter un délai supplémentaire pour éviter les conflits
            Future.delayed(const Duration(milliseconds: 300), () {
              if (Get.currentRoute != '/main' && !_isDisposed) {
                Get.offAllNamed(Routes.MAIN);
              }
            });
          });
        }
      } else if (response.statusCode == 400) {
        throw NgomaException(
          message: 'api_errors.invalid_data'.tr(),
          code: ErrorCodes.validationError,
        );
      } else if (response.statusCode == 401) {
        throw NgomaException(
          message: 'api_errors.session_expired'.tr(),
          code: ErrorCodes.unauthorized,
        );
      } else if (response.statusCode == 403) {
        throw NgomaException(
          message: 'api_errors.unauthorized'.tr(),
          code: ErrorCodes.unauthorized,
        );
      } else if (response.statusCode == 413) {
        throw NgomaException(
          message: 'api_errors.images_too_large'.tr(),
          code: ErrorCodes.validationError,
        );
      } else if (response.statusCode != null && response.statusCode! >= 500) {
        throw NgomaException(
          message: 'api_errors.server_error'.tr(),
          code: ErrorCodes.serverError,
        );
      } else {
        throw ErrorHandler.fromApiResponse(response.statusCode, response.body);
      }
    } on SocketException {
      ErrorSnackbar.show(
        error: NgomaException(
          message: 'api_errors.network_error'.tr(),
          code: ErrorCodes.networkError,
        ),
        title: 'error_titles.connection_error'.tr(),
        onRetry: () => submitProduct(),
      );
    } on TimeoutException {
      ErrorSnackbar.show(
        error: NgomaException(
          message: 'api_errors.timeout'.tr(),
          code: ErrorCodes.timeout,
        ),
        title: 'error_titles.timeout_error'.tr(),
        onRetry: () => submitProduct(),
      );
    } on NgomaException catch (e) {
      if (kDebugMode) {
        print('❌ Erreur publication (NgomaException): ${e.message}');
      }

      ErrorSnackbar.show(
        error: e,
        title: 'error_titles.publication_failed'.tr(),
        onRetry:
            e.code != ErrorCodes.validationError ? () => submitProduct() : null,
      );
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur publication inattendue: $e');
      }

      ErrorSnackbar.show(
        error: NgomaException(
          message: 'api_errors.unexpected_error'.tr(),
          code: ErrorCodes.unknownError,
          technicalMessage: e.toString(),
        ),
        title: 'error_titles.publication_error'.tr(),
        onRetry: () => submitProduct(),
      );
    } finally {
      isLoading.value = false;
      isSubmitting.value = false; // Réactiver la sauvegarde automatique

      // Redémarrer la sauvegarde automatique si nécessaire
      if (!_isDisposed && _autoSaveTimer?.isActive != true) {
        _setupAutoSave();
      }
    }
  }

  // Méthode pour vérifier si la souscription sélectionnée est de type essai gratuit
  bool isSelectedSubscriptionFreeTrial() {
    return selectedSubscription.value?.isFreeTrial ?? true;
  }

  // Méthode pour faire défiler vers la section des packages
  void scrollToPackageSection() {
    if (scrollController.hasClients) {
      final maxScrollExtent = scrollController.position.maxScrollExtent;
      scrollController.animateTo(
        maxScrollExtent,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );

      // Animer la mise en évidence de la section des packages
      highlightPackages.value = true;
      Future.delayed(const Duration(seconds: 2), () {
        highlightPackages.value = false;
      });
    }
  }

  Future<void> pickImages() async {
    // Afficher le bottom sheet au lieu d'ouvrir directement la galerie
    Get.bottomSheet(
      Builder(
        builder: (context) => Container(
          padding: EdgeInsets.all(AppThemeSystem.getVerticalPadding(context)),
          decoration: BoxDecoration(
            color: AppThemeSystem.getSurfaceColor(context),
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(AppThemeSystem.getBorderRadius(
                  context, BorderRadiusType.large)),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'post_view.image_picker_title'.tr(),
                style: AppThemeSystem.getTextStyle(
                  context,
                  FontSizeType.h5,
                  fontWeight: FontWeight.bold,
                  color: AppThemeSystem.whiteColor,
                ),
              ),
              SizedBox(height: AppThemeSystem.getSectionSpacing(context)),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  // Option: Galerie
                  InkWell(
                    onTap: () {
                      Get.back();
                      _pickImagesFromGallery();
                    },
                    borderRadius: BorderRadius.circular(
                        AppThemeSystem.getBorderRadius(
                            context, BorderRadiusType.medium)),
                    child: Padding(
                      padding: EdgeInsets.all(
                          AppThemeSystem.getElementSpacing(context)),
                      child: Column(
                        children: [
                          Container(
                            padding: EdgeInsets.all(
                                AppThemeSystem.getElementSpacing(context)),
                            decoration: BoxDecoration(
                              color: AppThemeSystem.primaryColor
                                  .withValues(alpha: 0.1),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.photo_library,
                              color: AppThemeSystem.primaryColor,
                              size: AppThemeSystem.getDeviceType(context) ==
                                      DeviceType.mobile
                                  ? 28
                                  : 32,
                            ),
                          ),
                          SizedBox(
                              height:
                                  AppThemeSystem.getElementSpacing(context) /
                                      2),
                          Text(
                            'post_view.image_picker_gallery'.tr(),
                            style: AppThemeSystem.getTextStyle(
                              context,
                              FontSizeType.body2,
                              color: AppThemeSystem.whiteColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // Option: Caméra
                  InkWell(
                    onTap: () {
                      Get.back();
                      _takePhoto();
                    },
                    borderRadius: BorderRadius.circular(
                        AppThemeSystem.getBorderRadius(
                            context, BorderRadiusType.medium)),
                    child: Padding(
                      padding: EdgeInsets.all(
                          AppThemeSystem.getElementSpacing(context)),
                      child: Column(
                        children: [
                          Container(
                            padding: EdgeInsets.all(
                                AppThemeSystem.getElementSpacing(context)),
                            decoration: BoxDecoration(
                              color: AppThemeSystem.primaryColor
                                  .withValues(alpha: 0.1),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.camera_alt,
                              color: AppThemeSystem.primaryColor,
                              size: AppThemeSystem.getDeviceType(context) ==
                                      DeviceType.mobile
                                  ? 28
                                  : 32,
                            ),
                          ),
                          SizedBox(
                              height:
                                  AppThemeSystem.getElementSpacing(context) /
                                      2),
                          Text(
                            'post_view.image_picker_camera'.tr(),
                            style: AppThemeSystem.getTextStyle(
                              context,
                              FontSizeType.body2,
                              color: AppThemeSystem.whiteColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: AppThemeSystem.getSectionSpacing(context)),
            ],
          ),
        ),
      ),
    );
  }

// Méthode pour sélectionner des images depuis la galerie
  Future<void> _pickImagesFromGallery() async {
    try {
      final List<XFile> pickedImages = await _picker
          .pickMultiImage(
            imageQuality: 80,
            maxHeight: 1920,
            maxWidth: 1920,
          )
          .timeout(
            const Duration(seconds: 30),
            onTimeout: () =>
                throw TimeoutException('Sélection d\'images annulée'),
          );

      if (pickedImages.isEmpty) {
        if (kDebugMode) {
          print('ℹ️ Aucune image sélectionnée par l\'utilisateur');
        }
        return;
      }

      if (kDebugMode) {
        print(
            '📸 ${pickedImages.length} images sélectionnées depuis la galerie');
      }

      final hasSelectedSubscription = selectedSubscription.value != null;
      final isFreeTrial =
          hasSelectedSubscription ? isSelectedSubscriptionFreeTrial() : true;

      // Vérification des limites d'abonnement
      if (isFreeTrial && images.length + pickedImages.length > 2) {
        scrollToPackageSection();
        ErrorSnackbar.showWarning(
          message: 'images.free_mode_limit'.tr(),
          title: 'images.limite_image_reached'.tr(),
        );

        if (images.length < 2) {
          final int availableSlots = 2 - images.length;
          final List<XFile> limitedImages =
              pickedImages.take(availableSlots).toList();

          for (var image in limitedImages) {
            await processImage(image);
          }

          ErrorSnackbar.showInfo(
            message: 'images.free_mode_limit'.tr(),
          );
        }
        return;
      }

      for (var image in pickedImages) {
        try {
          await processImage(image);
          _saveCurrentState();
        } catch (e) {
          if (kDebugMode) {
            print('❌ Erreur traitement image ${image.path}: $e');
          }
        }
      }
    } on TimeoutException {
      ErrorSnackbar.show(
        error: NgomaException(
          message: 'image_gallery_errors.multiple_selection_timeout'.tr(),
          code: ErrorCodes.timeout,
        ),
        title: 'error_titles.timeout_error'.tr(),
      );
    } on PlatformException catch (e) {
      if (kDebugMode) {
        print('❌ Erreur platform galerie: $e');
      }

      if (e.code == 'photo_access_denied') {
        ErrorSnackbar.show(
          error: NgomaException(
            message: 'image_gallery_errors.access_denied'.tr(),
            code: ErrorCodes.unauthorized,
          ),
          title: 'image_gallery_errors.permission_required'.tr(),
        );
      } else {
        ErrorSnackbar.show(
          error: NgomaException(
            message: 'image_gallery_errors.access_error'.tr(),
            code: ErrorCodes.unknownError,
          ),
          title: 'image_gallery_errors.access_error_title'.tr(),
        );
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur inattendue galerie: $e');
      }

      ErrorSnackbar.show(
        error: NgomaException(
          message: 'image_gallery_errors.selection_error'.tr(),
          code: ErrorCodes.unknownError,
          technicalMessage: e.toString(),
        ),
        title: 'image_gallery_errors.selection_error_title'.tr(),
        onRetry: () => _pickImagesFromGallery(),
      );
    }
  }

// Méthode pour prendre une photo avec l'appareil photo
  Future<void> _takePhoto() async {
    try {
      final XFile? pickedImage = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 80,
      );

      if (pickedImage == null) return;

      // Vérifier si l'ajout d'une image supplémentaire est possible avec l'abonnement actuel
      final hasSelectedSubscription = selectedSubscription.value != null;
      final isFreeTrial =
          hasSelectedSubscription ? isSelectedSubscriptionFreeTrial() : true;

      if (isFreeTrial && images.length >= 2) {
        scrollToPackageSection();
        Get.snackbar(
          'snackbar_messages.limit_reached_title'.tr(),
          'snackbar_messages.limit_reached_message'.tr(),
          backgroundColor: Colors.amber.withValues(alpha: 0.9),
          colorText: Colors.black,
          duration: const Duration(seconds: 4),
          icon: const Icon(Icons.info_outline, color: Colors.black),
          snackPosition: SnackPosition.TOP,
        );
        return;
      }

      await processImage(pickedImage);
    } catch (e) {
      Get.snackbar(
        'snackbar_messages.photo_error_title'.tr(),
        'snackbar_messages.photo_error_message'.tr(),
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    }
  }

  Future<void> processImage(XFile image) async {
    try {
      // Vérifier que le fichier source existe toujours
      final sourceFile = File(image.path);
      if (!await sourceFile.exists()) {
        if (kDebugMode) {
          print('❌ Fichier source introuvable: ${image.path}');
        }
        ErrorSnackbar.showValidationError(
          message: 'Fichier image source manquant',
        );
        return;
      }

      final result = await Get.to(() => ImageCropPage(
            imagePath: image.path,
            showEditOptions: false, // Aller directement à l'éditeur
          ));

      if (result != null && result is File) {
        // Vérifier que le fichier édité existe
        if (await result.exists()) {
          images.add(result);
          markChanged();
          _saveCurrentState();
          if (kDebugMode) {
            print('✅ Image éditée ajoutée: ${result.path}');
          }
        } else {
          if (kDebugMode) {
            print('❌ Fichier édité introuvable: ${result.path}');
          }
          // Fallback vers l'image originale si elle existe toujours
          final sourceFile = File(image.path);
          if (await sourceFile.exists()) {
            images.add(sourceFile);
            markChanged();
            _saveCurrentState();
            ErrorSnackbar.showWarning(
              message: 'Image éditée manquante, utilisation de l\'originale',
            );
          }
        }
      } else if (result == null) {
        // L'utilisateur a complètement annulé la sélection d'image
        if (kDebugMode) {
          print('ℹ️ Sélection d\'image annulée par l\'utilisateur');
        }
        // Ne rien faire - ne pas ajouter l'image
        return;
      } else {
        // L'utilisateur a annulé l'édition mais veut garder l'image originale
        final sourceFile = File(image.path);
        if (await sourceFile.exists()) {
          images.add(sourceFile);
          markChanged();
          _saveCurrentState();
          Get.snackbar(
            'common.info_title'.tr(),
            'image_processing.added_without_edit'.tr(),
            backgroundColor: Colors.orange,
            colorText: Colors.white,
            duration: const Duration(seconds: 2),
          );
        } else {
          ErrorSnackbar.showValidationError(
            message: 'Fichier image source manquant',
          );
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors de l\'édition: $e');
      }

      // Essayer d'ajouter l'image originale en cas d'échec de l'édition
      try {
        final sourceFile = File(image.path);
        if (await sourceFile.exists()) {
          images.add(sourceFile);
          markChanged();
          _saveCurrentState();

          ErrorSnackbar.showWarning(
            message: 'Erreur d\'édition, image originale utilisée',
            title: 'Édition échouée',
            duration: const Duration(seconds: 4),
          );
        } else {
          ErrorSnackbar.showValidationError(
            message: 'Fichier image source manquant',
          );
        }
      } catch (e2) {
        if (kDebugMode) {
          print('❌ Impossible d\'ajouter même l\'image originale: $e2');
        }

        ErrorSnackbar.show(
          error: NgomaException(
            message: 'Erreur de traitement de l\'image',
            code: ErrorCodes.unknownError,
            technicalMessage: e.toString(),
          ),
          title: 'Erreur image',
          onRetry: () => processImage(image),
        );
      }
    }
  }

  void deleteImage(int index) {
    images.removeAt(index);
    markChanged();
    _saveCurrentState();
  }

  void setPriceType(String type) {
    selectedPriceType.value = type;
    markChanged();
    _saveCurrentState();
  }

  void setHidePrice(bool? value) {
    hidePrice.value = value ?? false;
    markChanged();
    _saveCurrentState();
  }

  Future<void> loadUserSubscriptions() async {
    try {
      isLoadingSubscriptions.value = true;
      final userId = _tempStorage.getUserId();

      if (userId == null) {
        throw 'ID utilisateur non disponible';
      }

      final response = await _subscriptionProvider.getUserSubscriptions(userId);

      if (response.statusCode == 200 && response.body != null) {
        userSubscriptions.value = response.body!;
        hasMultipleSubscriptions.value = userSubscriptions.length > 1;

        final activeSubscriptions =
            userSubscriptions.where((sub) => sub.isActive).toList();

        if (activeSubscriptions.isNotEmpty) {
          final premiumSub =
              activeSubscriptions.firstWhereOrNull((sub) => !sub.isFreeTrial);
          selectedSubscription.value = premiumSub ?? activeSubscriptions.first;
        }

        if (kDebugMode) {
          print('✅ ${userSubscriptions.length} souscriptions chargées');
        }
      } else {
        // Créer une souscription fictive en cas d'erreur
        _createFallbackSubscription();
      }

      // 🆕 Marquer les subscriptions comme chargées
      subscriptionsLoaded.value = true;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Exception loadUserSubscriptions: $e');
      }
      _createFallbackSubscription();
      subscriptionsLoaded.value = true; // 🆕 Marquer même en cas d'erreur
    } finally {
      isLoadingSubscriptions.value = false;
    }
  }

// 🆕 Méthode helper pour créer une subscription de fallback
  void _createFallbackSubscription() {
    userSubscriptions.value = [
      Subscription(
        id: 0,
        isFreeTrial: true,
        isFreezed: false,
        isExpired: false,
        storageUsed: 0,
        storageAvailable: 0,
        productsCount: 0,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      )
    ];
    selectedSubscription.value = userSubscriptions.first;
  }

// Définir la souscription sélectionnée
  void setSelectedSubscription(Subscription subscription) {
    // Vérifier si on passe d'un abonnement premium à un abonnement gratuit
    final oldSubscription = selectedSubscription.value;
    final isNewSubscriptionFreeTrial = subscription.isFreeTrial;
    final currentImagesCount = images.length;

    // Si le nouvel abonnement est de type essai gratuit et qu'on a plus de 2 images
    if (isNewSubscriptionFreeTrial && currentImagesCount > 2) {
      Get.dialog(
        Dialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          backgroundColor: Colors.grey[900],
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.warning_amber_rounded,
                  color: Colors.amber,
                  size: 48,
                ),
                const SizedBox(height: 16),
                Text(
                  'subscription_dialog.attention_title'.tr(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'subscription_dialog.package_limit_message'.tr(),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    TextButton(
                      onPressed: () {
                        Get.back(); // Fermer la boîte de dialogue

                        // Annuler le changement d'abonnement
                        // selectedSubscription.value = oldSubscription;
                      },
                      child: Text(
                        'subscription_dialog.cancel_button'.tr(),
                        style: const TextStyle(color: Colors.grey),
                      ),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: ngoma.primaryColor,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () {
                        Get.back(); // Fermer la boîte de dialogue

                        // Conserver uniquement les 2 premières images
                        final imagesToKeep = images.take(2).toList();
                        images.clear();
                        images.addAll(imagesToKeep);

                        // Appliquer le changement d'abonnement
                        selectedSubscription.value = subscription;

                        Get.snackbar(
                          'subscription_dialog.images_adjusted_title'.tr(),
                          'subscription_dialog.images_limited_message'.tr(),
                          backgroundColor: Colors.amber,
                          colorText: Colors.black,
                          duration: const Duration(seconds: 3),
                        );
                      },
                      child: Text(
                        'subscription_dialog.reduce_button'.tr(),
                        style: const TextStyle(color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
      // Ne pas mettre à jour selectedSubscription.value immédiatement
      // Il sera mis à jour après la confirmation de l'utilisateur
      return;
    }

    // Pour tous les autres cas, mettre à jour normalement
    selectedSubscription.value = subscription;
    markChanged();
    _saveCurrentState();
  }

  // Naviguer vers la page des abonnements
  void navigateToSubscriptions() {
    Get.toNamed(Routes.PRICELIST, arguments: {'section': 'storage'});
  }

  // Configurer un timer pour sauvegarder automatiquement
  void _setupAutoSave() {
    _autoSaveTimer = Timer.periodic(const Duration(minutes: 2), (_) {
      // Sauvegarder seulement s'il y a eu des modifications ET qu'on n'est pas en train de publier
      if (hasChanges.value && !isSubmitting.value) {
        saveDraft();
        hasChanges.value = false; // Réinitialiser après sauvegarde
      }
    });
  }

// Marquer qu'il y a eu des modifications
  void markChanged() {
    hasChanges.value = true;
  }

  void loadDraft() {
    try {
      // 🆕 Vérifier que toutes les données sont chargées
      if (!isDataLoaded.value) {
        if (kDebugMode) {
          print(
              '⏳ Données pas encore chargées, report du chargement de brouillon');
        }
        return;
      }

      final draft = _tempStorage.getProductDraft();
      if (draft == null) {
        if (kDebugMode) {
          print('ℹ️ Aucun brouillon trouvé');
        }
        return;
      }

      // 🆕 Vérifier la validité du brouillon
      if (!_isDraftValid(draft)) {
        if (kDebugMode) {
          print('⚠️ Brouillon invalide, suppression');
        }
        _tempStorage.deleteProductDraft();
        return;
      }

      // 🆕 Afficher le dialogue seulement quand on est sûr que tout est prêt
      _showDraftDialog(draft);
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors du chargement du brouillon: $e');
      }
      // En cas d'erreur, supprimer le brouillon corrompu
      _tempStorage.deleteProductDraft();
    }
  }

  void _showDraftDialog(Map<String, dynamic> draft) {
    // Informations sur le brouillon pour l'utilisateur
    final draftName = draft['name'] ?? 'Article sans nom';
    final draftDate = draft['timestamp'] != null
        ? DateTime.parse(draft['timestamp'])
        : DateTime.now();

    final timeAgo = _getTimeAgo(draftDate);

    // 🆕 Obtenir les dimensions d'écran
    final context = Get.context!;
    final screenSize = MediaQuery.of(context).size;
    final isTablet = screenSize.width > 600;
    final isLandscape = screenSize.width > screenSize.height;
    final isSmallScreen = screenSize.height < 600;

    Get.dialog(
      Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        backgroundColor: Colors.transparent,
        child: Container(
          constraints: BoxConstraints(
            maxWidth: isTablet ? 450 : screenSize.width * 0.9,
            maxHeight: isSmallScreen
                ? screenSize.height * 0.8
                : screenSize.height * 0.7,
          ),
          margin: EdgeInsets.symmetric(
            horizontal: isTablet ? 40 : 16,
            vertical: isLandscape ? 10 : 20,
          ),
          padding: EdgeInsets.all(isTablet ? 28 : 20),
          decoration: BoxDecoration(
            color: Colors.grey[900],
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.4),
                blurRadius: 15,
                spreadRadius: 3,
              ),
            ],
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // 🆕 Icône adaptive
                Icon(
                  Icons.file_present_rounded,
                  color: Colors.amber,
                  size: isTablet ? 64 : 48,
                ),
                SizedBox(height: isTablet ? 20 : 16),

                // 🆕 Titre
                Text(
                  'post_view.draft_restore_title'.tr(),
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: isTablet ? 24 : 20,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: isTablet ? 16 : 12),

                // 🆕 Informations sur le brouillon avec design amélioré
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(isTablet ? 16 : 12),
                  decoration: BoxDecoration(
                    color: Colors.grey[800],
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Colors.amber.withValues(alpha: 0.3),
                      width: 1,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.article_outlined,
                            color: Colors.amber,
                            size: isTablet ? 20 : 18,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'Article:',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.8),
                              fontSize: isTablet ? 14 : 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 4),
                      Text(
                        draftName,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: isTablet ? 18 : 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      SizedBox(height: isTablet ? 12 : 8),
                      Row(
                        children: [
                          Icon(
                            Icons.access_time,
                            color: Colors.grey[400],
                            size: isTablet ? 18 : 16,
                          ),
                          SizedBox(width: 6),
                          Text(
                            '${'draft_dialog.saved_label'.tr()} $timeAgo',
                            style: TextStyle(
                              color: Colors.grey[400],
                              fontSize: isTablet ? 14 : 12,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                SizedBox(height: isTablet ? 20 : 16),

                // 🆕 Question
                Text(
                  'draft_dialog.resume_question'.tr(),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: isTablet ? 18 : 16,
                    height: 1.4,
                  ),
                ),
                SizedBox(height: isTablet ? 28 : 24),

                // 🆕 Boutons adaptatifs
                if (isLandscape && !isTablet)
                  // Layout horizontal pour mobile en landscape
                  Row(
                    children: [
                      Expanded(
                        child: _buildDraftDialogButton(
                          'post_view.draft_restore_delete'.tr(),
                          Icons.delete_outline,
                          false,
                          () {
                            Get.back();
                            _tempStorage.deleteProductDraft();
                            Get.snackbar(
                              'draft.draft_deleted'.tr(),
                              'post_view.draft_save_discard'.tr(),
                              backgroundColor: Colors.grey[700],
                              colorText: Colors.white,
                            );
                          },
                          isTablet: false,
                        ),
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: _buildDraftDialogButton(
                          'post_view.draft_restore_restore'.tr(),
                          Icons.play_arrow,
                          true,
                          () {
                            Get.back();
                            _restoreDraft(draft);
                          },
                          isTablet: false,
                        ),
                      ),
                    ],
                  )
                else
                  // Layout vertical pour portrait et tablette
                  Column(
                    children: [
                      _buildDraftDialogButton(
                        'post_view.draft_restore_restore'.tr(),
                        Icons.play_arrow,
                        true,
                        () {
                          Get.back();
                          _restoreDraft(draft);
                        },
                        isTablet: isTablet,
                      ),
                      SizedBox(height: isTablet ? 14 : 12),
                      _buildDraftDialogButton(
                        'post_view.draft_restore_delete'.tr(),
                        Icons.delete_outline,
                        false,
                        () {
                          Get.back();
                          _tempStorage.deleteProductDraft();
                          Get.snackbar(
                            'draft.draft_deleted'.tr(),
                            'post_view.draft_save_discard'.tr(),
                            backgroundColor: Colors.grey[700],
                            colorText: Colors.white,
                            duration: const Duration(seconds: 3),
                          );
                        },
                        isTablet: isTablet,
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
      barrierDismissible: false, // Forcer le choix
    );
  }

  Widget _buildDraftDialogButton(
    String text,
    IconData icon,
    bool isPrimary,
    VoidCallback onPressed, {
    required bool isTablet,
  }) {
    final buttonHeight = isTablet ? 56.0 : 50.0;
    final fontSize = isTablet ? 16.0 : 15.0;
    final iconSize = isTablet ? 22.0 : 20.0;

    if (isPrimary) {
      return SizedBox(
        width: double.infinity,
        height: buttonHeight,
        child: ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: ngoma.primaryColor,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            elevation: 3,
          ),
          onPressed: onPressed,
          icon: Icon(icon, color: Colors.white, size: iconSize),
          label: Text(
            text,
            style: TextStyle(
              color: Colors.white,
              fontSize: fontSize,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      );
    } else {
      return SizedBox(
        width: double.infinity,
        height: buttonHeight,
        child: TextButton.icon(
          style: TextButton.styleFrom(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: Colors.grey.withValues(alpha: 0.4)),
            ),
          ),
          onPressed: onPressed,
          icon: Icon(icon, color: Colors.grey, size: iconSize),
          label: Text(
            text,
            style: TextStyle(
              color: Colors.grey,
              fontSize: fontSize,
            ),
          ),
        ),
      );
    }
  }

  String _getTimeAgo(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inDays > 0) {
      return 'il y a ${difference.inDays} jour${difference.inDays > 1 ? 's' : ''}';
    } else if (difference.inHours > 0) {
      return 'il y a ${difference.inHours} heure${difference.inHours > 1 ? 's' : ''}';
    } else if (difference.inMinutes > 0) {
      return 'il y a ${difference.inMinutes} minute${difference.inMinutes > 1 ? 's' : ''}';
    } else {
      return 'à l\'instant';
    }
  }

  bool _isDraftValid(Map<String, dynamic> draft) {
    // Vérifications de base
    if (draft.isEmpty) return false;

    // Doit avoir au moins un nom ou une description
    final hasName =
        draft['name'] != null && draft['name'].toString().isNotEmpty;
    final hasDescription = draft['description'] != null &&
        draft['description'].toString().isNotEmpty;
    final hasImages =
        draft['imagePaths'] != null && (draft['imagePaths'] as List).isNotEmpty;

    return hasName || hasDescription || hasImages;
  }

  void _restoreDraft(Map<String, dynamic> draft) {
    try {
      if (kDebugMode) {
        print('🔄 Début de la restauration du brouillon...');
        print('📊 Version du brouillon: ${draft['version'] ?? 'legacy'}');
      }

      // ✅ 1. RESTAURER LES CHAMPS TEXTUELS
      _restoreTextFields(draft);

      // ✅ 2. RESTAURER LES OPTIONS DE PRIX
      _restorePriceOptions(draft);

      // ✅ 3. RESTAURER LES IMAGES
      _restoreImages(draft);

      // ✅ 4. RESTAURER LES CATÉGORIES (avec vérification)
      _restoreCategories(draft);

      // ✅ 5. RESTAURER LA LOCALISATION (avec vérification)
      _restoreLocation(draft);

      // ✅ 6. RESTAURER L'ABONNEMENT (avec vérification)
      _restoreSubscription(draft);

      // ✅ 7. FINALISER
      draftLoaded.value = true;
      hasChanges.value = false;

      Get.snackbar(
        'draft.draft_loaded'.tr(),
        'draft.article_restored_success'.tr(),
        backgroundColor: Colors.green,
        colorText: Colors.white,
        icon: const Icon(Icons.check_circle, color: Colors.white),
      );

      if (kDebugMode) {
        print('✅ Restauration du brouillon terminée avec succès');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors de la restauration du brouillon: $e');
      }

      Get.snackbar(
        'post_view.error_draft_save'.tr(),
        'draft.draft_partial_restore'.tr(),
        backgroundColor: Colors.orange,
        colorText: Colors.white,
        icon: const Icon(Icons.warning, color: Colors.white),
      );
    }
  }

  void _restoreTextFields(Map<String, dynamic> draft) {
    // Restaurer les champs textuels dans les controllers
    itemName = draft['name'] ?? '';
    description = draft['description'] ?? '';

    // 🆕 Mettre à jour les controllers persistants
    nameController.text = itemName;
    descriptionController.text = description;

    if (kDebugMode) {
      print(
          '✅ Champs textuels restaurés: "$itemName", description: ${description.length} chars');
    }
  }

  void _restorePriceOptions(Map<String, dynamic> draft) {
    // Restaurer le prix et les options
    price = double.tryParse(draft['price']?.toString() ?? '0') ?? 0.0;
    hidePrice.value = draft['hidePrice'] == true;

    // 🆕 Restaurer le type de prix sélectionné
    if (draft.containsKey('selectedPriceType')) {
      selectedPriceType.value = draft['selectedPriceType'] ?? 'unspecified';
    }

    // Mettre à jour le controller de prix
    priceController.text = price > 0 ? price.toString() : '';

    if (kDebugMode) {
      print(
          '✅ Prix restauré: $price CFA, hidePrice: ${hidePrice.value}, type: ${selectedPriceType.value}');
    }
  }

  void _restoreImages(Map<String, dynamic> draft) {
    if (draft['imagePaths'] != null) {
      List<String> imagePaths = List<String>.from(draft['imagePaths']);
      images.clear(); // Vider la liste d'abord

      int restoredCount = 0;
      for (var path in imagePaths) {
        final file = File(path);
        if (file.existsSync()) {
          images.add(file);
          restoredCount++;
        } else {
          if (kDebugMode) {
            print('⚠️ Image non trouvée: $path');
          }
        }
      }

      if (kDebugMode) {
        print('✅ Images restaurées: $restoredCount/${imagePaths.length}');
      }
    }
  }

  void _restoreCategories(Map<String, dynamic> draft) {
    final catId = draft['categoryId'];
    final subCatId = draft['subcategoryId'];

    if (catId != null) {
      // Chercher la catégorie
      final foundCategory = categories.firstWhereOrNull((c) => c.id == catId);

      if (foundCategory != null) {
        category.value = foundCategory;

        if (kDebugMode) {
          print('✅ Catégorie restaurée: ${foundCategory.name} (ID: $catId)');
        }

        // Maintenant charger les sous-catégories pour cette catégorie
        if (subCatId != null) {
          _loadSubcategoriesAndSelect(foundCategory, subCatId);
        } else {
          // Juste charger les sous-catégories sans en sélectionner
          setCategory(foundCategory);
        }
      } else {
        if (kDebugMode) {
          print(
              '⚠️ Catégorie non trouvée: ID $catId (${draft['categoryName'] ?? 'N/A'})');
        }
      }
    }
  }

  Future<void> _loadSubcategoriesAndSelect(
      cat.Category parentCategory, int subCatId) async {
    try {
      // Utiliser la méthode existante pour charger les sous-catégories
      await setCategory(parentCategory);

      // Attendre un peu que les sous-catégories soient chargées
      await Future.delayed(const Duration(milliseconds: 200));

      // Chercher la sous-catégorie
      final foundSubcategory =
          subcategories.firstWhereOrNull((s) => s.id == subCatId);

      if (foundSubcategory != null) {
        subCategory.value = foundSubcategory;
        if (kDebugMode) {
          print(
              '✅ Sous-catégorie restaurée: ${foundSubcategory.name} (ID: $subCatId)');
        }
      } else {
        if (kDebugMode) {
          print('⚠️ Sous-catégorie non trouvée: ID $subCatId');
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors de la restauration des sous-catégories: $e');
      }
    }
  }

  void _restoreLocation(Map<String, dynamic> draft) {
    final locId = draft['locationId'];

    if (locId != null) {
      final foundLocation = locations.firstWhereOrNull((l) => l.id == locId);

      if (foundLocation != null) {
        setLocation(foundLocation);
        if (kDebugMode) {
          print('✅ Localisation restaurée: ${foundLocation.name} (ID: $locId)');
        }
      } else {
        if (kDebugMode) {
          print(
              '⚠️ Localisation non trouvée: ID $locId (${draft['locationName'] ?? 'N/A'})');
        }
      }
    }
  }

  void _restoreSubscription(Map<String, dynamic> draft) {
    final subId = draft['subscriptionId'];

    if (subId != null) {
      final foundSubscription =
          userSubscriptions.firstWhereOrNull((s) => s.id == subId);

      if (foundSubscription != null) {
        selectedSubscription.value = foundSubscription;
        if (kDebugMode) {
          print(
              '✅ Abonnement restauré: ID $subId, isFreeTrial: ${foundSubscription.isFreeTrial}');
        }
      } else {
        if (kDebugMode) {
          print('⚠️ Abonnement non trouvé: ID $subId');
        }
        // Fallback vers le premier abonnement disponible
        if (userSubscriptions.isNotEmpty) {
          selectedSubscription.value = userSubscriptions.first;
          if (kDebugMode) {
            print('🔄 Fallback vers le premier abonnement disponible');
          }
        }
      }
    }
  }

// Sauvegarder le brouillon - VERSION AMÉLIORÉE
  void saveDraft() {
    // Ne pas sauvegarder s'il n'y a pas de données saisies
    if (itemName.isEmpty && description.isEmpty && images.isEmpty) {
      return;
    }

    try {
      final draftData = {
        // ✅ Champs textuels de base
        'name': itemName,
        'description': description,

        // ✅ Prix et options de prix
        'price': price,
        'hidePrice': hidePrice.value,
        'selectedPriceType': selectedPriceType.value, // 🆕 AJOUTÉ

        // ✅ Images
        'imagePaths': images.map((file) => file.path).toList(),

        // ✅ Catégories avec validation
        'categoryId': category.value?.id,
        'categoryName': category.value?.name, // 🆕 Pour debug
        'subcategoryId': subCategory.value?.id,
        'subcategoryName': subCategory.value?.name, // 🆕 Pour debug

        // ✅ Localisation avec validation
        'locationId': selectedLocation.value?.id,
        'locationName': selectedLocation.value?.name, // 🆕 Pour debug

        // ✅ Abonnement avec validation
        'subscriptionId': selectedSubscription.value?.id,
        'subscriptionType':
            selectedSubscription.value?.isFreeTrial, // 🆕 Pour debug

        // ✅ Métadonnées
        'timestamp': DateTime.now().toIso8601String(),
        'version': '2.0', // 🆕 Pour gérer les versions futures
      };

      _tempStorage.saveProductDraft(draftData);
      if (kDebugMode) {
        print('✅ Brouillon sauvegardé (v2.0): $itemName');
        print('📊 Données sauvegardées: ${draftData.keys.join(', ')}');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors de la sauvegarde du brouillon: $e');
      }
    }
  }

  /// Restaure l'état si l'utilisateur revient d'un changement d'application récent
  void _restoreStateIfNeeded() {
    try {
      if (_lifecycleService.hasRecentlySwitchedApps) {
        // Restaurer le nom du produit
        final savedName = _lifecycleService.getState<String>('post_name');
        if (savedName != null && savedName.isNotEmpty) {
          itemName = savedName;
          nameController.text = savedName;
        }

        // Restaurer la description
        final savedDescription =
            _lifecycleService.getState<String>('post_description');
        if (savedDescription != null && savedDescription.isNotEmpty) {
          description = savedDescription;
          descriptionController.text = savedDescription;
        }

        // Restaurer le prix
        final savedPrice = _lifecycleService.getState<double>('post_price');
        if (savedPrice != null && savedPrice > 0) {
          price = savedPrice;
          priceController.text = savedPrice.toString();
        }

        // Restaurer les images
        final savedImagePaths =
            _lifecycleService.getState<List<String>>('post_images');
        if (savedImagePaths != null && savedImagePaths.isNotEmpty) {
          images.clear();
          for (final imagePath in savedImagePaths) {
            final file = File(imagePath);
            if (file.existsSync()) {
              images.add(file);
            }
          }
        }

        // Restaurer la catégorie sélectionnée
        final savedCategoryId =
            _lifecycleService.getState<int>('post_category_id');
        if (savedCategoryId != null) {
          // Attendre que les catégories soient chargées
          Timer.periodic(const Duration(milliseconds: 100), (timer) {
            if (categories.isNotEmpty) {
              final foundCategory =
                  categories.firstWhereOrNull((c) => c.id == savedCategoryId);
              if (foundCategory != null) {
                category.value = foundCategory;
                setCategory(foundCategory);
              }
              timer.cancel();
            }
          });
        }

        // Restaurer la sous-catégorie sélectionnée
        final savedSubcategoryId =
            _lifecycleService.getState<int>('post_subcategory_id');
        if (savedSubcategoryId != null) {
          // Attendre que les sous-catégories soient chargées
          Timer.periodic(const Duration(milliseconds: 100), (timer) {
            if (subcategories.isNotEmpty) {
              final foundSubcategory = subcategories
                  .firstWhereOrNull((s) => s.id == savedSubcategoryId);
              if (foundSubcategory != null) {
                subCategory.value = foundSubcategory;
              }
              timer.cancel();
            }
          });
        }

        // Restaurer la localisation sélectionnée
        final savedLocationId =
            _lifecycleService.getState<int>('post_location_id');
        if (savedLocationId != null) {
          // Attendre que les localisations soient chargées
          Timer.periodic(const Duration(milliseconds: 100), (timer) {
            if (locations.isNotEmpty) {
              final foundLocation =
                  locations.firstWhereOrNull((l) => l.id == savedLocationId);
              if (foundLocation != null) {
                setLocation(foundLocation);
              }
              timer.cancel();
            }
          });
        }

        // Restaurer les conditions du produit
        final savedPriceType =
            _lifecycleService.getState<String>('post_price_type');
        if (savedPriceType != null) {
          selectedPriceType.value = savedPriceType;
        }

        final savedHidePrice =
            _lifecycleService.getState<bool>('post_hide_price');
        if (savedHidePrice != null) {
          hidePrice.value = savedHidePrice;
        }

        if (kDebugMode) {
          print('✅ État du post restauré depuis AppLifecycleService');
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
      _lifecycleService.saveState('post_name', itemName);
      _lifecycleService.saveState('post_description', description);
      _lifecycleService.saveState('post_price', price);

      // Sauvegarder les chemins des images
      final imagePaths = images.map((file) => file.path).toList();
      _lifecycleService.saveState('post_images', imagePaths);

      // Sauvegarder les sélections
      if (category.value != null) {
        _lifecycleService.saveState('post_category_id', category.value!.id);
      }
      if (subCategory.value != null) {
        _lifecycleService.saveState(
            'post_subcategory_id', subCategory.value!.id);
      }
      if (selectedLocation.value != null) {
        _lifecycleService.saveState(
            'post_location_id', selectedLocation.value!.id);
      }

      // Sauvegarder les conditions du produit
      _lifecycleService.saveState('post_price_type', selectedPriceType.value);
      _lifecycleService.saveState('post_hide_price', hidePrice.value);

      if (kDebugMode) {
        print('💾 État actuel sauvegardé dans AppLifecycleService');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors de la sauvegarde de l\'état: $e');
      }
    }
  }

  @override
  void onClose() {
    // Marquer comme disposé
    _isDisposed = true;

    // Nettoyer les listeners
    nameController.removeListener(_saveCurrentState);
    descriptionController.removeListener(_saveCurrentState);
    priceController.removeListener(_saveCurrentState);

    // 🆕 Nettoyer les controllers
    nameController.dispose();
    descriptionController.dispose();
    priceController.dispose();
    _autoSaveTimer?.cancel();
    scrollController.dispose();
    super.onClose();
  }
}
