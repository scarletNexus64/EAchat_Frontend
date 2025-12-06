import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:image_picker/image_picker.dart';
import 'package:eachat/app/data/models/ngoma_locationdata.dart';
import 'package:eachat/app/data/provider/category_provider.dart';
import 'package:eachat/app/data/services/apple_unified_service.dart';
import 'package:eachat/app/data/storage/temp_storage_service.dart';
import 'package:eachat/app/routes/app_pages.dart';
import 'package:eachat/app/utils/image_crop_page.dart';
import 'package:eachat/app/data/models/ngoma_category.dart' as cat;

/// Contrôleur pour l'inscription Apple complète
/// Utilise UNIQUEMENT le nouveau flux unifié Apple
class AppleRegistrationController extends GetxController {
  final formKey = GlobalKey<FormState>();
  final bioController = TextEditingController();
  final usernameController = TextEditingController();

  // Services
  final _appleUnifiedService = Get.find<AppleUnifiedService>();
  final _categoryProvider = Get.find<CategoryProvider>();
  final _tempStorage = Get.find<TempStorageService>();

  // Données Apple reçues
  final appleUserId = ''.obs;
  final phoneNumber = ''.obs;
  final otpCode = ''.obs;

  // États observables
  final categories = RxList<cat.Category>([]);
  final selectedCategoryId = 0.obs;
  final selectedCategory = Rx<cat.Category?>(null);
  final hasLocationSelected = false.obs;
  final selectedLocation = Rx<LocationData>(LocationData());
  final selectedProfileImage = Rx<File?>(null);
  final accountType = Rx<String?>(null);
  final isLoading = false.obs;
  final isSubmitting = false.obs;

  // Données Apple pré-remplies
  final prefilledFirstname = ''.obs;
  final prefilledLastname = ''.obs;
  final prefilledEmail = ''.obs;

  // Variables pour validation username
  final hasUsernameError = false.obs;
  final usernameErrorMessage = ''.obs;

  @override
  void onInit() {
    super.onInit();

    if (kDebugMode) {
      print('🍎🚀 AppleRegistrationController.onInit()');
    }

    _initializeFromArguments();
    _loadCategories();
    _setupUsernameValidation();
  }

  void _initializeFromArguments() {
    if (Get.arguments != null) {
      appleUserId.value = Get.arguments['apple_user_id'] ?? '';
      phoneNumber.value = Get.arguments['mobile_number'] ?? '';
      otpCode.value = Get.arguments['otp_code'] ?? '';

      if (kDebugMode) {
        print('🍎📋 Arguments reçus:');
        print('🍎🆔 Apple ID: ${appleUserId.value}');
        print('🍎📱 Numéro: ${phoneNumber.value}');
        print('🍎🔐 OTP: ${otpCode.value}');
      }

      // Récupérer les données Apple pré-remplies du storage
      final appleData = _tempStorage.getAppleData();
      if (appleData != null) {
        prefilledFirstname.value = appleData['givenName'] ?? '';
        prefilledLastname.value = appleData['familyName'] ?? '';
        prefilledEmail.value = appleData['email'] ?? '';

        if (kDebugMode) {
          print('🍎👤 Données Apple pré-remplies:');
          print('🍎📝 Prénom: ${prefilledFirstname.value}');
          print('🍎📝 Nom: ${prefilledLastname.value}');
          print('🍎📧 Email: ${prefilledEmail.value}');
        }
      }
    }

    // Validation des données critiques
    if (appleUserId.value.isEmpty || phoneNumber.value.isEmpty) {
      if (kDebugMode) {
        print('🍎❌ Données Apple manquantes - redirection vers login');
      }

      Get.snackbar(
        'Erreur',
        'Données Apple manquantes. Veuillez recommencer.',
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );

      Get.offAllNamed(Routes.LOGIN);
      return;
    }
  }

  void _loadCategories() async {
    try {
      if (kDebugMode) {
        print('🍎📂 Chargement des catégories...');
      }

      final response = await _categoryProvider.getAllCategories();
      if (response.statusCode == 200 && response.body != null) {
        final Map<String, dynamic> data = response.body!;

        // Utiliser directement les catégories principales de la nouvelle structure
        if (data.containsKey('categories')) {
          final List<dynamic> categoriesData = data['categories'];
          categories.value = categoriesData
              .map(
                  (data) => cat.Category.fromJson(data as Map<String, dynamic>))
              .toList();

          if (kDebugMode) {
            print('🍎✅ ${categories.length} catégories chargées');
          }
        } else {
          if (kDebugMode) {
            print('🍎⚠️ Pas de catégories dans la réponse');
          }
        }
      } else {
        if (kDebugMode) {
          print('🍎❌ Erreur API catégories: ${response.statusCode}');
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('🍎❌ Erreur chargement catégories: $e');
      }
    }
  }

  void _setupUsernameValidation() {
    usernameController.addListener(_checkUsernameValidity);
  }

  void _checkUsernameValidity() {
    final username = usernameController.text.trim();

    if (username.isEmpty) {
      hasUsernameError.value = false;
      usernameErrorMessage.value = '';
      return;
    }

    if (username.contains(' ')) {
      hasUsernameError.value = true;
      usernameErrorMessage.value =
          'Le nom d\'utilisateur ne peut pas contenir d\'espaces';
      return;
    }

    if (username.length < 3) {
      hasUsernameError.value = true;
      usernameErrorMessage.value =
          'Le nom d\'utilisateur doit contenir au moins 3 caractères';
      return;
    }

    hasUsernameError.value = false;
    usernameErrorMessage.value = '';
  }

  // Sélection catégorie
  void selectCategory(cat.Category category) {
    selectedCategory.value = category;
    selectedCategoryId.value = category.id;

    if (kDebugMode) {
      print(
          '🍎🏷️ Catégorie sélectionnée: ${category.name} (ID: ${category.id})');
    }
  }

  // Sélection type de compte
  void selectAccountType(String type) {
    accountType.value = type;
    if (kDebugMode) {
      print('🍎👤 Type de compte sélectionné: $type');
    }
  }

  // Sélection localisation
  void openLocationSelection() async {
    if (kDebugMode) {
      print('🍎📍 Ouverture sélection localisation...');
    }

    final result = await Get.toNamed(Routes.MAPDECISION);

    if (result != null && result is Map<String, dynamic>) {
      selectedLocation.value = LocationData(
        name: result['name'] ?? '',
        address: result['address'] ?? '',
        details: result['details'] ?? '',
        latitude: result['latitude'] ?? 0.0,
        longitude: result['longitude'] ?? 0.0,
      );
      hasLocationSelected.value = true;

      if (kDebugMode) {
        print('🍎✅ Localisation sélectionnée: ${selectedLocation.value.name}');
        print(
            '🍎📍 Coordonnées: ${selectedLocation.value.latitude}, ${selectedLocation.value.longitude}');
      }
    }
  }

  // Sélection image de profil
  Future<void> selectProfileImage() async {
    try {
      if (kDebugMode) {
        print('🍎🖼️ Sélection image de profil...');
      }

      final picker = ImagePicker();
      final pickedFile = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1000,
        maxHeight: 1000,
        imageQuality: 85,
      );

      if (pickedFile != null) {
        // Ouvrir l'éditeur d'image
        final result = await Get.to(() => ImageCropPage(
              imagePath: pickedFile.path,
              showEditOptions: true,
            ));

        if (result != null && result is File) {
          selectedProfileImage.value = result;
          if (kDebugMode) {
            print('🍎✅ Image de profil sélectionnée: ${result.path}');
          }
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('🍎❌ Erreur sélection image: $e');
      }

      Get.snackbar(
        'Erreur',
        'Erreur lors de la sélection de l\'image',
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    }
  }

  // INSCRIPTION APPLE COMPLÈTE
  Future<void> completeAppleRegistration() async {
    // Protection double-submit
    if (isLoading.value || isSubmitting.value) {
      if (kDebugMode) {
        print(
            '🍎⚠️ DOUBLE-SUBMIT BLOQUÉ! (isLoading: ${isLoading.value}, isSubmitting: ${isSubmitting.value})');
      }
      return;
    }

    if (kDebugMode) {
      print('🍎🚀 DÉBUT completeAppleRegistration()');
    }

    isSubmitting.value = true;

    try {
      // Validation du formulaire
      if (!formKey.currentState!.validate()) {
        if (kDebugMode) {
          print('🍎❌ Validation formulaire échouée');
        }
        return;
      }

      // Validation username
      if (hasUsernameError.value || usernameController.text.trim().isEmpty) {
        Get.snackbar(
          'Erreur',
          usernameErrorMessage.value.isNotEmpty
              ? usernameErrorMessage.value
              : 'Nom d\'utilisateur requis',
          backgroundColor: Colors.red,
          colorText: Colors.white,
        );
        return;
      }

      // Validation type de compte
      if (accountType.value == null) {
        Get.snackbar(
          'Erreur',
          'Veuillez sélectionner un type de compte',
          backgroundColor: Colors.red,
          colorText: Colors.white,
        );
        return;
      }

      // Validation localisation
      if (!hasLocationSelected.value) {
        Get.snackbar(
          'Erreur',
          'Veuillez sélectionner une localisation',
          backgroundColor: Colors.red,
          colorText: Colors.white,
        );
        return;
      }

      // Validation catégorie
      if (selectedCategory.value == null) {
        Get.snackbar(
          'Erreur',
          'Veuillez sélectionner une catégorie',
          backgroundColor: Colors.red,
          colorText: Colors.white,
        );
        return;
      }

      if (kDebugMode) {
        print('🍎✅ Toutes les validations passées - début inscription...');
      }

      isLoading.value = true;

      // Récupérer les données du formulaire
      final registrationData = _tempStorage.getAllRegistrationData();
      final birthday =
          DateTime.parse(registrationData['birthday'] ?? '2000-01-01');
      final gender = registrationData['gender'] ?? 'male';

      if (kDebugMode) {
        print('🍎📋 Données d\'inscription:');
        print('🍎🆔 Apple ID: ${appleUserId.value}');
        print('🍎📱 Numéro: ${phoneNumber.value}');
        print('🍎👤 Username: ${usernameController.text.trim()}');
        print(
            '🍎📝 Nom: ${prefilledFirstname.value.isNotEmpty ? prefilledFirstname.value : "Utilisateur"}');
        print('🍎📅 Birthday: $birthday');
        print('🍎⚧ Gender: $gender');
        print('🍎🏢 Account Type: ${accountType.value}');
        print('🍎📍 Location: ${selectedLocation.value.name}');
        print(
            '🍎🏷️ Category: ${selectedCategory.value!.name} (${selectedCategory.value!.id})');
      }

      // Appel au service unifié Apple
      final success = await _appleUnifiedService.completeAppleRegistration(
        phoneNumber: phoneNumber.value,
        otpCode: otpCode.value.isNotEmpty
            ? otpCode.value
            : '1234', // Fallback pour tests
        appleUserId: appleUserId.value,
        username: usernameController.text.trim(),
        firstname: prefilledFirstname.value.isNotEmpty
            ? prefilledFirstname.value
            : 'Utilisateur',
        lastname: prefilledLastname.value.isNotEmpty
            ? prefilledLastname.value
            : 'Apple',
        birthday: birthday,
        gender: gender,
        bio: bioController.text.trim(),
        profileImage: selectedProfileImage.value,
        accountType: accountType.value!,
        locationName: selectedLocation.value.name,
        locationLatitude: selectedLocation.value.latitude,
        locationLongitude: selectedLocation.value.longitude,
        categoryIds: [selectedCategory.value!.id],
      );

      if (success) {
        if (kDebugMode) {
          print('🍎✅ Inscription Apple complète réussie !');
        }
        // La navigation est gérée par AppleUnifiedService
      } else {
        if (kDebugMode) {
          print('🍎❌ Échec inscription Apple');
        }

        Get.snackbar(
          'Erreur',
          _appleUnifiedService.errorMessage.value.isNotEmpty
              ? _appleUnifiedService.errorMessage.value
              : 'Échec de l\'inscription Apple',
          backgroundColor: Colors.red,
          colorText: Colors.white,
        );
      }
    } catch (e) {
      if (kDebugMode) {
        print('🍎💥 Exception completeAppleRegistration: $e');
      }

      Get.snackbar(
        'Erreur',
        'Erreur lors de l\'inscription: $e',
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    } finally {
      isLoading.value = false;
      isSubmitting.value = false;
    }
  }

  @override
  void onClose() {
    bioController.dispose();
    usernameController.dispose();
    super.onClose();
  }
}
