import 'package:get/get.dart';
import 'package:eachat/app/data/services/localization_service.dart';
import 'package:eachat/app/data/models/ngoma_category.dart' as cat;
import 'package:eachat/app/data/models/ngoma_subcategory.dart' as sub;

class TranslationHelper {
  static String getCurrentLocale() {
    try {
      if (Get.isRegistered<LocalizationService>()) {
        final localizationService = Get.find<LocalizationService>();
        return localizationService.currentLocaleCode;
      }
    } catch (e) {
      // En cas d'erreur, retourner français par défaut
    }
    return 'fr'; // Défaut français
  }

  static String getCategoryDisplayName(cat.Category category) {
    final currentLocale = getCurrentLocale();

    // Si on a des traductions, les utiliser
    if (category.translations != null &&
        category.translations!.containsKey(currentLocale)) {
      return category.translations![currentLocale]!;
    }

    // Fallback sur français
    if (category.translations != null &&
        category.translations!.containsKey('fr')) {
      return category.translations!['fr']!;
    }

    // Fallback sur anglais
    if (category.translations != null &&
        category.translations!.containsKey('en')) {
      return category.translations!['en']!;
    }

    // Fallback final
    return category.translatedName ?? category.name;
  }

  static String getSubcategoryDisplayName(sub.Subcategory subcategory) {
    final currentLocale = getCurrentLocale();

    // Si on a des traductions, les utiliser
    if (subcategory.translations != null &&
        subcategory.translations!.containsKey(currentLocale)) {
      return subcategory.translations![currentLocale]!;
    }

    // Fallback sur français
    if (subcategory.translations != null &&
        subcategory.translations!.containsKey('fr')) {
      return subcategory.translations!['fr']!;
    }

    // Fallback sur anglais
    if (subcategory.translations != null &&
        subcategory.translations!.containsKey('en')) {
      return subcategory.translations!['en']!;
    }

    // Fallback final
    return subcategory.translatedName ?? subcategory.name;
  }
}
