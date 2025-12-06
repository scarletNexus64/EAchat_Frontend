import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:eachat/app/data/storage/temp_storage_service.dart';
import 'package:eachat/app/routes/app_pages.dart';
import 'auth_service.dart';

class AppleAuthService extends GetxService {
  static AppleAuthService get to => Get.find();

  final _tempStorage = Get.find<TempStorageService>();
  final _connectivity = Connectivity();

  final isLoading = false.obs;
  final errorMessage = ''.obs;

  static const Duration _apiTimeout = Duration(seconds: 20);

  @override
  void onInit() {
    super.onInit();
    if (kDebugMode) {
      print('🍎 AppleAuthService initialisé');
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

  /// Vérifie si Sign in with Apple est disponible sur cet appareil
  Future<bool> isAppleSignInAvailable() async {
    try {
      return await SignInWithApple.isAvailable();
    } catch (e) {
      if (kDebugMode) {
        print('⚠️ Erreur vérification disponibilité Apple Sign In: $e');
      }
      return false;
    }
  }

  /// Connexion avec Apple
  Future<void> signInWithApple() async {
    isLoading.value = true;
    errorMessage.value = '';

    try {
      // Vérifier la connexion internet
      if (!await _checkConnectivity()) {
        throw Exception(
            'Aucune connexion internet. Veuillez vérifier votre réseau et réessayer.');
      }

      // Vérifier la disponibilité de Sign in with Apple
      if (!await isAppleSignInAvailable()) {
        throw Exception(
            'Sign in with Apple n\'est pas disponible sur cet appareil');
      }

      // Générer un nonce pour la sécurité (optionnel mais recommandé)
      final rawNonce = _generateNonce();

      // Demander l'autorisation Apple
      final credential = await SignInWithApple.getAppleIDCredential(
        scopes: [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
        nonce: rawNonce,
      );

      if (kDebugMode) {
        print('✅ Authentification Apple réussie');
        print('🍎 User ID: ${credential.userIdentifier}');
        print('🍎 Email: ${credential.email ?? "Non fourni"}');
        print(
            '🍎 Nom: ${credential.givenName ?? ""} ${credential.familyName ?? ""}');
        print(
            '🍎 Authorization Code présent: ${credential.authorizationCode.isNotEmpty}');
        print('🍎 Identity Token présent: ${credential.identityToken != null}');
      }

      // Stocker temporairement les données Apple
      _tempStorage.saveAppleData({
        'userIdentifier': credential.userIdentifier,
        'email': credential.email,
        'givenName': credential.givenName,
        'familyName': credential.familyName,
        'authorizationCode': credential.authorizationCode,
        'identityToken': credential.identityToken,
      });

      // NOUVEAU FLUX UNIFIÉ : Toujours rediriger vers vérification numéro
      // Le backend décide automatiquement entre login et register
      if (kDebugMode) {
        print(
            '🍎 Apple authentifié, redirection vers vérification numéro unifié');
      }

      // Un seul flow : vérification numéro puis le backend décide automatiquement
      Get.toNamed(Routes.APPLE_PHONE_VERIFICATION, arguments: {
        'flow_type': 'unified' // Nouveau type unifié
      });
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur Apple Sign-In: $e');
      }

      if (e is SignInWithAppleAuthorizationException) {
        if (e.code == AuthorizationErrorCode.canceled) {
          errorMessage.value = 'Connexion Apple annulée';
        } else if (e.code == AuthorizationErrorCode.failed) {
          errorMessage.value = 'Échec de l\'authentification Apple';
        } else {
          errorMessage.value = 'Erreur d\'autorisation Apple: ${e.message}';
        }
      } else {
        errorMessage.value =
            'Non disponible, veuillez passer par Google votre le numero mobile.';
      }

      Get.snackbar(
        'Oups',
        errorMessage.value,
        backgroundColor: Colors.red,
        colorText: Colors.white,
        duration: const Duration(seconds: 3),
      );
    } finally {
      isLoading.value = false;
    }
  }

  // SUPPRIMÉ : _attemptAppleLogin - remplacé par le flux unifié dans OtpController

  /// ⚠️ OBSOLÈTE - AuthService.register() détecte automatiquement Apple maintenant
  /// Complétion de l'inscription Apple
  Future<bool> completeAppleRegistration({
    required DateTime birthday,
    required String gender,
    String? bio,
    required String accountType,
    required String locationName,
    required double locationLatitude,
    required double locationLongitude,
    required List<int> categoryIds,
  }) async {
    try {
      if (!await _checkConnectivity()) {
        throw Exception(
            'Aucune connexion internet. Veuillez vérifier votre réseau et réessayer.');
      }

      isLoading.value = true;
      errorMessage.value = '';

      final appleData = _tempStorage.getAppleData();
      if (appleData == null) {
        throw Exception(
            'Aucune donnée Apple trouvée. Veuillez recommencer le processus de connexion.');
      }

      final identityToken = appleData['identityToken'] as String?;
      final authorizationCode = appleData['authorizationCode'] as String?;
      final userIdentifier = appleData['userIdentifier'] as String?;

      if (identityToken == null ||
          authorizationCode == null ||
          userIdentifier == null) {
        throw Exception(
            'Données Apple incomplètes. Veuillez vous reconnecter avec Apple.');
      }

      // Générer un username à partir de l'email ou de l'identifiant Apple
      final email = appleData['email'] as String?;
      final username =
          email?.split('@')[0] ?? 'user_${userIdentifier.substring(0, 8)}';

      final givenName = appleData['givenName'] as String? ?? '';
      final familyName = appleData['familyName'] as String? ?? '';

      // Utiliser le service AuthService normal avec apple_user_id
      final authService = Get.find<AuthService>();
      final success = await authService.register(
        username: username,
        password: '', // Pas de mot de passe pour Apple
        confirmPassword: '', // Pas de mot de passe pour Apple
        firstname: givenName.isNotEmpty ? givenName : 'Utilisateur',
        lastname: familyName.isNotEmpty ? familyName : 'Apple',
        mobileNumber: '', // Pas de numéro pour Apple
        birthday: birthday,
        gender: gender,
        bio: bio,
        accountType: accountType,
        locationName: locationName,
        locationLatitude: locationLatitude,
        locationLongitude: locationLongitude,
        categoryIds: categoryIds,
        appleUserId: userIdentifier, // Passer l'apple_user_id
      );

      if (success) {
        // Nettoyer les données temporaires Apple après succès
        _tempStorage.clearAppleData();

        // Rediriger vers la page principale
        Get.offAllNamed(Routes.MAIN);

        Get.snackbar(
          'Succès',
          'Inscription Apple réussie',
          backgroundColor: Colors.green,
          colorText: Colors.white,
          duration: const Duration(seconds: 2),
        );

        return true;
      } else {
        throw Exception('Erreur lors de l\'inscription Apple');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur completeAppleRegistration: $e');
      }
      errorMessage.value = e.toString();
      Get.snackbar(
        'Erreur',
        errorMessage.value,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
      return false;
    } finally {
      isLoading.value = false;
    }
  }

  /// Génère un nonce aléatoire pour la sécurité
  String _generateNonce([int length = 32]) {
    const charset =
        '0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._';
    final random = Random.secure();
    return List.generate(length, (_) => charset[random.nextInt(charset.length)])
        .join();
  }
}
