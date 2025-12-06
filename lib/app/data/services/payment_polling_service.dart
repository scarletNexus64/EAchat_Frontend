// payment_polling_service.dart

import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:eachat/app/data/core/ngoma_exception.dart';
import 'package:eachat/app/data/services/payment_service.dart';
import 'package:eachat/app/data/storage/temp_storage_service.dart';

enum PaymentStatus {
  pending, // En attente de validation USSD
  success, // Paiement réussi
  error, // Erreur technique ou paiement échoué
  cancelled, // Annulé par l'utilisateur
  timeout, // Timeout après 120 secondes
  networkError // Erreur réseau
}

class PaymentPollingService extends GetxService {
  final PaymentService _paymentService = Get.find<PaymentService>();
  final TempStorageService _storageService = Get.find<TempStorageService>();

  // Observable states
  final Rx<PaymentStatus> paymentStatus =
      Rx<PaymentStatus>(PaymentStatus.pending);
  final Rx<Map<String, dynamic>?> paymentData = Rx<Map<String, dynamic>?>(null);
  final RxBool canCancel = RxBool(false);
  final RxString statusMessage = RxString('');
  final RxDouble pollingProgress = RxDouble(0.0); // Progression 0.0 à 1.0
  final RxInt elapsedSeconds = RxInt(0);

  // Polling configuration adaptative
  static const List<int> _pollingIntervals = [
    2,
    3,
    5,
    7
  ]; // Intervalles plus courts
  static const int _maxPollingDuration =
      120; // Timeout plus court: 120 secondes
  static const int _maxRetryOnError =
      2; // Moins de retry pour échouer plus vite

  // Internal state
  Timer? _pollingTimer;
  Timer? _progressTimer;
  String? _currentReference;
  int _attemptCount = 0;
  int _currentIntervalIndex = 0;
  int _errorRetryCount = 0;
  DateTime? _startTime;
  bool _isDisposed = false;

  // Lifecycle state
  bool _isPaused = false;
  StreamSubscription? _appLifecycleSubscription;

  // Persistence keys
  static const String _keyPaymentReference = 'payment_reference';
  static const String _keyPaymentStartTime = 'payment_start_time';
  static const String _keyPaymentStatus = 'payment_status';

  @override
  void onInit() {
    super.onInit();
    _setupAppLifecycleListener();
    _restorePaymentState();
  }

  /// Configure l'écoute du lifecycle de l'app
  void _setupAppLifecycleListener() {
    SystemChannels.lifecycle.setMessageHandler((msg) {
      if (kDebugMode) {
        print('🔄 [PaymentPolling] App lifecycle: $msg');
      }

      switch (msg) {
        case 'AppLifecycleState.paused':
        case 'AppLifecycleState.inactive':
          _pausePolling();
          break;
        case 'AppLifecycleState.resumed':
          _resumePolling();
          break;
        case 'AppLifecycleState.detached':
          _savePaymentState();
          break;
      }

      return Future.value();
    });
  }

  /// Pause le polling quand l'app passe en arrière-plan
  void _pausePolling() {
    if (isPolling && !_isPaused) {
      _isPaused = true;
      _pollingTimer?.cancel();
      _progressTimer?.cancel();
      _savePaymentState();

      if (kDebugMode) {
        print('⏸️ [PaymentPolling] Polling en pause (app en arrière-plan)');
      }
    }
  }

  /// Reprend le polling quand l'app revient au premier plan
  void _resumePolling() {
    if (_isPaused && _currentReference != null) {
      _isPaused = false;

      if (kDebugMode) {
        print('▶️ [PaymentPolling] Reprise du polling');
      }

      // Vérifier immédiatement le statut
      _checkPaymentStatus();
      _startProgressTimer();
    }
  }

  /// Sauvegarde l'état du paiement en cours
  void _savePaymentState() {
    if (_currentReference != null && _startTime != null) {
      _storageService.setString(_keyPaymentReference, _currentReference!);
      _storageService.setString(
          _keyPaymentStartTime, _startTime!.toIso8601String());
      _storageService.setString(_keyPaymentStatus, paymentStatus.value.name);

      if (kDebugMode) {
        print('💾 [PaymentPolling] État sauvegardé: $_currentReference');
      }
    }
  }

  /// Restaure l'état du paiement si l'app redémarre
  void _restorePaymentState() {
    final savedReference = _storageService.getString(_keyPaymentReference);
    final savedStartTime = _storageService.getString(_keyPaymentStartTime);

    if (savedReference != null && savedStartTime != null) {
      try {
        final startTime = DateTime.parse(savedStartTime);
        final elapsed = DateTime.now().difference(startTime).inSeconds;

        // Si moins de 45 secondes, restaurer le polling
        if (elapsed < _maxPollingDuration) {
          if (kDebugMode) {
            print(
                '🔄 [PaymentPolling] Restauration du paiement: $savedReference (${elapsed}s écoulées)');
          }

          _currentReference = savedReference;
          _startTime = startTime;
          elapsedSeconds.value = elapsed;
          pollingProgress.value = min(elapsed / _maxPollingDuration, 1.0);
          paymentStatus.value = PaymentStatus.pending;
          statusMessage.value = 'Vérification du paiement en cours...';
          canCancel.value = true;

          // Reprendre le polling
          _startProgressTimer();
          _checkPaymentStatus();
        } else {
          // Trop ancien, nettoyer
          _clearSavedState();
        }
      } catch (e) {
        if (kDebugMode) {
          print('❌ [PaymentPolling] Erreur lors de la restauration: $e');
        }
        _clearSavedState();
      }
    }
  }

  /// Nettoie l'état sauvegardé
  void _clearSavedState() {
    _storageService.remove(_keyPaymentReference);
    _storageService.remove(_keyPaymentStartTime);
    _storageService.remove(_keyPaymentStatus);
  }

  /// Démarre le polling adaptatif pour une référence de paiement
  Future<void> startPolling(String reference) async {
    if (_isDisposed) return;

    // Arrêter tout polling existant
    await stopPolling();

    if (kDebugMode) {
      print(
          '🔄 [PaymentPolling] Démarrage du polling adaptatif pour: $reference');
    }

    // Initialiser l'état
    _currentReference = reference;
    _attemptCount = 0;
    _currentIntervalIndex = 0;
    _errorRetryCount = 0;
    _startTime = DateTime.now();
    _isPaused = false;
    elapsedSeconds.value = 0;
    pollingProgress.value = 0.0;
    paymentStatus.value = PaymentStatus.pending;
    statusMessage.value = 'Initialisation du paiement...';
    canCancel.value = true;

    // Sauvegarder l'état
    _savePaymentState();

    // Démarrer le timer de progression
    _startProgressTimer();

    // Vérifier immédiatement
    await _checkPaymentStatus();
  }

  /// Arrête le polling et nettoie les ressources
  Future<void> stopPolling() async {
    _pollingTimer?.cancel();
    _pollingTimer = null;
    _progressTimer?.cancel();
    _progressTimer = null;
    _currentReference = null;
    _isPaused = false;
    canCancel.value = false;

    // Nettoyer l'état sauvegardé
    _clearSavedState();

    if (kDebugMode) {
      print('⏹️ [PaymentPolling] Polling arrêté');
    }
  }

  /// Timer pour mettre à jour la progression
  void _startProgressTimer() {
    _progressTimer?.cancel();
    _progressTimer = Timer.periodic(Duration(seconds: 1), (_) {
      if (_startTime != null && !_isDisposed) {
        final elapsed = DateTime.now().difference(_startTime!).inSeconds;
        elapsedSeconds.value = elapsed;
        pollingProgress.value = min(elapsed / _maxPollingDuration, 1.0);

        // Vérifier le timeout
        if (elapsed >= _maxPollingDuration) {
          _handleTimeout();
        }
      }
    });
  }

// payment_polling_service.dart - Méthode _checkPaymentStatus améliorée

  /// Vérifie le statut du paiement avec gestion d'erreur
  Future<void> _checkPaymentStatus() async {
    if (_currentReference == null || _isDisposed || _isPaused) {
      if (_isDisposed || _currentReference == null) {
        await stopPolling();
      }
      return;
    }

    _attemptCount++;

    try {
      if (kDebugMode) {
        print(
            '🔍 [PaymentPolling] Vérification #$_attemptCount (intervalle: ${_getCurrentInterval()}s)');
      }

      statusMessage.value = 'Vérification du statut de paiement...';

      final statusResponse =
          await _paymentService.checkPaymentStatus(_currentReference!);

      // Reset error count on successful request
      _errorRetryCount = 0;

      // Log complet de la réponse pour debug
      if (kDebugMode) {
        print('📥 [PaymentPolling] Réponse complète:');
        print(json.encode(statusResponse));
      }

      paymentData.value = statusResponse;

      // Vérifier d'abord s'il y a une erreur
      if (statusResponse.containsKey('error')) {
        if (kDebugMode) {
          print(
              '❌ [PaymentPolling] Erreur dans la réponse: ${statusResponse['error']}');
        }
        _handleError(statusResponse['error']);
        return;
      }

      // Essayer différentes structures de réponse possibles
      String? finalStatus;
      String? reason;

      // 1. Structure avec polling_result (réponse complète après polling backend)
      if (statusResponse.containsKey('polling_result') &&
          statusResponse['polling_result'] != null) {
        final pollingResult = statusResponse['polling_result'];
        finalStatus = pollingResult['final_status']?.toString();
        reason = pollingResult['reason']?.toString() ?? '';

        if (kDebugMode) {
          print('📊 [PaymentPolling] Structure polling_result détectée');
          print('- final_status: $finalStatus');
          print('- reason: $reason');
        }
      }
      // 2. Structure avec freemo_status directement
      else if (statusResponse.containsKey('freemo_status') &&
          statusResponse['freemo_status'] != null) {
        final freemoStatus = statusResponse['freemo_status'];
        finalStatus = freemoStatus['status']?.toString();
        reason = freemoStatus['reason']?.toString() ??
            freemoStatus['message']?.toString() ??
            '';

        if (kDebugMode) {
          print('📊 [PaymentPolling] Structure freemo_status détectée');
          print('- status: $finalStatus');
          print('- reason: $reason');
        }
      }
      // 3. Structure avec payment.status (check simple du statut)
      else if (statusResponse.containsKey('payment') &&
          statusResponse['payment'] != null) {
        final payment = statusResponse['payment'];

        // Le statut du paiement dans la base de données
        final paymentStatus = payment['status']?.toString();

        if (kDebugMode) {
          print('📊 [PaymentPolling] Structure payment détectée');
          print('- payment.status: $paymentStatus');
          print('- payment.id: ${payment['id']}');
        }

        // Mapper le statut de la DB vers nos statuts
        switch (paymentStatus) {
          case 'success':
            finalStatus = 'SUCCESS';
            reason = 'Paiement confirmé';
            break;
          case 'error':
          case 'failed':
            finalStatus = 'FAILED';
            reason = 'Paiement échoué';
            break;
          case 'timeout':
            finalStatus = 'TIMEOUT';
            reason = 'Délai dépassé';
            break;
          case 'pending':
          case 'processing':
          default:
            // Continuer le polling si le paiement est toujours en cours
            statusMessage.value = 'En attente de validation USSD...';
            _scheduleNextCheck();
            return;
        }
      }
      // 4. Structure avec status directement (legacy)
      else if (statusResponse.containsKey('status')) {
        finalStatus = statusResponse['status']?.toString();
        reason = statusResponse['message']?.toString() ?? '';

        if (kDebugMode) {
          print('📊 [PaymentPolling] Structure legacy détectée');
          print('- status: $finalStatus');
        }
      }

      // Traiter le statut final si trouvé
      if (finalStatus != null) {
        _handleFinalStatus(finalStatus, reason ?? '');
      } else {
        // Aucun statut trouvé, continuer le polling
        if (kDebugMode) {
          print(
              '⏳ [PaymentPolling] Aucun statut final trouvé, continuation...');
        }
        statusMessage.value = 'Vérification en cours...';
        _scheduleNextCheck();
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ [PaymentPolling] Exception: $e');
      }

      _handleError(e);
    }
  }

  /// Traite le statut final unifié
  void _handleFinalStatus(String status, String reason) {
    if (kDebugMode) {
      print('🎯 [PaymentPolling] Traitement du statut final: $status');
    }

    switch (status.toUpperCase()) {
      case 'SUCCESS':
      case 'SUCCESSFUL':
      case 'COMPLETED':
        statusMessage.value =
            reason.isNotEmpty ? reason : 'Paiement confirmé avec succès!';
        paymentStatus.value = PaymentStatus.success;
        stopPolling();
        break;

      case 'FAILED':
      case 'ERROR':
      case 'REJECTED':
        statusMessage.value =
            reason.isNotEmpty ? reason : 'Le paiement a échoué';
        paymentStatus.value = PaymentStatus.error;
        stopPolling();
        break;

      case 'CANCELLED':
      case 'CANCELED':
      case 'ABORTED':
        statusMessage.value = reason.isNotEmpty ? reason : 'Paiement annulé';
        paymentStatus.value = PaymentStatus.cancelled;
        stopPolling();
        break;

      case 'TIMEOUT':
      case 'EXPIRED':
        statusMessage.value =
            reason.isNotEmpty ? reason : 'Délai d\'attente dépassé';
        paymentStatus.value = PaymentStatus.timeout;
        stopPolling();
        break;

      case 'PENDING':
      case 'PROCESSING':
      case 'IN_PROGRESS':
        statusMessage.value = 'En attente de validation...';
        _scheduleNextCheck();
        break;

      default:
        // Statut inconnu, continuer le polling
        if (kDebugMode) {
          print('⚠️ [PaymentPolling] Statut inconnu: $status');
        }
        statusMessage.value = 'Vérification en cours...';
        _scheduleNextCheck();
    }
  }

  /// Gère les erreurs avec retry intelligent
  void _handleError(dynamic error) {
    _errorRetryCount++;

    // Détecter les erreurs critiques qui doivent arrêter immédiatement
    final errorStr = error.toString().toLowerCase();
    final isCriticalError = errorStr.contains('dns') ||
        errorStr.contains('nameresolution') ||
        errorStr.contains('connection refused') ||
        errorStr.contains('host unreachable');

    if (_errorRetryCount >= _maxRetryOnError || isCriticalError) {
      // Trop d'erreurs ou erreur critique, arrêter le polling
      if (isCriticalError) {
        statusMessage.value =
            'Erreur de connexion critique. Vérifiez votre réseau.';
      } else {
        statusMessage.value = ErrorHandler.getErrorMessage(error);
      }
      paymentStatus.value = PaymentStatus.networkError;
      stopPolling();

      if (kDebugMode) {
        print(
            '🚫 [PaymentPolling] Arrêt après $_errorRetryCount erreurs (critique: $isCriticalError)');
      }
    } else {
      // Retry avec un délai court
      statusMessage.value = 'Erreur de connexion, nouvelle tentative...';

      if (kDebugMode) {
        print(
            '🔄 [PaymentPolling] Retry $_errorRetryCount/$_maxRetryOnError après erreur');
      }

      // Attendre 2 secondes avant de réessayer
      _pollingTimer?.cancel();
      if (!_isPaused) {
        _pollingTimer = Timer(Duration(seconds: 2), _checkPaymentStatus);
      }
    }
  }

  /// Gère le timeout global
  void _handleTimeout() {
    if (kDebugMode) {
      print('⏱️ [PaymentPolling] Timeout après $_maxPollingDuration secondes');
    }

    statusMessage.value =
        'Délai d\'attente dépassé. Le paiement sera confirmé automatiquement s\'il est validé.';
    paymentStatus.value = PaymentStatus.timeout;
    stopPolling();
  }

  /// Programme la prochaine vérification avec intervalle adaptatif
  void _scheduleNextCheck() {
    if (_isDisposed || _isPaused) return;

    final interval = _getCurrentInterval();

    if (kDebugMode) {
      print('⏰ [PaymentPolling] Prochaine vérification dans ${interval}s');
    }

    _pollingTimer?.cancel();
    _pollingTimer = Timer(Duration(seconds: interval), _checkPaymentStatus);

    // Augmenter l'index d'intervalle pour la prochaine fois
    if (_currentIntervalIndex < _pollingIntervals.length - 1) {
      _currentIntervalIndex++;
    }
  }

  /// Obtient l'intervalle actuel en secondes
  int _getCurrentInterval() {
    return _pollingIntervals[_currentIntervalIndex];
  }

  /// Vérification manuelle du statut
  Future<void> checkManually() async {
    if (_currentReference != null && !_isDisposed) {
      if (kDebugMode) {
        print('👆 [PaymentPolling] Vérification manuelle demandée');
      }

      statusMessage.value = 'Vérification manuelle...';
      await _checkPaymentStatus();
    }
  }

  /// Annule le paiement côté client
  void cancelPayment() {
    if (canCancel.value && _currentReference != null && !_isDisposed) {
      if (kDebugMode) {
        print('❌ [PaymentPolling] Annulation manuelle: $_currentReference');
      }

      statusMessage.value = 'Paiement annulé';
      paymentStatus.value = PaymentStatus.cancelled;
      stopPolling();
    }
  }

  // Getters utiles
  bool get isPolling => _pollingTimer != null && _pollingTimer!.isActive;
  int get currentInterval => _getCurrentInterval();
  int get maxRetryOnError => _maxRetryOnError;
  String? get currentReference => _currentReference;
  int get attemptCount => _attemptCount;

  // Statistiques
  Map<String, dynamic> get pollingStats => {
        'reference': _currentReference,
        'attempts': _attemptCount,
        'elapsed_seconds': elapsedSeconds.value,
        'current_interval': _getCurrentInterval(),
        'error_retries': _errorRetryCount,
        'progress': pollingProgress.value,
      };

  /// Force l'arrêt du polling (utilisé quand on quitte la page)
  void forceStop() {
    if (kDebugMode) {
      print('🛑 [PaymentPolling] Arrêt forcé (navigation)');
    }
    _isDisposed = true;
    stopPolling();
  }

  @override
  void onClose() {
    _isDisposed = true;
    _appLifecycleSubscription?.cancel();
    stopPolling();
    super.onClose();
  }
}
