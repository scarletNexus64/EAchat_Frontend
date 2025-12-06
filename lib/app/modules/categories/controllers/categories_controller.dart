// Mise à jour de CategoriesController

import 'package:get/get.dart';
import 'package:flutter/foundation.dart';
import 'package:eachat/app/data/models/ngoma_category.dart' as cat;
import 'package:eachat/app/data/services/category_service.dart';
import 'package:eachat/app/data/services/localization_service.dart';

class CategoriesController extends GetxController {
  final CategoryService _categoryService = Get.find();
  final RxList<cat.Category> categories = <cat.Category>[].obs;

  @override
  void onInit() {
    super.onInit();

    // Obtenir le service de localisation
    final localizationService = Get.find<LocalizationService>();

    // Écouter les changements de langue pour recharger les catégories
    debounce(localizationService.currentLanguage, (String language) {
      if (kDebugMode) {
        print(
            '🌍 CategoriesController: Changement de langue détecté vers $language - Rechargement des catégories');
      }
      loadCategories();
    }, time: const Duration(milliseconds: 500));

    loadCategories();
  }

  Future<void> loadCategories() async {
    try {
      // Utiliser la méthode de compatibilité ajoutée
      categories.value = await _categoryService.getAllCategories();

      if (kDebugMode) {
        print(
            '✅ CategoriesController: ${categories.length} catégories chargées');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ CategoriesController - Erreur chargement des catégories: $e');
      }
      // En cas d'erreur, initialiser avec une liste vide
      categories.value = [];
    }
  }

  bool isUserCategory(cat.Category category) {
    return _categoryService.userCategories
        .any((userCat) => userCat.id == category.id);
  }

  Future<void> toggleCategory(cat.Category category) async {
    try {
      if (isUserCategory(category)) {
        await _categoryService.removeUserCategory(category);
      } else {
        await _categoryService.addUserCategory(category);
      }

      if (kDebugMode) {
        final action = isUserCategory(category) ? "ajoutée aux" : "retirée des";
        print(
            '✅ Catégorie ${category.name} (ID: ${category.id}) $action préférences');
      }

      // Rafraîchir l'interface si nécessaire
      update();
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors du toggle de la catégorie: $e');
      }
    }
  }
}
