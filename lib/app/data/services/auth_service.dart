import 'dart:io';
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import 'package:eachat/app/data/provider/auth_provider.dart';
import 'package:eachat/app/data/services/fcm_service.dart';
import 'package:eachat/app/data/storage/temp_storage_service.dart';
import 'package:eachat/app/routes/app_pages.dart';
import '../models/ngoma_user.dart';
import 'package:get_storage/get_storage.dart';
import 'package:eachat/app/utils/string_utils.dart';
import 'package:eachat/app/data/core/ngoma_exception.dart';

class AuthService extends GetxService {
  static AuthService get to => Get.find();

  final _authProvider = Get.find<AuthProvider>();
  final _box = GetStorage();
  final _tempStorage = Get.find<TempStorageService>();

  final Rx<User?> _currentUser = Rx<User?>(null);
  User? get currentUser => _currentUser.value;

  @override
  void onInit() {
    super.onInit();
    _loadUserFromStorage();
  }

  Future<void> _loadUserFromStorage() async {
    final userJson = _box.read('user');
    if (userJson != null) {
      _currentUser.value = User.fromJson(userJson);
    }
  }

  Future<bool> register({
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
    String? appleUserId, // Paramètre explicite (garde pour compatibilité)
  }) async {
    try {
      if (kDebugMode) {
        print('🔍 DEBUG AuthService.register: DÉBUT');
        print('🔍 Paramètres reçus:');
        print('  - username: $username');
        print('  - firstname: $firstname');
        print('  - lastname: $lastname');
        print('  - mobileNumber: $mobileNumber');
        print('  - password: ${password.isEmpty == true ? "vide" : "présent"}');
        print('  - appleUserId: $appleUserId');
      }

      // 🍎 NOUVEAU: Détecter automatiquement si c'est un register Apple
      String? finalAppleUserId = appleUserId;
      String finalFirstname = firstname;
      String finalLastname = lastname;
      String finalMobileNumber = mobileNumber;
      String finalPassword = password;
      String finalConfirmPassword = confirmPassword;

      // Vérifier s'il y a des données Apple dans le storage
      final appleData = _tempStorage.getAppleData();
      if (kDebugMode) {
        print('🍎 DEBUG AuthService: Vérification TempStorage pour Apple...');
        print('🍎 AppleData dans storage: $appleData');
      }

      if (appleData != null && finalAppleUserId == null) {
        if (kDebugMode) {
          print('🍎 Données Apple détectées - basculement en mode Apple');
        }

        // Récupérer l'apple_user_id
        finalAppleUserId = appleData['userIdentifier'] as String?;

        // Utiliser les noms Apple si disponibles (fallback sur les données du form)
        final appleFirstname = appleData['givenName'] as String?;
        final appleLastname = appleData['familyName'] as String?;

        if (appleFirstname != null && appleFirstname.isNotEmpty) {
          finalFirstname = appleFirstname;
        }
        if (appleLastname != null && appleLastname.isNotEmpty) {
          finalLastname = appleLastname;
        }

        // Pour Apple: pas de mot de passe requis, mais garder le numéro de téléphone pour le nouveau flow
        finalPassword = '';
        finalConfirmPassword = '';
        // Garder le numéro de téléphone s'il existe (nouveau flow Apple avec OTP)
        if (mobileNumber.isNotEmpty) {
          finalMobileNumber = mobileNumber;
          if (kDebugMode) {
            print(
                '🍎 Numéro de téléphone conservé pour Apple: $finalMobileNumber');
          }
        } else {
          finalMobileNumber = '';
        }

        if (kDebugMode) {
          print('🍎 Apple User ID: $finalAppleUserId');
          print('🍎 Nom final: $finalFirstname $finalLastname');
          print('🍎 Mobile final: "$finalMobileNumber"');
          print('🍎 Password final: "$finalPassword"');
        }

        // Nettoyer les données Apple après utilisation
        _tempStorage.clearAppleData();
        if (kDebugMode) {
          print('🍎 Données Apple nettoyées du storage');
        }
      } else {
        if (kDebugMode) {
          print('🔍 Mode normal (non-Apple) - pas de modification des données');
        }
      }

      final apiGender = gender == 'Masculin' ? 'male' : 'female';
      final apiAccountType =
          accountType == 'Personnel' ? 'personal' : 'enterprise';

      if (kDebugMode) {
        print('🌐 Début appel API register');
        if (locationName != null) {
          print(
              '📍 Location: $locationName, Lat: $locationLatitude, Long: $locationLongitude');
        }
        if (categoryIds != null && categoryIds.isNotEmpty) {
          print('🏷️ Categories: $categoryIds');
        }
      }

      if (kDebugMode) {
        print('📤 Données finales envoyées au provider:');
        print('  - username: $username');
        print('  - password: "$finalPassword"');
        print('  - firstname: "$finalFirstname"');
        print('  - lastname: "$finalLastname"');
        print('  - mobileNumber: "$finalMobileNumber"');
        print('  - appleUserId: $finalAppleUserId');
      }

      final response = await _authProvider.register(
        username: username,
        password: finalPassword, // Utilise la valeur finale (vide pour Apple)
        confirmPassword:
            finalConfirmPassword, // Utilise la valeur finale (vide pour Apple)
        firstname: finalFirstname, // Utilise le nom Apple si disponible
        lastname: finalLastname, // Utilise le nom Apple si disponible
        mobileNumber: finalMobileNumber, // Vide pour Apple
        birthday: birthday,
        gender: apiGender,
        bio: bio,
        profile: profile,
        accountType: apiAccountType,
        locationName: locationName,
        locationLatitude: locationLatitude,
        locationLongitude: locationLongitude,
        categoryIds: categoryIds,
        appleUserId: finalAppleUserId, // apple_user_id détecté automatiquement
      );

      if (kDebugMode) {
        print('📥 Réponse API: ${response.statusCode}, Body: ${response.body}');
      }

      if (response.statusCode == 201 || response.statusCode == 200) {
        if (kDebugMode) {
          print('✅ Inscription réussie, sauvegarde session...');
        }
        final userData = response.body['user'] as Map<String, dynamic>;
        final token = response.body['token'] as String;
        userData['firstname'] = StringUtils.decodeString(userData['firstname']);
        userData['lastname'] = StringUtils.decodeString(userData['lastname']);

        final user = User.fromJson(userData);
        await _tempStorage.saveUserSession(token: token, user: user);
        return true;
      } else {
        String errorMessage = 'auth.registration_failed'.tr();
        if (response.body != null && response.body is Map<String, dynamic>) {
          final body = response.body as Map<String, dynamic>;
          if (body.containsKey('username') &&
              body['username'] is List &&
              body['username'].isNotEmpty) {
            errorMessage = body['username'][0];
          } else if (body.containsKey('error')) {
            errorMessage = body['error'];
          } else if (body.containsKey('detail')) {
            errorMessage = body['detail'];
          } else if (body.containsKey('message')) {
            errorMessage = body['message'];
          }
        }
        if (kDebugMode) {
          print('❌ Échec inscription: $errorMessage');
        }
        throw errorMessage;
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur inscription: $e');
      }
      rethrow;
    }
  }

  Future<bool> login({
    required String mobileNumber,
    required String password,
  }) async {
    try {
      if (kDebugMode) {
        print('🌐 Début appel API login pour: $mobileNumber');
      }
      final response = await _authProvider
          .login(
            mobileNumber: mobileNumber,
            password: password,
          )
          .timeout(
            const Duration(seconds: 30),
            onTimeout: () => throw NgomaException(
              message: 'auth.timeout_error'.tr(),
              code: ErrorCodes.timeout,
            ),
          );

      if (response.statusCode == 200 && response.body != null) {
        if (kDebugMode) {
          print('✅ Connexion réussie, sauvegarde session...');
        }

        final userData = response.body['user'] as Map<String, dynamic>;
        final token = response.body['token'] as String;
        var message = response.body['message'] as String;
        userData['firstname'] = StringUtils.decodeString(userData['firstname']);
        userData['lastname'] = StringUtils.decodeString(userData['lastname']);
        message = StringUtils.decodeString(message);

        final user = User.fromJson(userData);
        await _tempStorage.saveUserSession(token: token, user: user);
        _currentUser.value = user;

        if (kDebugMode) {
          print('✅ $message');
        }

        _registerFCMToken();

        return true;
      }

      if (response.statusCode == 401) {
        throw NgomaException(
          message: 'auth.invalid_credentials'.tr(),
          code: ErrorCodes.invalidCredentials,
        );
      } else if (response.statusCode == 403) {
        throw NgomaException(
          message: 'auth.account_locked'.tr(),
          code: ErrorCodes.accountLocked,
        );
      } else if (response.statusCode == 404) {
        throw NgomaException(
          message: 'auth.not_found'.tr(),
          code: ErrorCodes.notFound,
        );
      } else if (response.statusCode != null && response.statusCode! >= 500) {
        throw NgomaException(
          message: 'auth.server_error'.tr(),
          code: ErrorCodes.serverError,
        );
      }

      throw ErrorHandler.fromApiResponse(response.statusCode, response.body);
    } on SocketException {
      throw NgomaException(
        message: 'auth.network_error'.tr(),
        code: ErrorCodes.networkError,
      );
    } on TimeoutException {
      throw NgomaException(
        message: 'auth.timeout_error'.tr(),
        code: ErrorCodes.timeout,
      );
    } on NgomaException {
      rethrow;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur login inattendue: $e');
      }

      throw NgomaException(
        message: ErrorHandler.getErrorMessage(e),
        code: ErrorCodes.unknownError,
        technicalMessage: e.toString(),
      );
    }
  }

  void _registerFCMToken() async {
    try {
      if (Get.isRegistered<FCMService>()) {
        if (kDebugMode) {
          print('🔔 Tentative d\'enregistrement du token FCM...');
        }
        final fcmService = Get.find<FCMService>();

        if (!fcmService.isInitialized) {
          if (kDebugMode) {
            print('🔔 Initialisation du service FCM...');
          }
          await fcmService.init();
        }

        await fcmService.registerUserToken();

        if (kDebugMode) {
          print('🔔 Token FCM enregistré avec succès');
        }
      } else {
        if (kDebugMode) {
          print('🔔 Création et initialisation du service FCM...');
        }
        final fcmService = await FCMService().init();
        Get.put(fcmService, permanent: true);
        await fcmService.registerUserToken();
      }
    } catch (e) {
      if (kDebugMode) {
        print('⚠️ Erreur lors de l\'enregistrement du token FCM: $e');
      }
    }
  }

  Future<bool> logout({bool showLoader = true}) async {
    try {
      if (showLoader) {
        Get.dialog(
          const Center(
            child: CircularProgressIndicator(),
          ),
          barrierDismissible: false,
        );
      }

      final response = await _authProvider.logout();

      await _tempStorage.logout();
      _currentUser.value = null;

      if (showLoader) {
        Get.back();
      }

      Get.offAllNamed(Routes.MAIN, arguments: {'initialPage': 3});

      return response.statusCode == 200;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors de la déconnexion: $e');
      }

      if (showLoader) {
        Get.back();
      }

      await _tempStorage.logout();
      _currentUser.value = null;

      Get.offAllNamed(Routes.MAIN, arguments: {'initialPage': 3});

      return false;
    }
  }
}
