import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:eachat/app/data/models/ngoma_locationdata.dart';
import 'package:eachat/app/data/provider/category_provider.dart';
import 'package:eachat/app/data/services/auth_service.dart';
import 'package:eachat/app/data/services/google_auth_service.dart';
import 'package:eachat/app/data/services/apple_unified_service.dart';
import 'package:eachat/app/data/services/user_preference_service.dart';
import 'package:eachat/app/data/services/localization_service.dart';
import 'package:eachat/app/data/storage/temp_storage_service.dart';
import 'package:eachat/app/data/services/app_lifecycle_service.dart';
// import 'package:eachat/app/modules/devicesconnected/controllers/devicesconnected_controller.dart';
import 'package:eachat/app/routes/app_pages.dart';
import 'dart:io';
import 'dart:convert';
import 'package:eachat/app/utils/image_crop_page.dart';
import 'package:eachat/app/data/models/ngoma_category.dart' as cat;
import 'package:path_provider/path_provider.dart';

class Registerstep2Controller extends GetxController {
  final formKey = GlobalKey<FormState>();
  final bioController = TextEditingController();
  final usernameController = TextEditingController();

  // Add these properties to the RegisterStep2Controller class
  final CategoryProvider _categoryProvider = Get.find<CategoryProvider>();

  final isGoogleSignIn = false.obs;
  final googleData = Rx<Map<String, dynamic>?>(null);

// Add these observables
  final categories = RxList<cat.Category>([]);
  final selectedCategoryId = 0.obs;
  final selectedCategory = Rx<cat.Category?>(null);

// For location data
  final hasLocationSelected = false.obs;
  final selectedLocation = Rx<LocationData>(LocationData());

  final selectedProfileImage = Rx<File?>(null);
  final accountType = Rx<String?>(null);
  final currentLocation = ''.obs;
  final currentLatitude = 0.0.obs;
  final currentLongitude = 0.0.obs;
  final isLoading = false.obs;
  final isLoadingLocation = false.obs;
  final isSubmitting = false.obs; // Protection double-submit renforcée
  late final UserPreferenceService _preferenceService;
  late final AppLifecycleService _lifecycleService;

  // Variables pour la gestion des erreurs du username
  final hasUsernameError = false.obs;
  final usernameErrorMessage = ''.obs;

  // Messsage d'erreur global d'inscription
  final registrationErrorMessage = ''.obs;
  final showRegistrationError = false.obs;

  final _tempStorage = Get.find<TempStorageService>();
  final _authService = Get.find<AuthService>();

  @override
  void onInit() {
    super.onInit();
    if (!Get.isRegistered<UserPreferenceService>()) {
      Get.put(UserPreferenceService());
    }
    _preferenceService = Get.find<UserPreferenceService>();

    // Initialiser le service de cycle de vie
    _lifecycleService = Get.find<AppLifecycleService>();

    // Sauvegarder que nous sommes à l'étape 2
    _tempStorage.setRegistrationStep('step2');

    // Obtenir le service de localisation
    final localizationService = Get.find<LocalizationService>();

    // Écouter les changements de langue pour recharger les catégories
    debounce(localizationService.currentLanguage, (String language) {
      if (kDebugMode) {
        print(
            '🌍 RegisterStep2Controller: Changement de langue détecté vers $language - Rechargement des catégories');
      }
      _loadCategories();
    }, time: const Duration(milliseconds: 500));

    if (kDebugMode) {
      print('✅ RegisterStep2Controller initialisé avec les services requis');
    }
    _loadCategories();
    getCurrentLocation();
    _checkGoogleData();
    // Ajouter un listener pour le champ username
    usernameController.addListener(_checkUsernameValidity);

    // Restaurer l'état si nécessaire
    _restoreStateIfNeeded();
  }

  void _checkGoogleData() {
    if (kDebugMode) {
      print('🔍 DEBUG RegisterStep2: Vérification données Google...');
    }

    // Vérifier si nous avons des données Google stockées
    final googleDataStored = _tempStorage.getGoogleData();
    if (googleDataStored != null) {
      isGoogleSignIn.value = true;
      googleData.value = googleDataStored;

      // Préremplir le nom d'utilisateur avec l'email Google (partie avant @)
      if (googleDataStored['email'] != null) {
        usernameController.text = googleDataStored['email'].split('@')[0];
      }

      // Récupérer et définir la photo de profil Google si disponible
      if (googleDataStored['photoUrl'] != null &&
          googleDataStored['photoUrl'].isNotEmpty) {
        _loadImageFromUrl(googleDataStored['photoUrl']);
      }

      if (kDebugMode) {
        print('📱 Données Google détectées dans l\'étape 2: $googleDataStored');
      }
    } else {
      if (kDebugMode) {
        print('🔍 DEBUG RegisterStep2: Aucune donnée Google trouvée');
      }
    }

    // 🍎 NOUVEAU: Vérifier aussi les données Apple
    final appleDataStored = _tempStorage.getAppleData();
    if (kDebugMode) {
      print('🍎 DEBUG RegisterStep2: Vérification données Apple...');
      print('🍎 Données Apple dans storage: $appleDataStored');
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

  Future<void> _loadImageFromUrl(String url) async {
    try {
      // Utiliser http pour télécharger l'image
      final http.Response response = await http.get(Uri.parse(url));

      if (response.statusCode == 200) {
        // Créer un fichier temporaire
        final tempDir = await getTemporaryDirectory();
        final file = File('${tempDir.path}/google_profile_image.jpg');

        // Écrire les données de l'image dans le fichier
        await file.writeAsBytes(response.bodyBytes);

        // Définir l'image de profil
        selectedProfileImage.value = file;

        if (kDebugMode) {
          print('✅ Photo de profil Google chargée: $url');
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors du chargement de la photo de profil Google: $e');
      }
    }
  }

  Future<void> _loadCategories() async {
    try {
      isLoading.value = true;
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
            print('✅ ${categories.length} catégories principales chargées');
          }
        } else {
          if (kDebugMode) {
            print('⚠️ Aucune catégorie trouvée dans la réponse API');
          }
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur chargement catégories: $e');
      }
    } finally {
      isLoading.value = false;
    }
  }

  void onCategorySelected(int? categoryId) {
    if (categoryId != null && categoryId > 0) {
      selectedCategoryId.value = categoryId;
      // Find the category object by id
      selectedCategory.value = categories.firstWhere(
        (cat) => cat.id == categoryId,
        orElse: () => cat.Category(id: -1, name: 'Unknown'),
      );

      if (kDebugMode) {
        print('✅ Catégorie sélectionnée: ${selectedCategory.value?.name}');
      }
      _saveCurrentState();
    }
  }

  void _checkUsernameValidity() {
    if (usernameController.text.isEmpty) {
      hasUsernameError.value = false;
      usernameErrorMessage.value = '';
      return;
    }

    if (usernameController.text.contains(' ')) {
      hasUsernameError.value = true;
      usernameErrorMessage.value = 'registration.username_no_spaces'.tr();
      return;
    }

    // Vous pourriez ajouter d'autres validations ici si nécessaire
    hasUsernameError.value = false;
    usernameErrorMessage.value = '';
  }

  String? validateUsername(String? value) {
    if (value == null || value.isEmpty) {
      return 'registration.please_enter_username'.tr();
    }
    if (value.contains(' ')) {
      return 'registration.username_no_spaces'.tr();
    }
    return null;
  }

  Future<void> pickImage() async {
    try {
      final picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
      );

      if (image != null) {
        final result = await Get.to(() => ImageCropPage(
              imagePath: image.path,
              aspectRatio: 1.0, // Ratio carré (1:1)
              showEditOptions: false, // Aller directement à l'éditeur
            ));

        if (result != null && result is File) {
          selectedProfileImage.value = result;
          if (kDebugMode) {
            print('✅ Photo de profil éditée avec succès');
          }
        } else {
          // Si l'édition est annulée, utiliser l'image originale
          selectedProfileImage.value = File(image.path);
          Get.snackbar(
            'common.info'.tr(),
            'registration.image_added_no_edit'.tr(),
            snackPosition: SnackPosition.BOTTOM,
            backgroundColor: Colors.orange,
            colorText: Colors.white,
            duration: const Duration(seconds: 2),
          );
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors de la sélection/édition: $e');
      }

      Get.snackbar(
        'common.error'.tr(),
        'registration.image_processing_error'.tr(),
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
        duration: const Duration(seconds: 4),
      );
    }
  }

  Future<void> takePhoto() async {
    try {
      final picker = ImagePicker();
      final XFile? photo = await picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 80,
      );

      if (photo != null) {
        final result = await Get.to(() => ImageCropPage(
              imagePath: photo.path,
              aspectRatio: 1.0, // Ratio carré (1:1)
              showEditOptions: false, // Aller directement à l'éditeur
            ));

        if (result != null && result is File) {
          selectedProfileImage.value = result;
          if (kDebugMode) {
            print('✅ Photo prise et éditée avec succès');
          }
        } else {
          // Si l'édition est annulée, utiliser la photo originale
          selectedProfileImage.value = File(photo.path);
          Get.snackbar(
            'common.info'.tr(),
            'registration.photo_added_no_edit'.tr(),
            snackPosition: SnackPosition.BOTTOM,
            backgroundColor: Colors.orange,
            colorText: Colors.white,
            duration: const Duration(seconds: 2),
          );
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors de la prise de photo/édition: $e');
      }

      Get.snackbar(
        'common.error'.tr(),
        'registration.photo_processing_error'.tr(),
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
        duration: const Duration(seconds: 4),
      );
    }
  }

  void setAccountType(String type) {
    accountType.value = type;
    _saveCurrentState();
  }

  Future<void> getCurrentLocation() async {
    try {
      isLoadingLocation.value = true;

      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        currentLocation.value = 'location.location_service_disabled'.tr();
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          currentLocation.value = 'location.location_permission_denied'.tr();
          return;
        }
      }

      Position position = await Geolocator.getCurrentPosition();
      // Sauvegarder les coordonnées
      currentLatitude.value = position.latitude;
      currentLongitude.value = position.longitude;

      // Utiliser la fonction getNeighborhood pour obtenir le quartier au lieu de la ville
      String neighborhood =
          await getNeighborhood(position.latitude, position.longitude);
      currentLocation.value = neighborhood;
      _saveCurrentState();

      double lat = position.latitude;
      double long = position.longitude;

      print('---------------- Neighborhood: $neighborhood -------------');

      print('---------------- lat: $lat -------------');
      print('---------------- long: $long -------------');
    } catch (e) {
      currentLocation.value = 'location.location_error'.tr();
    } finally {
      isLoadingLocation.value = false;
    }
  }

  void setRegistrationError(String message) {
    registrationErrorMessage.value = message;
    showRegistrationError.value = true;
  }

  void clearRegistrationError() {
    registrationErrorMessage.value = '';
    showRegistrationError.value = false;
  }

  String getUserGender() {
    // Récupère les données d'inscription depuis le stockage temporaire
    final registrationData = _tempStorage.getAllRegistrationData();
    // Retourne le genre ou 'Masculin' par défaut si non disponible
    return registrationData['gender'] ?? 'Masculin';
  }

  bool isCodeOrGeneric(String name) {
    // Vérifier si c'est un code Plus de Google (comme RHR4+JF3, ou d'autres formats similaires)
    if (name.contains('+') &&
        (RegExp(r'[A-Z0-9]{4}\+[A-Z0-9]{3}').hasMatch(name) ||
            RegExp(r'[A-Z0-9]{6}\+[A-Z0-9]{2}').hasMatch(name) ||
            RegExp(r'[A-Z0-9]{5}\+[A-Z0-9]{2}').hasMatch(name))) {
      return true;
    }

    // Vérifier si c'est juste un numéro ou un code court
    if (RegExp(r'^[A-Z0-9]{1,5}$').hasMatch(name)) {
      return true;
    }

    return false;
  }

  Future<String> getNeighborhood(double latitude, double longitude) async {
    try {
      // Récupère tous les placemarks pour les coordonnées données
      List<Placemark> placemarks =
          await placemarkFromCoordinates(latitude, longitude);

      if (placemarks.isNotEmpty) {
        // Liste des noms à exclure ou à considérer comme moins prioritaires
        final lessDesirableNames = [
          // Français
          'Route Sans Nom',
          'Rue Sans Nom',
          'Voie Sans Nom',
          'Avenue Sans Nom',
          'Boulevard Sans Nom',
          'Sans Nom',
          'Route non nommée',
          'Voie de service',
          'Chemin d\'accès',
          'Accès',
          'Localisation inconnue',

          // Anglais
          'Unnamed Road',
          'Unnamed Street',
          'No Name Road',
          'Unknown Road',
          'Nameless Road',
          'Service Road',
          'Private Road',
          'Unknown Location',

          // Expressions numériques génériques
          'N1', 'N2', 'N3', 'N4', 'N5',
          'Route N1', 'Route N2', 'Route N3',
          'Highway',
          'Autoroute',
        ];

        // Vérifier si un nom contient un code Plus (comme RHR4+JF3)
        bool isPlusCode(String name) {
          return name.contains('+') &&
              RegExp(r'[A-Z0-9]{4}\+[A-Z0-9]{3}').hasMatch(name);
        }

        // Rechercher un nom de quartier valide (qui n'est pas un code, ni une route sans nom)
        List<String> possibleLocations = [];

        // D'abord, parcourir tous les placemarks pour trouver des noms utilisables
        for (final place in placemarks) {
          if (place.name != null &&
              place.name!.isNotEmpty &&
              !isCodeOrGeneric(place.name!) &&
              !lessDesirableNames.contains(place.name!) &&
              place.name != place.locality) {
            // Si c'est un nom qui semble être un quartier, l'ajouter aux possibilités
            possibleLocations.add(place.name!);
          }
        }

        // S'il y a des noms valides, utiliser le premier
        if (possibleLocations.isNotEmpty) {
          return '${possibleLocations.first} (${placemarks.first.locality})';
        }

        // Si pas de noms valides, essayer avec "Yaoundé IVe" qui indique au moins l'arrondissement
        for (final place in placemarks) {
          if (place.name != null &&
              place.name!.contains('Yaoundé') &&
              place.name!.contains('e')) {
            return place.name!;
          }
        }

        // En dernier recours, utiliser thoroughfare s'il est disponible
        for (final place in placemarks) {
          if (place.thoroughfare != null &&
              place.thoroughfare!.isNotEmpty &&
              !lessDesirableNames.contains(place.thoroughfare!)) {
            return '${place.thoroughfare} (${placemarks.first.locality})';
          }
        }

        // Si vraiment rien ne fonctionne, revenir à la ville
        final firstPlace = placemarks.first;
        if (firstPlace.locality != null && firstPlace.locality!.isNotEmpty) {
          return firstPlace.locality!;
        }
      }

      return 'location.unknown_neighborhood'.tr();
    } catch (e) {
      print('Erreur dans getNeighborhood: $e');
      return 'location.location_error'.tr();
    }
  }

  Future<void> cropImage() async {
    // Vérifie s'il y a bien une image sélectionnée
    if (selectedProfileImage.value == null) {
      Get.snackbar(
        'common.no_image_selected'.tr(),
        'common.please_select_photo_first'.tr(),
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.orange,
        colorText: Colors.white,
      );
      return;
    }

    try {
      // Récupère le chemin de l'image actuelle
      final String currentImagePath = selectedProfileImage.value!.path;

      // Navigue vers la page d'édition avec l'image actuelle
      final result = await Get.to(() => ImageCropPage(
            imagePath: currentImagePath,
            aspectRatio: 1.0, // Ratio carré (1:1)
            showEditOptions: false, // Aller directement à l'éditeur
          ));

      // Met à jour l'image sélectionnée si l'utilisateur a validé l'édition
      if (result != null && result is File) {
        selectedProfileImage.value = result;
        if (kDebugMode) {
          print('✅ Image re-éditée avec succès.');
        }
      } else {
        if (kDebugMode) {
          print('ℹ️ Édition annulée ou pas de changement.');
        }
      }
    } catch (e) {
      Get.snackbar(
        'registration.image_edit_error'.tr(),
        'registration.image_edit_failed'.tr(),
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
      if (kDebugMode) {
        print('❌ Erreur pendant l\'édition: $e');
      }
    }
  }

  Future<void> handleFinish() async {
    // Protection renforcée contre le double-submit
    if (isLoading.value || isSubmitting.value) {
      if (kDebugMode) {
        print(
            '⚠️ DOUBLE-SUBMIT BLOQUÉ! Inscription déjà en cours (isLoading: ${isLoading.value}, isSubmitting: ${isSubmitting.value})');
      }
      return;
    }

    if (kDebugMode) {
      print('🚀 DÉBUT handleFinish() - Marquage isSubmitting=true');
    }

    // Marquer immédiatement comme en cours de soumission
    isSubmitting.value = true;

    if (kDebugMode) {
      print('🔒 Protection activée - isSubmitting: ${isSubmitting.value}');
    }

    // Réinitialiser les messages d'erreur
    clearRegistrationError();

    if (!formKey.currentState!.validate()) {
      if (kDebugMode) {
        print('❌ Validation du formulaire échouée');
      }
      isSubmitting.value = false; // 🔒 RESET protection double-submit
      return;
    }

    if (hasUsernameError.value) {
      Get.snackbar(
        'common.error'.tr(),
        usernameErrorMessage.value,
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
      isSubmitting.value = false; // 🔒 RESET protection double-submit
      return;
    }

    if (accountType.value == null) {
      if (kDebugMode) {
        print('❌ Type de compte manquant');
      }
      Get.snackbar(
        'common.error'.tr(),
        'common.please_select_account_type'.tr(),
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
      isSubmitting.value = false; // 🔒 RESET protection double-submit
      return;
    }

    // Validate location selection
    if (!hasLocationSelected.value) {
      Get.snackbar(
        'location.location_required'.tr(),
        'common.please_select_location'.tr(),
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
      isSubmitting.value = false; // 🔒 RESET protection double-submit
      return;
    }

    // Validate category selection
    if (selectedCategoryId.value <= 0 || selectedCategory.value == null) {
      Get.snackbar(
        'registration.category_required'.tr(),
        'registration.please_select_category'.tr(),
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
      isSubmitting.value = false; // 🔒 RESET protection double-submit
      return;
    }

    try {
      isLoading.value = true;

      // Vérifier si c'est une inscription Google
      if (isGoogleSignIn.value && googleData.value != null) {
        if (kDebugMode) {
          print('🔍 Finalisation de l\'inscription avec Google');
        }

        // Récupérer les informations du Step1
        final registrationData = _tempStorage.getAllRegistrationData();
        final birthday = DateTime.parse(registrationData['birthday']!);
        final gender = registrationData['gender']!;

        // Vérifier d'abord si GoogleAuthService est enregistré
        if (!Get.isRegistered<GoogleAuthService>()) {
          Get.put(GoogleAuthService());
        }

        // Compléter l'inscription Google
        await Get.find<GoogleAuthService>().completeGoogleRegistration(
            birthday: birthday,
            gender: gender,
            bio: bioController.text,
            accountType: accountType.value!,
            locationName: selectedLocation.value.name,
            locationLatitude: selectedLocation.value.latitude,
            locationLongitude: selectedLocation.value.longitude,
            categoryId: selectedCategory.value!.id);

        // La navigation est gérée par le GoogleAuthService
        isSubmitting.value = false; // 🔒 RESET protection double-submit
        isLoading.value = false; // 🔒 RESET loading également
        return;
      }

      // Si c'est une inscription normale, suivre le flux habituel
      if (kDebugMode) {
        print('🚀 Début du processus d\'inscription');
        print(
            '📍 Localisation sélectionnée: ${selectedLocation.value.name}, ${selectedLocation.value.latitude}, ${selectedLocation.value.longitude}');
        print(
            '🏷️ Catégorie sélectionnée: ${selectedCategory.value?.name} (ID: ${selectedCategory.value?.id})');
      }

      // 1. Sauvegarde étape 2
      if (kDebugMode) {
        print('📝 Sauvegarde des données étape 2...');
      }
      await _tempStorage.saveStep2Data(
        profileImagePath: selectedProfileImage.value?.path,
        accountType: accountType.value!,
        bio: bioController.text,
        location: selectedLocation.value.name,
        latitude: selectedLocation.value.latitude,
        longitude: selectedLocation.value.longitude,
      );

      // 1.1 Mettre à jour le username dans le stockage
      await _tempStorage.updateUsername(usernameController.text);

      // 1.2 Sauvegarder la catégorie sélectionnée
      // if (selectedCategory.value != null) {
      //   await _tempStorage.saveUserCategories([selectedCategory.value!]);
      // }

      // 2. Récupération des données complètes
      if (kDebugMode) {
        print('📦 Récupération des données d\'inscription...');

        // 🍎 DEBUG: Vérifier à nouveau les données Apple avant l'appel API
        final appleDataCheck = _tempStorage.getAppleData();
        print(
            '🍎 DEBUG FINAL: Données Apple juste avant API call: $appleDataCheck');
      }
      final registrationData = _tempStorage.getAllRegistrationData();
      if (kDebugMode) {
        print('📋 Données collectées: $registrationData');
      }

      // 3. Appel API inscription
      if (kDebugMode) {
        print('🌐 Appel API inscription...');
      }

      try {
        // 🍎 VÉRIFICATION APPLE : Si des données Apple sont présentes, vérifier qu'on n'essaie pas
        // d'inscrire un compte qui existe déjà
        final appleData = _tempStorage.getAppleData();
        final mobileNumber = registrationData['mobile_number'] as String?;

        if (appleData != null && mobileNumber != null) {
          if (kDebugMode) {
            print(
                '🍎 ⚠️ ATTENTION: Tentative inscription avec données Apple pour numéro $mobileNumber');
            print(
                '🍎 Ceci peut indiquer un problème de flux - l\'utilisateur devrait être connecté directement');
          }
        }

        // Prepare category IDs list
        List<int> categoryIds = [];
        if (selectedCategory.value != null) {
          categoryIds.add(selectedCategory.value!.id);
        }

        // 🍎 NOUVEAU: Vérifier si c'est un flux Apple depuis OTP
        final appleOTPData = _tempStorage.getAppleData();
        final isAppleFlow =
            appleOTPData != null && appleOTPData['from_otp_flow'] == true;

        if (isAppleFlow) {
          // 🍎 Utiliser le nouveau service Apple unifié
          if (kDebugMode) {
            print(
                '🍎🚀 FLUX APPLE DÉTECTÉ - Utilisation du service Apple unifié');
          }

          // Assurer que le service Apple est disponible
          if (!Get.isRegistered<AppleUnifiedService>()) {
            Get.put(AppleUnifiedService(), permanent: true);
          }

          final appleService = Get.find<AppleUnifiedService>();
          final registrationSuccess =
              await appleService.completeAppleRegistration(
            phoneNumber: appleOTPData['mobile_number'] ?? '',
            otpCode: appleOTPData['otp_code'] ?? '',
            appleUserId: appleOTPData['apple_user_id'] ?? '',
            username: usernameController.text,
            firstname: registrationData['firstname'] ?? '',
            lastname: registrationData['lastname'] ?? '',
            birthday: DateTime.parse(registrationData['birthday']!),
            gender: registrationData['gender']!,
            bio: bioController.text.isNotEmpty ? bioController.text : null,
            profileImage: selectedProfileImage.value,
            accountType: accountType.value!,
            locationName: selectedLocation.value.name,
            locationLatitude: selectedLocation.value.latitude,
            locationLongitude: selectedLocation.value.longitude,
            categoryIds: categoryIds,
          );

          if (!registrationSuccess) {
            if (kDebugMode) {
              print('❌ Échec de l\'inscription Apple');
            }
            throw 'Échec de l\'inscription Apple';
          }

          if (kDebugMode) {
            print('🍎✅ Inscription Apple réussie via service unifié');
          }

          // La navigation est gérée par AppleUnifiedService
          return;
        }

        // 📱 Flux normal (non-Apple)
        final registrationSuccess = await _authService.register(
          username: usernameController.text,
          password: registrationData['password'] ?? '', // ✅ Gestion null
          confirmPassword: registrationData['password'] ?? '', // ✅ Gestion null
          firstname: registrationData['firstname'] ?? '',
          lastname: registrationData['lastname'] ?? '',
          mobileNumber:
              registrationData['mobile_number'] ?? '', // ✅ Gestion null
          birthday: DateTime.parse(registrationData['birthday']!),
          gender: registrationData['gender']!,
          bio: bioController.text.isNotEmpty ? bioController.text : null,
          profile: selectedProfileImage.value,
          accountType: accountType.value!,
          // Add location data
          locationName: selectedLocation.value.name,
          locationLatitude: selectedLocation.value.latitude,
          locationLongitude: selectedLocation.value.longitude,
          // Add category data
          categoryIds: categoryIds,
        );

        if (!registrationSuccess) {
          if (kDebugMode) {
            print('❌ Échec de l\'inscription');
          }
          throw 'Échec de l\'inscription';
        }

        await syncLocalPreferencesToDB();

        // 4. Navigation vers la page de confirmation
        if (kDebugMode) {
          print('🏁 Navigation vers la page de confirmation');
        }
        // Enregistrer l'appareil après une connexion réussie
        // await Get.find<DevicesconnectedController>().registerCurrentDevice();

        Get.offAllNamed(Routes.REGISTERDONE);
      } catch (e) {
        // Analyse de l'erreur pour extraire le message spécifique
        if (e is String && e.contains('username')) {
          setRegistrationError('registration.username_already_exists'.tr());
        } else if (e is Exception && e.toString().contains('username')) {
          setRegistrationError('registration.username_already_exists'.tr());
        } else {
          // Tentative de parse de l'exception au cas où c'est un JSON
          try {
            String errorString = e.toString();
            // Extraire la partie JSON si elle existe
            if (errorString.contains('{') && errorString.contains('}')) {
              int startIndex = errorString.indexOf('{');
              int endIndex = errorString.lastIndexOf('}') + 1;
              String jsonString = errorString.substring(startIndex, endIndex);

              Map<String, dynamic> errorData = json.decode(jsonString);
              if (errorData.containsKey('error')) {
                setRegistrationError(errorData['error']);
              } else if (errorData.containsKey('detail')) {
                setRegistrationError(errorData['detail']);
              } else if (errorData.containsKey('message')) {
                setRegistrationError(errorData['message']);
              } else {
                rethrow; // Si on ne trouve pas de message spécifique, on relance l'erreur
              }
            } else {
              rethrow; // Si ce n'est pas un JSON, on relance l'erreur
            }
          } catch (_) {
            // Si l'analyse échoue, on affiche l'erreur générique
            setRegistrationError(
                'registration.registration_error_occurred'.tr());
            rethrow;
          }
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur: ${e.toString()}');
      }

      // Si une erreur n'a pas été traitée plus haut
      if (!showRegistrationError.value) {
        setRegistrationError('registration.registration_error_occurred'.tr());
      }
    } finally {
      isLoading.value = false;
      isSubmitting.value = false; // Reset protection double-submit
    }
  }

  void openMapSelection() async {
    final result = await Get.toNamed(Routes.MAPDECISION);

    if (result != null && result is Map<String, dynamic>) {
      // Update location data with result from map screen
      selectedLocation.value = LocationData(
        name: result['name'] ?? '',
        address: result['address'] ?? '',
        details: result['details'] ?? '',
        latitude: result['latitude'] ?? 0.0,
        longitude: result['longitude'] ?? 0.0,
      );

      hasLocationSelected.value = true;
      _saveCurrentState();

      if (kDebugMode) {
        print('✅ Localisation sélectionnée: ${selectedLocation.value.name}');
        print(
            '📍 Coordonnées: ${selectedLocation.value.latitude}, ${selectedLocation.value.longitude}');
      }
    }
  }

  @override
  void onReady() {
    super.onReady();

    // Ajouter des listeners pour bio et username
    bioController.addListener(() {
      _saveCurrentState();
    });

    usernameController.addListener(() {
      _saveCurrentState();
    });

    if (kDebugMode) {
      print('✅ RegisterStep2Controller onReady - listeners ajoutés');
    }
  }

  @override
  void onClose() {
    // Sauvegarder l'état avant de fermer
    _saveCurrentState();

    // Disposer les controllers
    bioController.dispose();
    usernameController.removeListener(_checkUsernameValidity);
    usernameController.dispose();
    super.onClose();
  }

  void _restoreStateIfNeeded() {
    try {
      final savedState = _lifecycleService
          .getState<Map<String, dynamic>>('registerstep2_state');

      if (savedState != null) {
        if (kDebugMode) {
          print('🔄 Restauration de l\'état de RegisterStep2...');
        }

        // Restaurer les valeurs des contrôleurs
        if (savedState['bio'] != null) {
          bioController.text = savedState['bio'];
        }

        if (savedState['username'] != null) {
          usernameController.text = savedState['username'];
        }

        // Restaurer le type de compte
        if (savedState['accountType'] != null) {
          accountType.value = savedState['accountType'];
        }

        // Restaurer la catégorie sélectionnée
        if (savedState['selectedCategoryId'] != null &&
            savedState['selectedCategoryId'] > 0) {
          selectedCategoryId.value = savedState['selectedCategoryId'];
          // Trouver l'objet catégorie correspondant
          selectedCategory.value = categories.firstWhere(
            (cat) => cat.id == selectedCategoryId.value,
            orElse: () => cat.Category(id: -1, name: 'Unknown'),
          );
        }

        // Restaurer la localisation sélectionnée
        if (savedState['selectedLocation'] != null) {
          final locData = savedState['selectedLocation'];
          selectedLocation.value = LocationData(
            name: locData['name'] ?? '',
            address: locData['address'] ?? '',
            details: locData['details'] ?? '',
            latitude: locData['latitude'] ?? 0.0,
            longitude: locData['longitude'] ?? 0.0,
          );
          hasLocationSelected.value = true;
        }

        // Restaurer la localisation actuelle
        if (savedState['currentLocation'] != null) {
          currentLocation.value = savedState['currentLocation'];
          currentLatitude.value = savedState['currentLatitude'] ?? 0.0;
          currentLongitude.value = savedState['currentLongitude'] ?? 0.0;
        }

        if (kDebugMode) {
          print('✅ État de RegisterStep2 restauré avec succès');
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors de la restauration de l\'état: $e');
      }
    }
  }

  void _saveCurrentState() {
    try {
      final state = {
        'bio': bioController.text,
        'username': usernameController.text,
        'accountType': accountType.value,
        'selectedCategoryId': selectedCategoryId.value,
        'selectedLocation': hasLocationSelected.value
            ? {
                'name': selectedLocation.value.name,
                'address': selectedLocation.value.address,
                'details': selectedLocation.value.details,
                'latitude': selectedLocation.value.latitude,
                'longitude': selectedLocation.value.longitude,
              }
            : null,
        'currentLocation': currentLocation.value,
        'currentLatitude': currentLatitude.value,
        'currentLongitude': currentLongitude.value,
      };

      _lifecycleService.saveState('registerstep2_state', state);

      if (kDebugMode) {
        print('💾 État de RegisterStep2 sauvegardé');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors de la sauvegarde de l\'état: $e');
      }
    }
  }
}
