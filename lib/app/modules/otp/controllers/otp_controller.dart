// lib/app/modules/otp/controllers/otp_controller.dart
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import 'package:eachat/app/data/provider/otp_provider.dart';
import 'package:eachat/app/routes/app_pages.dart';
import 'package:eachat/app/data/core/ngoma_exception.dart';
import 'package:eachat/app/utils/widgets/error_snackbar.dart';
import 'package:eachat/app/data/storage/temp_storage_service.dart';
import 'package:eachat/app/modules/otp/services/otp_lifecycle_service.dart';
import 'package:eachat/app/data/core/api_constants.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:eachat/app/data/models/ngoma_user.dart';

class OtpController extends GetxController {
  final OtpProvider _otpProvider = Get.find<OtpProvider>();
  final TempStorageService _tempStorage = Get.find<TempStorageService>();
  late final OtpLifecycleService _lifecycleService;

  // Getter pour accès externe
  OtpLifecycleService get lifecycleService => _lifecycleService;

  // Variables observables
  final isLoading = false.obs;
  final phoneNumber = ''.obs;
  final errorMessage = ''.obs;
  final otpSent = false.obs;
  final hasRestoredState = false.obs;
  final isFromCriticalRecovery = false.obs;

  // Variables pour l'interface
  final formKey = GlobalKey<FormState>();
  final List<TextEditingController> digitControllers = List.generate(
    4, // 4 chiffres pour l'OTP
    (index) => TextEditingController(),
  );
  final List<FocusNode> focusNodes = List.generate(
    4, // 4 chiffres pour l'OTP
    (index) => FocusNode(),
  );

  // Contexte pour gérer les différents flows
  final otpContext = 'normal'.obs; // 'normal' ou 'apple_verification'
  final flowType = 'register'.obs; // 'register' ou 'login' pour Apple

  @override
  void onInit() {
    super.onInit();

    // Initialiser le service de lifecycle local
    _lifecycleService = OtpLifecycleService();
    _setupLifecycleCallbacks();

    // Récupérer les arguments de navigation
    if (Get.arguments != null) {
      if (Get.arguments['phone_number'] != null) {
        phoneNumber.value = Get.arguments['phone_number'];
      }

      // Récupérer le contexte (normal ou Apple)
      if (Get.arguments['context'] != null) {
        otpContext.value = Get.arguments['context'];
      }

      // Récupérer le type de flow pour Apple (login ou register)
      if (Get.arguments['flow_type'] != null) {
        flowType.value = Get.arguments['flow_type'];
      }

      if (kDebugMode) {
        print('🔐 OTP Context: ${otpContext.value}, Flow: ${flowType.value}');
      }
    }

    // Vérifier s'il y a des arguments de récupération critique
    _checkForCriticalRecoveryArgs();

    // Ajouter des listeners pour sauvegarder automatiquement
    for (var controller in digitControllers) {
      controller.addListener(_onDigitChange);
    }

    // Activer le service
    _lifecycleService.activate();

    // Vérifier immédiatement s'il y a un état persistant à restaurer
    _checkForPersistentState();
  }

  @override
  void onClose() {
    // Désactiver le service et nettoyer
    _lifecycleService.deactivate();

    // Nettoyer les données persistantes si l'utilisateur quitte la page
    // (au cas où l'OTP aurait été validé ailleurs)
    _lifecycleService.clearPersistentOtpState();

    // Nettoyer les contrôleurs et les nœuds de focus
    for (var controller in digitControllers) {
      controller.removeListener(_onDigitChange);
      controller.dispose();
    }
    for (var node in focusNodes) {
      node.dispose();
    }
    super.onClose();
  }

  void _setupLifecycleCallbacks() {
    // Callback quand l'app reprend
    _lifecycleService.onAppResumed = () async {
      debugPrint('📱 OTP: App resumed, checking for state restoration');

      // Attendre un peu pour que l'UI soit prête
      await Future.delayed(const Duration(milliseconds: 100));

      // Vérifier le clipboard
      final clipboardOtp = await _lifecycleService.checkClipboardForOtp();
      if (clipboardOtp != null && !hasRestoredState.value) {
        handleClipboardOtp(clipboardOtp);
      }
    };

    // Callback quand l'app est mise en pause
    _lifecycleService.onAppPaused = () {
      debugPrint('⏸️ OTP: App paused, saving state');
      saveCurrentState();
    };

    // Callback pour restaurer l'état
    _lifecycleService.onStateRestored = (otpValues) {
      if (!hasRestoredState.value && otpValues.length == 4) {
        for (int i = 0; i < 4; i++) {
          digitControllers[i].text = otpValues[i];
        }
        hasRestoredState.value = true;
        debugPrint('✅ OTP state restored: ${otpValues.join()}');
      }
    };
  }

  void _onDigitChange() {
    // Sauvegarder l'état à chaque changement
    if (_lifecycleService.shouldRestoreState()) {
      saveCurrentState();
    }
  }

  // Gérer le changement de chiffre
  void onDigitChanged(String value, int index) {
    // Si un chiffre a été saisi et qu'il y a un champ suivant, déplacer le focus
    if (value.isNotEmpty && index < digitControllers.length - 1) {
      focusNodes[index + 1].requestFocus();
    }

    // Si tous les champs sont remplis, vérifier automatiquement
    if (digitControllers.every((c) => c.text.isNotEmpty)) {
      // Petit délai pour l'UX
      Future.delayed(const Duration(milliseconds: 300), () {
        verifyOtp();
      });
    }
  }

  // Gérer l'OTP depuis le clipboard
  void handleClipboardOtp(String otp) {
    if (otp.length == 4) {
      for (int i = 0; i < 4; i++) {
        digitControllers[i].text = otp[i];
      }

      // Focus sur le dernier champ
      focusNodes[3].requestFocus();

      ErrorSnackbar.showSuccess(
        message: 'otp.code_pasted_clipboard'.tr(),
        title: 'otp.auto_fill'.tr(),
        duration: const Duration(seconds: 2),
      );

      // Vérifier automatiquement après un court délai
      Future.delayed(const Duration(milliseconds: 500), () {
        verifyOtp();
      });
    }
  }

  // Sauvegarder l'état actuel
  void saveCurrentState() {
    final otpValues = digitControllers.map((c) => c.text).toList();
    _lifecycleService.saveOtpState(
      otpValues: otpValues,
      phoneNumber: phoneNumber.value,
      additionalData: {
        'otpSent': otpSent.value,
        'timestamp': DateTime.now().toIso8601String(),
      },
    );
  }

  // Renvoyer l'OTP (utilisé quand l'utilisateur clique sur "Renvoyer le code")
  void resendOtp() async {
    if (phoneNumber.value.isEmpty) {
      ErrorSnackbar.showValidationError(
        message: 'otp.invalid_phone_resend'.tr(),
      );
      return;
    }

    try {
      isLoading.value = true;
      errorMessage.value = '';

      if (kDebugMode) {
        print('📱 Renvoi du code OTP pour: ${phoneNumber.value}');
      }

      final response = await _otpProvider.generateOtp(phoneNumber.value);

      if (response.statusCode == 200 || response.statusCode == 201) {
        // Vérifier si le corps de la réponse est non-null
        if (response.body != null) {
          final smsSent = response.body?.smsSent;
          final message = response.body?.message;

          if (smsSent != null && smsSent) {
            // Réinitialiser les champs de saisie
            for (var controller in digitControllers) {
              controller.clear();
            }
            focusNodes[0].requestFocus();

            otpSent.value = true;

            // Effacer l'état sauvegardé
            await _lifecycleService.clearOtpState();
            hasRestoredState.value = false;

            if (kDebugMode) {
              print('✅ Code OTP renvoyé avec succès');
            }

            ErrorSnackbar.showSuccess(
              message: message ?? 'otp.new_code_sent'.tr(),
              title: 'otp.code_sent'.tr(),
              duration: const Duration(seconds: 3),
            );
          } else {
            throw NgomaException(
              message: 'otp.sms_send_failed'.tr(),
              code: ErrorCodes.serverError,
            );
          }
        } else {
          throw NgomaException(
            message: 'otp.invalid_server_response'.tr(),
            code: ErrorCodes.serverError,
          );
        }
      } else if (response.statusCode == 429) {
        throw NgomaException(
          message: 'otp.too_many_attempts'.tr(),
          code: ErrorCodes.serverError,
        );
      } else if (response.statusCode == 404) {
        throw NgomaException(
          message: 'otp.phone_not_found'.tr(),
          code: ErrorCodes.notFound,
        );
      } else {
        throw ErrorHandler.fromApiResponse(response.statusCode, response.body);
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors du renvoi OTP: $e');
      }

      ErrorSnackbar.show(
        error: e,
        title: 'otp.resend_failed'.tr(),
        onRetry: () => resendOtp(),
      );
    } finally {
      isLoading.value = false;
    }
  }

// Vérifier l'OTP saisi par l'utilisateur
  void verifyOtp() async {
    try {
      // Construire le code OTP à partir des champs de saisie
      final otpCode = digitControllers.map((c) => c.text).join('');

      // Validation du code OTP
      if (otpCode.length != 4) {
        ErrorSnackbar.showValidationError(
          message: 'otp.enter_complete_code'.tr(),
        );
        return;
      }

      // Vérifier que tous les chiffres sont des nombres
      if (!RegExp(r'^\d{4}$').hasMatch(otpCode)) {
        ErrorSnackbar.showValidationError(
          message: 'otp.code_digits_only'.tr(),
        );
        return;
      }

      // Vérifier que le numéro de téléphone n'est pas vide
      if (phoneNumber.value.isEmpty) {
        ErrorSnackbar.showValidationError(
          message: 'otp.invalid_phone_restart'.tr(),
        );
        return;
      }

      isLoading.value = true;
      errorMessage.value = '';

      if (kDebugMode) {
        print(
            '🔐 Vérification OTP: numéro=${phoneNumber.value}, code=$otpCode');
      }

      final response = await _otpProvider.verifyOtp(phoneNumber.value, otpCode);

      if (response.statusCode == 200) {
        // OTP vérifié avec succès
        if (kDebugMode) {
          print('✅ Code OTP vérifié avec succès');
        }

        // Effacer l'état sauvegardé des deux sources
        await _lifecycleService.clearOtpState();

        // Sauvegarder que l'OTP a été vérifié
        await _tempStorage.setOtpVerified(true);

        // Sauvegarder l'étape d'inscription seulement si ce n'est pas un contexte Apple
        if (otpContext.value != 'apple_verification') {
          await _tempStorage.setRegistrationStep('step1');
        } else {
          if (kDebugMode) {
            print('🍎 Contexte Apple - pas de sauvegarde étape inscription');
          }
        }

        ErrorSnackbar.showSuccess(
          message: 'otp.verification_successful'.tr(),
          title: 'otp.verification_success_title'.tr(),
          duration: const Duration(seconds: 2),
        );

        // Attendre que le snackbar soit affiché avant de naviguer
        await Future.delayed(const Duration(milliseconds: 800));

        // Redirection selon le contexte
        await _handlePostOtpNavigation();
      } else if (response.statusCode == 400) {
        throw NgomaException(
          message: 'otp.incorrect_code'.tr(),
          code: ErrorCodes.validationError,
        );
      } else if (response.statusCode == 410) {
        throw NgomaException(
          message: 'otp.code_expired'.tr(),
          code: ErrorCodes.validationError,
        );
      } else if (response.statusCode == 429) {
        throw NgomaException(
          message: 'otp.too_many_incorrect_attempts'.tr(),
          code: ErrorCodes.validationError,
        );
      } else {
        throw ErrorHandler.fromApiResponse(response.statusCode, response.body);
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors de la vérification OTP: $e');
      }

      ErrorSnackbar.show(
        error: e,
        title: 'otp.code_expired'.tr(),
        onRetry: () => verifyOtp(),
      );
    } finally {
      isLoading.value = false;
    }
  }

  // Vérifie les arguments de récupération critique depuis main.dart
  void _checkForCriticalRecoveryArgs() {
    try {
      if (Get.isRegistered<Map<String, dynamic>>(tag: 'initialOtpArgs')) {
        final criticalArgs =
            Get.find<Map<String, dynamic>>(tag: 'initialOtpArgs');

        if (criticalArgs['fromCrash'] == true) {
          // C'est une récupération de crash
          isFromCriticalRecovery.value = true;
          final crashPhoneNumber = criticalArgs['phone_number'] as String?;
          final crashOtpValues = criticalArgs['otpValues'] as List<String>?;

          if (crashPhoneNumber != null) {
            phoneNumber.value = crashPhoneNumber;

            // Afficher un message de récupération
            Future.delayed(const Duration(milliseconds: 800), () {
              ErrorSnackbar.showSuccess(
                message: 'otp.session_recovered'.tr(),
                title: 'otp.automatic_recovery'.tr(),
                duration: const Duration(seconds: 4),
              );
            });

            // Restaurer les valeurs OTP si disponibles
            if (crashOtpValues != null && crashOtpValues.length == 4) {
              Future.delayed(const Duration(milliseconds: 1200), () {
                for (int i = 0; i < 4; i++) {
                  digitControllers[i].text = crashOtpValues[i];
                }
                hasRestoredState.value = true;

                // Si le code est complet, proposer de vérifier
                if (crashOtpValues.every((v) => v.isNotEmpty)) {
                  Future.delayed(const Duration(seconds: 1), () {
                    verifyOtp();
                  });
                }
              });
            }

            debugPrint('🚨 Critical OTP recovery completed from crash');
          }
        }

        // Nettoyer les arguments après utilisation
        Get.delete<Map<String, dynamic>>(tag: 'initialOtpArgs');
      }
    } catch (e) {
      debugPrint('❌ Error checking critical recovery args: $e');
    }
  }

  // Vérifie automatiquement s'il y a un état persistant à restaurer
  void _checkForPersistentState() async {
    try {
      await Future.delayed(
          const Duration(milliseconds: 500)); // Attendre que l'UI soit prête

      final state = await _lifecycleService.restoreOtpState();
      if (state != null) {
        final otpValues = (state['otpValues'] as List).cast<String>();
        final savedPhoneNumber = state['phoneNumber'] as String?;

        // Vérifier que c'est pour le bon numéro
        if (savedPhoneNumber == phoneNumber.value) {
          // Restaurer les champs
          for (int i = 0;
              i < otpValues.length && i < digitControllers.length;
              i++) {
            digitControllers[i].text = otpValues[i];
          }

          hasRestoredState.value = true;

          debugPrint('🔄 OTP state auto-restored on page load');

          // Si tous les champs sont remplis, proposer de vérifier
          if (otpValues.every((v) => v.isNotEmpty)) {
            Future.delayed(const Duration(seconds: 1), () {
              verifyOtp();
            });
          }
        }
      }
    } catch (e) {
      debugPrint('❌ Error checking persistent state: $e');
    }
  }

  // Gestion intelligente de la navigation retour
  void handleBackNavigation() {
    // Nettoyer l'état OTP avant de partir
    _lifecycleService.clearOtpState();

    if (isFromCriticalRecovery.value) {
      // Si c'est une récupération critique, aller vers Register
      // car l'utilisateur pourrait vouloir changer de numéro
      Get.offAllNamed(Routes.REGISTER);
    } else {
      // Navigation normale vers la page précédente
      Get.back();
    }
  }

  // Méthode pour changer de numéro de téléphone
  void changePhoneNumber() {
    // Nettoyer complètement l'état OTP
    _lifecycleService.clearOtpState();

    // Aller vers Register pour permettre la saisie d'un nouveau numéro
    Get.offNamed(Routes.REGISTER);
  }

  // Gestion de la navigation après vérification OTP selon le contexte
  Future<void> _handlePostOtpNavigation() async {
    if (otpContext.value == 'apple_verification') {
      // Contexte Apple - NE PAS vérifier l'OTP à nouveau, juste naviguer
      await _handleAppleOtpFlow();
    } else {
      // Contexte normal - inscription classique
      Get.offNamed(Routes.REGISTERSTEP1);
    }
  }

  // Gestion spécifique du flow Apple après OTP - NOUVEAU FLUX UNIFIÉ
  Future<void> _handleAppleOtpFlow() async {
    try {
      final tempStorage = Get.find<TempStorageService>();
      final appleData = tempStorage.getAppleData();

      if (appleData == null) {
        if (kDebugMode) {
          print('❌ Données Apple manquantes');
        }
        ErrorSnackbar.show(
          error: Exception('Données Apple manquantes. Veuillez recommencer.'),
          title: 'Erreur',
        );
        Get.offAllNamed(Routes.LOGIN);
        return;
      }

      // NOUVEAU FLUX UNIFIÉ : Un seul appel qui gère login/register automatiquement
      await _handleUnifiedAppleFlow(appleData);
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur flow Apple: $e');
      }
      ErrorSnackbar.show(
        error: e,
        title: 'Erreur de connexion Apple',
      );
    }
  }

  // NOUVEAU FLUX UNIFIÉ APPLE - Gère automatiquement login/register
  Future<void> _handleUnifiedAppleFlow(Map<String, dynamic> appleData) async {
    try {
      final otpCode = digitControllers.map((c) => c.text).join('');

      if (kDebugMode) {
        print('🍎 Appel API Apple unifié - numéro: ${phoneNumber.value}');
      }

      final url =
          Uri.parse('${ApiConstants.baseUrl}/auth/apple/login-with-phone/');
      final request = http.MultipartRequest('POST', url);

      request.fields.addAll({
        'mobile_number': phoneNumber.value,
        'otp_code': otpCode,
        'apple_user_id': appleData['userIdentifier'] ?? '',
      });

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);
      final responseData = json.decode(response.body);

      if (response.statusCode == 200) {
        // ✅ Connexion réussie - utilisateur existant
        await _handleSuccessfulAppleAuth(
            responseData, 'Connexion Apple réussie !');
      } else if (response.statusCode == 202) {
        // 🆕 Nouveau compte - redirection vers inscription complète
        final message = responseData['message'] ?? 'Nouveau compte détecté';

        if (kDebugMode) {
          print('🆕 Redirection vers inscription step1 pour Apple');
        }

        // Sauvegarder les données Apple pour l'inscription
        final tempStorage = Get.find<TempStorageService>();
        tempStorage.saveAppleData({
          'userIdentifier': appleData['userIdentifier'],
          'email': appleData['email'],
          'givenName': appleData['givenName'],
          'familyName': appleData['familyName'],
          'authorizationCode': appleData['authorizationCode'],
          'identityToken': appleData['identityToken'],
        });

        // Afficher message informatif
        Get.snackbar(
          'Nouvelle inscription',
          message,
          backgroundColor: Colors.blue.withValues(alpha: 0.7),
          colorText: Colors.white,
          duration: Duration(seconds: 2),
        );

        // 🍎 COHÉRENCE: Utiliser le même flux step1 → step2 que l'inscription normale
        if (kDebugMode) {
          print('🍎🆕 Redirection vers REGISTERSTEP1 avec contexte Apple');
        }

        await Future.delayed(const Duration(milliseconds: 1500));
        Get.offAllNamed(Routes.REGISTERSTEP1, arguments: {
          'context': 'apple_registration',
          'apple_user_id':
              responseData['apple_user_id'] ?? appleData['userIdentifier'],
          'mobile_number': responseData['mobile_number'] ?? phoneNumber.value,
          'otp_code': digitControllers.map((c) => c.text).join(''),
        });
      } else if (response.statusCode == 201) {
        // 🆕 Nouveau compte Apple créé - redirection vers finalisation
        final message = responseData['message'] ?? 'Nouveau compte Apple créé';

        if (kDebugMode) {
          print('🆕 Nouveau compte Apple créé - redirection vers finalisation');
        }

        // Traiter comme une connexion réussie (le compte est déjà créé)
        await _handleSuccessfulAppleAuth(
            responseData, 'Inscription Apple réussie !');
      } else if (response.statusCode == 400) {
        // ❌ Conflit de compte ou erreur de données
        final message = responseData['message'] ?? 'Erreur de connexion Apple';
        final details = responseData['details'];

        if (kDebugMode) {
          print('❌ Conflit ou erreur: $message');
        }

        ErrorSnackbar.show(
          error: Exception(details != null ? '$message\n$details' : message),
          title: 'Problème de compte',
        );

        // Rediriger vers login pour que l'utilisateur choisisse une autre méthode
        await Future.delayed(const Duration(seconds: 2));
        Get.offAllNamed(Routes.LOGIN);
      } else {
        // Autre erreur
        throw Exception(responseData['message'] ?? 'Erreur inconnue');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur flux unifié Apple: $e');
      }

      ErrorSnackbar.show(
        error: e,
        title: 'Erreur de connexion Apple',
      );

      // En cas d'erreur, retourner au login
      await Future.delayed(const Duration(seconds: 2));
      Get.offAllNamed(Routes.LOGIN);
    }
  }

  // Gérer une authentification Apple réussie (login ou register)
  Future<void> _handleSuccessfulAppleAuth(
      Map<String, dynamic> responseData, String successMessage) async {
    try {
      if (kDebugMode) {
        print('🔍 DEBUG responseData reçue: $responseData');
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

      final tempStorage = Get.find<TempStorageService>();
      await tempStorage.saveUserSession(
          token: token, user: User.fromJson(userData));

      // Nettoyer les données temporaires Apple
      tempStorage.clearAppleData();

      if (kDebugMode) {
        print(
            '✅ $successMessage - ${isNewUser ? "Nouvel utilisateur" : "Utilisateur existant"}');
      }

      // Afficher le message de succès
      Get.snackbar(
        'Succès',
        successMessage,
        backgroundColor: Colors.green.withValues(alpha: 0.7),
        colorText: Colors.white,
        duration: Duration(seconds: 3),
      );

      // Attendre un peu pour laisser le snackbar s'afficher
      await Future.delayed(const Duration(milliseconds: 1000));

      // Rediriger vers la page d'accueil
      Get.offAllNamed(Routes.MAIN);
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur sauvegarde session Apple: $e');
      }
      rethrow;
    }
  }
}
