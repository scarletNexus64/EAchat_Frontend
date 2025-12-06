import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:eachat/app/data/core/api_constants.dart';
import 'package:eachat/app/data/models/ngoma_user.dart';
import 'package:eachat/app/data/storage/temp_storage_service.dart';
import 'package:eachat/app/routes/app_pages.dart';

/// Service unifié Apple gérant TOUT le flux Apple : connexion ET inscription
/// Ce service remplace complètement l'ancien flux mixte pour Apple
class AppleUnifiedService extends GetxService {
  static AppleUnifiedService get to => Get.find();

  final _tempStorage = Get.find<TempStorageService>();
  final isLoading = false.obs;
  final errorMessage = ''.obs;

  /// Inscription Apple complète après vérification OTP
  /// Utilise UNIQUEMENT l'API Apple unifiée, jamais l'ancien endpoint register
  Future<bool> completeAppleRegistration({
    required String phoneNumber,
    required String otpCode,
    required String appleUserId,
    required String username,
    required String firstname,
    required String lastname,
    required DateTime birthday,
    required String gender,
    String? bio,
    File? profileImage,
    required String accountType,
    required String locationName,
    required double locationLatitude,
    required double locationLongitude,
    required List<int> categoryIds,
  }) async {
    try {
      if (kDebugMode) {
        print('🍎🚀 DÉBUT AppleUnifiedService.completeAppleRegistration');
        print('🍎📱 Numéro: $phoneNumber');
        print('🍎🆔 Apple ID: $appleUserId');
        print('🍎👤 Username: $username');
        print(
            '🍎📍 Location: $locationName ($locationLatitude, $locationLongitude)');
        print('🍎🏷️ Categories: $categoryIds');
      }

      isLoading.value = true;
      errorMessage.value = '';

      // IMPORTANT: Utiliser UNIQUEMENT l'API Apple unifiée (nouveau endpoint dédié)
      final url = Uri.parse(
          '${ApiConstants.baseUrl}/auth/apple/complete-registration/');
      final request = http.MultipartRequest('POST', url);

      // Ajouter tous les champs requis
      request.fields.addAll({
        'mobile_number': phoneNumber,
        'otp_code': otpCode,
        'apple_user_id': appleUserId,
        'username': username,
        'firstname': firstname,
        'lastname': lastname,
        'birthday':
            birthday.toIso8601String().split('T')[0], // Format YYYY-MM-DD
        'gender': gender == 'Masculin' ? 'male' : 'female',
        'bio': bio ?? '',
        'account_type': accountType == 'Personnel' ? 'personal' : 'enterprise',
        'location_name': locationName,
        'location_latitude': locationLatitude.toString(),
        'location_longitude': locationLongitude.toString(),
      });

      // Ajouter les catégories
      for (int i = 0; i < categoryIds.length; i++) {
        request.fields['category_ids[$i]'] = categoryIds[i].toString();
      }

      // Ajouter l'image de profil si présente
      if (profileImage != null) {
        request.files.add(
          await http.MultipartFile.fromPath('profile', profileImage.path),
        );
      }

      if (kDebugMode) {
        print('🍎📤 Envoi requête Apple complète...');
        print('🍎🌐 URL: $url');
        print('🍎📋 Champs: ${request.fields}');
        print('🍎🖼️ Image: ${profileImage?.path ?? "Aucune"}');
      }

      // Envoyer la requête
      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);
      final responseData = json.decode(response.body);

      if (kDebugMode) {
        print('🍎📥 Réponse Apple: ${response.statusCode}');
        print('🍎📄 Body: ${response.body}');
      }

      if (response.statusCode == 201) {
        // ✅ Inscription Apple complète réussie
        if (kDebugMode) {
          print('🍎✅ Inscription Apple complète réussie !');
        }

        await _handleSuccessfulAppleAuth(
            responseData, 'Inscription Apple réussie !');
        return true;
      } else if (response.statusCode == 200) {
        // ✅ Connexion réussie (utilisateur existant)
        if (kDebugMode) {
          print('🍎✅ Connexion Apple réussie (utilisateur existant) !');
        }

        await _handleSuccessfulAppleAuth(
            responseData, 'Connexion Apple réussie !');
        return true;
      } else if (response.statusCode == 400) {
        // ❌ Erreur - compte existe déjà ou autre problème
        final errorMsg = responseData['error'] ??
            responseData['message'] ??
            'Erreur inconnue';

        if (kDebugMode) {
          print('🍎❌ Erreur Apple 400: $errorMsg');
        }

        errorMessage.value = errorMsg;

        Get.snackbar(
          'Erreur Apple',
          errorMsg,
          backgroundColor: Colors.red,
          colorText: Colors.white,
          duration: const Duration(seconds: 4),
        );

        return false;
      } else {
        // ❌ Autre erreur
        final errorMsg =
            responseData['message'] ?? 'Erreur serveur ${response.statusCode}';

        if (kDebugMode) {
          print('🍎❌ Erreur Apple ${response.statusCode}: $errorMsg');
        }

        errorMessage.value = errorMsg;
        throw Exception(errorMsg);
      }
    } catch (e) {
      if (kDebugMode) {
        print('🍎💥 Exception AppleUnifiedService: $e');
      }

      errorMessage.value = e.toString();

      Get.snackbar(
        'Erreur',
        'Erreur lors de l\'inscription Apple: $e',
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );

      return false;
    } finally {
      isLoading.value = false;
    }
  }

  /// Gérer une authentification Apple réussie (inscription ou connexion)
  Future<void> _handleSuccessfulAppleAuth(
      Map<String, dynamic> responseData, String successMessage) async {
    try {
      if (kDebugMode) {
        print('🍎🔍 _handleSuccessfulAppleAuth - responseData: $responseData');
      }

      // Vérifier que les données nécessaires sont présentes
      if (responseData['user'] == null || responseData['token'] == null) {
        throw Exception(
            'Données utilisateur ou token manquants dans la réponse');
      }

      // Sauvegarder la session
      final userData = responseData['user'] as Map<String, dynamic>;
      final token = responseData['token'] as String;
      final isNewUser = responseData['is_new_user'] == true;

      await _tempStorage.saveUserSession(
          token: token, user: User.fromJson(userData));

      // Nettoyer TOUTES les données temporaires Apple
      _tempStorage.clearAppleData();
      await _tempStorage.clearRegistrationData();

      if (kDebugMode) {
        print(
            '🍎✅ Session sauvegardée - ${isNewUser ? "Nouveau" : "Existant"} utilisateur: ${userData['username']}');
        print('🍎🧹 Données temporaires nettoyées');
      }

      // Afficher le message de succès
      Get.snackbar(
        'Succès',
        successMessage,
        backgroundColor: Colors.green.withValues(alpha: 0.8),
        colorText: Colors.white,
        duration: const Duration(seconds: 3),
      );

      // Attendre un peu pour laisser le snackbar s'afficher
      await Future.delayed(const Duration(milliseconds: 1000));

      if (kDebugMode) {
        print('🍎🏠 Redirection vers MAIN');
      }

      // Rediriger vers la page d'accueil
      Get.offAllNamed(Routes.MAIN);
    } catch (e) {
      if (kDebugMode) {
        print('🍎💥 Erreur _handleSuccessfulAppleAuth: $e');
      }
      rethrow;
    }
  }

  /// Connexion Apple directe (sans inscription)
  Future<bool> loginWithApple({
    required String phoneNumber,
    required String otpCode,
    required String appleUserId,
  }) async {
    try {
      if (kDebugMode) {
        print('🍎🔐 DÉBUT loginWithApple');
        print('🍎📱 Numéro: $phoneNumber');
        print('🍎🆔 Apple ID: $appleUserId');
      }

      isLoading.value = true;
      errorMessage.value = '';

      final url =
          Uri.parse('${ApiConstants.baseUrl}/auth/apple/login-with-phone/');
      final request = http.MultipartRequest('POST', url);

      request.fields.addAll({
        'mobile_number': phoneNumber,
        'otp_code': otpCode,
        'apple_user_id': appleUserId,
      });

      if (kDebugMode) {
        print('🍎📤 Envoi requête login Apple...');
      }

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);
      final responseData = json.decode(response.body);

      if (kDebugMode) {
        print('🍎📥 Réponse login: ${response.statusCode}');
        print('🍎📄 Body: ${response.body}');
      }

      if (response.statusCode == 200) {
        // ✅ Connexion réussie
        await _handleSuccessfulAppleAuth(
            responseData, 'Connexion Apple réussie !');
        return true;
      } else if (response.statusCode == 202) {
        // 🆕 Nouveau compte - doit passer par l'inscription complète
        if (kDebugMode) {
          print('🍎🆕 Nouveau compte détecté - inscription requise');
        }
        return false; // Le contrôleur gérera la redirection vers inscription
      } else {
        final errorMsg = responseData['message'] ?? 'Erreur de connexion Apple';
        errorMessage.value = errorMsg;
        throw Exception(errorMsg);
      }
    } catch (e) {
      if (kDebugMode) {
        print('🍎💥 Erreur loginWithApple: $e');
      }

      errorMessage.value = e.toString();
      return false;
    } finally {
      isLoading.value = false;
    }
  }
}
