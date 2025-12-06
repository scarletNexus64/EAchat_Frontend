import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import 'package:eachat/app/routes/app_pages.dart';
import 'package:eachat/app/data/storage/temp_storage_service.dart';
import 'package:eachat/app/utils/theme/ngoma_theme.dart';

class WelcomeController extends GetxController with GetTickerProviderStateMixin {
  late AnimationController pulseAnimationController;
  late Animation<double> pulseAnimation;

  late AnimationController floatAnimationController;
  late Animation<Offset> floatAnimation;

  final RxString currentLanguage = 'Français'.obs;
  final storageService = Get.put(TempStorageService(), permanent: true);

  @override
  void onInit() {
    super.onInit();
    loadLanguagePreference();

    pulseAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    pulseAnimation = Tween<double>(begin: 0.9, end: 1.1).animate(
      CurvedAnimation(
        parent: pulseAnimationController,
        curve: Curves.easeInOut,
      ),
    );

    // Initialisation du deuxième AnimationController
    floatAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);

    floatAnimation = Tween<Offset>(
      begin: const Offset(0, 0),
      end: const Offset(0, 0.02),
    ).animate(
      CurvedAnimation(
        parent: floatAnimationController,
        curve: Curves.easeInOut,
      ),
    );
  }

  @override
  void onClose() {
    // Libérer les ressources des AnimationControllers
    pulseAnimationController.dispose();
    floatAnimationController.dispose();
    super.onClose();
  }

  void loadLanguagePreference() {
    final savedLanguage = storageService.getLanguagePreference();
    if (savedLanguage != null) {
      currentLanguage.value = savedLanguage;
    }
  }

  void changeLanguage(String? newLanguage) async {
    if (newLanguage != null) {
      currentLanguage.value = newLanguage;
      
      // Changer la locale de l'application
      Locale newLocale;
      if (newLanguage == 'Français') {
        newLocale = const Locale('fr');
      } else {
        newLocale = const Locale('en');
      }
      
      // Utiliser EasyLocalization pour changer la langue
      await Get.context!.setLocale(newLocale);
      
      // Sauvegarder le choix dans le stockage local
      storageService.saveLanguagePreference(newLanguage);
      
      // Forcer la mise à jour de l'interface
      Get.forceAppUpdate();
      
      Get.snackbar(
        'language'.tr(),
        newLanguage == 'Français' ? 'Langue changée vers Français' : 'Language changed to English',
        backgroundColor: ngoma.primaryColor,
        colorText: Colors.white,
        duration: const Duration(seconds: 2),
        snackPosition: SnackPosition.TOP,
        margin: const EdgeInsets.all(16),
      );
    }
  }

  void onExplorePressed() {
      Get.offAllNamed(Routes.MAIN);
  }
}
