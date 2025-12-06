import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:eachat/app/data/storage/temp_storage_service.dart';
import 'dart:convert';
import '../core/api_constants.dart';
import 'package:eachat/app/utils/string_utils.dart';
import 'package:geolocator/geolocator.dart';

class LocationProvider extends GetxService {
  final _tempStorage = Get.find<TempStorageService>();

  Future<Response> getUserLocations(int userId) async {
    try {
      final token = _tempStorage.getAuthToken();
      if (kDebugMode) {
        print('🔑 Token pour requête localisations: $token');
      }

      final url = Uri.parse('${ApiConstants.baseUrl}/locations/user/').replace(
        queryParameters: {'user_id': userId.toString()},
      );

      if (kDebugMode) {
        print('📍 Appel URL: $url');
      }

      final response = await http.get(
        url,
        headers: {
          'Authorization': token ?? '',
          'Accept': 'application/json',
        },
      );

      if (kDebugMode) {
        print('📍 Réponse status: ${response.statusCode}');
        print('📍 Réponse body: ${response.body}');
      }

      if (response.statusCode == 200) {
        return Response(statusCode: 200, body: json.decode(response.body));
      }

      return Response(statusCode: response.statusCode, body: []);
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur getUserLocations: $e');
      }
      return Response(statusCode: 500, body: []);
    }
  }

  Future<Map<String, dynamic>?> getCurrentLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        throw 'Le service de localisation est désactivé';
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          return {'error': 'Permissions de localisation refusées'};
        }
      }

      if (permission == LocationPermission.deniedForever) {
        return {
          'error':
              'Les permissions de localisation sont définitivement refusées'
        };
      }

      Position position = await Geolocator.getCurrentPosition(
        // ignore: deprecated_member_use
        desiredAccuracy: LocationAccuracy.high,
      );

      if (kDebugMode) {
        print(
            '📍 Localisation actuelle: ${position.latitude}, ${position.longitude}');
      }

      return {
        'latitude': position.latitude,
        'longitude': position.longitude,
        'name': 'Localisation actuelle',
      };
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur getCurrentLocation: $e');
      }
      return {'error': 'Erreur lors de la récupération de la localisation'};
    }
  }

  Future<Response> deleteLocationWithTransfer(
      int locationId, int? newLocationId) async {
    try {
      final token = _tempStorage.getAuthToken();

      String url = '${ApiConstants.baseUrl}/locations/$locationId/';
      if (newLocationId != null) {
        url += '?new_location_id=$newLocationId';
      }

      if (kDebugMode) {
        print('📍 Suppression avec transfert - URL: $url');
      }

      final response = await http.delete(
        Uri.parse(url),
        headers: {
          'Authorization': token ?? '',
          'Accept': 'application/json',
        },
      );

      if (kDebugMode) {
        print('📍 Delete status: ${response.statusCode}');
        print('📍 Delete response: ${response.body}');
      }

      return Response(
        statusCode: response.statusCode,
        body: response.body.isNotEmpty ? json.decode(response.body) : null,
      );
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur deleteLocationWithTransfer: $e');
      }
      return Response(
        statusCode: 500,
        statusText: 'Erreur: ${e.toString()}',
      );
    }
  }

  Future<Response> updateLocation({
    required int locationId,
    required String name,
    required double latitude,
    required double longitude,
    bool isDefault = false,
  }) async {
    try {
      final token = _tempStorage.getAuthToken();
      if (kDebugMode) {
        print('🔑 Token pour mise à jour: $token');
      }

      // Utiliser MultipartRequest pour la compatibilité avec le parser côté serveur
      final request = http.MultipartRequest(
        'PUT',
        Uri.parse('${ApiConstants.baseUrl}/locations/$locationId/'),
      );

      request.headers.addAll({
        'Authorization': token ?? '',
        'Accept': 'application/json',
      });

      request.fields['name'] = name;
      request.fields['latitude'] = latitude.toString();
      request.fields['longitude'] = longitude.toString();
      request.fields['default'] = isDefault ? 'True' : 'False';

      if (kDebugMode) {
        print('📍 Données de mise à jour:');
        print('📍 Name: $name');
        print('📍 Latitude: $latitude');
        print('📍 Longitude: $longitude');
        print('📍 Default: ${isDefault ? 'True' : 'False'}');
      }

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (kDebugMode) {
        print('📍 Update URL: ${ApiConstants.baseUrl}/locations/$locationId/');
        print('📍 Update status: ${response.statusCode}');
        print('📍 Update response: ${response.body}');
      }

      final decodedBody = json.decode(response.body);

      if (decodedBody is Map<String, dynamic> &&
          decodedBody.containsKey('name')) {
        decodedBody['name'] = StringUtils.decodeString(decodedBody['name']);
      }

      return Response(
        statusCode: response.statusCode,
        body: decodedBody,
      );
    } catch (e, stackTrace) {
      if (kDebugMode) {
        print('❌ Erreur updateLocation: $e');
        print('📍 Stack trace: $stackTrace');
      }
      return Response(
        statusCode: 500,
        statusText: 'Erreur: ${e.toString()}',
      );
    }
  }

  Future<http.Response> addLocation(Map<String, dynamic> data) async {
    try {
      final token = _tempStorage.getAuthToken();

      if (kDebugMode) {
        print('📍 Ajout localisation - URL: ${ApiConstants.addLocation}');
        print('📍 Ajout localisation - Data: $data');
      }

      var request = http.MultipartRequest(
        'POST',
        Uri.parse(ApiConstants.addLocation),
      );

      request.headers['Authorization'] = token ?? '';

      data.forEach((key, value) {
        if (key == 'default') {
          request.fields[key] = value == true ? 'True' : 'False';
        } else {
          request.fields[key] = value.toString();
        }
      });

      if (kDebugMode) {
        print('📍 Champs formulaire: ${request.fields}');
      }

      var streamedResponse = await request.send();

      return await http.Response.fromStream(streamedResponse);
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur addLocation: $e');
      }
      rethrow;
    }
  }

  Future<http.Response> deleteLocation(int id) async {
    try {
      final token = _tempStorage.getAuthToken();

      if (kDebugMode) {
        print(
            '📍 Suppression localisation - URL: ${ApiConstants.deleteLocation(id)}');
      }

      return await http.delete(
        Uri.parse(ApiConstants.deleteLocation(id)),
        headers: {'Authorization': token ?? ''},
      );
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur deleteLocation: $e');
      }
      rethrow;
    }
  }
}
