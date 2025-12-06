// lib/app/data/provider/profile_setting_provider.dart

import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../core/api_constants.dart';
import '../storage/temp_storage_service.dart';

class ProfileSettingProvider extends GetxService {
  final _tempStorage = Get.find<TempStorageService>();

  Future<Response> updateUserProfile(
    Map<String, dynamic> data, {
    File? image,
  }) async {
    try {
      final token = _tempStorage.getAuthToken();
      if (token == null) {
        return Response(
          statusCode: 401,
          statusText: 'Non autorisé: Token manquant',
        );
      }

      if (kDebugMode) {
        print('📤 Envoi de mise à jour de profil:');
        print(data);
      }

      if (image != null) {
        var request = http.MultipartRequest(
          'PUT',
          Uri.parse(ApiConstants.profileUpdate),
        );

        request.headers.addAll({
          'Authorization': token,
          'Accept': 'application/json',
        });

        data.forEach((key, value) {
          if (value != null) {
            if (value is List) {
              if (key == 'category_ids') {

                for (int i = 0; i < value.length; i++) {
                  request.fields["category_ids"] = value[i].toString();
                }
              } 
              else {
                for (int i = 0; i < value.length; i++) {
                  request.fields["$key[$i]"] = value[i].toString();
                }
              }
            } else {
              request.fields[key] = value.toString();
            }
          }
        });

        if (image.existsSync()) {
          request.files.add(
            await http.MultipartFile.fromPath('profile', image.path),
          );
        }

        final streamedResponse = await request.send();
        final response = await http.Response.fromStream(streamedResponse);

        if (kDebugMode) {
          print('📥 Réponse API: ${response.statusCode}');
          print('📥 Détails: ${response.body}');
        }

        return Response(
          statusCode: response.statusCode,
          body: response.body.isNotEmpty ? jsonDecode(response.body) : null,
        );
      } else {
        final response = await http.put(
          Uri.parse(ApiConstants.profileUpdate),
          headers: {
            'Authorization': token,
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          body: jsonEncode(data),
        );

        if (kDebugMode) {
          print('📥 Réponse API: ${response.statusCode}');
          print('📥 Détails: ${response.body}');
        }

        return Response(
          statusCode: response.statusCode,
          body: response.body.isNotEmpty ? jsonDecode(response.body) : null,
        );
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors de la mise à jour du profil: $e');
      }
      return Response(
        statusCode: 500,
        statusText: 'Erreur: ${e.toString()}',
      );
    }
  }

  Future<Response> verifyContact(String type, String token) async {
    try {
      final authToken = _tempStorage.getAuthToken();
      if (authToken == null) {
        return Response(
          statusCode: 401,
          statusText: 'Non autorisé: Token manquant',
        );
      }

      if (kDebugMode) {
        print('📤 Vérification de $type avec token: $token');
      }

      final response = await http.post(
        Uri.parse(ApiConstants.verifyContact),
        headers: {
          'Authorization': authToken,
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          'type': type, // 'email' ou 'phone'
          'token': token,
        }),
      );

      if (kDebugMode) {
        print('📥 Réponse API vérification: ${response.statusCode}');
        print('📥 Détails: ${response.body}');
      }

      return Response(
        statusCode: response.statusCode,
        body: response.body.isNotEmpty ? jsonDecode(response.body) : null,
      );
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors de la vérification: $e');
      }
      return Response(
        statusCode: 500,
        statusText: 'Erreur: ${e.toString()}',
      );
    }
  }


  Future<Response> resendVerification(String type) async {
    try {
      final token = _tempStorage.getAuthToken();
      if (token == null) {
        return Response(
          statusCode: 401,
          statusText: 'Non autorisé: Token manquant',
        );
      }

      if (kDebugMode) {
        print('📤 Demande de renvoi de code pour: $type');
      }

      final response = await http.post(
        Uri.parse(ApiConstants.resendVerification),
        headers: {
          'Authorization': token,
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          'type': type, // 'email' ou 'phone'
        }),
      );

      if (kDebugMode) {
        print('📥 Réponse API renvoi: ${response.statusCode}');
        print('📥 Détails: ${response.body}');
      }

      return Response(
        statusCode: response.statusCode,
        body: response.body.isNotEmpty ? jsonDecode(response.body) : null,
      );
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors du renvoi de code: $e');
      }
      return Response(
        statusCode: 500,
        statusText: 'Erreur: ${e.toString()}',
      );
    }
  }

  Future<Response> checkUsernameAvailability(String username) async {
    try {
      final token = _tempStorage.getAuthToken();
      if (token == null) {
        return Response(
          statusCode: 401,
          statusText: 'Non autorisé: Token manquant',
        );
      }

      final response = await http.post(
        Uri.parse(ApiConstants.checkUsername),
        headers: {
          'Authorization': token,
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({'username': username}),
      );

      if (kDebugMode) {
        print('📥 Check username response: ${response.statusCode}');
        print('📥 Response body: ${response.body}');
      }

      return Response(
        statusCode: response.statusCode,
        body: response.body.isNotEmpty ? jsonDecode(response.body) : null,
      );
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur check username: $e');
      }
      return Response(
        statusCode: 500,
        body: {'error': 'Erreur de connexion'},
      );
    }
  }

  Future<Response> getUserProfileSettings() async {
    try {
      final token = _tempStorage.getAuthToken();
      if (token == null) {
        return Response(
          statusCode: 401,
          statusText: 'Non autorisé: Token manquant',
        );
      }

      final response = await http.get(
        Uri.parse(ApiConstants.profileUpdate),
        headers: {
          'Authorization': token,
          'Accept': 'application/json',
        },
      );

      if (kDebugMode) {
        print('📥 Réponse API profil: ${response.statusCode}');
        if (response.statusCode == 200) {
          print('📥 Données reçues: ${response.body}');
        }
      }

      return Response(
        statusCode: response.statusCode,
        body: response.body.isNotEmpty ? jsonDecode(response.body) : null,
      );
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors de la récupération des paramètres: $e');
      }
      return Response(
        statusCode: 500,
        statusText: 'Erreur: ${e.toString()}',
      );
    }
  }
}