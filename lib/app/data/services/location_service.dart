import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:eachat/app/data/models/ngoma_location.dart';
import 'package:eachat/app/data/storage/temp_storage_service.dart';
import '../provider/location_provider.dart';
import 'package:eachat/app/utils/string_utils.dart';

class LocationService extends GetxService {
  final _locationProvider = Get.find<LocationProvider>();
  final _tempStorage = Get.find<TempStorageService>();

  Future<List<Location>?> getUserLocations() async {
    try {
      if (kDebugMode) {
        print('⚡ Début getUserLocations');
      }
      final userId = _tempStorage.getUserId();
      if (kDebugMode) {
        print('👤 UserId pour locations: $userId');
      }

      if (userId == null) {
        if (kDebugMode) {
          print('❌ UserId non trouvé');
        }
        return null;
      }

      final response = await _locationProvider.getUserLocations(userId);
      if (kDebugMode) {
        print('📡 Réponse locations: ${response.body}');
      }

      if (response.statusCode == 200 && response.body != null) {
        final List<dynamic> locationsJson = response.body;
        final locations = locationsJson.map((json) {
          if (json['name'] != null) {
            if (json['name'] is String) {
              json['name'] = StringUtils.decodeString(json['name']);
            } else if (json['name'] is Map) {
              final nameMap = json['name'] as Map<String, dynamic>;
              final currentLang = Get.locale?.languageCode ?? 'fr';
              json['name'] = StringUtils.decodeString(nameMap[currentLang] ??
                  nameMap['fr'] ??
                  nameMap.values.first ??
                  '');
            }
          }
          return Location.fromJson(json);
        }).toList();

        print('📍 Locations parsées: $locations');
        return locations;
      }

      if (kDebugMode) {
        print('⚠️ Réponse invalide: ${response.statusCode}');
      }
      return null;
    } catch (e, stackTrace) {
      if (kDebugMode) {
        print('❌ Erreur getUserLocations: $e');
      }
      if (kDebugMode) {
        print('📍 Stack trace: $stackTrace');
      }
      return null;
    }
  }

  Future<Location?> updateLocation({
    required int locationId,
    required String name,
    required double latitude,
    required double longitude,
    bool isDefault = false,
  }) async {
    try {
      if (kDebugMode) {
        print('⚡ Début updateLocation pour ID: $locationId');
      }
      if (kDebugMode) {
        print(
            '📍 Données: name=$name, lat=$latitude, lng=$longitude, default=$isDefault');
      }

      final response = await _locationProvider.updateLocation(
        locationId: locationId,
        name: name,
        latitude: latitude,
        longitude: longitude,
        isDefault: isDefault,
      );

      if (kDebugMode) {
        print('📡 Réponse update: ${response.body}');
      }

      if (response.statusCode == 200 && response.body != null) {
        if (response.body['name'] != null) {
          if (response.body['name'] is String) {
            response.body['name'] =
                StringUtils.decodeString(response.body['name']);
          } else if (response.body['name'] is Map) {
            final nameMap = response.body['name'] as Map<String, dynamic>;
            final currentLang = Get.locale?.languageCode ?? 'fr';
            response.body['name'] = StringUtils.decodeString(
                nameMap[currentLang] ??
                    nameMap['fr'] ??
                    nameMap.values.first ??
                    '');
          }
        }
        final location = Location.fromJson(response.body);

        if (kDebugMode) {
          print('✅ Location mise à jour: ${location.toJson()}');
        }
        return location;
      }

      if (kDebugMode) {
        print('⚠️ Mise à jour échouée: ${response.statusCode}');
      }
      return null;
    } catch (e, stackTrace) {
      if (kDebugMode) {
        print('❌ Erreur updateLocation: $e');
        print('📍 Stack trace: $stackTrace');
      }

      return null;
    }
  }
}
