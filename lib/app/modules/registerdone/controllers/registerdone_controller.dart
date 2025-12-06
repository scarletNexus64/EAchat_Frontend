import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import 'package:eachat/app/data/services/location_service.dart';
import 'package:eachat/app/data/storage/temp_storage_service.dart';
// import 'package:eachat/app/modules/devicesconnected/controllers/devicesconnected_controller.dart';
import 'package:eachat/app/routes/app_pages.dart';

class RegisterdoneController extends GetxController
    with GetSingleTickerProviderStateMixin {
  late AnimationController animationController;
  late Animation<double> scaleAnimation;
  late Animation<double> fadeAnimation;
  late Animation<double> rotateAnimation;
  final isLoading = false.obs;

  final _locationService = Get.find<LocationService>();
  final _tempStorage = Get.find<TempStorageService>();

  @override
  void onInit() {
    super.onInit();
    _verifyAndInitialize();
  }

  Future<void> _verifyAndInitialize() async {
    try {
      final token = _tempStorage.getAuthToken();
      final userId = _tempStorage.getUserId();
      final user = _tempStorage.getCurrentUser();

      print('🔐 Token stocké: $token');
      print('👤 User ID stocké: $userId');
      print('📝 User Data stockée: ${user?.toJson()}');

      // 🍎 CORRECTION: Nettoyer les données Apple résiduelles pour éviter double inscription
      final appleData = _tempStorage.getAppleData();
      if (appleData != null) {
        print(
            '🍎 REGISTERDONE: Nettoyage des données Apple résiduelles détectées: ${appleData.keys}');
        _tempStorage.clearAppleData();
        print('🍎 REGISTERDONE: Données Apple nettoyées avec succès');
      }

      if (token == null || userId == null || user == null) {
        throw 'session_data_missing'.tr();
      }

      setupAnimations();
      // await _updateLocation();
      // Ne pas appeler startJourney() automatiquement
      // L'utilisateur doit cliquer sur le bouton "Commencer l'aventure"
    } catch (e) {
      print('❌ Erreur lors de l\'initialisation: $e');
      Get.snackbar(
        'error'.tr(),
        'session_recovery_failed'.tr(),
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    }
  }

  void setupAnimations() {
    animationController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );

    scaleAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: animationController,
        curve: Curves.elasticOut,
      ),
    );

    rotateAnimation = Tween<double>(begin: 0.0, end: 0.1).animate(
      CurvedAnimation(
        parent: animationController,
        curve: Curves.easeInOut,
      ),
    );

    fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: animationController,
        curve: const Interval(0.4, 1.0, curve: Curves.easeInOut),
      ),
    );

    _startAnimation();
  }

  Future<void> _updateLocation() async {
    try {
      // Récupérer d'abord les données de localisation
      final registrationData = _tempStorage.getAllRegistrationData();
      final locationData =
          registrationData['location'] as Map<String, dynamic>?;

      if (locationData == null) {
        print('❌ Données de localisation manquantes');
        return;
      }

      print('📍 Données de localisation à utiliser: $locationData');

      // Ajout d'un délai pour s'assurer que les données sont bien enregistrées côté serveur
      await Future.delayed(const Duration(seconds: 1));

      // Implémentation avec retries
      int maxRetries = 3;
      int currentRetry = 0;
      bool success = false;

      while (!success && currentRetry < maxRetries) {
        try {
          currentRetry++;
          print(
              '🔄 Tentative $currentRetry/$maxRetries de mise à jour de localisation...');

          // Récupérer les locations de l'utilisateur
          final locations = await _locationService.getUserLocations();

          if (locations == null || locations.isEmpty) {
            print('⚠️ Aucune location trouvée pour l\'utilisateur, attente...');
            await Future.delayed(
                Duration(seconds: 2 * currentRetry)); // Attente progressive
            continue;
          }

          print('📍 Locations récupérées: ${locations.length}');
          final firstLocation = locations.first;
          print('📍 Location à mettre à jour: ${firstLocation.toJson()}');

          // Vérifier si les informations correspondent déjà
          if (firstLocation.name == locationData['name'] &&
              firstLocation.latitude == locationData['latitude'] &&
              firstLocation.longitude == locationData['longitude']) {
            print(
                '✅ La localisation est déjà à jour, aucune modification nécessaire');
            success = true;
            break;
          }

          final updatedLocation = await _locationService.updateLocation(
            locationId: firstLocation.id!,
            name: locationData['name'] as String,
            latitude: locationData['latitude'] as double,
            longitude: locationData['longitude'] as double,
            isDefault: true,
          );

          if (updatedLocation != null) {
            print(
                '✅ Localisation mise à jour avec succès: ${updatedLocation.toJson()}');
            success = true;
            break;
          } else {
            print(
                '⚠️ Échec de la mise à jour, nouvelle tentative dans ${2 * currentRetry} secondes...');
            await Future.delayed(
                Duration(seconds: 2 * currentRetry)); // Attente progressive
          }
        } catch (e) {
          print('❌ Erreur tentative $currentRetry: $e');
          await Future.delayed(
              Duration(seconds: 2 * currentRetry)); // Attente progressive
        }
      }

      if (!success) {
        print(
            '❌ Toutes les tentatives de mise à jour de localisation ont échoué');
      }
    } catch (e, stackTrace) {
      print('❌ Erreur lors de la mise à jour de la localisation: $e');
      print('📍 Stack trace: $stackTrace');
    }
  }

  void _startAnimation() async {
    await Future.delayed(const Duration(milliseconds: 200));
    animationController.forward();
  }

  @override
  void onClose() {
    animationController.dispose();
    super.onClose();
  }

// Modification de la méthode startJourney() dans registerdone_controller.dart
  void startJourney() async {
    try {
      isLoading.value = true;

      if (!_tempStorage.isUserLoggedIn()) {
        throw 'invalid_user_session'.tr();
      }

      if (kDebugMode) {
        print(
            '🚀 Démarrage de l\'aventure - Redirection vers la page principale');
      }

      // 🍎 SÉCURITÉ: Nettoyer définitivement toutes les données Apple résiduelles
      final appleDataFinal = _tempStorage.getAppleData();
      if (appleDataFinal != null) {
        if (kDebugMode) {
          print(
              '🍎 STARTJOURNEY: Nettoyage final des données Apple avant navigation: ${appleDataFinal.keys}');
        }
        _tempStorage.clearAppleData();
      }

      // Marquer l'inscription comme complétée
      await _tempStorage.setRegistrationStep('completed');

      // Rediriger directement vers la page principale (MAIN)
      // sans vérifier les préférences
      Get.offAllNamed(Routes.MAIN);

      // Nettoyer toutes les données d'inscription temporaires
      await _tempStorage.clearRegistrationData();
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors du démarrage: $e');
      }
      Get.snackbar(
        'error'.tr(),
        'initialization_error'.tr(),
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    } finally {
      isLoading.value = false;
    }
  }
}
