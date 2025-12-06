import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import 'package:intl_phone_number_input/intl_phone_number_input.dart';
import 'package:eachat/app/data/core/utils.dart';
import 'package:eachat/app/data/services/otp_service.dart';
import 'package:eachat/app/data/storage/temp_storage_service.dart';
import 'package:eachat/app/routes/app_pages.dart';
import 'package:eachat/app/data/core/api_constants.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class ApplePhoneVerificationController extends GetxController {
  // Contrôleurs et validation
  final formKey = GlobalKey<FormState>();
  final phoneController = TextEditingController();
  final selectedCountry = PhoneNumber(isoCode: 'CM').obs;

  // Services
  final _otpService = Get.find<OtpService>();
  final _tempStorage = Get.find<TempStorageService>();

  // États observables
  final isLoading = false.obs;
  final isOtpSent = false.obs;
  final errorMessage = ''.obs;
  final showError = false.obs;

  // Données Apple stockées temporairement
  final appleData = Rxn<Map<String, dynamic>>();

  // Type de flux : 'login', 'register', ou 'unified' (nouveau)
  final flowType = 'unified'.obs; // Par défaut unifié

  @override
  void onInit() {
    super.onInit();

    // Récupérer les données Apple stockées temporairement
    final storedAppleData = _tempStorage.getAppleData();
    if (storedAppleData != null) {
      appleData.value = storedAppleData;
      if (kDebugMode) {
        print('🍎 Données Apple récupérées: ${storedAppleData.keys}');
      }
    }

    // Déterminer le type de flux depuis les arguments
    if (Get.arguments != null) {
      flowType.value = Get.arguments['flow_type'] ?? 'unified';
    }

    if (kDebugMode) {
      print('🍎 ApplePhoneVerification initialisé - Flow: ${flowType.value}');
    }
  }

  @override
  void onClose() {
    phoneController.dispose();
    super.onClose();
  }

  void onPhoneNumberChanged(PhoneNumber number) {
    selectedCountry.value = number;
  }

  // Gestion des messages d'erreur
  void clearErrorMessage() {
    errorMessage.value = '';
    showError.value = false;
  }

  void setErrorMessage(String message) {
    errorMessage.value = message;
    showError.value = true;

    Get.snackbar(
      'error'.tr(),
      message,
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: Colors.red,
      colorText: Colors.white,
      duration: const Duration(seconds: 4),
    );
  }

  // Envoyer l'OTP
  Future<void> sendOtp() async {
    if (!formKey.currentState!.validate()) {
      return;
    }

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

      if (kDebugMode) {
        print('📱 Envoi OTP Apple pour numéro: $phoneNumber');
      }

      // Générer et envoyer l'OTP via le backend
      final response = await _otpService.generateOtp(phoneNumber);

      if (kDebugMode) {
        print('📨 OTP Response: $response');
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

      // Vérifier la réponse - permettre de continuer même si SMS échoue (pour dev/test)
      final smsSent = response['sms_sent'] ?? false;

      if (smsSent ||
          (response.containsKey('message') && response['message'] != null)) {
        // SMS envoyé avec succès OU échec mais on continue (pour dev)
        isOtpSent.value = true;

        // Sauvegarder le numéro temporairement
        await _tempStorage.saveRegistrationData(
          mobileNumber: phoneNumber,
          password: '', // Pas de mot de passe pour Apple
        );

        // Afficher un message approprié
        final snackbarColor = smsSent ? Colors.green : Colors.orange;
        final snackbarMessage = smsSent
            ? (response['message'] ?? 'verification_code_sent'.tr())
            : 'SMS non envoyé mais continuation pour test - Utilisez 1234 comme code';

        Get.snackbar(
          smsSent ? 'sms_sent'.tr() : 'Mode Développement',
          snackbarMessage,
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: snackbarColor,
          colorText: Colors.white,
          duration: const Duration(seconds: 4),
        );

        if (kDebugMode) {
          print('📱 Navigation OTP - SMS sent: $smsSent');
          if (!smsSent) {
            print('🧪 Mode développement: Utilisez 1234 comme code OTP');
          }
        }

        // Naviguer vers l'écran OTP avec contexte Apple
        Get.toNamed(
          Routes.OTP,
          arguments: {
            'phone_number': phoneNumber,
            'context': 'apple_verification',
            'flow_type': flowType.value,
          },
        );
      } else {
        if (kDebugMode) {
          print('❌ Échec envoi SMS: $response');
        }
        setErrorMessage('sms_send_failed'.tr());
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur envoi OTP Apple: $e');
      }
      setErrorMessage('Une erreur est survenue lors de l\'envoi du code: $e');
    } finally {
      isLoading.value = false;
    }
  }

  // Vérifier si le numéro existe déjà (pour le login)
  Future<bool> checkPhoneExists(String phoneNumber) async {
    try {
      final url = Uri.parse(
          '${ApiConstants.baseUrl}/auth/check-phone-exists/?mobile_number=$phoneNumber');
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return data['exists'] == true;
      }
      return false;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur vérification numéro: $e');
      }
      return false;
    }
  }

  // Navigation de retour
  void goBack() {
    // Nettoyer les données temporaires si nécessaire
    Get.back();
  }

  // Validation du numéro de téléphone
  String? validatePhoneNumber(String? value) {
    if (value == null || value.isEmpty) {
      return 'enter_phone_number'.tr();
    }

    final phoneNumber = selectedCountry.value.phoneNumber ?? '';
    if (phoneNumber.length < 8) {
      return 'phone_number_incomplete'.tr();
    }

    return null;
  }
}
