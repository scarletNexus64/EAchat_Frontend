import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import 'package:intl_phone_number_input/intl_phone_number_input.dart';
import 'package:eachat/app/data/services/auth_service.dart';
import 'package:eachat/app/data/services/google_auth_service.dart';
import 'package:eachat/app/data/services/apple_auth_service.dart';
import 'package:eachat/app/data/services/user_preference_service.dart';
import 'package:eachat/app/data/storage/temp_storage_service.dart';
import 'package:eachat/app/data/services/app_lifecycle_service.dart';
// import 'package:eachat/app/modules/devicesconnected/controllers/devicesconnected_controller.dart';
import 'package:eachat/app/routes/app_pages.dart';
import 'package:eachat/app/utils/widgets/error_snackbar.dart';

class LoginController extends GetxController {
  final phoneController = TextEditingController();
  final passwordController = TextEditingController();

  final isLoading = false.obs;
  final isGoogleLoading = false.obs;
  final isAppleLoading = false.obs;
  final isPasswordVisible = false.obs;
  final selectedCountry = PhoneNumber(isoCode: 'CM').obs;
  final _authService = Get.find<AuthService>();
  final _tempStorage = Get.find<TempStorageService>();
  late final UserPreferenceService _preferenceService;
  late final AppLifecycleService _lifecycleService;

  @override
  void onInit() {
    super.onInit();
    // Initialiser correctement le service de préférences
    if (!Get.isRegistered<UserPreferenceService>()) {
      Get.put(UserPreferenceService());
    }
    _preferenceService = Get.find<UserPreferenceService>();

    // Initialiser le service de cycle de vie
    _lifecycleService = Get.find<AppLifecycleService>();

    // Restaurer l'état si l'app revient du background
    _restoreStateIfNeeded();

    if (kDebugMode) {
      print('✅ LoginController initialisé avec les services requis');
    }
  }

  @override
  void onClose() {
    phoneController.dispose();
    passwordController.dispose();
    super.onClose();
  }

  @override
  void onReady() {
    super.onReady();
    // Ajouter des listeners pour sauvegarder l'\u00e9tat \u00e0 chaque changement
    phoneController.addListener(_saveCurrentState);
    passwordController.addListener(_saveCurrentState);
  }

  void onPhoneNumberChanged(PhoneNumber number) {
    selectedCountry.value = number;
    _saveCurrentState();
  }

  void togglePasswordVisibility() {
    isPasswordVisible.value = !isPasswordVisible.value;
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

  Future<void> handleLogin() async {
    if (!_validateInputs()) return;

    try {
      isLoading.value = true;
      final phoneNumber = selectedCountry.value.phoneNumber ?? '';

      if (kDebugMode) {
        print('🔐 Tentative de connexion pour: $phoneNumber');
      }

      final success = await _authService.login(
        mobileNumber: phoneNumber,
        password: passwordController.text,
      );

      if (success) {
        // Enregistrer l'appareil après une connexion réussie
        // await Get.find<DevicesconnectedController>().registerCurrentDevice();

        await syncLocalPreferencesToDB();

        if (kDebugMode) {
          print('✅ Connexion réussie, redirection vers l\'accueil');
        }

        ErrorSnackbar.showSuccess(
          message: 'login_success_welcome'.tr(),
          duration: const Duration(seconds: 2),
        );

        // Délai pour permettre l'affichage du message de succès
        await Future.delayed(const Duration(milliseconds: 500));
        Get.offAllNamed(Routes.MAIN);
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur de connexion: $e');
      }

      // Utiliser notre gestionnaire d'erreur personnalisé
      ErrorSnackbar.show(
        error: e,
        title: 'login_failed'.tr(),
        onRetry: () => handleLogin(),
      );
    } finally {
      isLoading.value = false;
    }
  }

  bool _validateInputs() {
    if (phoneController.text.isEmpty ||
        selectedCountry.value.phoneNumber == null) {
      ErrorSnackbar.showValidationError(
        message: 'enter_phone_number'.tr(),
      );
      return false;
    }

    // Validation basique du numéro de téléphone
    final phoneNumber = selectedCountry.value.phoneNumber ?? '';
    if (phoneNumber.length < 8) {
      ErrorSnackbar.showValidationError(
        message: 'phone_number_incomplete'.tr(),
      );
      return false;
    }

    if (passwordController.text.isEmpty) {
      ErrorSnackbar.showValidationError(
        message: 'enter_password_continue'.tr(),
      );
      return false;
    }

    // Validation de la longueur minimale du mot de passe
    if (passwordController.text.length < 3) {
      ErrorSnackbar.showValidationError(
        message: 'password_min_length_3'.tr(),
      );
      return false;
    }

    return true;
  }

  void goToRegister() {
    Get.toNamed(Routes.REGISTER);
  }

  void openTerms() {
    Get.toNamed(Routes.TERMS);
  }

  void openPrivacyPolicy() {
    Get.toNamed(Routes.PRIVACY);
  }

  void signInWithGoogle() async {
    try {
      isGoogleLoading.value = true;

      if (kDebugMode) {
        print('🔍 Début de la connexion Google');
      }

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

      // Le GoogleAuthService gère déjà l'affichage des erreurs,
      // on n'affiche un message que si c'est une erreur inattendue
      if (!e.toString().contains('Connexion Google annulée') &&
          !e.toString().contains('sign_in_canceled')) {
        ErrorSnackbar.show(
          error: e,
          title: 'google_login_failed'.tr(),
          onRetry: () => signInWithGoogle(),
        );
      }
    } finally {
      isGoogleLoading.value = false;
    }
  }

  void forgotPassword() {
    // Implement forgot password logic - navigate to reset password screen
    Get.toNamed('/forgot-password');
  }

  void _restoreStateIfNeeded() {
    // Vérifier si l'app vient de revenir du background
    if (_lifecycleService.wasRecentlyInBackground.value) {
      final savedPhone = _lifecycleService.getState<String>('loginPhone');
      final savedCountryCode =
          _lifecycleService.getState<String>('loginCountryCode');
      final savedPassword = _lifecycleService.getState<String>('loginPassword');

      if (savedPhone != null && phoneController.text.isEmpty) {
        phoneController.text = savedPhone;
      }

      if (savedCountryCode != null) {
        selectedCountry.value = PhoneNumber(isoCode: savedCountryCode);
      }

      if (savedPassword != null && passwordController.text.isEmpty) {
        passwordController.text = savedPassword;
      }

      if (kDebugMode) {
        print('📱 Login state restored from lifecycle service');
      }
    }
  }

  void _saveCurrentState() {
    // Sauvegarder l'état actuel
    _lifecycleService.saveState('loginPhone', phoneController.text);
    _lifecycleService.saveState(
        'loginCountryCode', selectedCountry.value.isoCode ?? 'CM');
    _lifecycleService.saveState('loginPassword', passwordController.text);
  }

  void signInWithApple() async {
    try {
      isAppleLoading.value = true;

      if (kDebugMode) {
        print('🍎 Début de la connexion Apple');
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
        ErrorSnackbar.show(
          error: e,
          title: 'apple_login_failed'.tr(),
          onRetry: () => signInWithApple(),
        );
      }
    } finally {
      isAppleLoading.value = false;
    }
  }
}
