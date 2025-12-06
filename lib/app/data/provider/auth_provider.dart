import 'package:flutter/foundation.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import 'package:http/http.dart' as http;
import 'package:eachat/app/data/storage/temp_storage_service.dart';
import 'dart:convert';
import 'dart:io';
import '../core/api_constants.dart';
import 'package:eachat/app/utils/string_utils.dart';

class AuthProvider extends GetxService {
  static AuthProvider get to => Get.find();
  final _tempStorage = Get.find<TempStorageService>();

  Future<Response> register({
    required String username,
    required String password,
    required String confirmPassword,
    required String firstname,
    required String lastname,
    required String mobileNumber,
    required DateTime birthday,
    required String gender,
    String? bio,
    File? profile,
    String accountType = 'personal',
    String? locationName,
    double? locationLatitude,
    double? locationLongitude,
    List<int>? categoryIds,
    String? appleUserId, // Nouveau paramètre pour Apple
  }) async {
    try {
      var request = http.MultipartRequest(
        'POST',
        Uri.parse(ApiConstants.register),
      );
      request.headers.addAll({
        'Accept': ApiConstants.defaultHeaders['Accept']!,
      });
      final formattedBirthday =
          "${birthday.year}-${birthday.month.toString().padLeft(2, '0')}-${birthday.day.toString().padLeft(2, '0')}";

      request.fields.addAll({
        'username': username,
        'password': password,
        'confirm_password': confirmPassword,
        'firstname': firstname,
        'lastname': lastname,
        'mobile_number': mobileNumber,
        'birthday': formattedBirthday,
        'gender': gender,
        'account_type': accountType,
        if (bio != null) 'bio': bio,
        if (appleUserId != null)
          'apple_user_id': appleUserId, // Ajouter apple_user_id si fourni
      });
      if (locationName != null &&
          locationLatitude != null &&
          locationLongitude != null) {
        request.fields['location_name'] = locationName;
        request.fields['location_latitude'] = locationLatitude.toString();
        request.fields['location_longitude'] = locationLongitude.toString();
      }
      if (categoryIds != null && categoryIds.isNotEmpty) {
        for (var id in categoryIds) {
          request.fields.addAll({'category_ids': id.toString()});
        }
      }

      if (profile != null) {
        // Vérifier que le fichier existe avant de l'ajouter
        if (await profile.exists()) {
          request.files.add(
            await http.MultipartFile.fromPath('profile', profile.path),
          );
          if (kDebugMode) {
            print('📎 Image de profil ajoutée: ${profile.path}');
          }
        } else {
          if (kDebugMode) {
            print(
                '⚠️ Fichier image introuvable: ${profile.path} - Inscription sans image');
          }
        }
      }

      if (kDebugMode) {
        print('📤 Envoi des données: ${request.fields}');
        print(
            '📤 Localisation: $locationName, $locationLatitude, $locationLongitude');
        print('📤 Catégories: $categoryIds');
      }

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (kDebugMode) {
        print('📥 Réponse Register - Status: ${response.statusCode}');
        print('📥 Réponse Register - Body: ${response.body}');
      }

      final decodedBody = json.decode(response.body);
      if (decodedBody is Map<String, dynamic>) {
        if (decodedBody.containsKey('user')) {
          decodedBody['user']['firstname'] =
              StringUtils.decodeString(decodedBody['user']['firstname'] ?? '');
          decodedBody['user']['lastname'] =
              StringUtils.decodeString(decodedBody['user']['lastname'] ?? '');
        }
        if (decodedBody.containsKey('message')) {
          decodedBody['message'] =
              StringUtils.decodeString(decodedBody['message'] ?? '');
        }
      }

      return Response(
        statusCode: response.statusCode,
        body: decodedBody,
      );
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur dans le provider Register: $e');
      }
      return Response(
        statusCode: 500,
        body: {'message': '${'auth.general_error'.tr()}: ${e.toString()}'},
      );
    }
  }

  Future<Response> loginWithGoogle(
      {required String idToken,
      required String accessToken,
      required String displayName,
      required String email,
      String? photoUrl}) async {
    try {
      if (kDebugMode) {
        print('🔍 Tentative de connexion avec Google pour: $email');
      }

      var request = http.MultipartRequest(
        'POST',
        Uri.parse('${ApiConstants.baseUrl}/auth/google/login/'),
      );

      request.headers.addAll({
        'Accept': ApiConstants.defaultHeaders['Accept']!,
      });

      request.fields.addAll({
        'id_token': idToken,
        'access_token': accessToken,
        'email': email,
        'display_name': displayName,
        if (photoUrl != null) 'photo_url': photoUrl,
      });

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (kDebugMode) {
        print('📥 Réponse Google login - Status: ${response.statusCode}');
        print('📥 Réponse Google login - Body: ${response.body}');
      }

      final decodedBody = json.decode(response.body);

      if (decodedBody is Map<String, dynamic>) {
        if (decodedBody.containsKey('user')) {
          decodedBody['user']['firstname'] =
              StringUtils.decodeString(decodedBody['user']['firstname'] ?? '');
          decodedBody['user']['lastname'] =
              StringUtils.decodeString(decodedBody['user']['lastname'] ?? '');
        }
        if (decodedBody.containsKey('message')) {
          decodedBody['message'] =
              StringUtils.decodeString(decodedBody['message'] ?? '');
        }
      }

      return Response(
        statusCode: response.statusCode,
        body: decodedBody,
      );
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur de login Google dans le provider: $e');
      }
      return Response(
        statusCode: 500,
        body: {'message': 'Une erreur est survenue: ${e.toString()}'},
      );
    }
  }

  Future<Response> registerWithGoogle({
    required String idToken,
    required String accessToken,
    required String email,
    required String username,
    required String firstname,
    required String lastname,
    String? photoUrl,
    required DateTime birthday,
    required String gender,
    required String bio,
    required String accountType,
    required String locationName,
    required double locationLatitude,
    required double locationLongitude,
    required List<int> categoryIds,
  }) async {
    try {
      var request = http.MultipartRequest(
        'POST',
        Uri.parse('${ApiConstants.baseUrl}/auth/google/register/'),
      );

      request.headers.addAll({
        'Accept': ApiConstants.defaultHeaders['Accept']!,
      });

      final formattedBirthday =
          "${birthday.year}-${birthday.month.toString().padLeft(2, '0')}-${birthday.day.toString().padLeft(2, '0')}";

      request.fields.addAll({
        'id_token': idToken,
        'access_token': accessToken,
        'email': email,
        'username': username,
        'firstname': firstname,
        'lastname': lastname,
        'birthday': formattedBirthday,
        'gender': gender,
        'bio': bio,
        'account_type': accountType,
        'location_name': locationName,
        'location_latitude': locationLatitude.toString(),
        'location_longitude': locationLongitude.toString(),
      });

      for (var id in categoryIds) {
        request.fields.addAll({'category_ids': id.toString()});
      }

      if (photoUrl != null && photoUrl.isNotEmpty) {
        request.fields['photo_url'] = photoUrl;
      }

      if (kDebugMode) {
        print('📤 Envoi des données Google Register: ${request.fields}');
      }

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (kDebugMode) {
        print('📥 Réponse Google Register - Status: ${response.statusCode}');
        print('📥 Réponse Google Register - Body: ${response.body}');
      }

      final decodedBody = json.decode(response.body);

      if (decodedBody is Map<String, dynamic>) {
        if (decodedBody.containsKey('user')) {
          decodedBody['user']['firstname'] =
              StringUtils.decodeString(decodedBody['user']['firstname'] ?? '');
          decodedBody['user']['lastname'] =
              StringUtils.decodeString(decodedBody['user']['lastname'] ?? '');
        }
        if (decodedBody.containsKey('message')) {
          decodedBody['message'] =
              StringUtils.decodeString(decodedBody['message'] ?? '');
        }
      }

      return Response(
        statusCode: response.statusCode,
        body: decodedBody,
      );
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur dans le provider Google Register: $e');
      }
      return Response(
        statusCode: 500,
        body: {'message': 'Une erreur est survenue: ${e.toString()}'},
      );
    }
  }

  Future<Response> logout({int? deviceId}) async {
    try {
      String url = ApiConstants.logout;
      if (deviceId != null) {
        url += '?device_id=$deviceId';
      }

      final response = await http.post(
        Uri.parse(url),
        headers: {
          'Authorization': _tempStorage.getAuthToken() ?? '',
        },
      );

      return Response(
        statusCode: response.statusCode,
        body: response.statusCode == 200
            ? {'success': true}
            : {'error': 'auth.logout_failed'.tr()},
      );
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur de déconnexion: $e');
      }
      return Response(
        statusCode: 500,
        body: {'error': e.toString()},
      );
    }
  }

  Future<Response> login({
    required String mobileNumber,
    required String password,
  }) async {
    try {
      if (kDebugMode) {
        print('🔍 Tentative de connexion pour: $mobileNumber');
      }

      var request = http.MultipartRequest(
        'POST',
        Uri.parse(ApiConstants.login),
      );

      request.fields.addAll({
        'mobile_number': mobileNumber,
        'password': password,
      });

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (kDebugMode) {
        print('📥 Réponse login - Status: ${response.statusCode}');
        print('📥 Réponse login - Body: ${response.body}');
      }

      final decodedBody = json.decode(response.body);

      if (decodedBody is Map<String, dynamic>) {
        if (decodedBody.containsKey('user')) {
          decodedBody['user']['firstname'] =
              StringUtils.decodeString(decodedBody['user']['firstname'] ?? '');
          decodedBody['user']['lastname'] =
              StringUtils.decodeString(decodedBody['user']['lastname'] ?? '');
        }
        if (decodedBody.containsKey('message')) {
          decodedBody['message'] =
              StringUtils.decodeString(decodedBody['message'] ?? '');
        }
      }

      return Response(
        statusCode: response.statusCode,
        body: decodedBody,
      );
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur de login dans le provider: $e');
      }
      return Response(
        statusCode: 500,
        body: {'message': '${'auth.general_error'.tr()}: ${e.toString()}'},
      );
    }
  }
}
