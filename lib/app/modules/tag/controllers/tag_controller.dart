// tag_controller.dart - Version corrigée avec synchronisation améliorée
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:flutter/material.dart';
import 'package:eachat/app/data/provider/category_provider.dart';
import 'package:eachat/app/data/services/category_service.dart';
import 'package:eachat/app/data/services/event_bus_service.dart';
import 'package:eachat/app/data/services/user_preference_service.dart';
import 'package:eachat/app/data/storage/temp_storage_service.dart';
import 'package:eachat/app/data/services/localization_service.dart';
import 'package:eachat/app/utils/theme/app_theme_system.dart';
import 'package:eachat/app/routes/app_pages.dart';
import 'package:eachat/app/data/models/ngoma_category.dart' as cat;
import 'package:eachat/app/data/models/ngoma_subcategory.dart' as sub;

class TagController extends GetxController {
  final RxBool isLoading = true.obs;
  final RxBool isSaving = false.obs;
  final RxMap<int, Set<int>> selectedSubcategoriesMap = <int, Set<int>>{}.obs;
  final Rx<int?> expandedCategoryId = Rx<int?>(null);

  final CategoryProvider _categoryProvider = Get.find();
  final TempStorageService _tempStorage = Get.find();
  final CategoryService _categoryService = Get.find();
  final LocalizationService _localizationService = Get.find();
  late final UserPreferenceService _preferenceService;

  final RxList<cat.Category> parentCategories = <cat.Category>[].obs;
  final RxList<sub.Subcategory> allSubcategories = <sub.Subcategory>[].obs;

  final RxBool hasError = false.obs;

  @override
  void onInit() {
    super.onInit();

    // Écouter les changements de langue pour recharger les catégories
    // Utiliser debounce pour éviter les appels multiples rapides
    debounce(_localizationService.currentLanguage, (String language) {
      if (kDebugMode) {
        print(
            '🌍 TagController: Changement de langue détecté vers $language - Rechargement des catégories');
      }
      initializeData();
    }, time: const Duration(milliseconds: 500));

    // Initialiser EventBusService s'il n'est pas déjà enregistré
    if (!Get.isRegistered<EventBusService>()) {
      Get.put(EventBusService(), permanent: true);
    }

    // Écouter les événements de suppression de catégorie
    final eventBus = Get.find<EventBusService>();
    eventBus.onCategoryRemoved.listen((categoryId) {
      if (categoryId != null) {
        if (kDebugMode) {
          print(
              '🔔 TagController: Événement de suppression reçu pour catégorie $categoryId');
        }

        // Supprimer la catégorie des sélections
        if (selectedSubcategoriesMap.containsKey(categoryId)) {
          selectedSubcategoriesMap.remove(categoryId);
          selectedSubcategoriesMap.refresh();

          // Si c'était la catégorie étendue, fermer l'expansion
          if (expandedCategoryId.value == categoryId) {
            expandedCategoryId.value = null;
          }

          if (kDebugMode) {
            print('✅ TagController: Catégorie $categoryId désélectionnée');
          }
        }
      }
    });

    // Reste du code existant...
    _preferenceService = Get.find<UserPreferenceService>();
    initializeData();
  }

  Future<void> initializeData() async {
    try {
      isLoading.value = true;
      hasError.value = false;

      // Appel API simple
      final result = await _categoryService.getCategoriesHierarchy();

      // Extraire les catégories et sous-catégories
      parentCategories.value = result['categories'] ?? [];
      allSubcategories.value = result['subcategories'] ?? [];

      if (kDebugMode) {
        print('📋 ${parentCategories.length} catégories principales chargées');
        print('📋 ${allSubcategories.length} sous-catégories chargées');
      }

      // Vérifier si on a bien récupéré des données
      if (parentCategories.isEmpty) {
        if (kDebugMode) {
          print('⚠️ Aucune catégorie reçue de l\'API');
        }
        hasError.value = true;
        return;
      }

      // Initialiser la map des sélections pour toutes les catégories parentes
      selectedSubcategoriesMap.clear();
      for (var category in parentCategories) {
        selectedSubcategoriesMap[category.id] = <int>{};
      }

      // Charger les préférences existantes
      await loadExistingPreferences();
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors du chargement des catégories: $e');
      }
      hasError.value = true;
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> reloadData() async {
    await initializeData();
  }

  /// Charge les préférences existantes avec priorité BD > LocalStorage
  Future<void> loadExistingPreferences() async {
    try {
      if (kDebugMode) {
        print('🔄 Chargement des préférences existantes...');
      }

      Map<int, Set<int>> loadedPreferences = {};

      // Essayer de charger depuis la BD si connecté
      if (_tempStorage.isUserLoggedIn()) {
        try {
          final preferencesData = await _preferenceService.getUserPreferences();
          loadedPreferences =
              _preferenceService.parsePreferencesData(preferencesData);

          if (kDebugMode) {
            print('✅ Préférences chargées depuis la BD: $loadedPreferences');
          }

          // Sauvegarder en local pour cohérence
          await _savePreferencesToLocal(loadedPreferences);
        } catch (e) {
          if (kDebugMode) {
            print('⚠️ Erreur chargement BD, fallback vers LocalStorage: $e');
          }
          loadedPreferences = _loadPreferencesFromLocal();
        }
      } else {
        // Charger depuis LocalStorage si pas connecté
        loadedPreferences = _loadPreferencesFromLocal();
        if (kDebugMode) {
          print(
              '📱 Préférences chargées depuis LocalStorage: $loadedPreferences');
        }
      }

      // Appliquer les préférences chargées
      _applyLoadedPreferences(loadedPreferences);
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors du chargement des préférences: $e');
      }
    }
  }

  /// Charge les préférences depuis le LocalStorage
  Map<int, Set<int>> _loadPreferencesFromLocal() {
    Map<int, Set<int>> preferences = {};

    try {
      final savedSubcategories = _tempStorage.getUserSubcategories();

      if (savedSubcategories != null && savedSubcategories.isNotEmpty) {
        for (var subcategory in savedSubcategories) {
          int parentCategoryId = subcategory.parentId;

          if (!preferences.containsKey(parentCategoryId)) {
            preferences[parentCategoryId] = <int>{};
          }
          preferences[parentCategoryId]!.add(subcategory.id);
        }

        if (kDebugMode) {
          print(
              '📱 ${savedSubcategories.length} sous-catégories chargées du LocalStorage');
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur chargement LocalStorage: $e');
      }
    }

    return preferences;
  }

// Dans tag_controller.dart - Modifier _applyLoadedPreferences
  void _applyLoadedPreferences(Map<int, Set<int>> preferences) {
    selectedSubcategoriesMap.clear();

    // Initialiser toutes les catégories avec des ensembles vides
    for (var category in parentCategories) {
      selectedSubcategoriesMap[category.id] = <int>{};
    }

    // Appliquer les préférences chargées, mais uniquement pour les catégories existantes
    preferences.forEach((categoryId, subcategoryIds) {
      // Vérifier si la catégorie existe toujours
      if (parentCategories.any((cat) => cat.id == categoryId)) {
        selectedSubcategoriesMap[categoryId] = subcategoryIds;
      } else {
        if (kDebugMode) {
          print(
              '⚠️ Catégorie $categoryId n\'existe plus, ignorée dans les préférences');
        }
      }
    });

    selectedSubcategoriesMap.refresh();

    if (kDebugMode) {
      print('✅ Préférences appliquées: $selectedSubcategoriesMap');
    }
  }

  List<sub.Subcategory> getSubcategoriesForCategory(int categoryId) {
    // Rechercher d'abord dans parentCategories
    final category = parentCategories.firstWhere((cat) => cat.id == categoryId,
        orElse: () => cat.Category(id: 0, name: ''));

    // Si la catégorie existe et a des sous-catégories intégrées
    if (category.id != 0 && category.subcategories.isNotEmpty) {
      return category.subcategories;
    }

    // Sinon, filtrer à partir de toutes les sous-catégories
    return allSubcategories
        .where((subcat) => subcat.parentId == categoryId)
        .toList();
  }

  void toggleSubcategorySelection(int categoryId, int subcategoryId) {
    if (kDebugMode) {
      print('🔄 Toggle sous-catégorie $subcategoryId de catégorie $categoryId');
    }

    if (!selectedSubcategoriesMap.containsKey(categoryId)) {
      selectedSubcategoriesMap[categoryId] = <int>{};
    }

    if (selectedSubcategoriesMap[categoryId]!.contains(subcategoryId)) {
      selectedSubcategoriesMap[categoryId]!.remove(subcategoryId);
      if (kDebugMode) {
        print(
            '➖ Sous-catégorie $subcategoryId retirée de la catégorie $categoryId');
      }
    } else {
      selectedSubcategoriesMap[categoryId]!.add(subcategoryId);
      if (kDebugMode) {
        print(
            '➕ Sous-catégorie $subcategoryId ajoutée à la catégorie $categoryId');
      }
    }
    selectedSubcategoriesMap.refresh();

    // Save immediately to localStorage so data is available when returning to HomeView
    _savePreferencesToLocal(selectedSubcategoriesMap).then((_) {
      if (kDebugMode) {
        print('💾 Preferences saved immediately after selection');
      }
    }).catchError((e) {
      if (kDebugMode) {
        print('❌ Error saving preferences: $e');
      }
    });
  }

// Dans tag_controller.dart
  Future<bool> savePreferences() async {
    try {
      isSaving.value = true;

      if (kDebugMode) {
        print('💾 Début sauvegarde des préférences...');
      }

      // Toujours sauvegarder en local
      await _savePreferencesToLocal(selectedSubcategoriesMap);

      // Sauvegarder en BD si connecté
      if (_tempStorage.isUserLoggedIn()) {
        try {
          await _preferenceService
              .updateUserPreferences(selectedSubcategoriesMap);
          if (kDebugMode) {
            print('✅ Préférences sauvegardées en BD avec succès');
          }
        } catch (e) {
          if (kDebugMode) {
            print(
                '⚠️ Erreur sauvegarde BD, données restent en localStorage: $e');
          }
        }
      }

      // Notifier via EventBus AVANT de retourner true
      if (Get.isRegistered<EventBusService>()) {
        final eventBus = Get.find<EventBusService>();
        eventBus.emitCategoriesUpdated();

        // Petit délai pour s'assurer que l'événement est bien propagé
        await Future.delayed(const Duration(milliseconds: 50));

        if (kDebugMode) {
          print('📢 EventBus: Événement categoriesUpdated émis avec succès');
        }
      }

      return true;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors de la sauvegarde des préférences: $e');
      }
      Get.snackbar(
        _localizationService.tr('tag_error_title'),
        _localizationService.tr('tag_save_error'),
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
      return false;
    } finally {
      isSaving.value = false;
    }
  }

  /// Sauvegarde en LocalStorage avec conversion des données
  Future<void> _savePreferencesToLocal(Map<int, Set<int>> preferences) async {
    try {
      final List<sub.Subcategory> selectedSubcategories = [];
      final Set<cat.Category> selectedCategories = {};

      preferences.forEach((categoryId, subcategoryIds) {
        if (subcategoryIds.isNotEmpty) {
          // Trouver la catégorie parente
          final parentCategory = parentCategories.firstWhere(
              (cat) => cat.id == categoryId,
              orElse: () =>
                  cat.Category(id: categoryId, name: "Catégorie inconnue"));

          selectedCategories.add(parentCategory);

          // Ajouter chaque sous-catégorie
          for (var subcategoryId in subcategoryIds) {
            final subcategory = getSubcategoriesForCategory(categoryId)
                .firstWhere((sub) => sub.id == subcategoryId,
                    orElse: () => sub.Subcategory(
                        id: subcategoryId,
                        name: "Sous-catégorie inconnue",
                        parentId: categoryId));

            selectedSubcategories.add(subcategory);
          }
        }
      });

      // Sauvegarder en LocalStorage
      await _tempStorage.saveUserCategories(selectedCategories.toList());
      await _tempStorage.saveUserSubcategories(selectedSubcategories);

      if (kDebugMode) {
        print(
            '💾 LocalStorage: ${selectedCategories.length} catégories, ${selectedSubcategories.length} sous-catégories');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur sauvegarde LocalStorage: $e');
      }
      rethrow;
    }
  }

  void onContinue() {
    if (isSaving.value) return; // Empêcher les double clics

    final context = Get.context!;
    final deviceType = AppThemeSystem.getDeviceType(context);
    final isLargeTablet = deviceType == DeviceType.largeTablet ||
        deviceType == DeviceType.iPadPro13;

    Get.dialog(
      AlertDialog(
        backgroundColor: AppThemeSystem.getSurfaceColor(context),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(
            isLargeTablet ? 24 : 20,
          ),
          side: BorderSide(
            color: AppThemeSystem.primaryColor.withValues(alpha: 0.2),
            width: isLargeTablet ? 1.5 : 1,
          ),
        ),
        contentPadding: EdgeInsets.all(
          isLargeTablet ? 28 : 24,
        ),
        title: Padding(
          padding: EdgeInsets.only(
            top: isLargeTablet ? 8 : 0,
          ),
          child: Text(
            _localizationService.tr('tag_dialog_title'),
            style: TextStyle(
              color: AppThemeSystem.getPrimaryTextColor(context),
              fontSize: isLargeTablet ? 28 : 20,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        content: Container(
          constraints: BoxConstraints(
            maxWidth: isLargeTablet ? 500 : 400,
          ),
          child: Text(
            _localizationService.tr('tag_dialog_message'),
            style: TextStyle(
              color: AppThemeSystem.getSecondaryTextColor(context),
              fontSize: isLargeTablet ? 20 : 16,
              height: 1.5,
            ),
          ),
        ),
        actionsPadding: EdgeInsets.symmetric(
          horizontal: isLargeTablet ? 24 : 20,
          vertical: isLargeTablet ? 16 : 12,
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            style: TextButton.styleFrom(
              padding: EdgeInsets.symmetric(
                horizontal: isLargeTablet ? 20 : 16,
                vertical: isLargeTablet ? 12 : 10,
              ),
            ),
            child: Text(
              _localizationService.tr('tag_dialog_no'),
              style: TextStyle(
                color: AppThemeSystem.getSecondaryTextColor(context),
                fontSize: isLargeTablet ? 20 : 16,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Obx(() => TextButton(
                onPressed: isSaving.value
                    ? null
                    : () async {
                        // Essayer de sauvegarder et vérifier le résultat
                        final success = await savePreferences();
                        Get.back(); // Fermer le dialog

                        if (success) {
                          if (kDebugMode) {
                            print(
                                '✅ Préférences sauvegardées avec succès, redirection vers la page principale');
                          }
                          // Rediriger vers la page principale
                          Get.offAllNamed(Routes.MAIN);
                        }
                      },
                style: TextButton.styleFrom(
                  padding: EdgeInsets.symmetric(
                    horizontal: isLargeTablet ? 20 : 16,
                    vertical: isLargeTablet ? 12 : 10,
                  ),
                  backgroundColor: isSaving.value
                      ? AppThemeSystem.primaryColor.withValues(alpha: 0.1)
                      : AppThemeSystem.primaryColor.withValues(alpha: 0.15),
                ),
                child: isSaving.value
                    ? SizedBox(
                        width: isLargeTablet ? 24 : 20,
                        height: isLargeTablet ? 24 : 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(
                              AppThemeSystem.primaryColor),
                        ),
                      )
                    : Text(
                        _localizationService.tr('tag_dialog_yes'),
                        style: TextStyle(
                          color: AppThemeSystem.primaryColor,
                          fontSize: isLargeTablet ? 20 : 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
              )),
        ],
      ),
    );
  }

  void toggleExpansion(int categoryId) {
    expandedCategoryId.value =
        expandedCategoryId.value == categoryId ? null : categoryId;
  }

  // Getters pour les traductions
  String get preferencesTitle =>
      _localizationService.tr('tag_preferences_title');
  String get continueText => _localizationService.tr('tag_continue');
  String get selectInterests => _localizationService.tr('tag_select_interests');
  String get selectDescription =>
      _localizationService.tr('tag_select_description');
  String get loadingPreferences =>
      _localizationService.tr('tag_loading_preferences');

  /// Méthode pour recharger les catégories avec la nouvelle langue
  Future<void> reloadCategoriesForLanguage() async {
    if (kDebugMode) {
      print(
          '🌍 TagController: Rechargement des catégories pour la langue ${_localizationService.currentLanguage.value}');
    }
    await initializeData();
  }
}
