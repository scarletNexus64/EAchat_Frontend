import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import 'package:eachat/app/data/storage/temp_storage_service.dart';
import 'package:eachat/app/data/services/app_lifecycle_service.dart';
import 'package:eachat/app/routes/app_pages.dart';
import 'package:eachat/app/utils/theme/ngoma_theme.dart';

class Registerstep1Controller extends GetxController {
  final formKey = GlobalKey<FormState>();

  final nomController = TextEditingController();
  final prenomController = TextEditingController();

  final selectedGender = Rx<String?>(null);
  final dateNaissance = Rx<DateTime?>(null);
  final isLoading = false.obs;

  final isGoogleSignIn = false.obs;
  final googleData = Rx<Map<String, dynamic>?>(null);

  final isAppleSignIn = false.obs;
  final appleData = Rx<Map<String, dynamic>?>(null);

  final _tempStorage = Get.find<TempStorageService>();
  late final AppLifecycleService _lifecycleService;

  @override
  void onInit() {
    super.onInit();

    // Initialiser le service de cycle de vie
    _lifecycleService = Get.find<AppLifecycleService>();

    // Sauvegarder que nous sommes à l'étape 1
    _tempStorage.setRegistrationStep('step1');

    // 🍎 NOUVEAU: Gérer les arguments Apple depuis OTP
    _handleAppleContextFromOTP();

    _checkGoogleData();
    _checkAppleData();

    // Restaurer l'état si l'app revient du background
    _restoreStateIfNeeded();

    // Afficher un message si c'est une reprise d'inscription
    if (_tempStorage.hasIncompleteRegistration()) {
      Future.delayed(const Duration(milliseconds: 500), () {
        Get.snackbar(
          'registration_in_progress'.tr(),
          'complete_registration_to_continue'.tr(),
          snackPosition: SnackPosition.TOP,
          backgroundColor: Colors.orange,
          colorText: Colors.white,
          duration: const Duration(seconds: 3),
          margin: const EdgeInsets.all(10),
        );
      });
    }
  }

// 🍎 NOUVEAU: Gérer les données Apple passées depuis OTP
  void _handleAppleContextFromOTP() {
    final arguments = Get.arguments;
    if (arguments != null && arguments['context'] == 'apple_registration') {
      if (kDebugMode) {
        print('🍎📋 Arguments Apple reçus depuis OTP: $arguments');
      }

      // Sauvegarder les données Apple critiques pour Step2
      final existingAppleData = _tempStorage.getAppleData() ?? {};
      existingAppleData.addAll({
        'apple_user_id': arguments['apple_user_id'],
        'mobile_number': arguments['mobile_number'],
        'otp_code': arguments['otp_code'],
        'from_otp_flow': true,
      });
      _tempStorage.saveAppleData(existingAppleData);

      if (kDebugMode) {
        print('🍎💾 Contexte Apple sauvegardé pour Step2');
        print('🍎🆔 Apple ID: ${arguments['apple_user_id']}');
        print('🍎📱 Mobile: ${arguments['mobile_number']}');
      }

      // Forcer isAppleSignIn à true
      isAppleSignIn.value = true;
    }
  }

// Remplacer la méthode _checkGoogleData() dans registerstep1_controller.dart
  void _checkGoogleData() {
    // Vérifier si nous avons des données Google stockées
    final googleDataStored = _tempStorage.getGoogleData();
    if (googleDataStored != null) {
      if (kDebugMode) {
        print('📱 Données Google trouvées: $googleDataStored');
      }

      isGoogleSignIn.value = true;
      googleData.value = googleDataStored;

      // Préremplir les champs avec les données Google
      if (googleDataStored['firstName'] != null &&
          googleDataStored['firstName'].isNotEmpty) {
        nomController.text = googleDataStored['firstName'];
        if (kDebugMode) {
          print('✅ Préremplit nom: ${googleDataStored['firstName']}');
        }
      }

      if (googleDataStored['lastName'] != null &&
          googleDataStored['lastName'].isNotEmpty) {
        prenomController.text = googleDataStored['lastName'];
        if (kDebugMode) {
          print('✅ Préremplit prénom: ${googleDataStored['lastName']}');
        }
      }

      // Définir également un genre par défaut si vide
      if (selectedGender.value == null) {
        selectedGender.value = 'Masculin';
        if (kDebugMode) print('✅ Définit genre par défaut: Masculin');
      }

      // Définir une date par défaut si vide
      if (dateNaissance.value == null) {
        // Date par défaut: 25 ans auparavant
        final defaultDate =
            DateTime.now().subtract(const Duration(days: 365 * 25));
        dateNaissance.value = defaultDate;

        // IMPORTANT: Notifier explicitement pour mettre à jour le widget
        onDateSelected(defaultDate);

        if (kDebugMode) {
          print(
              '✅ Définit date de naissance par défaut: ${dateNaissance.value}');
        }
      }
    }
  }

// Méthode pour vérifier les données Apple
  void _checkAppleData() {
    // Vérifier si nous avons des données Apple stockées
    final appleDataStored = _tempStorage.getAppleData();
    if (appleDataStored != null) {
      if (kDebugMode) {
        print('🍎 Données Apple trouvées: $appleDataStored');
      }

      isAppleSignIn.value = true;
      appleData.value = appleDataStored;

      // Préremplir les champs avec les données Apple (si disponibles)
      if (appleDataStored['givenName'] != null &&
          appleDataStored['givenName'].toString().isNotEmpty) {
        prenomController.text = appleDataStored['givenName'];
        if (kDebugMode) {
          print('✅ Préremplit prénom Apple: ${appleDataStored['givenName']}');
        }
      }

      if (appleDataStored['familyName'] != null &&
          appleDataStored['familyName'].toString().isNotEmpty) {
        nomController.text = appleDataStored['familyName'];
        if (kDebugMode) {
          print('✅ Préremplit nom Apple: ${appleDataStored['familyName']}');
        }
      }

      // Définir également un genre par défaut si vide
      if (selectedGender.value == null) {
        selectedGender.value = 'Masculin';
        if (kDebugMode) print('✅ Définit genre par défaut: Masculin');
      }

      // Définir une date par défaut si vide
      if (dateNaissance.value == null) {
        // Date par défaut: 25 ans auparavant
        final defaultDate =
            DateTime.now().subtract(const Duration(days: 365 * 25));
        dateNaissance.value = defaultDate;

        // IMPORTANT: Notifier explicitement pour mettre à jour le widget
        onDateSelected(defaultDate);

        if (kDebugMode) {
          print(
              '✅ Définit date de naissance par défaut: ${dateNaissance.value}');
        }
      }
    }
  }

  String? validateNom(String? value) {
    if (value == null || value.isEmpty) {
      return 'please_enter_name'.tr();
    }
    return null;
  }

  String? validatePrenom(String? value) {
    if (value == null || value.isEmpty) {
      return 'please_enter_first_name'.tr();
    }
    return null;
  }

  void setGender(String gender) {
    selectedGender.value = gender;
  }

  void setDateNaissance(DateTime date) {
    dateNaissance.value = date;
  }

  Future<void> selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: dateNaissance.value ?? DateTime.now(),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: ThemeData.dark().copyWith(
            colorScheme: ColorScheme.dark(
              primary: ngoma.primaryColor,
              onPrimary: Colors.white,
              surface: ngoma.darkColor,
              onSurface: Colors.white,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setDateNaissance(picked);
    }
  }

  void onDateSelected(DateTime date) {
    dateNaissance.value = date;
  }

  Future<void> handleNext() async {
    if (!formKey.currentState!.validate()) return;

    if (selectedGender.value == null) {
      Get.snackbar(
        'error'.tr(),
        'please_select_gender'.tr(),
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
      return;
    }

    if (dateNaissance.value == null) {
      Get.snackbar(
        'error'.tr(),
        'please_select_birth_date'.tr(),
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
      return;
    }

    try {
      isLoading.value = true;

      // Sauvegarder les données dans le storage temporaire
      await _tempStorage.saveStep1Data(
        firstname: nomController.text,
        lastname: prenomController.text,
        username:
            '', // Nous laissons ça vide pour l'instant, il sera rempli à l'étape 2
        gender: selectedGender.value!,
        birthday: dateNaissance.value!,
      );

      // Sauvegarder l'étape actuelle
      await _tempStorage.setRegistrationStep('step2');

      // Navigation vers l'étape suivante
      Get.toNamed(Routes.REGISTERSTEP2);
    } catch (e) {
      Get.snackbar(
        'error'.tr(),
        '${'an_error_occurred'.tr()}: ${e.toString()}',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    } finally {
      isLoading.value = false;
    }
  }

  @override
  void onReady() {
    super.onReady();
    // Ajouter des listeners pour sauvegarder l'\u00e9tat
    nomController.addListener(_saveCurrentState);
    prenomController.addListener(_saveCurrentState);
  }

  @override
  void onClose() {
    nomController.dispose();
    prenomController.dispose();
    super.onClose();
  }

  void onGenderChanged(String? value) {
    selectedGender.value = value;
    _saveCurrentState();
  }

  void onDateChanged(DateTime? value) {
    dateNaissance.value = value;
    _saveCurrentState();
  }

  void _restoreStateIfNeeded() {
    // V\u00e9rifier si l'app vient de revenir du background
    if (_lifecycleService.wasRecentlyInBackground.value) {
      final savedNom = _lifecycleService.getState<String>('step1Nom');
      final savedPrenom = _lifecycleService.getState<String>('step1Prenom');
      final savedGender = _lifecycleService.getState<String>('step1Gender');
      final savedDateTimestamp =
          _lifecycleService.getState<int>('step1DateNaissance');

      if (savedNom != null && nomController.text.isEmpty) {
        nomController.text = savedNom;
      }

      if (savedPrenom != null && prenomController.text.isEmpty) {
        prenomController.text = savedPrenom;
      }

      if (savedGender != null) {
        selectedGender.value = savedGender;
      }

      if (savedDateTimestamp != null) {
        dateNaissance.value =
            DateTime.fromMillisecondsSinceEpoch(savedDateTimestamp);
      }

      if (kDebugMode) {
        print(
            '\ud83d\udcf1 RegisterStep1 state restored from lifecycle service');
      }
    }
  }

  void _saveCurrentState() {
    // Sauvegarder l'\u00e9tat actuel
    _lifecycleService.saveState('step1Nom', nomController.text);
    _lifecycleService.saveState('step1Prenom', prenomController.text);
    if (selectedGender.value != null) {
      _lifecycleService.saveState('step1Gender', selectedGender.value);
    }
    if (dateNaissance.value != null) {
      _lifecycleService.saveState(
          'step1DateNaissance', dateNaissance.value!.millisecondsSinceEpoch);
    }
  }
}
