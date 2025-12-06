import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:eachat/app/data/storage/temp_storage_service.dart';
import '../core/api_constants.dart';

class ProfileProvider extends GetxService {
  final _tempStorage = Get.find<TempStorageService>();

  Future<Response> getUserProfile(int userId) async {
    try {
      final token = _tempStorage.getAuthToken();
      if (kDebugMode) {
        print('🔑 Token pour requête profil: $token');
      }

      final url = Uri.parse(ApiConstants.userProfile).replace(
        queryParameters: {'user_id': userId.toString()},
      );

      final response = await http.get(
        url,
        headers: {
          'Authorization': token ?? '',
          'Accept': 'application/json',
        },
      );

      if (kDebugMode) {
        print('📍 URL profil appelée: $url');
        print('📍 Status code: ${response.statusCode}');
        print('📍 Response headers: ${response.headers}');
        if (response.body.length < 1000) {
          // Limiter la taille des logs
          print('📍 Response body: ${response.body}');
        } else {
          print('📍 Response body trop large pour être affiché en entier');
        }
      }

      if (response.statusCode != 200) {
        if (kDebugMode) {
          print(
              '❌ Erreur récupération profil: ${response.statusCode}, ${response.body}');
        }
        return Response(
          statusCode: response.statusCode,
          statusText: 'Erreur serveur: ${response.statusCode}',
          body: response.body.isNotEmpty ? jsonDecode(response.body) : {},
        );
      }
      final decodedBody = json.decode(response.body);
      return Response(
        statusCode: response.statusCode,
        body: decodedBody,
      );
    } catch (e) {
      if (kDebugMode) {
        print('❌ Exception dans getUserProfile: $e');
        print('❌ Trace: ${e is Error ? e.stackTrace : "Non disponible"}');
      }
      return Response(
        statusCode: 500,
        statusText: 'Erreur: ${e.toString()}',
      );
    }
  }

  Future<Response> verifyEmail(String token) async {
    try {
      final authToken = _tempStorage.getAuthToken();
      if (authToken == null) {
        return Response(
          statusCode: 401,
          statusText: 'Non autorisé: Token manquant',
        );
      }

      final url = Uri.parse('${ApiConstants.baseUrl}/user/verify-email/');

      final response = await http.post(
        url,
        headers: {
          'Authorization': authToken,
          'Content-Type': 'application/json',
        },
        body: json.encode({'token': token}),
      );

      if (kDebugMode) {
        print('📍 Vérification email status: ${response.statusCode}');
        print('📍 Vérification email réponse: ${response.body}');
      }

      return Response(
        statusCode: response.statusCode,
        body: response.body.isNotEmpty ? jsonDecode(response.body) : {},
      );
    } catch (e) {
      if (kDebugMode) {
        print('❌ Exception dans verifyEmail: $e');
      }
      return Response(
        statusCode: 500,
        statusText: 'Erreur: ${e.toString()}',
      );
    }
  }

  Future<Response> verifyMobile(String otp) async {
    try {
      final authToken = _tempStorage.getAuthToken();
      if (authToken == null) {
        return Response(
          statusCode: 401,
          statusText: 'Non autorisé: Token manquant',
        );
      }

      final url = Uri.parse('${ApiConstants.baseUrl}/user/verify-mobile/');

      final response = await http.post(
        url,
        headers: {
          'Authorization': authToken,
          'Content-Type': 'application/json',
        },
        body: json.encode({'otp': otp}),
      );

      if (kDebugMode) {
        print('📍 Vérification mobile status: ${response.statusCode}');
        print('📍 Vérification mobile réponse: ${response.body}');
      }

      return Response(
        statusCode: response.statusCode,
        body: response.body.isNotEmpty ? jsonDecode(response.body) : {},
      );
    } catch (e) {
      if (kDebugMode) {
        print('❌ Exception dans verifyMobile: $e');
      }
      return Response(
        statusCode: 500,
        statusText: 'Erreur: ${e.toString()}',
      );
    }
  }

  Future<Response> resendVerification(String type) async {
    try {
      final authToken = _tempStorage.getAuthToken();
      if (authToken == null) {
        return Response(
          statusCode: 401,
          statusText: 'Non autorisé: Token manquant',
        );
      }

      final url =
          Uri.parse('${ApiConstants.baseUrl}/user/resend-verification/');

      final response = await http.post(
        url,
        headers: {
          'Authorization': authToken,
          'Content-Type': 'application/json',
        },
        body: json.encode({'type': type}),
      );

      if (kDebugMode) {
        print('📍 Renvoie vérification status: ${response.statusCode}');
        print('📍 Renvoie vérification réponse: ${response.body}');
      }

      return Response(
        statusCode: response.statusCode,
        body: response.body.isNotEmpty ? jsonDecode(response.body) : {},
      );
    } catch (e) {
      if (kDebugMode) {
        print('❌ Exception dans resendVerification: $e');
      }
      return Response(
        statusCode: 500,
        statusText: 'Erreur: ${e.toString()}',
      );
    }
  }

  Future<Response> updateUserProfile(Map<String, dynamic> data,
      {File? image}) async {
    try {
      final token = _tempStorage.getAuthToken();
      if (token == null) {
        return Response(
          statusCode: 401,
          statusText: 'Non autorisé: Token manquant',
        );
      }

      var headers = {'Authorization': token};

      var request =
          http.MultipartRequest('PUT', Uri.parse(ApiConstants.userMe));
      request.headers.addAll(headers);

      if (kDebugMode) {
        print('📤 Mise à jour profil: Données envoyées: $data');
      }

      data.forEach((key, value) {
        if (value != null) {
          request.fields[key] = value.toString();
        }
      });

      if (image != null) {
        if (kDebugMode) {
          print('📤 Ajout d\'une image au profil: ${image.path}');
        }
        request.files
            .add(await http.MultipartFile.fromPath('profile', image.path));
      }

      var streamedResponse = await request.send();
      var response = await http.Response.fromStream(streamedResponse);

      if (kDebugMode) {
        print('📍 Mise à jour profil status: ${response.statusCode}');
        print('📍 Mise à jour profil réponse: ${response.body}');
      }

      return Response(
        statusCode: response.statusCode,
        body: response.body.isNotEmpty ? jsonDecode(response.body) : {},
      );
    } catch (e) {
      if (kDebugMode) {
        print('❌ Exception dans updateUserProfile: $e');
        print('❌ Trace: ${e is Error ? e.stackTrace : "Non disponible"}');
      }
      return Response(
        statusCode: 500,
        statusText: 'Erreur: ${e.toString()}',
      );
    }
  }
}
