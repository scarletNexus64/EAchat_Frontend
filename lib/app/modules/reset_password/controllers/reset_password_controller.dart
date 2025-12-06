import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:eachat/app/data/services/password_reset_service.dart';
import 'package:eachat/app/data/services/app_lifecycle_service.dart';
import 'package:eachat/app/routes/app_pages.dart';

class ResetPasswordController extends GetxController {
  final _passwordResetService = Get.find<PasswordResetService>();
  late final AppLifecycleService _lifecycleService;

  // Contrôleurs de champs
  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();

  // Données de réinitialisation
  final identifier = ''.obs;
  final token = ''.obs;

  // États UI
  final isLoading = false.obs;
  final isPasswordVisible = false.obs;
  final isConfirmPasswordVisible = false.obs;
  final errorMessage = ''.obs;
  final showError = false.obs;

  // Validation du mot de passe
  final hasMinLength = false.obs;
  final hasUpperCase = false.obs;
  final hasNumber = false.obs;
  final hasSpecialChar = false.obs;

  // Force du mot de passe
  final passwordStrength = 0.obs;
  final passwordStrengthLevel = ''.obs;

  @override
  void onInit() {
    super.onInit();
    _lifecycleService = Get.find<AppLifecycleService>();

    // Récupérer les données de l'écran précédent
    if (Get.arguments != null) {
      if (Get.arguments['identifier'] != null) {
        identifier.value = Get.arguments['identifier'];
      }
      if (Get.arguments['token'] != null) {
        token.value = Get.arguments['token'];
      }
    }

    _restoreStateIfNeeded();

    // Surveiller les changements de mot de passe
    debounce(
      Rx<String>(passwordController.text),
      (value) => checkPasswordStrength(value),
      time: const Duration(milliseconds: 300),
    );

    passwordController.addListener(() {
      checkPasswordStrength(passwordController.text);
      _saveCurrentState();
    });

    confirmPasswordController.addListener(_saveCurrentState);
  }

  void _restoreStateIfNeeded() {
    try {
      final savedPassword =
          _lifecycleService.getState<String>('reset_password_password');
      final savedConfirmPassword =
          _lifecycleService.getState<String>('reset_password_confirm');
      final savedIdentifier =
          _lifecycleService.getState<String>('reset_password_identifier');
      final savedToken =
          _lifecycleService.getState<String>('reset_password_token');

      if (savedPassword != null && savedPassword.isNotEmpty) {
        passwordController.text = savedPassword;
        checkPasswordStrength(savedPassword);
      }

      if (savedConfirmPassword != null && savedConfirmPassword.isNotEmpty) {
        confirmPasswordController.text = savedConfirmPassword;
      }

      if (savedIdentifier != null && identifier.value.isEmpty) {
        identifier.value = savedIdentifier;
      }

      if (savedToken != null && token.value.isEmpty) {
        token.value = savedToken;
      }

      debugPrint('🔄 ResetPassword state restored');
    } catch (e) {
      debugPrint('❌ Error restoring ResetPassword state: $e');
    }
  }

  void _saveCurrentState() {
    try {
      _lifecycleService.saveState(
          'reset_password_password', passwordController.text);
      _lifecycleService.saveState(
          'reset_password_confirm', confirmPasswordController.text);
      _lifecycleService.saveState(
          'reset_password_identifier', identifier.value);
      _lifecycleService.saveState('reset_password_token', token.value);
    } catch (e) {
      debugPrint('❌ Error saving ResetPassword state: $e');
    }
  }

  @override
  void onClose() {
    passwordController.removeListener(_saveCurrentState);
    confirmPasswordController.removeListener(_saveCurrentState);
    passwordController.dispose();
    confirmPasswordController.dispose();
    super.onClose();
  }

  void togglePasswordVisibility() {
    isPasswordVisible.value = !isPasswordVisible.value;
  }

  void toggleConfirmPasswordVisibility() {
    isConfirmPasswordVisible.value = !isConfirmPasswordVisible.value;
  }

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
      passwordStrengthLevel.value = 'Faible';
    } else if (score < 70) {
      passwordStrengthLevel.value = 'Moyen';
    } else if (score < 90) {
      passwordStrengthLevel.value = 'Fort';
    } else {
      passwordStrengthLevel.value = 'Très fort';
    }
  }

  void clearError() {
    showError.value = false;
    errorMessage.value = '';
  }

  // Validation des champs
  bool validateFields() {
    // Vérifier le mot de passe
    if (passwordController.text.isEmpty) {
      _showValidationError('Veuillez entrer un mot de passe');
      return false;
    }

    // Vérifier la force du mot de passe
    if (!hasMinLength.value) {
      _showValidationError(
          'Le mot de passe doit contenir au moins 6 caractères');
      return false;
    }

    if (!hasUpperCase.value) {
      _showValidationError(
          'Le mot de passe doit contenir au moins une majuscule');
      return false;
    }

    if (!hasNumber.value) {
      _showValidationError('Le mot de passe doit contenir au moins un chiffre');
      return false;
    }

    if (!hasSpecialChar.value) {
      _showValidationError(
          'Le mot de passe doit contenir au moins un caractère spécial');
      return false;
    }

    // Vérifier la confirmation du mot de passe
    if (confirmPasswordController.text.isEmpty) {
      _showValidationError('Veuillez confirmer votre mot de passe');
      return false;
    }

    // Vérifier la correspondance des mots de passe
    if (passwordController.text != confirmPasswordController.text) {
      _showValidationError('Les mots de passe ne correspondent pas');
      return false;
    }

    return true;
  }

  void _showValidationError(String message) {
    errorMessage.value = message;
    showError.value = true;

    // Masquer l'erreur après 5 secondes
    Future.delayed(const Duration(seconds: 5), () {
      if (errorMessage.value == message) {
        clearError();
      }
    });
  }

  Future<void> resetPassword() async {
    // Vérifier les champs
    if (!validateFields()) {
      return;
    }

    // Vérifier les données de réinitialisation
    if (identifier.value.isEmpty || token.value.isEmpty) {
      _showValidationError(
          'Session expirée. Veuillez recommencer la procédure de réinitialisation.');
      return;
    }

    clearError();
    isLoading.value = true;

    try {
      final success = await _passwordResetService.resetPassword(
        identifier: identifier.value,
        token: token.value,
        newPassword: passwordController.text,
        confirmPassword: confirmPasswordController.text,
      );

      if (success) {
        // Effacer l'état sauvegardé
        _lifecycleService.saveState('reset_password_password', '');
        _lifecycleService.saveState('reset_password_confirm', '');
        _lifecycleService.saveState('reset_password_identifier', '');
        _lifecycleService.saveState('reset_password_token', '');

        Get.snackbar(
          'Succès',
          'Votre mot de passe a été mis à jour avec succès',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.green,
          colorText: Colors.white,
          duration: const Duration(seconds: 3),
          icon: const Icon(Icons.check_circle, color: Colors.white),
        );

        // Attendre l'affichage du message avant la redirection
        await Future.delayed(const Duration(seconds: 2));

        // Rediriger vers la page de connexion
        Get.offAllNamed(Routes.LOGIN);
      }
    } catch (e) {
      if (kDebugMode) {
        print('Erreur lors de la réinitialisation du mot de passe: $e');
      }

      String friendlyMessage = 'Une erreur est survenue. Veuillez réessayer.';

      if (e.toString().contains('SocketException') ||
          e.toString().contains('Connection refused')) {
        friendlyMessage =
            'Impossible de se connecter au serveur. Vérifiez votre connexion internet.';
      } else if (e.toString().contains('timeout') ||
          e.toString().contains('expiré')) {
        friendlyMessage = 'La connexion a expiré. Veuillez réessayer.';
      } else if (e.toString().contains('invalid') ||
          e.toString().contains('expired')) {
        friendlyMessage =
            'Session expirée. Veuillez recommencer la procédure de réinitialisation.';
      }

      errorMessage.value = friendlyMessage;
      showError.value = true;

      Get.snackbar(
        'Erreur',
        friendlyMessage,
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
        icon: const Icon(Icons.error_outline, color: Colors.white),
        duration: const Duration(seconds: 5),
      );
    } finally {
      isLoading.value = false;
    }
  }
}
