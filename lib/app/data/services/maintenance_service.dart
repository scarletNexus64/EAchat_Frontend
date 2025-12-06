// Fichier: app/data/services/maintenance_service.dart

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:eachat/app/data/core/api_constants.dart';
import 'package:eachat/app/data/models/maintenance_status.dart';
import 'package:eachat/app/data/storage/temp_storage_service.dart';

class MaintenanceService extends GetxService {
  final _tempStorage = Get.find<TempStorageService>();

  MaintenanceStatus? _cachedStatus;
  DateTime? _lastCheckTime;
  static const Duration _cacheTimeout = Duration(minutes: 2); // Cache 2 minutes

  final isMaintenanceMode = false.obs;
  final maintenanceMessage = ''.obs;

  @override
  void onInit() {
    super.onInit();
    if (kDebugMode) {
      print('🔧 MaintenanceService: Service initialisé');
    }
  }

  Future<MaintenanceStatus> checkMaintenanceStatus({
    bool forceRefresh = false,
    Duration timeout = const Duration(seconds: 10),
  }) async {
    try {
      if (!forceRefresh && _isCacheValid()) {
        if (kDebugMode) {
          print('🔧 MaintenanceService: Utilisation du cache');
        }
        return _cachedStatus!;
      }

      if (kDebugMode) {
        print('🔧 MaintenanceService: Vérification API maintenance...');
      }

      final response = await http.get(
        Uri.parse(ApiConstants.maintenanceStatus),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ).timeout(timeout);

      if (response.statusCode == 200) {
        final Map<String, dynamic> responseData = jsonDecode(response.body);

        if (responseData['success'] == true &&
            responseData.containsKey('data')) {
          final maintenanceData = responseData['data'];
          final status = MaintenanceStatus.fromJson(maintenanceData);

          _cachedStatus = status;
          _lastCheckTime = DateTime.now();

          isMaintenanceMode.value = status.maintenanceMode;
          maintenanceMessage.value = status.message;

          if (kDebugMode) {
            print(
                '✅ MaintenanceService: Status reçu - Mode: ${status.maintenanceMode}');
            if (status.maintenanceMode) {
              print(
                  '⚠️ MaintenanceService: MAINTENANCE ACTIVE - ${status.message}');
            }
          }

          return status;
        } else {
          throw Exception('Format de réponse invalide');
        }
      } else {
        throw Exception('Erreur HTTP ${response.statusCode}');
      }
    } on SocketException {
      if (kDebugMode) {
        print('❌ MaintenanceService: Pas de connexion réseau');
      }
      return _handleError('Problème de connexion réseau');
    } on TimeoutException {
      if (kDebugMode) {
        print('❌ MaintenanceService: Timeout API');
      }
      return _handleError('Délai d\'attente dépassé');
    } catch (e) {
      if (kDebugMode) {
        print('❌ MaintenanceService: Erreur inattendue: $e');
      }
      return _handleError('Erreur lors de la vérification: $e');
    }
  }

  Future<bool> isMaintenanceModeActive({bool useCache = true}) async {
    try {
      final status = await checkMaintenanceStatus(forceRefresh: !useCache);
      return status.maintenanceMode;
    } catch (e) {
      if (kDebugMode) {
        print('❌ MaintenanceService: Erreur dans isMaintenanceModeActive: $e');
      }
      return false;
    }
  }

  bool get isMaintenanceActiveFromCache {
    if (_isCacheValid()) {
      return _cachedStatus?.maintenanceMode ?? false;
    }
    return false;
  }

  MaintenanceStatus? get cachedMaintenanceInfo =>
      _isCacheValid() ? _cachedStatus : null;

  void clearCache() {
    _cachedStatus = null;
    _lastCheckTime = null;
    isMaintenanceMode.value = false;
    maintenanceMessage.value = '';

    if (kDebugMode) {
      print('🗑️ MaintenanceService: Cache effacé');
    }
  }

  MaintenanceStatus _handleError(String errorMessage) {
    if (kDebugMode) {
      print('⚠️ MaintenanceService: $errorMessage');
    }

    final errorStatus = MaintenanceStatus.errorStatus();

    isMaintenanceMode.value = false;
    maintenanceMessage.value = errorMessage;

    return errorStatus;
  }

  bool _isCacheValid() {
    if (_cachedStatus == null || _lastCheckTime == null) {
      return false;
    }

    final now = DateTime.now();
    final cacheAge = now.difference(_lastCheckTime!);

    return cacheAge < _cacheTimeout;
  }

  void startPeriodicCheck({Duration interval = const Duration(minutes: 5)}) {
    Timer.periodic(interval, (timer) async {
      try {
        await checkMaintenanceStatus();
      } catch (e) {
        if (kDebugMode) {
          print('❌ MaintenanceService: Erreur vérification périodique: $e');
        }
      }
    });

    if (kDebugMode) {
      print(
          '⏰ MaintenanceService: Vérification périodique activée (${interval.inMinutes}min)');
    }
  }

  Map<String, dynamic> getDiagnosticInfo() {
    return {
      'cache_valid': _isCacheValid(),
      'last_check': _lastCheckTime?.toIso8601String(),
      'cache_age_minutes': _lastCheckTime != null
          ? DateTime.now().difference(_lastCheckTime!).inMinutes
          : null,
      'current_status': _cachedStatus?.toJson(),
      'is_maintenance_active': isMaintenanceMode.value,
    };
  }
}
