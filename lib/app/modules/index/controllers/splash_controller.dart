import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:geolocator/geolocator.dart';
import 'package:eachat/app/data/storage/temp_storage_service.dart';
import 'package:eachat/app/data/services/maintenance_service.dart';
import 'package:eachat/app/data/services/localization_service.dart';
import 'package:eachat/app/data/services/home_cache_service.dart';
import 'package:eachat/app/routes/app_pages.dart';

class SplashController extends GetxController {
  final _tempStorage = Get.find<TempStorageService>();
  final _localizationService = Get.find<LocalizationService>();

  late final MaintenanceService _maintenanceService;
  late final HomeCacheService _homeCacheService;

  // État de progression
  final RxDouble progressValue = 0.0.obs;
  final RxString progressText = ''.obs;

  @override
  void onInit() {
    super.onInit();
    _maintenanceService = Get.find<MaintenanceService>();
    _homeCacheService = Get.find<HomeCacheService>();
    progressText.value = _localizationService.tr('splash_initializing');
    _initializeApp();
  }

  Future<void> _initializeApp() async {
    try {
      if (kDebugMode) {
        print('🚀 Démarrage de l\'initialisation de l\'app...');
      }

      // Étape 1: Vérifier le mode maintenance (20%)
      progressText.value = _localizationService.tr('splash_system_check');
      progressValue.value = 0.2;
      await Future.delayed(const Duration(milliseconds: 200));

      final isMaintenanceActive = await _checkMaintenanceStatus();
      if (isMaintenanceActive) {
        return; // Stop initialization if maintenance is active
      }

      // Étape 2: Préchargement des données home pour utilisateurs connectés (30%-80%)
      if (_tempStorage.isUserLoggedIn()) {
        await _preloadHomeData();
      } else {
        // Pour les utilisateurs non connectés, simuler le chargement
        progressText.value = _localizationService.tr('splash_initializing');
        progressValue.value = 0.5;
        await Future.delayed(const Duration(milliseconds: 300));
      }

      // Étape 3: Préparation de l'interface (90%)
      progressText.value = _localizationService.tr('splash_finalizing');
      progressValue.value = 0.9;
      await Future.delayed(const Duration(milliseconds: 200));

      progressText.value = _localizationService.tr('splash_ready');
      progressValue.value = 1.0;
      await Future.delayed(const Duration(milliseconds: 400));

      _handleNavigation();
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors de l\'initialisation: $e');
      }

      // En cas d'erreur, naviguer quand même avec un message
      progressText.value = _localizationService.tr('splash_error_redirect');
      progressValue.value = 1.0;
      await Future.delayed(const Duration(milliseconds: 800));
      _handleNavigation();
    }
  }

  /// Précharge les données du home pendant le splashscreen
  Future<void> _preloadHomeData() async {
    try {
      // Étape 2.1: Obtenir la localisation (30%)
      progressText.value = 'Obtention de votre localisation...';
      progressValue.value = 0.3;

      double? userLat, userLng;
      final userId = _tempStorage.getUserId();

      try {
        // Vérifier les permissions de localisation
        LocationPermission permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.denied) {
          permission = await Geolocator.requestPermission();
        }

        if (permission == LocationPermission.whileInUse ||
            permission == LocationPermission.always) {
          final position = await Geolocator.getCurrentPosition(
            desiredAccuracy: LocationAccuracy.medium,
            timeLimit: const Duration(seconds: 10),
          );
          userLat = position.latitude;
          userLng = position.longitude;

          if (kDebugMode) {
            print('📍 Localisation obtenue: $userLat, $userLng');
          }
        }
      } catch (e) {
        if (kDebugMode) {
          print('⚠️ Impossible d\'obtenir la localisation: $e');
        }
        // Continuer sans localisation
      }

      // Étape 2.2: Préchargement des données (40%-80%)
      progressText.value = 'Chargement de vos contenus favoris...';
      progressValue.value = 0.4;

      await Future.delayed(const Duration(milliseconds: 100)); // UI feedback

      final success = await _homeCacheService.preloadHomeData(
        userLat: userLat,
        userLng: userLng,
        userId: userId,
      );

      if (success) {
        progressText.value = 'Contenus chargés avec succès !';
        progressValue.value = 0.8;

        if (kDebugMode) {
          print('✅ Préchargement des données home réussi');
        }
      } else {
        progressText.value = 'Chargement en cours...';
        progressValue.value = 0.6;

        if (kDebugMode) {
          print('⚠️ Préchargement des données home échoué');
        }
      }

      await Future.delayed(const Duration(milliseconds: 200)); // UI feedback
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur préchargement données home: $e');
      }

      // En cas d'erreur, continuer normalement
      progressText.value = _localizationService.tr('splash_initializing');
      progressValue.value = 0.6;
      await Future.delayed(const Duration(milliseconds: 300));
    }
  }

  Future<bool> _checkMaintenanceStatus() async {
    try {
      if (kDebugMode) {
        print('🔧 SplashController: Vérification maintenance au démarrage...');
      }

      final isMaintenanceActive =
          await _maintenanceService.isMaintenanceModeActive(useCache: false);

      if (isMaintenanceActive) {
        if (kDebugMode) {
          print(
              '🔧 SplashController: Maintenance active au démarrage - redirection');
        }

        progressText.value =
            _localizationService.tr('splash_maintenance_active');
        progressValue.value = 1.0;
        await Future.delayed(const Duration(milliseconds: 500));

        // Récupérer les informations de maintenance
        final maintenanceInfo =
            await _maintenanceService.checkMaintenanceStatus();

        // Naviguer vers la page de maintenance avec les infos
        Get.offAllNamed(Routes.MAINTENANCE, arguments: maintenanceInfo);
        return true;
      }

      return false;
    } catch (e) {
      if (kDebugMode) {
        print('❌ SplashController: Erreur vérification maintenance: $e');
      }
      return false; // Continue normal flow on error
    }
  }

  void _handleNavigation() {
    if (_tempStorage.isUserLoggedIn()) {
      // Si l'utilisateur est connecté, aller directement au home
      Get.offAllNamed(Routes.MAIN);
    } else {
      // Sinon, aller à l'écran de bienvenue
      Get.offAllNamed(Routes.MAIN);
    }
  }
}
