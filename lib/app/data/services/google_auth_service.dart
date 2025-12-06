import 'dart:math';
import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:eachat/app/data/storage/temp_storage_service.dart';
import 'package:eachat/app/routes/app_pages.dart';
import 'package:eachat/app/data/models/ngoma_user.dart' as ngoma_user;
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../core/api_constants.dart';

import 'package:eachat/app/data/provider/category_provider.dart';
import 'package:eachat/app/data/models/ngoma_category.dart' as ngoma_category;

class GoogleAuthService extends GetxService {
  static GoogleAuthService get to => Get.find();

  final _googleSignIn = GoogleSignIn(
    scopes: ['email', 'profile'],
    // Décommente ceci pour le Web Client ID configuré dans la Google Cloud Console
    // serverClientId: 'WEB_CLIENT_ID',
  );

  final _tempStorage = Get.find<TempStorageService>();
  final _connectivity = Connectivity();

  final isLoading = false.obs;
  final errorMessage = ''.obs;
  final retryCount = 0.obs;

  static const int _maxRetries = 3;
  static const Duration _signInTimeout = Duration(seconds: 30);
  static const Duration _authTimeout = Duration(seconds: 15);
  static const Duration _apiTimeout = Duration(seconds: 20);
  static const Duration _retryDelay = Duration(seconds: 2);

  @override
  void onInit() {
    super.onInit();
    if (kDebugMode) {
      print('🔍 GoogleAuthService initialisé');
    }
  }

  Future<bool> _checkConnectivity() async {
    final result = await _connectivity.checkConnectivity();
    final hasConnection = result != ConnectivityResult.none;

    if (kDebugMode) {
      print(
          '🌐 État de la connexion internet: ${hasConnection ? "Disponible" : "Non disponible"}');
    }

    return hasConnection;
  }

  Future<void> signInWithGoogle() async {
    if (kDebugMode) {
      print('🔍 Début de la connexion Google');
    }

    retryCount.value = 0;
    isLoading.value = true;
    errorMessage.value = '';

    try {
      if (!await _checkConnectivity()) {
        throw Exception(
            'Aucune connexion internet. Veuillez vérifier votre réseau et réessayer.');
      }

      await _googleSignIn.signOut();

      if (kDebugMode) {
        print('📱 Vérification de disponibilité des services Google...');
        try {
          // Vérification des scopes disponibles (GoogleSignIn n'a pas canAccessScopes)
          print('📱 Scopes Google configurés: ${_googleSignIn.scopes}');
        } catch (e) {
          print('⚠️ Impossible de vérifier la disponibilité: $e');
        }
      }

      GoogleSignInAccount? googleUser;
      GoogleSignInAuthentication? googleAuth;

      for (int attempt = 0; attempt < _maxRetries; attempt++) {
        retryCount.value = attempt;

        if (attempt > 0) {
          if (kDebugMode) {
            print(
                '🔄 Nouvelle tentative de connexion Google (${attempt + 1}/$_maxRetries)');
          }

          await Future.delayed(_retryDelay * (attempt + 1));
        }

        try {
          googleUser = await _googleSignIn.signIn().timeout(_signInTimeout);

          if (googleUser == null) {
            if (kDebugMode) {
              print('⚠️ Connexion Google annulée par l\'utilisateur');
            }
            isLoading.value = false;
            return;
          }
          googleAuth = await googleUser.authentication.timeout(_authTimeout);

          if (kDebugMode) {
            print(
                '✅ Authentification Google réussie pour: ${googleUser.email}');
            print('📱 Informations récupérées: ${googleUser.displayName}');
            final hasIdToken =
                googleAuth.idToken != null && googleAuth.idToken!.isNotEmpty;
            final hasAccessToken = googleAuth.accessToken != null &&
                googleAuth.accessToken!.isNotEmpty;
            print(
                '🔑 Tokens Google: idToken=$hasIdToken, accessToken=$hasAccessToken');
          }

          if (googleAuth.accessToken == null ||
              googleAuth.accessToken!.isEmpty) {
            throw Exception(
                'Le token d\'accès Google est manquant ou invalide');
          }

          break;
        } catch (e) {
          final isLastAttempt = attempt == _maxRetries - 1;

          if (kDebugMode) {
            print('⚠️ Erreur lors de la tentative ${attempt + 1}: $e');
          }

          if (e.toString().contains('network_error') ||
              e.toString().contains('ApiException: 7') ||
              e is TimeoutException ||
              e is SocketException) {
            if (isLastAttempt) {
              throw Exception(
                  'Problème de connexion au service Google. Veuillez vérifier votre réseau et réessayer.');
            }
            continue;
          } else {
            rethrow;
          }
        }
      }

      if (googleUser == null || googleAuth == null) {
        throw Exception(
            'Authentification Google échouée après plusieurs tentatives');
      }

      http.Response? response;
      for (int attempt = 0; attempt < _maxRetries; attempt++) {
        try {
          response = await _loginWithGoogle(
                  idToken: googleAuth.idToken ?? "",
                  accessToken: googleAuth.accessToken!,
                  email: googleUser.email,
                  displayName: googleUser.displayName ?? '',
                  photoUrl: googleUser.photoUrl)
              .timeout(_apiTimeout);

          break;
        } catch (e) {
          final isLastAttempt = attempt == _maxRetries - 1;

          if (kDebugMode) {
            print(
                '⚠️ Erreur lors de l\'appel API (tentative ${attempt + 1}): $e');
          }

          if (e is TimeoutException || e is SocketException) {
            if (isLastAttempt) {
              throw Exception(
                  'Problème de connexion au serveur. Veuillez vérifier votre réseau et réessayer.');
            }
            await Future.delayed(_retryDelay * (attempt + 1));
            continue;
          } else {
            rethrow;
          }
        }
      }

      if (response == null) {
        throw Exception(
            'Échec de communication avec le serveur après plusieurs tentatives');
      }

      if (response.statusCode == 200) {
        final responseData = json.decode(response.body);

        if (!responseData.containsKey('user') ||
            !responseData.containsKey('token')) {
          throw Exception('Réponse du serveur incomplète');
        }

        final userMap = responseData['user'] as Map<String, dynamic>;
        final token = responseData['token'] as String;

        try {
          final user = ngoma_user.User.fromJson(userMap);
          await _tempStorage.saveUserSession(token: token, user: user);

          if (kDebugMode) {
            print('✅ Connexion réussie avec l\'utilisateur: ${user.username}');
          }

          Get.offAllNamed(Routes.MAIN);
          return;
        } catch (e) {
          if (kDebugMode) print('❌ Erreur conversion User: $e');
          throw Exception('Erreur lors du traitement des données utilisateur');
        }
      } else if (response.statusCode == 404) {
        if (kDebugMode) {
          print('⚠️ Utilisateur Google non trouvé - préparation inscription');
        }

        final nameComponents = googleUser.displayName?.split(' ') ?? [];
        final firstName = nameComponents.isNotEmpty ? nameComponents[0] : '';
        final lastName = nameComponents.length > 1
            ? nameComponents.sublist(1).join(' ')
            : '';

        await _tempStorage.saveGoogleData(
            email: googleUser.email,
            displayName: googleUser.displayName ?? '',
            photoUrl: googleUser.photoUrl ?? '',
            idToken: googleAuth.idToken ?? '',
            accessToken: googleAuth.accessToken!,
            firstName: firstName,
            lastName: lastName);

        Get.offNamed(Routes.REGISTERSTEP1);
        return;
      } else {
        String errorMsg = 'Erreur serveur inconnue';
        try {
          final responseData = json.decode(response.body);
          errorMsg = responseData['message'] ?? errorMsg;
        } catch (_) {/* Ignorer si erreur de parse */}

        throw Exception(
            'Erreur de connexion: $errorMsg (Code: ${response.statusCode})');
      }
    } catch (e) {
      errorMessage.value = e.toString();
      if (kDebugMode) print('❌ Exception Google Sign In: $e');

      String userMessage = e.toString();

      if (e.toString().contains('network_error') ||
          e.toString().contains('ApiException: 7') ||
          e.toString().contains('TimeoutException') ||
          e.toString().contains('SocketException')) {
        userMessage =
            'Problème de connexion au service Google. Veuillez vérifier votre connexion internet et réessayer.';
      } else if (e.toString().contains('sign_in_canceled')) {
        userMessage = 'Connexion Google annulée.';
      }

      Get.snackbar('Erreur de connexion Google', userMessage,
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red,
          colorText: Colors.white,
          duration: const Duration(seconds: 5),
          mainButton: TextButton(
            onPressed: () {
              Get.closeCurrentSnackbar();
              signInWithGoogle();
            },
            child:
                const Text('Réessayer', style: TextStyle(color: Colors.white)),
          ));
    } finally {
      isLoading.value = false;
    }
  }

  Future<http.Response> _loginWithGoogle(
      {required String idToken,
      required String accessToken,
      required String email,
      required String displayName,
      String? photoUrl}) async {
    final url = Uri.parse('${ApiConstants.baseUrl}/auth/google/login/');

    final request = http.MultipartRequest('POST', url);
    request.headers.addAll({
      'Accept': 'application/json',
      'Connection': 'keep-alive',
      'User-Agent': 'NgomaApp/${kDebugMode ? 'DEBUG' : 'RELEASE'}',
    });

    request.fields.addAll({
      'id_token': idToken,
      'access_token': accessToken,
      'email': email,
      'display_name': displayName,
    });

    if (photoUrl != null && photoUrl.isNotEmpty) {
      request.fields['photo_url'] = photoUrl;
    }

    if (kDebugMode) {
      print('📤 Envoi requête login Google');
    }

    try {
      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (kDebugMode) {
        print('📥 Réponse Google login - Status: ${response.statusCode}');
        print(
            '📥 Réponse Google login - Corps: ${response.body.substring(0, min(response.body.length, 200))}...');
      }

      return response;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors de l\'appel API login: $e');
      }

      if (e is SocketException) {
        throw Exception(
            'Problème de connexion au serveur. Veuillez vérifier votre réseau.');
      } else if (e is TimeoutException) {
        throw Exception(
            'Le serveur met trop de temps à répondre. Veuillez réessayer.');
      }

      rethrow;
    }
  }

  /// Complétion de l'inscription Google
  Future<bool> completeGoogleRegistration(
      {required DateTime birthday,
      required String gender,
      String? bio,
      required String accountType,
      required String locationName,
      required double locationLatitude,
      required double locationLongitude,
      required int categoryId}) async {
    try {
      if (!await _checkConnectivity()) {
        throw Exception(
            'Aucune connexion internet. Veuillez vérifier votre réseau et réessayer.');
      }

      isLoading.value = true;
      errorMessage.value = '';

      final googleData = _tempStorage.getGoogleData();
      if (googleData == null) {
        throw Exception(
            'Aucune donnée Google trouvée. Veuillez recommencer le processus de connexion.');
      }

      final email = googleData['email'] as String?;
      final accessToken = googleData['accessToken'] as String?;

      if (email == null || accessToken == null) {
        throw Exception(
            'Données Google incomplètes. Veuillez vous reconnecter avec Google.');
      }

      final username = email.split('@')[0];

      final firstName = googleData['firstName'] as String? ?? '';
      final lastName = googleData['lastName'] as String? ?? '';
      final photoUrl = googleData['photoUrl'] as String?;
      final idToken = googleData['idToken'] as String? ?? '';

      try {
        if (kDebugMode) {
          print('🏷️ Tentative de sauvegarde de la catégorie: $categoryId');
        }

        if (Get.isRegistered<CategoryProvider>()) {
          final categoryProvider = Get.find<CategoryProvider>();
          final response = await categoryProvider.getAllCategories();

          if (response.statusCode == 200 && response.body != null) {
            final Map<String, dynamic> data = response.body!;

            if (data.containsKey('categories')) {
              final List<dynamic> categoriesData = data['categories'];
              final categories = categoriesData
                  .map((data) => ngoma_category.Category.fromJson(
                      data as Map<String, dynamic>))
                  .toList();

              final category = categories.firstWhere(
                (c) => c.id == categoryId,
                orElse: () => ngoma_category.Category(
                    id: categoryId, name: 'Category $categoryId'),
              );

              await _tempStorage.saveUserCategories([category]);

              if (kDebugMode) {
                print('✅ Catégorie sauvegardée: ${category.name}');
              }
            }
          }
        }
      } catch (e) {
        if (kDebugMode) {
          print('⚠️ Erreur lors de la sauvegarde de la catégorie: $e');
        }
      }

      http.Response? response;
      for (int attempt = 0; attempt < _maxRetries; attempt++) {
        try {
          final url =
              Uri.parse('${ApiConstants.baseUrl}/auth/google/register/');

          final request = http.MultipartRequest('POST', url);
          request.headers.addAll({
            'Accept': 'application/json',
            'Connection': 'keep-alive',
            'User-Agent': 'NgomaApp/${kDebugMode ? 'DEBUG' : 'RELEASE'}',
          });

          request.fields.addAll({
            'id_token': idToken,
            'access_token': accessToken,
            'email': email,
            'username': username,
            'firstname': firstName,
            'lastname': lastName,
            'birthday':
                '${birthday.year}-${birthday.month.toString().padLeft(2, '0')}-${birthday.day.toString().padLeft(2, '0')}',
            'gender': gender == 'Masculin' ? 'male' : 'female',
            'account_type':
                accountType == 'Personnel' ? 'personal' : 'enterprise',
            'location_name': locationName,
            'location_latitude': locationLatitude.toString(),
            'location_longitude': locationLongitude.toString(),
            'category_ids': categoryId.toString(),
          });

          if (bio != null && bio.isNotEmpty) {
            request.fields['bio'] = bio;
          }

          if (photoUrl != null && photoUrl.isNotEmpty) {
            request.fields['photo_url'] = photoUrl;
          }

          if (kDebugMode) {
            print(
                '📤 Envoi requête inscription Google (tentative ${attempt + 1})');
          }

          final streamedResponse = await request.send().timeout(_apiTimeout);
          response = await http.Response.fromStream(streamedResponse);

          if (kDebugMode) {
            print('📥 Réponse inscription - Status: ${response.statusCode}');
            print(
                '📥 Réponse inscription - Corps: ${response.body.substring(0, min(response.body.length, 200))}...');
          }

          break;
        } catch (e) {
          final isLastAttempt = attempt == _maxRetries - 1;

          if (kDebugMode) {
            print(
                '⚠️ Erreur lors de l\'appel API d\'inscription (tentative ${attempt + 1}): $e');
          }

          if (e is TimeoutException || e is SocketException) {
            if (isLastAttempt) {
              throw Exception(
                  'Problème de connexion au serveur. Veuillez vérifier votre réseau et réessayer.');
            }
            await Future.delayed(_retryDelay * (attempt + 1));
            continue;
          } else {
            rethrow;
          }
        }
      }

      if (response == null) {
        throw Exception(
            'Échec de communication avec le serveur après plusieurs tentatives');
      }

      if (response.statusCode == 201) {
        final responseData = json.decode(response.body);

        if (!responseData.containsKey('user') ||
            !responseData.containsKey('token')) {
          throw Exception('Réponse du serveur incomplète');
        }

        final userMap = responseData['user'] as Map<String, dynamic>;
        final token = responseData['token'] as String;

        try {
          final user = ngoma_user.User.fromJson(userMap);
          await _tempStorage.saveUserSession(token: token, user: user);

          // Nettoyer les données temporaires
          await _tempStorage.clearGoogleData();

          if (kDebugMode) {
            print(
                '✅ Inscription réussie pour l\'utilisateur: ${user.username}');
          }
          Get.offAllNamed(Routes.REGISTERDONE);
          return true;
        } catch (e) {
          if (kDebugMode) print('❌ Erreur conversion User: $e');
          throw Exception('Erreur lors du traitement des données utilisateur');
        }
      } else {
        // Erreur
        String errorMsg = 'Erreur serveur inconnue';
        try {
          final responseData = json.decode(response.body);
          errorMsg = responseData['message'] ?? errorMsg;
        } catch (_) {/* Ignorer si erreur de parse */}

        throw Exception(
            'Erreur d\'inscription: $errorMsg (Code: ${response.statusCode})');
      }
    } catch (e) {
      errorMessage.value = e.toString();
      if (kDebugMode) print('❌ Exception inscription Google: $e');

      String userMessage = e.toString();

      if (e.toString().contains('TimeoutException') ||
          e.toString().contains('SocketException') ||
          e.toString().contains('Problème de connexion')) {
        userMessage =
            'Problème de connexion au serveur. Veuillez vérifier votre réseau et réessayer.';
      }

      Get.snackbar('Erreur d\'inscription Google', userMessage,
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red,
          colorText: Colors.white,
          duration: const Duration(seconds: 5),
          mainButton: TextButton(
            onPressed: () {
              Get.closeCurrentSnackbar();
              completeGoogleRegistration(
                  birthday: birthday,
                  gender: gender,
                  bio: bio,
                  accountType: accountType,
                  locationName: locationName,
                  locationLatitude: locationLatitude,
                  locationLongitude: locationLongitude,
                  categoryId: categoryId);
            },
            child:
                const Text('Réessayer', style: TextStyle(color: Colors.white)),
          ));
      return false;
    } finally {
      isLoading.value = false;
    }
  }
}
