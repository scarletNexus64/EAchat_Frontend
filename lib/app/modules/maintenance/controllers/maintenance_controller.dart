// Fichier: app/modules/maintenance/controllers/maintenance_controller.dart
// VERSION SIMPLIFIÉE

import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:eachat/app/data/models/maintenance_status.dart';
import 'package:eachat/app/data/services/maintenance_service.dart';
import 'package:eachat/app/data/services/localization_service.dart';
import 'package:eachat/app/routes/app_pages.dart';

class MaintenanceController extends GetxController {
  final MaintenanceService _maintenanceService = Get.find<MaintenanceService>();
  final LocalizationService _localizationService =
      Get.find<LocalizationService>();

  // Observables simplifiées
  final isChecking = false.obs;
  final currentStatus = Rxn<MaintenanceStatus>();

  // Timer pour vérification automatique
  Timer? _autoCheckTimer;
  static const Duration _autoCheckInterval = Duration(minutes: 2);

  @override
  void onInit() {
    super.onInit();

    if (kDebugMode) {
      print('🔧 MaintenanceController: Initialisation');
    }

    // Charger le statut initial
    _loadInitialStatus();

    // Démarrer la vérification automatique
    _startAutoCheck();
  }

  @override
  void onClose() {
    _autoCheckTimer?.cancel();
    super.onClose();
  }

  /// Charge le statut initial depuis les arguments ou le service
  void _loadInitialStatus() {
    try {
      // Essayer de récupérer depuis les arguments de navigation
      final args = Get.arguments;
      if (args != null && args is MaintenanceStatus) {
        currentStatus.value = args;
        if (kDebugMode) {
          print('✅ MaintenanceController: Statut chargé depuis les arguments');
        }
      } else {
        // Sinon, utiliser le cache du service
        final cachedStatus = _maintenanceService.cachedMaintenanceInfo;
        if (cachedStatus != null) {
          currentStatus.value = cachedStatus;
          if (kDebugMode) {
            print('✅ MaintenanceController: Statut chargé depuis le cache');
          }
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ MaintenanceController: Erreur chargement statut initial: $e');
      }
    }
  }

  /// Démarre la vérification automatique périodique
  void _startAutoCheck() {
    _autoCheckTimer = Timer.periodic(_autoCheckInterval, (timer) async {
      await _performBackgroundCheck();
    });

    if (kDebugMode) {
      print('⏰ MaintenanceController: Vérification automatique démarrée');
    }
  }

  /// Effectue une vérification en arrière-plan (silencieuse)
  Future<void> _performBackgroundCheck() async {
    try {
      final status = await _maintenanceService.checkMaintenanceStatus();

      if (!status.maintenanceMode) {
        // Maintenance terminée !
        if (kDebugMode) {
          print(
              '✅ MaintenanceController: Maintenance terminée - retour à l\'app');
        }

        _autoCheckTimer?.cancel();
        _navigateToApp();
      } else {
        // Mettre à jour le statut actuel
        currentStatus.value = status;

        if (kDebugMode) {
          print('⚠️ MaintenanceController: Maintenance toujours active');
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ MaintenanceController: Erreur vérification automatique: $e');
      }
    }
  }

  /// Vérification manuelle déclenchée par l'utilisateur
  Future<void> checkStatusManually() async {
    if (isChecking.value) return;

    try {
      isChecking.value = true;

      if (kDebugMode) {
        print('👆 MaintenanceController: Vérification manuelle demandée');
      }

      final status =
          await _maintenanceService.checkMaintenanceStatus(forceRefresh: true);

      currentStatus.value = status;

      if (!status.maintenanceMode) {
        // Maintenance terminée
        _showSuccessMessage(_localizationService.tr('maintenance_completed'));
        await Future.delayed(const Duration(milliseconds: 500));
        _navigateToApp();
      } else {
        // Toujours en maintenance
        _showInfoMessage(_localizationService.tr('maintenance_still_ongoing'));
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ MaintenanceController: Erreur vérification manuelle: $e');
      }

      _showErrorMessage(
          _localizationService.tr('maintenance_check_status_failed'));
    } finally {
      isChecking.value = false;
    }
  }

  /// Navigation vers l'application principale
  void _navigateToApp() {
    try {
      // Arrêter la vérification automatique
      _autoCheckTimer?.cancel();

      // Naviguer vers l'accueil en supprimant toutes les pages précédentes
      Get.offAllNamed(Routes.MAIN);

      if (kDebugMode) {
        print('🏠 MaintenanceController: Navigation vers l\'app principale');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ MaintenanceController: Erreur navigation: $e');
      }
    }
  }

  /// Affiche un message de succès
  void _showSuccessMessage(String message) {
    Get.showSnackbar(GetSnackBar(
      message: message,
      backgroundColor: Colors.green.withValues(alpha: 0.9),
      duration: const Duration(seconds: 2),
      borderRadius: 12,
      margin: const EdgeInsets.all(16),
      icon: const Icon(Icons.check_circle, color: Colors.white),
    ));
  }

  /// Affiche un message d'information
  void _showInfoMessage(String message) {
    Get.showSnackbar(GetSnackBar(
      message: message,
      backgroundColor: Colors.orange.withValues(alpha: 0.9),
      duration: const Duration(seconds: 3),
      borderRadius: 12,
      margin: const EdgeInsets.all(16),
      icon: const Icon(Icons.info, color: Colors.white),
    ));
  }

  /// Affiche un message d'erreur
  void _showErrorMessage(String message) {
    Get.showSnackbar(GetSnackBar(
      message: message,
      backgroundColor: Colors.red.withValues(alpha: 0.9),
      duration: const Duration(seconds: 4),
      borderRadius: 12,
      margin: const EdgeInsets.all(16),
      icon: const Icon(Icons.error, color: Colors.white),
    ));
  }

  /// Getters pour la vue
  String get statusMessage {
    return currentStatus.value?.formattedMessage ??
        _localizationService.tr('maintenance_message_default');
  }

  String get estimatedDuration {
    return currentStatus.value?.estimatedDuration ??
        _localizationService.tr('maintenance_few_minutes');
  }

  bool get hasCurrentStatus => currentStatus.value != null;
}
