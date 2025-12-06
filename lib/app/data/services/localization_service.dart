import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import 'package:eachat/app/data/storage/temp_storage_service.dart';
import 'package:eachat/app/routes/app_pages.dart';

class LocalizationService extends GetxService {
  static LocalizationService get instance => Get.find<LocalizationService>();

  final storageService = Get.find<TempStorageService>();

  final RxString currentLanguage = 'Français'.obs;

  @override
  void onInit() {
    super.onInit();
    loadLanguagePreference();
  }

  void loadLanguagePreference() {
    final savedLanguage = storageService.getLanguagePreference();
    if (savedLanguage != null) {
      currentLanguage.value = savedLanguage;
    }
  }

  Future<void> changeLanguage(String? newLanguage) async {
    if (newLanguage != null && newLanguage != currentLanguage.value) {
      currentLanguage.value = newLanguage;

      Locale newLocale;
      if (newLanguage == 'Français') {
        newLocale = const Locale('fr');
      } else {
        newLocale = const Locale('en');
      }

      await storageService.saveLanguagePreference(newLanguage);

      if (Get.context != null) {
        await Get.context!.setLocale(newLocale);

        Get.updateLocale(newLocale);

        String currentRoute = Get.currentRoute;

        if (currentRoute == Routes.MAIN || currentRoute == Routes.HOME) {
          Get.offAllNamed(Routes.MAIN);
        } else {
          Get.offNamedUntil(currentRoute, (route) => false);
        }
      }
    }
  }

  String get currentLocaleCode =>
      currentLanguage.value == 'Français' ? 'fr' : 'en';

  Locale get currentLocale => currentLanguage.value == 'Français'
      ? const Locale('fr')
      : const Locale('en');

  bool get isFrench => currentLanguage.value == 'Français';
  bool get isEnglish => currentLanguage.value == 'English';

  String tr(String key) => key.tr();

  String trWithArgs(String key,
      {Map<String, String>? namedArgs, List<String>? args}) {
    return key.tr(namedArgs: namedArgs, args: args);
  }
}
