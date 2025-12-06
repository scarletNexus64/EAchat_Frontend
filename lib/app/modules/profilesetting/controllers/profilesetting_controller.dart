import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:eachat/app/data/models/ngoma_user.dart';
import 'package:eachat/app/data/services/profile_setting_service.dart';
import 'package:eachat/app/data/services/category_service.dart';
import 'package:eachat/app/data/services/app_lifecycle_service.dart';
import 'package:eachat/app/data/storage/temp_storage_service.dart';
import 'package:eachat/app/utils/image_crop_page.dart';
import 'package:eachat/app/utils/theme/ngoma_theme.dart';
import 'package:eachat/app/modules/profilesetting/services/profilesetting_lifecycle_service.dart';
import 'package:eachat/app/modules/profilesetting/views/verification_dialog.dart';

class ProfilesettingController extends GetxController {
  // Services
  final ProfileSettingService _profileSettingService = Get.find();
  final CategoryService _categoryService = Get.find();
  late final AppLifecycleService _lifecycleService;
  late final ProfileSettingLifecycleService _profileLifecycleService;

  // Variables pour indiquer la méthode d'inscription
  final emailIsRegistrationMethod = false.obs;
  final phoneIsRegistrationMethod = false.obs;
  bool phoneFieldInitialized = false;

  // État de chargement et d'erreur
  final isLoading = false.obs;
  final errorMessage = ''.obs;
  final hasError = false.obs;
  final isProfileUpdated = false.obs;

  // Variables Rx pour la réactivité
  final username = ''.obs;
  final firstName = ''.obs;
  final lastName = ''.obs;
  final email = ''.obs;
  final gender = 'Homme'.obs;
  final bio = ''.obs;
  final accountType = 'personal'.obs;
  final phone = ''.obs;
  final imageUrl = ''.obs;
  final pickedImage = Rx<File?>(null);

  // Variables pour la vérification
  final emailVerified = false.obs;
  final mobileVerified = false.obs;
  final showEmailVerification = false.obs;
  final showMobileVerification = false.obs;
  final emailVerificationToken = ''.obs;
  final mobileVerificationOtp = ''.obs;

  // Variables pour la validation du username
  final isCheckingUsername = false.obs;
  final usernameAvailable = true.obs;
  final usernameError = ''.obs;
  final originalUsername = ''.obs; // Pour stocker le username original
  Timer? _usernameDebounce;

  // Variables persistantes pour les besoins de vérification
  final emailVerificationNeeded = false.obs;
  final phoneVerificationNeeded = false.obs;
  final activeVerificationDialog = ''.obs; // 'email', 'phone', ou ''

  // Variables pour les catégories
  final availableCategories = <Map<String, dynamic>>[].obs;
  final selectedCategoryId =
      RxInt(0); // Une seule catégorie peut être sélectionnée

  // Contrôleurs de texte pour les champs
  late TextEditingController usernameController;
  late TextEditingController firstNameController;
  late TextEditingController lastNameController;
  late TextEditingController emailController;
  late TextEditingController phoneController;
  late TextEditingController bioController;
  bool isPhoneUpdating = false;
  final showVerificationStatus = true.obs;

  final TempStorageService _tempStorage = Get.find();

  @override
  void onInit() {
    super.onInit();

    // Initialiser AppLifecycleService
    _lifecycleService = Get.find<AppLifecycleService>();

    // Initialiser le service de lifecycle spécialisé
    _profileLifecycleService = ProfileSettingLifecycleService();
    _setupProfileLifecycleCallbacks();

    // Initialiser les contrôleurs de texte
    usernameController = TextEditingController();
    originalUsername.value = username.value;
    firstNameController = TextEditingController();
    lastNameController = TextEditingController();
    emailController = TextEditingController();
    phoneController = TextEditingController();
    bioController = TextEditingController();

    // Configurer les listeners bidirectionnels
    setupBidirectionalListeners();

    // Charger les données du profil et les catégories disponibles
    loadProfileData();
    loadCategories();

    // Restaurer l'état si nécessaire
    _restoreStateIfNeeded();

    // Activer le service de cycle de vie
    _profileLifecycleService.activate();

    // Vérifier immédiatement s'il y a un état persistant à restaurer
    _checkForPersistentVerificationState();

    // Restaurer les besoins de vérification persistants
    _restorePersistentVerificationNeeds();
  }

  @override
  void onClose() {
    _usernameDebounce?.cancel();
    // Désactiver le service de cycle de vie et nettoyer
    _profileLifecycleService.deactivate();

    // Nettoyer les données persistantes si l'utilisateur quitte la page
    _profileLifecycleService.clearPersistentVerificationState();

    // Libérer les ressources des contrôleurs
    usernameController.dispose();
    firstNameController.dispose();
    lastNameController.dispose();
    emailController.dispose();
    phoneController.dispose();
    bioController.dispose();
    super.onClose();
  }

  void setupBidirectionalListeners() {
    // Écouter les changements des variables Rx et mettre à jour les contrôleurs
    ever(username,
        (val) => _updateControllerIfDifferent(usernameController, val));
    ever(firstName,
        (val) => _updateControllerIfDifferent(firstNameController, val));
    ever(lastName,
        (val) => _updateControllerIfDifferent(lastNameController, val));
    ever(email, (val) => _updateControllerIfDifferent(emailController, val));
    ever(phone, (val) => _updateControllerIfDifferent(phoneController, val));
    ever(bio, (val) => _updateControllerIfDifferent(bioController, val));

    // Écouter les changements des contrôleurs et mettre à jour les variables Rx
    usernameController.addListener(() {
      final value = usernameController.text;
      if (value != username.value) {
        username.value = value;
        _saveCurrentState();

        // Vérifier la disponibilité du username si différent de l'original
        if (value != originalUsername.value && value.isNotEmpty) {
          _checkUsernameAvailability(value);
        } else if (value == originalUsername.value) {
          // Si on revient au username original, réinitialiser
          usernameAvailable.value = true;
          usernameError.value = '';
          isCheckingUsername.value = false;
        }
      }
    });
    firstNameController.addListener(() {
      _updateRxIfDifferent(firstName, firstNameController.text);
      _saveCurrentState();
    });
    lastNameController.addListener(() {
      _updateRxIfDifferent(lastName, lastNameController.text);
      _saveCurrentState();
    });
    emailController.addListener(() {
      _updateRxIfDifferent(email, emailController.text);
      _saveCurrentState();
    });
    phoneController.addListener(() {
      _updateRxIfDifferent(phone, phoneController.text);
      _saveCurrentState();
    });
    bioController.addListener(() {
      _updateRxIfDifferent(bio, bioController.text);
      _saveCurrentState();
    });

    // Ajouter des listeners pour sauvegarder automatiquement les codes de vérification
    ever(emailVerificationToken, (_) => saveCurrentVerificationState());
    ever(mobileVerificationOtp, (_) => saveCurrentVerificationState());
  }

  void _checkUsernameAvailability(String newUsername) {
    // Annuler le timer précédent
    _usernameDebounce?.cancel();

    // Validation locale d'abord
    if (newUsername.length < 3) {
      usernameAvailable.value = false;
      usernameError.value =
          'Le nom d\'utilisateur doit contenir au moins 3 caractères';
      isCheckingUsername.value = false;
      return;
    }

    // Vérifier les caractères valides
    final validUsernameRegex = RegExp(r'^[a-zA-Z0-9_]+$');
    if (!validUsernameRegex.hasMatch(newUsername)) {
      usernameAvailable.value = false;
      usernameError.value =
          'Seuls les lettres, chiffres et underscore sont autorisés';
      isCheckingUsername.value = false;
      return;
    }

    // Afficher l'indicateur de chargement
    isCheckingUsername.value = true;

    // Débounce de 500ms pour éviter trop d'appels API
    _usernameDebounce = Timer(const Duration(milliseconds: 500), () async {
      try {
        final result =
            await _profileSettingService.checkUsernameAvailability(newUsername);

        // Vérifier que le username n'a pas changé entre temps
        if (usernameController.text == newUsername) {
          usernameAvailable.value = result['available'] ?? false;
          usernameError.value = result['message'] ?? '';
        }
      } catch (e) {
        if (kDebugMode) {
          print('❌ Erreur vérification username: $e');
        }
        usernameError.value = 'Erreur lors de la vérification';
        usernameAvailable.value = false;
      } finally {
        isCheckingUsername.value = false;
      }
    });
  }

  // Mettre à jour le contrôleur uniquement si la valeur est différente
  void _updateControllerIfDifferent(
      TextEditingController controller, String value) {
    if (controller.text != value) {
      controller.text = value;
    }
  }

  // Mettre à jour la variable Rx uniquement si la valeur est différente
  void _updateRxIfDifferent(RxString rxValue, String value) {
    if (rxValue.value != value) {
      rxValue.value = value;
    }
  }

  Future<void> loadCategories() async {
    try {
      final categoriesResponse = await _categoryService.getAllCategories();
      if (categoriesResponse.isNotEmpty) {
        availableCategories.value = categoriesResponse.map((category) {
          return {
            'id': category.id,
            'name': category.name,
            'logo': category.logo,
            'translations': category.translations,
          };
        }).toList();

        if (kDebugMode) {
          print('📂 ${availableCategories.length} catégories chargées');
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors du chargement des catégories: $e');
      }
    }
  }

  Future<void> loadProfileData() async {
    isLoading.value = true;
    hasError.value = false;
    errorMessage.value = '';
    showVerificationStatus.value = true;

    try {
      // Utiliser le nouveau service pour récupérer les données
      final profileSettings =
          await _profileSettingService.getUserProfileSettings();

      if (profileSettings != null) {
        // Mise à jour des variables Rx

        emailVerified.value = profileSettings.emailVerified;
        mobileVerified.value = profileSettings.phoneVerified;
        emailIsRegistrationMethod.value =
            profileSettings.emailIsRegistrationMethod;
        phoneIsRegistrationMethod.value =
            profileSettings.phoneIsRegistrationMethod;
        username.value = profileSettings.username;
        firstName.value = profileSettings.firstname;
        lastName.value = profileSettings.lastname;
        email.value = profileSettings.email ?? '';
        bio.value = profileSettings.bio ?? '';
        accountType.value = profileSettings.accountType ?? 'personal';
        phone.value = profileSettings.mobileNumber ?? '';
        imageUrl.value = profileSettings.profileImage ?? '';

        // Mettre à jour les contrôleurs de texte avec les nouvelles valeurs
        _updateControllerIfDifferent(
            usernameController, profileSettings.username);
        _updateControllerIfDifferent(
            firstNameController, profileSettings.firstname);
        _updateControllerIfDifferent(
            lastNameController, profileSettings.lastname);
        _updateControllerIfDifferent(
            emailController, profileSettings.email ?? '');
        _updateControllerIfDifferent(bioController, profileSettings.bio ?? '');

        // Mettre à jour l'username original après le chargement initial
        originalUsername.value = profileSettings.username;

        // Traitement spécial pour le numéro de téléphone
        String mobileNumber = profileSettings.mobileNumber ?? '';
        phone.value = mobileNumber;

        if (mobileNumber.startsWith('+237')) {
          phoneController.text = mobileNumber
              .substring(4); // Supprimer les 4 premiers caractères (+237)
        } else {
          phoneController.text = mobileNumber;
        }

        // Mise à jour des catégories sélectionnées
        if (profileSettings.categoryIds != null &&
            profileSettings.categoryIds!.isNotEmpty) {
          selectedCategoryId.value = profileSettings.categoryIds!.first;
        }

        if (kDebugMode) {
          print('Profil chargé avec succès:');
          print('Username: ${username.value}');
          print('First name: ${firstName.value}');
          print('Last name: ${lastName.value}');
          print('Email: ${email.value}');
          print('Email vérifié: ${emailVerified.value}');
          print(
              'Email méthode d\'inscription: ${emailIsRegistrationMethod.value}');
          print('Bio: ${bio.value}');
          print('Phone: ${phone.value}');
          print('Phone vérifié: ${mobileVerified.value}');
          print(
              'Phone méthode d\'inscription: ${phoneIsRegistrationMethod.value}');
          print('Account Type: ${accountType.value}');
          print('Catégories: ${selectedCategoryId.value}');
        }
      } else {
        throw Exception('Profil non trouvé');
      }
    } catch (e) {
      hasError.value = true;
      errorMessage.value = 'Erreur lors du chargement du profil: $e';

      Get.snackbar(
        'Erreur',
        'Impossible de charger les données du profil: $e',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.withOpacity(0.8),
        colorText: Colors.white,
      );
    } finally {
      isLoading.value = false;
    }
  }

  // Method to clear cached profile image
  Future<void> _clearImageCache() async {
    try {
      // Clear the current image from cache if it exists
      if (imageUrl.value.isNotEmpty) {
        await CachedNetworkImage.evictFromCache(imageUrl.value);
        if (kDebugMode) {
          print('🗑️ Cleared cached image: ${imageUrl.value}');
        }
      }

      // Also clear any previous images from temp storage
      final currentUser = _tempStorage.getCurrentUser();
      if (currentUser?.profile != null && currentUser!.profile!.isNotEmpty) {
        await CachedNetworkImage.evictFromCache(currentUser.profile!);
        if (kDebugMode) {
          print(
              '🗑️ Cleared cached user profile image: ${currentUser.profile}');
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error clearing image cache: $e');
      }
    }
  }

  // Method to refresh user data in other controllers
  void _refreshUserInOtherControllers() {
    try {
      // Try to find and refresh home controller
      try {
        final homeController = Get.find<dynamic>();
        if (homeController.runtimeType.toString().contains('HomeController')) {
          homeController.refreshUserData();
          if (kDebugMode) {
            print('🔄 Refreshed home controller user data');
          }
        }
      } catch (e) {
        if (kDebugMode) {
          print('⚠️ Home controller not found or not accessible: $e');
        }
      }

      // Try to refresh profile controller if exists
      try {
        if (Get.isRegistered<dynamic>()) {
          final profileController = Get.find<dynamic>();
          if (profileController.runtimeType
              .toString()
              .contains('ProfileController')) {
            profileController.refreshProfile?.call();
            if (kDebugMode) {
              print('🔄 Refreshed profile controller');
            }
          }
        }
      } catch (e) {
        if (kDebugMode) {
          print('⚠️ Profile controller not found: $e');
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error refreshing other controllers: $e');
      }
    }
  }

  // Nouvelle méthode pour charger les données du profil sans réinitialiser isProfileUpdated
  Future<void> _loadProfileDataWithoutReset() async {
    isLoading.value = true;
    hasError.value = false;
    errorMessage.value = '';
    // Ne pas réinitialiser isProfileUpdated et les variables de changement ici

    try {
      // Le reste du code est identique à loadProfileData()
      final profileSettings =
          await _profileSettingService.getUserProfileSettings();

      if (profileSettings != null) {
        // Mise à jour des variables Rx mais pas isProfileUpdated
        emailVerified.value = profileSettings.emailVerified;
        mobileVerified.value = profileSettings.phoneVerified;
        emailIsRegistrationMethod.value =
            profileSettings.emailIsRegistrationMethod;
        phoneIsRegistrationMethod.value =
            profileSettings.phoneIsRegistrationMethod;
        username.value = profileSettings.username;
        firstName.value = profileSettings.firstname;
        lastName.value = profileSettings.lastname;
        email.value = profileSettings.email ?? '';
        bio.value = profileSettings.bio ?? '';
        accountType.value = profileSettings.accountType ?? 'personal';
        phone.value = profileSettings.mobileNumber ?? '';
        imageUrl.value = profileSettings.profileImage ?? '';

        // Forcer la mise à jour des contrôleurs de texte
        _updateControllerIfDifferent(
            usernameController, profileSettings.username);
        _updateControllerIfDifferent(
            firstNameController, profileSettings.firstname);
        _updateControllerIfDifferent(
            lastNameController, profileSettings.lastname);
        _updateControllerIfDifferent(
            emailController, profileSettings.email ?? '');
        _updateControllerIfDifferent(bioController, profileSettings.bio ?? '');

        // Mettre à jour le username original si un profil a été mis à jour avec succès
        if (isProfileUpdated.value) {
          originalUsername.value = profileSettings.username;
        }

        String mobileNumber = profileSettings.mobileNumber ?? '';
        phone.value = mobileNumber;

        if (mobileNumber.startsWith('+237')) {
          phoneController.text = mobileNumber
              .substring(4); // Supprimer les 4 premiers caractères (+237)
        } else {
          phoneController.text = mobileNumber;
        }

        // Mise à jour des catégories sélectionnées
        if (profileSettings.categoryIds != null &&
            profileSettings.categoryIds!.isNotEmpty) {
          selectedCategoryId.value = profileSettings.categoryIds!.first;
        }

        if (kDebugMode) {
          print('Profil chargé avec succès (sans réinitialisation du statut):');
          print('isProfileUpdated reste à: ${isProfileUpdated.value}');
          print('Email vérifié: ${emailVerified.value}');
          print('Phone vérifié: ${mobileVerified.value}');
        }
      } else {
        throw Exception('Profil non trouvé');
      }
    } catch (e) {
      hasError.value = true;
      errorMessage.value = 'Erreur lors du chargement du profil: $e';
    } finally {
      isLoading.value = false;
    }
  }

  void updateProfilePicture() async {
    // Afficher le dialogue de sélection de la source
    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.grey[900],
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(20),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'profile_settings.profile_photo'.tr(),
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                // Option: Galerie
                InkWell(
                  onTap: () {
                    Get.back();
                    _pickImageFromGallery();
                  },
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(15),
                        decoration: BoxDecoration(
                          color: ngoma.primaryColor.withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.photo_library,
                          color: ngoma.primaryColor,
                          size: 28,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'gallery'.tr(),
                        style: TextStyle(color: Colors.white),
                      ),
                    ],
                  ),
                ),
                // Option: Caméra
                InkWell(
                  onTap: () {
                    Get.back();
                    _takePhoto();
                  },
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(15),
                        decoration: BoxDecoration(
                          color: ngoma.primaryColor.withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.camera_alt,
                          color: ngoma.primaryColor,
                          size: 28,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'camera'.tr(),
                        style: TextStyle(color: Colors.white),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Future<void> updateProfile() async {
    isLoading.value = true;
    hasError.value = false;
    errorMessage.value = '';
    isProfileUpdated.value = false;

    try {
      // Valider les données avant l'envoi
      if (!_validateProfileData()) {
        isLoading.value = false;
        return;
      }

      // Formater le numéro de téléphone avec préfixe si nécessaire
      String mobileNumber = phone.value;
      if (mobileNumber.isNotEmpty && !mobileNumber.startsWith('+237')) {
        // Seulement ajouter le préfixe si le numéro ne l'a pas déjà
        mobileNumber = '+237$mobileNumber';
        // Mettre à jour phone.value avec la valeur correcte
        phone.value = mobileNumber;
      }

      // Vérifier la validité du username si il a changé
      if (username.value != originalUsername.value &&
          !usernameAvailable.value) {
        Get.snackbar(
          'error'.tr(),
          usernameError.value,
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red.withOpacity(0.8),
          colorText: Colors.white,
        );
        isLoading.value = false;
        return;
      }

      // Préparer les données à envoyer
      try {
        // Préparer le username à envoyer (seulement si changé)
        String? usernameToSend =
            username.value != originalUsername.value ? username.value : null;

        // Vérifier si on essaie de modifier l'email d'inscription
        String? emailToSend = email.value.isEmpty ? null : email.value;
        if (emailIsRegistrationMethod.value) {
          // Ne pas envoyer l'email s'il n'a pas changé
          final profileSettings =
              await _profileSettingService.getUserProfileSettings();
          if (profileSettings != null && emailToSend == profileSettings.email) {
            emailToSend = null; // Ne pas inclure l'email inchangé
          }
        }

        // Vérifier si on essaie de modifier le téléphone d'inscription
        String? phoneToSend = phone.value.isEmpty ? null : phone.value;
        if (phoneIsRegistrationMethod.value) {
          // Ne pas envoyer le téléphone s'il n'a pas changé
          final profileSettings =
              await _profileSettingService.getUserProfileSettings();
          if (profileSettings != null &&
              phoneToSend == profileSettings.mobileNumber) {
            phoneToSend = null; // Ne pas inclure le téléphone inchangé
          }
        }

        isLoading.value = true;
        errorMessage.value = '';
        hasError.value = false;

        final updateResponse = await _profileSettingService.updateUserProfile(
          username: usernameToSend, // Ajouter le username ici
          bio: bio.value,
          accountType: accountType.value,
          email: emailToSend,
          mobileNumber: phoneToSend,
          categoryIds:
              selectedCategoryId.value > 0 ? [selectedCategoryId.value] : null,
          profileImage: pickedImage.value,
        );

        // Si le username a changé avec succès, mettre à jour l'original
        originalUsername.value = username.value;

        // Mettre à jour dans le stockage temporaire
        await _tempStorage.updateUsername(username.value);

        // Définir l'état mis à jour et le maintenir
        isProfileUpdated.value = true;
        if (kDebugMode) {
          print('✅ Profil mis à jour avec succès!');
          print('📱 isProfileUpdated défini à: ${isProfileUpdated.value}');
        }

        // Déterminer quels champs ont besoin de vérification
        bool needsEmailVerification = false;
        bool needsPhoneVerification = false;

        if (emailToSend != null &&
            !emailVerified.value &&
            !emailIsRegistrationMethod.value) {
          needsEmailVerification = true;
          emailVerificationNeeded.value = true;
        }

        if (phoneToSend != null &&
            !mobileVerified.value &&
            !phoneIsRegistrationMethod.value) {
          needsPhoneVerification = true;
          phoneVerificationNeeded.value = true;
        }

        // Sauvegarder les besoins de vérification de façon persistante
        if (needsEmailVerification || needsPhoneVerification) {
          await _profileLifecycleService.saveVerificationNeeds(
            emailVerificationNeeded: needsEmailVerification,
            phoneVerificationNeeded: needsPhoneVerification,
          );

          if (kDebugMode) {
            print(
                '💾 Besoins de vérification sauvegardés: email=$needsEmailVerification, phone=$needsPhoneVerification');
          }
        }

        // Utiliser les données de la réponse si disponibles pour éviter un appel GET supplémentaire
        if (updateResponse != null &&
            updateResponse is Map<String, dynamic> &&
            updateResponse['user'] != null) {
          final userData = updateResponse['user'];

          if (kDebugMode) {
            print('📊 Utilisation des données de mise à jour directement');
            print('   Ancien username: ${username.value}');
            print(
                '   Nouveau username depuis response: ${userData['username']}');
          }

          // Mettre à jour avec les données fraîches de la réponse
          username.value = userData['username'] ?? username.value;
          firstName.value = userData['firstname'] ?? firstName.value;
          lastName.value = userData['lastname'] ?? lastName.value;
          email.value = userData['email'] ?? email.value;
          bio.value = userData['bio'] ?? bio.value;
          accountType.value = userData['accountType'] ?? accountType.value;
          phone.value = userData['mobile_number'] ?? phone.value;
          imageUrl.value = userData['profile'] ?? imageUrl.value;

          // Mettre à jour les contrôleurs avec les nouvelles valeurs
          // _updateControllerIfDifferent(usernameController, userData['username'] ?? username.value);
          usernameController.text = userData['username'] ?? username.value;
          _updateControllerIfDifferent(
              firstNameController, userData['firstname'] ?? firstName.value);
          _updateControllerIfDifferent(
              lastNameController, userData['lastname'] ?? lastName.value);
          _updateControllerIfDifferent(
              emailController, userData['email'] ?? email.value);
          _updateControllerIfDifferent(
              bioController, userData['bio'] ?? bio.value);

          // Mettre à jour l'username original avec la nouvelle valeur
          originalUsername.value = userData['username'] ?? username.value;

          // Mettre à jour l'utilisateur courant dans le stockage local AVEC les nouvelles données
          final currentUser = _tempStorage.getCurrentUser();
          if (currentUser != null) {
            final updatedUser = User(
              id: currentUser.id,
              username: username.value,
              firstname: firstName.value,
              lastname: lastName.value,
              mobileNumber: phone.value,
              birthday: currentUser.birthday,
              gender: currentUser.gender,
              bio: bio.value,
              profile: imageUrl.value, // Utiliser la nouvelle URL
              accountType: accountType.value,
              token: currentUser.token,
              email: email.value,
              settings: currentUser.settings,
              location: currentUser.location,
              createdAt: currentUser.createdAt,
              emailVerified: emailVerified.value,
              mobileVerified: mobileVerified.value,
              isOnline: currentUser.isOnline,
              lastSeen: currentUser.lastSeen,
            );
            await _tempStorage.saveUserData(updatedUser);
          }

          if (kDebugMode) {
            print('✅ Interface mise à jour avec les données de réponse');
            print('   Username affiché: ${usernameController.text}');
          }
        } else {
          // Fallback: attendre un peu puis recharger depuis l'API
          await Future.delayed(const Duration(milliseconds: 500));
          await _loadProfileDataWithoutReset();
        }

        // Clear image cache and refresh other controllers
        await _clearImageCache();
        _refreshUserInOtherControllers();

        // Notification de succès avec indication de redirection
        Get.snackbar(
          'success'.tr(),
          '${'profile_settings.profile_updated_successfully'.tr()}\nRedirection vers votre profil...',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.green.withValues(alpha: 0.8),
          colorText: Colors.white,
          duration: const Duration(seconds: 2),
          icon: Icon(Icons.check_circle, color: Colors.white),
        );
      } catch (e) {
        String errorMsg = '';

        if (kDebugMode) {
          print('❌ Erreur reçue: $e');
        }

        // Parser le message d'erreur
        final errorString = e.toString();
        // Si c'est une exception avec plusieurs erreurs (email, téléphone, etc.)
        if (errorString.contains('Exception:')) {
          // Extraire le message après "Exception: "
          errorMsg = errorString.replaceFirst('Exception: ', '');

          // Gérer les erreurs spécifiques
          if (errorString.contains('Email:') &&
              errorString.contains('déjà utilisé')) {
            // L'email existe déjà
            Get.snackbar(
              'error'.tr(),
              'Cet email est déjà utilisé par un autre compte',
              snackPosition: SnackPosition.BOTTOM,
              backgroundColor: Colors.orange.withOpacity(0.8),
              colorText: Colors.white,
              duration: const Duration(seconds: 4),
            );

            // Recharger les données pour annuler les changements
            await loadProfileData();
            throw 'Mise à jour annulée: Email déjà utilisé';
          }

          if (errorString.contains('Téléphone:') &&
              errorString.contains('déjà utilisé')) {
            // Le numéro existe déjà
            Get.snackbar(
              'error'.tr(),
              'Ce numéro de téléphone est déjà utilisé par un autre compte',
              snackPosition: SnackPosition.BOTTOM,
              backgroundColor: Colors.orange.withOpacity(0.8),
              colorText: Colors.white,
              duration: const Duration(seconds: 4),
            );

            // Recharger les données pour annuler les changements
            await loadProfileData();
            throw 'Mise à jour annulée: Numéro déjà utilisé';
          }

          if (errorString.contains('Username:') &&
              errorString.contains('déjà pris')) {
            // Le username existe déjà
            usernameAvailable.value = false;
            usernameError.value = 'Ce nom d\'utilisateur est déjà pris';

            Get.snackbar(
              'error'.tr(),
              'Ce nom d\'utilisateur est déjà pris',
              snackPosition: SnackPosition.BOTTOM,
              backgroundColor: Colors.orange.withOpacity(0.8),
              colorText: Colors.white,
              duration: const Duration(seconds: 4),
            );

            throw 'Mise à jour annulée: Username déjà pris';
          }
        }
        // Si c'est une erreur liée à l'email étant la méthode d'inscription
        else if (e.toString().contains('email') &&
            e.toString().contains('inscription')) {
          errorMsg =
              'Vous ne pouvez pas modifier l\'email utilisé lors de l\'inscription';
        }
        // Si c'est une erreur liée au téléphone étant la méthode d'inscription
        else if (e.toString().contains('numéro') &&
            e.toString().contains('inscription')) {
          errorMsg =
              'Vous ne pouvez pas modifier le numéro utilisé lors de l\'inscription';
        }

        throw errorMsg;
      }
    } catch (e) {
      hasError.value = true;
      errorMessage.value = e.toString();

      Get.snackbar(
        'Erreur',
        e.toString(),
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.withOpacity(0.8),
        colorText: Colors.white,
      );
    } finally {
      isLoading.value = false;
    }
  }

  void _takePhoto() async {
    try {
      final picker = ImagePicker();
      final pickedFile = await picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 80,
      );

      if (pickedFile != null) {
        // Utiliser l'éditeur d'image
        final result = await Get.to(() => ImageCropPage(
              imagePath: pickedFile.path,
              aspectRatio: 1.0, // Ratio carré (1:1)
              showEditOptions: false, // Aller directement à l'éditeur
            ));

        if (result != null && result is File) {
          pickedImage.value = result;
          imageUrl.value = result.path;
          if (kDebugMode) {
            print('✅ Photo de profil prise et éditée avec succès');
          }
        } else {
          // Si l'édition est annulée, ne pas sélectionner d'image
          if (kDebugMode) {
            print('ℹ️ Prise de photo annulée par l\'utilisateur');
          }
          return; // Sortir sans sélectionner d'image
        }
        _saveCurrentState(); // Sauvegarder après modification de l'image
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors de la prise de photo: $e');
      }

      Get.snackbar(
        'Erreur',
        'Impossible de traiter la photo. Vérifiez les autorisations de l\'appareil photo et réessayez.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.withOpacity(0.8),
        colorText: Colors.white,
        duration: const Duration(seconds: 4),
      );
    }
  }

  void _pickImageFromGallery() async {
    try {
      final picker = ImagePicker();
      final pickedFile = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
      );

      if (pickedFile != null) {
        // Utiliser l'éditeur d'image
        final result = await Get.to(() => ImageCropPage(
              imagePath: pickedFile.path,
              aspectRatio: 1.0, // Ratio carré (1:1)
              showEditOptions: false, // Aller directement à l'éditeur
            ));

        if (result != null && result is File) {
          pickedImage.value = result;
          imageUrl.value = result.path;
          if (kDebugMode) {
            print('✅ Image de profil sélectionnée et éditée avec succès');
          }
        } else {
          // Si l'édition est annulée, ne pas sélectionner d'image
          if (kDebugMode) {
            print('ℹ️ Sélection d\'image annulée par l\'utilisateur');
          }
          return; // Sortir sans sélectionner d'image
        }
        _saveCurrentState(); // Sauvegarder après modification de l'image
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors de la sélection d\'image: $e');
      }

      Get.snackbar(
        'Erreur',
        'Impossible de traiter l\'image. Vérifiez que le fichier n\'est pas corrompu et réessayez.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.withOpacity(0.8),
        colorText: Colors.white,
        duration: const Duration(seconds: 4),
      );
    }
  }

  // Méthode pour vérifier l'email
  void verifyEmail() async {
    if (emailVerificationToken.value.length != 6) {
      Get.snackbar(
        'error'.tr(),
        'profile_settings.verification_code_6_chars'.tr(),
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.withOpacity(0.8),
        colorText: Colors.white,
      );
      return;
    }

    isLoading.value = true;

    try {
      final result = await _profileSettingService
          .verifyEmail(emailVerificationToken.value);

      if (result.success) {
        // Mise à jour du statut local
        emailVerified.value = true;
        showEmailVerification.value = false;

        // Effacer l'état sauvegardé après vérification réussie
        await _profileLifecycleService.clearVerificationState();
        await _profileLifecycleService.clearVerificationNeed('email');
        emailVerificationNeeded.value = false;

        // Fermer le dialogue
        Get.back();

        Get.snackbar(
          'success'.tr(),
          'profile_settings.email_verified_successfully'.tr(),
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.green.withOpacity(0.8),
          colorText: Colors.white,
        );

        // Conserver isProfileUpdated = true après la vérification
        await _loadProfileDataWithoutReset();
      } else {
        Get.back(); // Fermer le dialogue même en cas d'échec

        Get.snackbar(
          'Erreur',
          result.message,
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red.withOpacity(0.8),
          colorText: Colors.white,
        );
      }
    } catch (e) {
      Get.back(); // Fermer le dialogue

      Get.snackbar(
        'Erreur',
        'Une erreur est survenue lors de la vérification',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.withOpacity(0.8),
        colorText: Colors.white,
      );
    } finally {
      isLoading.value = false;
    }
  }

  // Méthode pour vérifier le téléphone
  void verifyMobile() async {
    if (mobileVerificationOtp.value.length != 4) {
      Get.snackbar(
        'error'.tr(),
        'profile_settings.otp_code_4_digits'.tr(),
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.withOpacity(0.8),
        colorText: Colors.white,
      );
      return;
    }

    isLoading.value = true;

    try {
      final result = await _profileSettingService
          .verifyMobile(mobileVerificationOtp.value);

      if (result.success) {
        // Mise à jour du statut local
        mobileVerified.value = true;
        showMobileVerification.value = false;

        // Effacer l'état sauvegardé après vérification réussie
        await _profileLifecycleService.clearVerificationState();
        await _profileLifecycleService.clearVerificationNeed('phone');
        phoneVerificationNeeded.value = false;

        // Fermer le dialogue
        Get.back();

        Get.snackbar(
          'success'.tr(),
          'profile_settings.phone_verified_successfully'.tr(),
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.green.withOpacity(0.8),
          colorText: Colors.white,
        );

        // Conserver isProfileUpdated = true après la vérification
        await _loadProfileDataWithoutReset();
      } else {
        Get.back(); // Fermer le dialogue même en cas d'échec

        Get.snackbar(
          'Erreur',
          result.message,
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red.withOpacity(0.8),
          colorText: Colors.white,
        );
      }
    } catch (e) {
      Get.back(); // Fermer le dialogue

      Get.snackbar(
        'Erreur',
        'Une erreur est survenue lors de la vérification',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.withOpacity(0.8),
        colorText: Colors.white,
      );
    } finally {
      isLoading.value = false;
    }
  }

  void resendVerification(String type) async {
    isLoading.value = true;

    try {
      final result = await _profileSettingService.resendVerification(type);

      if (result.success) {
        Get.snackbar(
          'success'.tr(),
          type == 'email'
              ? 'profile_settings.new_code_sent_email'.tr()
              : 'profile_settings.new_code_sent_phone'.tr(),
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.green.withOpacity(0.8),
          colorText: Colors.white,
        );
      } else {
        Get.snackbar(
          'Erreur',
          result.message,
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red.withOpacity(0.8),
          colorText: Colors.white,
        );
      }
    } catch (e) {
      Get.snackbar(
        'Erreur',
        'Une erreur est survenue lors de l\'envoi du code',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.withOpacity(0.8),
        colorText: Colors.white,
      );
    } finally {
      isLoading.value = false;
    }
  }

  bool _validateProfileData() {
    // Vérifier les champs obligatoires et leurs formats
    // if (bio.value.isEmpty) {
    //   Get.snackbar(
    //     'error'.tr(),
    //     'profile_settings.bio_required'.tr(),
    //     snackPosition: SnackPosition.BOTTOM,
    //     backgroundColor: Colors.red.withOpacity(0.8),
    //     colorText: Colors.white,
    //   );
    //   return false;
    // }

    // Valider l'email si présent et si ce n'est pas la méthode d'inscription
    if (email.value.isNotEmpty &&
        !emailIsRegistrationMethod.value &&
        !GetUtils.isEmail(email.value)) {
      Get.snackbar(
        'error'.tr(),
        'profile_settings.enter_valid_email'.tr(),
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.withOpacity(0.8),
        colorText: Colors.white,
      );
      return false;
    }

    // Valider le numéro de téléphone si présent et si ce n'est pas la méthode d'inscription
    if (phone.value.isNotEmpty && !phoneIsRegistrationMethod.value) {
      // Vérifier si le numéro a déjà le préfixe +237
      String phoneToValidate = phone.value;
      if (!phoneToValidate.startsWith('+')) {
        // Ajouter temporairement le préfixe pour la validation
        phoneToValidate = '+237$phoneToValidate';
      }

      final phoneRegex = RegExp(r'^\+[0-9]{6,15}$');
      if (!phoneRegex.hasMatch(phoneToValidate)) {
        Get.snackbar(
          'error'.tr(),
          'profile_settings.phone_format_error'.tr(),
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red.withOpacity(0.8),
          colorText: Colors.white,
          duration: const Duration(seconds: 5),
        );
        return false;
      }
    }

    return true;
  }

  String get normalizedAccountType {
    final type = accountType.value.trim().toLowerCase();
    if (type == 'personal' || type == '') {
      return 'Personal';
    } else if (type == 'Enterprise' || type == 'enterprise') {
      return 'Enterprise';
    }
    // Valeur par défaut
    return 'Personal';
  }

  void updateAccountType(String? value) {
    if (value != null) {
      accountType.value = value.toLowerCase();
      _saveCurrentState();
    }
  }

  // Réinitialiser les modifications non sauvegardées
  void resetChanges() {
    loadProfileData(); // Réinitialise également isProfileUpdated
    Get.snackbar(
      'info'.tr(),
      'profile_settings.changes_cancelled'.tr(),
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: Colors.blue.withOpacity(0.8),
      colorText: Colors.white,
    );
  }

  // Accesseurs pour vérifier si les champs peuvent être modifiés
  bool get isEmailReadOnly {
    return emailIsRegistrationMethod.value;
  }

  bool get isPhoneReadOnly {
    return phoneIsRegistrationMethod.value;
  }

  /// Restaure l'état si l'utilisateur revient d'un changement d'application récent
  void _restoreStateIfNeeded() {
    try {
      if (_lifecycleService.hasRecentlySwitchedApps) {
        // Restaurer les champs textuels
        final savedUsername =
            _lifecycleService.getState<String>('profile_username');
        if (savedUsername != null && savedUsername.isNotEmpty) {
          username.value = savedUsername;
          usernameController.text = savedUsername;
        }

        final savedFirstName =
            _lifecycleService.getState<String>('profile_firstname');
        if (savedFirstName != null && savedFirstName.isNotEmpty) {
          firstName.value = savedFirstName;
          firstNameController.text = savedFirstName;
        }

        final savedLastName =
            _lifecycleService.getState<String>('profile_lastname');
        if (savedLastName != null && savedLastName.isNotEmpty) {
          lastName.value = savedLastName;
          lastNameController.text = savedLastName;
        }

        final savedEmail = _lifecycleService.getState<String>('profile_email');
        if (savedEmail != null && savedEmail.isNotEmpty) {
          email.value = savedEmail;
          emailController.text = savedEmail;
        }

        final savedPhone = _lifecycleService.getState<String>('profile_phone');
        if (savedPhone != null && savedPhone.isNotEmpty) {
          phone.value = savedPhone;
          phoneController.text = savedPhone;
        }

        final savedBio = _lifecycleService.getState<String>('profile_bio');
        if (savedBio != null && savedBio.isNotEmpty) {
          bio.value = savedBio;
          bioController.text = savedBio;
        }

        // Restaurer le genre
        final savedGender =
            _lifecycleService.getState<String>('profile_gender');
        if (savedGender != null && savedGender.isNotEmpty) {
          gender.value = savedGender;
        }

        // Restaurer le type de compte
        final savedAccountType =
            _lifecycleService.getState<String>('profile_account_type');
        if (savedAccountType != null && savedAccountType.isNotEmpty) {
          accountType.value = savedAccountType;
        }

        // Restaurer la catégorie sélectionnée
        final savedCategoryId =
            _lifecycleService.getState<int>('profile_category_id');
        if (savedCategoryId != null) {
          selectedCategoryId.value = savedCategoryId;
        }

        // Restaurer l'image de profil modifiée
        final savedImagePath =
            _lifecycleService.getState<String>('profile_image_path');
        if (savedImagePath != null && savedImagePath.isNotEmpty) {
          final file = File(savedImagePath);
          if (file.existsSync()) {
            pickedImage.value = file;
            imageUrl.value = savedImagePath;
          }
        }

        if (kDebugMode) {
          print('✅ État du profil restauré depuis AppLifecycleService');
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors de la restauration de l\'état du profil: $e');
      }
    }
  }

  /// Sauvegarde l'état actuel dans AppLifecycleService
  void _saveCurrentState() {
    try {
      // Sauvegarder les champs textuels
      _lifecycleService.saveState('profile_username', username.value);
      _lifecycleService.saveState('profile_firstname', firstName.value);
      _lifecycleService.saveState('profile_lastname', lastName.value);
      _lifecycleService.saveState('profile_email', email.value);
      _lifecycleService.saveState('profile_phone', phone.value);
      _lifecycleService.saveState('profile_bio', bio.value);

      // Sauvegarder les autres champs
      _lifecycleService.saveState('profile_gender', gender.value);
      _lifecycleService.saveState('profile_account_type', accountType.value);
      _lifecycleService.saveState(
          'profile_category_id', selectedCategoryId.value);

      // Sauvegarder l'image modifiée
      if (pickedImage.value != null) {
        _lifecycleService.saveState(
            'profile_image_path', pickedImage.value!.path);
      }

      if (kDebugMode) {
        print('💾 État du profil sauvegardé dans AppLifecycleService');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors de la sauvegarde de l\'état du profil: $e');
      }
    }
  }

  /// Sauvegarde l'état complet (appelée par le service de lifecycle)
  void saveCurrentState() {
    _saveCurrentState();
    saveCurrentVerificationState();
  }

  /// Configure les callbacks du service de cycle de vie spécialisé
  void _setupProfileLifecycleCallbacks() {
    // Callback quand l'app reprend
    _profileLifecycleService.onAppResumed = () async {
      debugPrint(
          '📱 ProfileSetting: App resumed, checking for verification codes');

      // Attendre un peu pour que l'UI soit prête
      await Future.delayed(const Duration(milliseconds: 100));

      // Vérifier le clipboard pour les codes de vérification
      final clipboardEmailCode = await _profileLifecycleService
          .checkClipboardForVerificationCode(codeLength: 6);
      final clipboardMobileCode = await _profileLifecycleService
          .checkClipboardForVerificationCode(codeLength: 4);

      if (clipboardEmailCode != null) {
        handleClipboardEmailCode(clipboardEmailCode);
      }
      if (clipboardMobileCode != null) {
        handleClipboardMobileCode(clipboardMobileCode);
      }
    };

    // Callback quand l'app est mise en pause
    _profileLifecycleService.onAppPaused = () {
      debugPrint('⏸️ ProfileSetting: App paused, saving verification state');
      saveCurrentVerificationState();
    };

    // Callback pour restaurer l'état
    _profileLifecycleService.onStateRestored = (state) {
      final emailOtp = state['emailOtp'] as String?;
      final mobileOtp = state['mobileOtp'] as String?;
      final activeDialog = state['activeDialog'] as String?;

      if (emailOtp != null && emailOtp.isNotEmpty) {
        emailVerificationToken.value = emailOtp;
        debugPrint('✅ Email verification code restored: $emailOtp');
      }

      if (mobileOtp != null && mobileOtp.isNotEmpty) {
        mobileVerificationOtp.value = mobileOtp;
        debugPrint('✅ Mobile verification code restored: $mobileOtp');
      }

      // Restaurer la dialog active si nécessaire
      if (activeDialog != null && activeDialog.isNotEmpty) {
        activeVerificationDialog.value = activeDialog;
        Future.delayed(const Duration(milliseconds: 500), () {
          _restoreActiveDialog(activeDialog);
        });
        debugPrint('✅ Active dialog restored: $activeDialog');
      }
    };
  }

  /// Sauvegarde l'état actuel des codes de vérification
  void saveCurrentVerificationState() {
    _profileLifecycleService.saveVerificationState(
      emailOtp: emailVerificationToken.value,
      mobileOtp: mobileVerificationOtp.value,
      email: email.value,
      mobile: phone.value,
      additionalData: {
        'showEmailVerification': showEmailVerification.value,
        'showMobileVerification': showMobileVerification.value,
        'activeDialog': activeVerificationDialog.value,
        'timestamp': DateTime.now().toIso8601String(),
      },
    );
  }

  /// Gérer le code email depuis le clipboard
  void handleClipboardEmailCode(String code) {
    if (code.length == 6 && showEmailVerification.value) {
      emailVerificationToken.value = code;

      Get.snackbar(
        'profile_settings.auto_fill'.tr(),
        'profile_settings.email_code_pasted_clipboard'.tr(),
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.green.withOpacity(0.8),
        colorText: Colors.white,
        duration: const Duration(seconds: 2),
      );

      // Vérifier automatiquement après un court délai
      Future.delayed(const Duration(milliseconds: 500), () {
        if (emailVerificationToken.value.length == 6) {
          verifyEmail();
        }
      });
    }
  }

  /// Gérer le code mobile depuis le clipboard
  void handleClipboardMobileCode(String code) {
    if (code.length == 4 && showMobileVerification.value) {
      mobileVerificationOtp.value = code;

      Get.snackbar(
        'profile_settings.auto_fill'.tr(),
        'profile_settings.mobile_code_pasted_clipboard'.tr(),
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.green.withOpacity(0.8),
        colorText: Colors.white,
        duration: const Duration(seconds: 2),
      );

      // Vérifier automatiquement après un court délai
      Future.delayed(const Duration(milliseconds: 500), () {
        if (mobileVerificationOtp.value.length == 4) {
          verifyMobile();
        }
      });
    }
  }

  /// Vérifie automatiquement s'il y a un état persistant à restaurer
  void _checkForPersistentVerificationState() async {
    try {
      await Future.delayed(
          const Duration(milliseconds: 500)); // Attendre que l'UI soit prête

      final state = await _profileLifecycleService.restoreVerificationState();
      if (state != null) {
        final emailOtp = state['emailOtp'] as String?;
        final mobileOtp = state['mobileOtp'] as String?;
        final savedEmail = state['email'] as String?;
        final savedMobile = state['mobile'] as String?;

        // Vérifier que c'est pour les bons email/mobile
        bool shouldRestore = false;

        if (emailOtp != null &&
            emailOtp.isNotEmpty &&
            savedEmail == email.value &&
            !emailVerified.value) {
          emailVerificationToken.value = emailOtp;
          shouldRestore = true;
        }

        if (mobileOtp != null &&
            mobileOtp.isNotEmpty &&
            savedMobile == phone.value &&
            !mobileVerified.value) {
          mobileVerificationOtp.value = mobileOtp;
          shouldRestore = true;
        }

        if (shouldRestore) {
          debugPrint('🔄 Verification codes auto-restored on page load');

          // Si les codes sont complets, proposer de vérifier automatiquement
          if (emailVerificationToken.value.length == 6 &&
              !emailVerified.value) {
            Future.delayed(const Duration(seconds: 1), () {
              verifyEmail();
            });
          }

          if (mobileVerificationOtp.value.length == 4 &&
              !mobileVerified.value) {
            Future.delayed(const Duration(seconds: 1), () {
              verifyMobile();
            });
          }
        }
      }
    } catch (e) {
      debugPrint('❌ Error checking persistent verification state: $e');
    }
  }

  // Getter pour accès externe au service
  ProfileSettingLifecycleService get profileLifecycleService =>
      _profileLifecycleService;

  /// Restaure les besoins de vérification persistants au démarrage
  void _restorePersistentVerificationNeeds() async {
    try {
      final needs = await _profileLifecycleService.getVerificationNeeds();

      emailVerificationNeeded.value = needs['emailVerificationNeeded'] ?? false;
      phoneVerificationNeeded.value = needs['phoneVerificationNeeded'] ?? false;

      if (emailVerificationNeeded.value || phoneVerificationNeeded.value) {
        debugPrint(
            '🔄 Restored verification needs: email=${emailVerificationNeeded.value}, phone=${phoneVerificationNeeded.value}');
      }
    } catch (e) {
      debugPrint('❌ Error restoring persistent verification needs: $e');
    }
  }

  /// Restaure une dialog de vérification active
  void _restoreActiveDialog(String dialogType) {
    if (dialogType == 'email' && !emailVerified.value) {
      // Importer la fonction depuis la vue - on doit créer une méthode dans le controller
      showEmailVerificationDialog();
    } else if (dialogType == 'phone' && !mobileVerified.value) {
      // Importer la fonction depuis la vue - on doit créer une méthode dans le controller
      showMobileVerificationDialog();
    }
  }

  /// Affiche la dialog de vérification email (appelée depuis le controller)
  void showEmailVerificationDialog() {
    emailVerificationToken.value = '';
    activeVerificationDialog.value = 'email';
    saveCurrentState();

    Get.dialog(
      VerificationDialog(
        title: 'profile_settings.email_verification_title'.tr(),
        message: 'profile_settings.email_verification_message'.tr(),
        hintText: 'profile_settings.enter_6_digit_code'.tr(),
        maxLength: 6,
        controller: this,
        verifyCallback: (code) {
          emailVerificationToken.value = code;
          verifyEmail();
        },
        resendCallback: () => resendVerification('email'),
      ),
    ).then((_) {
      activeVerificationDialog.value = '';
      saveCurrentState();
    });
  }

  /// Affiche la dialog de vérification mobile (appelée depuis le controller)
  void showMobileVerificationDialog() {
    mobileVerificationOtp.value = '';
    activeVerificationDialog.value = 'phone';
    saveCurrentState();

    Get.dialog(
      VerificationDialog(
        title: 'profile_settings.phone_verification_title'.tr(),
        message: 'profile_settings.phone_verification_message'.tr(),
        hintText: 'profile_settings.enter_4_digit_code'.tr(),
        maxLength: 4,
        controller: this,
        verifyCallback: (code) {
          mobileVerificationOtp.value = code;
          verifyMobile();
        },
        resendCallback: () => resendVerification('phone'),
      ),
    ).then((_) {
      activeVerificationDialog.value = '';
      saveCurrentState();
    });
  }
}
