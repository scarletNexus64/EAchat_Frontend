import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl_phone_number_input/intl_phone_number_input.dart';
import 'package:eachat/app/data/services/password_reset_service.dart';
import 'package:eachat/app/data/services/app_lifecycle_service.dart';
import 'package:eachat/app/routes/app_pages.dart';

class PasswordResetController extends GetxController {
  final _passwordResetService = Get.find<PasswordResetService>();
  late final AppLifecycleService _lifecycleService;

  // Contrôleurs de champs
  final emailController = TextEditingController();
  final phoneController = TextEditingController();

  // États observables
  final isLoading = false.obs;
  final selectedCountry = PhoneNumber(isoCode: 'CM').obs;
  final resetType = 'email'.obs; // 'email' ou 'phone'
  final showError = false.obs;
  final errorMessage = ''.obs;

  @override
  void onInit() {
    super.onInit();
    _lifecycleService = Get.find<AppLifecycleService>();
    _restoreStateIfNeeded();

    // Écouter les changements sur les champs pour sauvegarder l'état
    emailController.addListener(_saveCurrentState);
    phoneController.addListener(_saveCurrentState);
  }

  // Validation des champs
  String? validateEmail(String? value) {
    if (value == null || value.isEmpty) {
      return 'Veuillez entrer votre adresse email';
    }
    if (!GetUtils.isEmail(value)) {
      return 'Veuillez entrer une adresse email valide';
    }
    return null;
  }

  String? validatePhone(String? value) {
    if (value == null || value.isEmpty) {
      return 'Veuillez entrer votre numéro de téléphone';
    }
    return null;
  }

  void onPhoneNumberChanged(PhoneNumber number) {
    selectedCountry.value = number;
  }

  void setResetType(String type) {
    resetType.value = type;
    // Effacer les champs et erreurs lors du changement
    emailController.clear();
    phoneController.clear();
    clearError();
    _saveCurrentState();
  }

  void clearError() {
    showError.value = false;
    errorMessage.value = '';
  }

  Future<void> requestReset() async {
    // Validation basique des champs
    if (resetType.value == 'email' &&
        validateEmail(emailController.text) != null) {
      errorMessage.value = validateEmail(emailController.text)!;
      showError.value = true;
      return;
    }

    if (resetType.value == 'phone' &&
        validatePhone(phoneController.text) != null) {
      errorMessage.value = validatePhone(phoneController.text)!;
      showError.value = true;
      return;
    }

    clearError();
    isLoading.value = true;

    try {
      final identifier = resetType.value == 'email'
          ? emailController.text.trim()
          : selectedCountry.value.phoneNumber ?? '';

      if (identifier.isEmpty) {
        throw 'Identifiant vide';
      }

      final success = await _passwordResetService.requestPasswordReset(
        identifier: identifier,
        identifierType: resetType.value,
      );

      if (success) {
        Get.snackbar(
          'Envoyé',
          'Un code de réinitialisation a été envoyé à votre ${resetType.value == 'email' ? 'email' : 'numéro de téléphone'}',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.green,
          colorText: Colors.white,
          duration: const Duration(seconds: 3),
        );

        // Navigation vers la page de vérification OTP
        Get.toNamed(
          Routes.RESET_OTP,
          arguments: {
            'identifier': identifier,
            'identifier_type': resetType.value,
          },
        );
      }
    } catch (e) {
      errorMessage.value = e.toString();
      showError.value = true;

      Get.snackbar(
        'Erreur',
        e.toString(),
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    } finally {
      isLoading.value = false;
    }
  }

  void _restoreStateIfNeeded() {
    try {
      final savedEmail =
          _lifecycleService.getState<String>('password_reset_email');
      final savedPhone =
          _lifecycleService.getState<String>('password_reset_phone');
      final savedResetType =
          _lifecycleService.getState<String>('password_reset_type');
      final savedCountryCode =
          _lifecycleService.getState<String>('password_reset_country_code');

      if (savedEmail != null && savedEmail.isNotEmpty) {
        emailController.text = savedEmail;
      }

      if (savedPhone != null && savedPhone.isNotEmpty) {
        phoneController.text = savedPhone;
      }

      if (savedResetType != null) {
        resetType.value = savedResetType;
      }

      if (savedCountryCode != null) {
        selectedCountry.value = PhoneNumber(isoCode: savedCountryCode);
      }

      debugPrint('🔄 PasswordReset state restored');
    } catch (e) {
      debugPrint('❌ Error restoring PasswordReset state: $e');
    }
  }

  void _saveCurrentState() {
    try {
      _lifecycleService.saveState('password_reset_email', emailController.text);
      _lifecycleService.saveState('password_reset_phone', phoneController.text);
      _lifecycleService.saveState('password_reset_type', resetType.value);
      _lifecycleService.saveState(
          'password_reset_country_code', selectedCountry.value.isoCode);
    } catch (e) {
      debugPrint('❌ Error saving PasswordReset state: $e');
    }
  }

  @override
  void onClose() {
    emailController.removeListener(_saveCurrentState);
    phoneController.removeListener(_saveCurrentState);
    emailController.dispose();
    phoneController.dispose();
    super.onClose();
  }
}
