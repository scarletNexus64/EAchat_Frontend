import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:eachat/app/data/services/password_reset_service.dart';
import 'package:eachat/app/data/services/app_lifecycle_service.dart';
import 'package:eachat/app/routes/app_pages.dart';

class ResetOtpController extends GetxController {
  final _passwordResetService = Get.find<PasswordResetService>();
  late final AppLifecycleService _lifecycleService;

  // Variables observables
  final isLoading = false.obs;
  final identifier = ''.obs;
  final identifierType = ''.obs;
  final errorMessage = ''.obs;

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

  @override
  void onInit() {
    super.onInit();
    _lifecycleService = Get.find<AppLifecycleService>();

    // Récupérer les arguments
    if (Get.arguments != null) {
      if (Get.arguments['identifier'] != null) {
        identifier.value = Get.arguments['identifier'];
      }
      if (Get.arguments['identifier_type'] != null) {
        identifierType.value = Get.arguments['identifier_type'];
      }
    }

    _restoreStateIfNeeded();

    // Écouter les changements sur les champs OTP pour sauvegarder l'état
    for (int i = 0; i < digitControllers.length; i++) {
      digitControllers[i].addListener(_saveCurrentState);
    }
  }

  void _restoreStateIfNeeded() {
    try {
      final savedOtpValues =
          _lifecycleService.getState<List<dynamic>>('reset_otp_values');
      final savedIdentifier =
          _lifecycleService.getState<String>('reset_otp_identifier');
      final savedIdentifierType =
          _lifecycleService.getState<String>('reset_otp_identifier_type');

      if (savedOtpValues != null && savedOtpValues.length == 4) {
        for (int i = 0; i < 4; i++) {
          digitControllers[i].text = savedOtpValues[i].toString();
        }
      }

      if (savedIdentifier != null && identifier.value.isEmpty) {
        identifier.value = savedIdentifier;
      }

      if (savedIdentifierType != null && identifierType.value.isEmpty) {
        identifierType.value = savedIdentifierType;
      }

      debugPrint('🔄 ResetOtp state restored');
    } catch (e) {
      debugPrint('❌ Error restoring ResetOtp state: $e');
    }
  }

  void _saveCurrentState() {
    try {
      final otpValues =
          digitControllers.map((controller) => controller.text).toList();
      _lifecycleService.saveState('reset_otp_values', otpValues);
      _lifecycleService.saveState('reset_otp_identifier', identifier.value);
      _lifecycleService.saveState(
          'reset_otp_identifier_type', identifierType.value);
    } catch (e) {
      debugPrint('❌ Error saving ResetOtp state: $e');
    }
  }

  @override
  void onClose() {
    // Supprimer les listeners avant de disposer
    for (var controller in digitControllers) {
      controller.removeListener(_saveCurrentState);
      controller.dispose();
    }
    for (var node in focusNodes) {
      node.dispose();
    }
    super.onClose();
  }

  // Gérer le changement de chiffre
  void onDigitChanged(String value, int index) {
    // Si un chiffre a été saisi et qu'il y a un champ suivant, déplacer le focus
    if (value.isNotEmpty && index < digitControllers.length - 1) {
      focusNodes[index + 1].requestFocus();
    }
    // Sauvegarder l'état après changement
    _saveCurrentState();
  }

  // Vérifier le code OTP
  void verifyOtp() async {
    try {
      // Construire le code OTP à partir des champs de saisie
      final otpCode = digitControllers.map((c) => c.text).join('');

      if (otpCode.length != 4) {
        errorMessage.value = 'Veuillez saisir le code à 4 chiffres complet';
        Get.snackbar(
          'Erreur',
          errorMessage.value,
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red,
          colorText: Colors.white,
        );
        return;
      }

      // Vérifier que l'identifiant n'est pas vide
      if (identifier.value.isEmpty) {
        errorMessage.value = 'Identifiant invalide';
        Get.snackbar(
          'Erreur',
          errorMessage.value,
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red,
          colorText: Colors.white,
        );
        return;
      }

      isLoading.value = true;
      errorMessage.value = '';

      if (kDebugMode) {
        print(
            'Vérification OTP: identifiant=${identifier.value}, code=$otpCode');
      }

      // Appel au service
      final success = await _passwordResetService.verifyResetCode(
        identifier: identifier.value,
        token: otpCode,
      );

      if (success) {
        // OTP vérifié avec succès
        Get.snackbar(
          'Succès',
          'Code vérifié avec succès',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.green,
          colorText: Colors.white,
          duration: const Duration(seconds: 2),
        );

        // Attendre que le snackbar soit affiché avant de naviguer
        await Future.delayed(const Duration(seconds: 1));

        // Rediriger vers l'écran de création du nouveau mot de passe
        Get.toNamed(
          Routes.RESET_PASSWORD,
          arguments: {
            'identifier': identifier.value,
            'token': otpCode,
          },
        );
      }
    } catch (e) {
      // Gérer l'erreur de manière sécurisée
      String errorMsg = 'Code invalide. Veuillez vérifier et réessayer.';

      if (kDebugMode) {
        print('Erreur lors de la vérification OTP: $e');
      }

      Get.snackbar(
        'Erreur',
        errorMsg,
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    } finally {
      isLoading.value = false;
    }
  }

  // Renvoyer le code OTP
  void resendOtp() async {
    try {
      isLoading.value = true;
      errorMessage.value = '';

      final success = await _passwordResetService.requestPasswordReset(
        identifier: identifier.value,
        identifierType: identifierType.value,
      );

      if (success) {
        // Réinitialiser les champs de saisie
        for (var controller in digitControllers) {
          controller.clear();
        }
        focusNodes[0].requestFocus();

        Get.snackbar(
          'Code renvoyé',
          'Un nouveau code de vérification a été envoyé',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.green,
          colorText: Colors.white,
          duration: const Duration(seconds: 3),
        );
      }
    } catch (e) {
      errorMessage.value = 'Une erreur est survenue: $e';
      if (kDebugMode) {
        print('Erreur lors du renvoi OTP: $e');
      }
      Get.snackbar(
        'Erreur',
        'Impossible d\'envoyer le code. Veuillez réessayer plus tard.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    } finally {
      isLoading.value = false;
    }
  }
}
