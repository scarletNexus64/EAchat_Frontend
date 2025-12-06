// lib/app/modules/register/controllers/register_controller.dart
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import 'package:intl_phone_number_input/intl_phone_number_input.dart';
import 'package:eachat/app/data/core/utils.dart';
import 'package:eachat/app/data/services/google_auth_service.dart';
import 'package:eachat/app/data/services/apple_auth_service.dart';
import 'package:eachat/app/data/services/otp_service.dart';
import 'package:eachat/app/data/services/user_preference_service.dart';
import 'package:eachat/app/data/storage/temp_storage_service.dart';
import 'package:eachat/app/data/services/app_lifecycle_service.dart';
import 'package:eachat/app/routes/app_pages.dart';

class RegisterController extends GetxController {
  // Clés et contrôleurs
  final formKey = GlobalKey<FormState>();
  final phoneController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();

  final _tempStorage = Get.find<TempStorageService>();
  late final UserPreferenceService _preferenceService;
  late final AppLifecycleService _lifecycleService;

  // Services
  final _otpService = Get.find<OtpService>();

  // États observables UI
  final isLoading = false.obs;
  final isGoogleLoading = false.obs;
  final isAppleLoading = false.obs;
  final isKeyboardVisible = false.obs;
  final isPasswordVisible = false.obs;
  final isConfirmPasswordVisible = false.obs;
  final selectedCountry = PhoneNumber(isoCode: 'CM').obs;

  // Validation du mot de passe
  final hasMinLength = false.obs;
  final hasUpperCase = false.obs;
  final hasNumber = false.obs;
  final hasSpecialChar = false.obs;

  // Force du mot de passe
  final passwordStrength = 0.obs;
  final passwordStrengthLevel = ''.obs;

  // Gestion des erreurs
  final errorMessage = ''.obs;
  final showError = false.obs;

  @override
  void onInit() {
    super.onInit();
    ever(isKeyboardVisible, (_) => update());
    if (!Get.isRegistered<UserPreferenceService>()) {
      Get.put(UserPreferenceService());
    }
    _preferenceService = Get.find<UserPreferenceService>();

    // Initialiser le service de cycle de vie
    _lifecycleService = Get.find<AppLifecycleService>();

    // Restaurer l'état si l'app revient du background
    _restoreStateIfNeeded();

    if (kDebugMode) {
      print('✅ RegisterController initialisé avec les services requis');
    }
  }

  @override
  void onReady() {
    super.onReady();
    _checkKeyboardVisibility();

    // Ajouter des listeners pour sauvegarder l'état
    phoneController.addListener(_saveCurrentState);
    passwordController.addListener(_saveCurrentState);
    confirmPasswordController.addListener(_saveCurrentState);
  }

  @override
  void onClose() {
    phoneController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    super.onClose();
  }

  void _checkKeyboardVisibility() {
    isKeyboardVisible.value = Get.mediaQuery.viewInsets.bottom != 0;
  }

  // Méthodes de validation et gestion du formulaire
  void checkPasswordStrength(String value) {
    // Vérifier les conditions requises
    hasMinLength.value = value.length >= 6;
    hasUpperCase.value = value.contains(RegExp(r'[A-Z]'));
    hasNumber.value = value.contains(RegExp(r'[0-9]'));
    hasSpecialChar.value = value.contains(RegExp(r'[!@#$%^&*(),.?":{}|<>]'));

    // Calculer le score de force
    int score = 0;

    // Score de base pour la longueur
    if (value.length >= 6) score += 25;
    if (value.length >= 8) score += 10;
    if (value.length >= 10) score += 10;

    // Score pour les différents types de caractères
    if (hasUpperCase.value) score += 15;
    if (value.contains(RegExp(r'[a-z]'))) score += 10;
    if (hasNumber.value) score += 15;
    if (hasSpecialChar.value) score += 15;

    // Bonus pour la variété
    if (score >= 80) {
      // Vérifier les répétitions et la variété
      final hasRepeatedChars = RegExp(r'(.)\1{2,}').hasMatch(value);
      if (!hasRepeatedChars) score += 10;

      // Vérifier la diversité des caractères spéciaux
      final specialChars = RegExp(r'[!@#$%^&*(),.?":{}|<>]').allMatches(value);
      if (specialChars.length > 1) score += 10;
    }

    // Limiter le score à 100
    passwordStrength.value = score.clamp(0, 100);

    // Définir le niveau de force
    if (score < 40) {
      passwordStrengthLevel.value = 'strength_weak'.tr();
    } else if (score < 70) {
      passwordStrengthLevel.value = 'strength_medium'.tr();
    } else if (score < 90) {
      passwordStrengthLevel.value = 'strength_strong'.tr();
    } else {
      passwordStrengthLevel.value = 'strength_very_strong'.tr();
    }
  }

  void onPhoneNumberChanged(PhoneNumber number) {
    selectedCountry.value = number;
    _saveCurrentState();
  }

  void togglePasswordVisibility() {
    isPasswordVisible.value = !isPasswordVisible.value;
  }

  void toggleConfirmPasswordVisibility() {
    isConfirmPasswordVisible.value = !isConfirmPasswordVisible.value;
  }

  String? validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'please_enter_password'.tr();
    }

    if (!hasMinLength.value ||
        !hasUpperCase.value ||
        !hasNumber.value ||
        !hasSpecialChar.value) {
      return 'password_requirements_not_met'.tr();
    }

    return null;
  }

  String? validateConfirmPassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'please_confirm_password'.tr();
    }
    if (value != passwordController.text) {
      return 'passwords_do_not_match'.tr();
    }
    return null;
  }

  // Gestion des messages d'erreur
  void clearErrorMessage() {
    errorMessage.value = '';
    showError.value = false;
  }

  void setErrorMessage(String message) {
    errorMessage.value = message;
    showError.value = true;

    // Afficher aussi un snackbar pour rendre l'erreur plus visible
    Get.snackbar(
      'error'.tr(),
      message,
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: Colors.red,
      colorText: Colors.white,
      duration: const Duration(seconds: 4),
    );
  }

  // Méthode principale de gestion de l'inscription
  Future<void> handleRegister() async {
    if (!formKey.currentState!.validate()) {
      return;
    }

    // Réinitialiser le message d'erreur
    clearErrorMessage();

    try {
      // Vérifier la connexion Internet
      bool isConnected = await ConnectivityUtils.isInternetAvailable();
      if (!isConnected) {
        setErrorMessage('no_internet_connection'.tr());
        return;
      }

      isLoading.value = true;
      final phoneNumber = selectedCountry.value.phoneNumber ?? '';

      if (phoneNumber.isEmpty) {
        setErrorMessage('invalid_phone_number'.tr());
        return;
      }

      // Sauvegarder les données temporairement pour les étapes suivantes
      await _tempStorage.saveRegistrationData(
        mobileNumber: phoneNumber,
        password: passwordController.text,
      );

      if (kDebugMode) {
        print('Demande d\'envoi OTP au numéro: $phoneNumber');
      }

      // Générer et envoyer l'OTP via le backend
      final response = await _otpService.generateOtp(phoneNumber);

      if (kDebugMode) {
        print('OTP Response: $response');
      }

      if (response == null) {
        setErrorMessage('server_unreachable'.tr());
        return;
      }

      // Vérifier les erreurs spécifiques
      if (response.containsKey('error')) {
        setErrorMessage(response['error']);
        return;
      }

      // Vérifier que le SMS a bien été envoyé (nouveau format)
      if (response.containsKey('sms_sent') && response['sms_sent'] == true) {
        // Afficher un message de succès
        Get.snackbar(
          'sms_sent'.tr(),
          response['message'] ?? 'verification_code_sent'.tr(),
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.green,
          colorText: Colors.white,
          duration: const Duration(seconds: 3),
        );

        // Naviguer vers l'écran OTP en passant le numéro de téléphone
        Get.toNamed(
          Routes.OTP,
          arguments: {'phone_number': phoneNumber},
        );
      } else {
        // Le SMS n'a pas pu être envoyé
        if (kDebugMode) {
          print('Échec d\'envoi SMS: $response');
        }
        setErrorMessage('sms_send_failed'.tr());
      }
    } catch (e) {
      if (kDebugMode) {
        print('Erreur d\'inscription: $e');
      }
      setErrorMessage('Une erreur est survenue lors de l\'inscription: $e');
    } finally {
      isLoading.value = false;
    }
  }

  // Navigation et actions UI
  void goToLogin() {
    Get.toNamed(Routes.LOGIN);
  }

  void openTerms() {
    Get.toNamed(Routes.TERMS);
  }

  void openPrivacyPolicy() {
    Get.toNamed(Routes.PRIVACY);
  }

  // Authentification sociale
  void signInWithGoogle() async {
    try {
      clearErrorMessage();
      isGoogleLoading.value = true;

      // Vérifier si le service GoogleAuthService est enregistré
      if (!Get.isRegistered<GoogleAuthService>()) {
        Get.put(GoogleAuthService());
      }

      // Appeler le service d'authentification Google
      await Get.find<GoogleAuthService>().signInWithGoogle();
      await syncLocalPreferencesToDB();
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur Google Sign-In: $e');
      }
      setErrorMessage('${'google_signin_error'.tr()}: ${e.toString()}');
    } finally {
      isGoogleLoading.value = false;
    }
  }

  void signInWithApple() async {
    try {
      clearErrorMessage();
      isAppleLoading.value = true;

      if (kDebugMode) {
        print('🍎 Début de la connexion Apple depuis Register');
      }

      // Vérifier si le service AppleAuthService est enregistré
      if (!Get.isRegistered<AppleAuthService>()) {
        Get.put(AppleAuthService());
      }

      // Appeler le service d'authentification Apple
      await Get.find<AppleAuthService>().signInWithApple();
      await syncLocalPreferencesToDB();
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur Apple Sign-In: $e');
      }

      if (!e.toString().contains('Connexion Apple annulée')) {
        setErrorMessage('${'apple_signin_error'.tr()}: ${e.toString()}');
      }
    } finally {
      isAppleLoading.value = false;
    }
  }

  Future<void> syncLocalPreferencesToDB() async {
    try {
      // Vérifier si des préférences existent en localStorage
      final localCategories = _tempStorage.getUserCategories();
      final localSubcategories = _tempStorage.getUserSubcategories();

      if ((localCategories != null && localCategories.isNotEmpty) ||
          (localSubcategories != null && localSubcategories.isNotEmpty)) {
        if (kDebugMode) {
          print('🔄 Synchronisation des préférences locales vers la BD...');
        }

        // Convertir en Map<int, Set<int>> pour l'API
        final Map<int, Set<int>> preferencesMap = {};

        if (localSubcategories != null) {
          for (var subcategory in localSubcategories) {
            int parentId = subcategory.parentId;

            if (!preferencesMap.containsKey(parentId)) {
              preferencesMap[parentId] = <int>{};
            }

            preferencesMap[parentId]!.add(subcategory.id);
          }
        }

        // Envoyer à la BD via l'API
        try {
          await _preferenceService.updateUserPreferences(preferencesMap);
          if (kDebugMode) {
            print('✅ Préférences locales synchronisées avec succès vers la BD');
          }
        } catch (e) {
          if (kDebugMode) {
            print('❌ Erreur lors de la synchronisation des préférences: $e');
          }
        }
      } else {
        if (kDebugMode) {
          print('ℹ️ Aucune préférence locale à synchroniser');
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print(
            '❌ Erreur générale lors de la synchronisation des préférences: $e');
      }
    }
  }

  // Méthode prête pour une future implémentation
  void signInWithFacebook() async {
    try {
      clearErrorMessage();
      isLoading.value = true;

      // Implémenter la logique d'authentification Facebook ici
      setErrorMessage('facebook_signin_not_implemented'.tr());
    } catch (e) {
      if (kDebugMode) {
        print('Erreur Facebook Sign-In: $e');
      }
      setErrorMessage('${'facebook_signin_error'.tr()}: ${e.toString()}');
    } finally {
      isLoading.value = false;
    }
  }

  void _restoreStateIfNeeded() {
    // Vérifier si l'app vient de revenir du background
    if (_lifecycleService.wasRecentlyInBackground.value) {
      final savedPhone = _lifecycleService.getState<String>('registerPhone');
      final savedCountryCode =
          _lifecycleService.getState<String>('registerCountryCode');
      final savedPassword =
          _lifecycleService.getState<String>('registerPassword');
      final savedConfirmPassword =
          _lifecycleService.getState<String>('registerConfirmPassword');

      if (savedPhone != null && phoneController.text.isEmpty) {
        phoneController.text = savedPhone;
      }

      if (savedCountryCode != null) {
        selectedCountry.value = PhoneNumber(isoCode: savedCountryCode);
      }

      if (savedPassword != null && passwordController.text.isEmpty) {
        passwordController.text = savedPassword;
        checkPasswordStrength(savedPassword);
      }

      if (savedConfirmPassword != null &&
          confirmPasswordController.text.isEmpty) {
        confirmPasswordController.text = savedConfirmPassword;
      }

      if (kDebugMode) {
        print('📱 Register state restored from lifecycle service');
      }
    }
  }

  void _saveCurrentState() {
    // Sauvegarder l'état actuel
    _lifecycleService.saveState('registerPhone', phoneController.text);
    _lifecycleService.saveState(
        'registerCountryCode', selectedCountry.value.isoCode ?? 'CM');
    _lifecycleService.saveState('registerPassword', passwordController.text);
    _lifecycleService.saveState(
        'registerConfirmPassword', confirmPasswordController.text);
  }
}
