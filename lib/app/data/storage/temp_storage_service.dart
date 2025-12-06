import 'package:flutter/foundation.dart';
import 'package:get_storage/get_storage.dart';
import 'package:eachat/app/data/models/ngoma_location.dart';
import 'package:eachat/app/data/models/ngoma_user.dart';
import 'package:get/get.dart';
import '../models/ngoma_category.dart' as cat;
import '../models/ngoma_subcategory.dart' as sub;

class TempStorageService extends GetxService {
  final _storage = GetStorage();

  // Clés de stockage
  static const PHONE_KEY = 'temp_phone_number';
  static const PASSWORD_KEY = 'temp_password';
  static const FIRSTNAME_KEY = 'temp_firstname';
  static const LASTNAME_KEY = 'temp_lastname';
  static const USERNAME_KEY = 'temp_username';
  static const GENDER_KEY = 'temp_gender';
  static const BIRTHDAY_KEY = 'temp_birthday';
  static const PROFILE_IMAGE_PATH_KEY = 'temp_profile_image_path';
  static const ACCOUNT_TYPE_KEY = 'temp_account_type';
  static const BIO_KEY = 'temp_bio';
  static const LOCATION_KEY = 'temp_location';
  static const AUTH_TOKEN_KEY = 'auth_token';
  static const USER_DATA_KEY = 'user_data';
  static const USER_ID_KEY = 'user_id';
  static const USER_LOCATIONS_KEY = 'user_locations';
  static const LANGUAGE_PREFERENCE_KEY = 'language_preference';

  // Apple Auth storage
  static const APPLE_DATA_KEY = 'apple_auth_data';

  static const PRODUCT_DRAFT_KEY = 'product_draft';

  Future<void> updateUsername(String username) async {
    await _storage.write(USERNAME_KEY, username);
    if (kDebugMode) print('Username updated: $username');
  }

  // Méthode pour récupérer le brouillon
  Map<String, dynamic>? getProductDraft() {
    final data = _storage.read<Map<String, dynamic>>(PRODUCT_DRAFT_KEY);
    return data;
  }

  // Méthode pour supprimer le brouillon
  Future<void> deleteProductDraft() async {
    await _storage.remove(PRODUCT_DRAFT_KEY);
    if (kDebugMode) print('🗑️ Brouillon produit supprimé');
  }

  // Méthode pour vérifier si un brouillon existe
  bool hasProductDraft() {
    return _storage.hasData(PRODUCT_DRAFT_KEY);
  }

  Future<void> saveUserData(User user) async {
    await _storage.write(USER_DATA_KEY, user.toJson());
    if (kDebugMode) print('User data saved');
  }

  Future<void> saveStep1Data(
      {required String firstname,
      required String lastname,
      required String username,
      required String gender,
      required DateTime birthday}) async {
    await _storage.write(FIRSTNAME_KEY, firstname);
    await _storage.write(LASTNAME_KEY, lastname);
    await _storage.write(USERNAME_KEY, username);
    await _storage.write(GENDER_KEY, gender);
    await _storage.write(BIRTHDAY_KEY, birthday.toIso8601String());
    if (kDebugMode) print('Step 1 data saved');
  }

  Future<void> saveStep2Data(
      {String? profileImagePath,
      required String accountType,
      required String? bio,
      required String location,
      required double latitude,
      required double longitude}) async {
    if (profileImagePath != null) {
      await _storage.write(PROFILE_IMAGE_PATH_KEY, profileImagePath);
    }
    await _storage.write(ACCOUNT_TYPE_KEY, accountType);
    if (bio != null && bio.isNotEmpty) {
      await _storage.write(BIO_KEY, bio);
    }
    await _storage.write(LOCATION_KEY, location);
    await _storage.write('temp_latitude', latitude);
    await _storage.write('temp_longitude', longitude);
    if (kDebugMode) print('Step 2 data saved');
  }

  Future<void> saveUserSession(
      {required String token, required User user}) async {
    final cleanToken = token.replaceAll('Bearer ', '');
    await _storage.write(AUTH_TOKEN_KEY, cleanToken);
    await _storage.write(USER_DATA_KEY, user.toJson());
    await _storage.write(USER_ID_KEY, user.id.toString());
    if (kDebugMode) print('User session saved with token: $cleanToken');
  }

  String? getAuthToken() => _storage.read<String>(AUTH_TOKEN_KEY);
  int? getUserId() {
    final idStr = _storage.read<String>(USER_ID_KEY);
    if (kDebugMode) print('User ID: $idStr');
    return idStr != null ? int.parse(idStr) : null;
  }

  User? getCurrentUser() {
    final data = _storage.read<Map<String, dynamic>>(USER_DATA_KEY);
    return data != null ? User.fromJson(data) : null;
  }

  bool isUserLoggedIn() => getAuthToken() != null && getCurrentUser() != null;
  String? getFullAuthToken() =>
      getAuthToken() != null ? 'Bearer ${getAuthToken()}' : null;
  String? getPhoneNumber() => _storage.read<String>(PHONE_KEY);
  String? getPassword() => _storage.read<String>(PASSWORD_KEY);
  String? getFirstname() => _storage.read<String>(FIRSTNAME_KEY);
  String? getLastname() => _storage.read<String>(LASTNAME_KEY);
  String? getUsername() => _storage.read<String>(USERNAME_KEY);
  String? getGender() => _storage.read<String>(GENDER_KEY);
  String? getProfileImagePath() =>
      _storage.read<String>(PROFILE_IMAGE_PATH_KEY);
  String? getAccountType() => _storage.read<String>(ACCOUNT_TYPE_KEY);
  String? getBio() => _storage.read<String>(BIO_KEY);
  String? getLocation() => _storage.read<String>(LOCATION_KEY);
  DateTime? getBirthday() {
    final s = _storage.read<String>(BIRTHDAY_KEY);
    return s != null ? DateTime.parse(s) : null;
  }

  Map<String, dynamic> getAllRegistrationData() {
    return {
      'mobile_number': getPhoneNumber(),
      'password': getPassword(),
      'firstname': getFirstname(),
      'lastname': getLastname(),
      'username': getUsername(),
      'gender': getGender(),
      'birthday': getBirthday()?.toIso8601String(),
      'profile_image_path': getProfileImagePath(),
      'account_type': getAccountType(),
      'bio': getBio(),
      'location': {
        'name': getLocation(),
        'latitude': _storage.read<double>('temp_latitude'),
        'longitude': _storage.read<double>('temp_longitude'),
      }
    };
  }

  bool hasStoredData() {
    if (kDebugMode) {
      print('Token check');
    }
    return getCurrentUser() != null && getAuthToken() != null;
  }

  Future<void> clearRegistrationData() async {
    try {
      final keysToKeep = [AUTH_TOKEN_KEY, USER_DATA_KEY, USER_ID_KEY];
      for (var key in _storage.getKeys().toList()) {
        if (!keysToKeep.contains(key)) await _storage.remove(key);
      }
      // Nettoyer aussi les données de suivi d'inscription
      await clearIncompleteRegistration();
    } catch (e) {
      if (kDebugMode) print('Error clearing data: $e');
    }
  }

  Future<void> saveUserLocations(List<Location> locations) async {
    final locs = locations.map((l) => l.toJson()).toList();
    await _storage.write(USER_LOCATIONS_KEY, locs);
  }

  List<Location>? getUserLocations() {
    final data = _storage.read<List>(USER_LOCATIONS_KEY);
    return data
        ?.map((e) => Location.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<void> logout() async {
    await _storage.remove(AUTH_TOKEN_KEY);
    await _storage.remove(USER_DATA_KEY);
    await _storage.remove(USER_ID_KEY);
    if (kDebugMode) print('User logged out');
  }

  static const USER_CATEGORIES_KEY = 'user_categories';
  static const USER_SUBCATEGORIES_KEY = 'user_subcategories';

// ✅ Sauvegarder les catégories sélectionnées
  Future<void> saveUserCategories(List<cat.Category> categories) async {
    final cats = categories.map((c) => c.toJson()).toList();
    await _storage.write(USER_CATEGORIES_KEY, cats);
    if (kDebugMode) {
      print('✅ ${categories.length} catégories sauvegardées');
    }
  }

// ✅ Sauvegarder les sous-catégories sélectionnées
  Future<void> saveUserSubcategories(
      List<sub.Subcategory> subcategories) async {
    final subcats = subcategories.map((sc) => sc.toJson()).toList();
    await _storage.write(USER_SUBCATEGORIES_KEY, subcats);
    if (kDebugMode) {
      print('✅ ${subcategories.length} sous-catégories sauvegardées');
    }
  }

// ✅ Récupérer les catégories sélectionnées
  List<cat.Category>? getUserCategories() {
    final data = _storage.read<List>(USER_CATEGORIES_KEY);
    if (data == null) return null;

    try {
      return data.map((e) {
        final map = Map<String, dynamic>.from(e);
        return cat.Category.fromJson(map);
      }).toList();
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors de la récupération des catégories: $e');
      }
      return null;
    }
  }

  List<sub.Subcategory>? getUserSubcategories() {
    final data = _storage.read<List>(USER_SUBCATEGORIES_KEY);
    if (data == null) return null;

    try {
      return data.map((e) {
        final map = Map<String, dynamic>.from(e);
        return sub.Subcategory.fromJson(map);
      }).toList();
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors de la récupération des sous-catégories: $e');
        print(e.toString());
      }
      return null;
    }
  }

  // Ajoutez cette constante avec les autres constantes dans TempStorageService
  static const GOOGLE_DATA_KEY = 'google_data';
  static const REGISTRATION_STEP_KEY = 'registration_step';
  static const OTP_VERIFIED_KEY = 'otp_verified';

// Ajoutez ces méthodes à la classe TempStorageService

  Future<void> saveGoogleData(
      {required String email,
      required String displayName,
      String? photoUrl,
      required String idToken,
      required String accessToken,
      required String firstName,
      required String lastName}) async {
    final googleData = {
      'email': email,
      'displayName': displayName,
      'photoUrl': photoUrl,
      'idToken': idToken,
      'accessToken': accessToken,
      'firstName': firstName,
      'lastName': lastName,
      'timestamp': DateTime.now().toIso8601String()
    };

    await _storage.write(GOOGLE_DATA_KEY, googleData);
    if (kDebugMode) {
      print('✅ Données Google sauvegardées pour: $email');
    }
  }

  Map<String, dynamic>? getGoogleData() {
    final data = _storage.read<Map<String, dynamic>>(GOOGLE_DATA_KEY);
    return data;
  }

  Future<void> clearGoogleData() async {
    await _storage.remove(GOOGLE_DATA_KEY);
    if (kDebugMode) {
      print('✅ Données Google supprimées');
    }
  }

  // Méthodes existantes (version condensée)
  Future<void> saveRegistrationData(
      {required String mobileNumber, required String password}) async {
    await _storage.write(PHONE_KEY, mobileNumber);
    await _storage.write(PASSWORD_KEY, password);
    if (kDebugMode) print('Registration data saved');
  }

  // Méthode pour sauvegarder le brouillon de produit
  Future<void> saveProductDraft(Map<String, dynamic> draftData) async {
    await _storage.write(PRODUCT_DRAFT_KEY, draftData);
    if (kDebugMode) {
      print('✅ Brouillon produit sauvegardé: ${draftData['name']}');
    }
  }

  static const HAS_SEEN_TIPS = 'has_seen_tips';
  static const IS_FIRST_TIME = 'is_first_time';
  bool isFirstTime() => _storage.read<bool>(IS_FIRST_TIME) ?? true;
  void setFirstTime(bool value) => _storage.write(IS_FIRST_TIME, value);
  bool hasSeenTips() => _storage.read<bool>(HAS_SEEN_TIPS) ?? false;
  void setHasSeenTips(bool value) => _storage.write(HAS_SEEN_TIPS, value);

  // 🔥 NOUVEAU: Méthodes pour les nouveaux services
  String? getString(String key) => _storage.read<String>(key);
  void setString(String key, String value) => _storage.write(key, value);
  void remove(String key) => _storage.remove(key);

  // Méthodes pour les préférences de langue
  Future<void> saveLanguagePreference(String languageCode) async {
    await _storage.write(LANGUAGE_PREFERENCE_KEY, languageCode);
    if (kDebugMode) print('Language preference saved: $languageCode');
  }

  String? getLanguagePreference() {
    final data = _storage.read(LANGUAGE_PREFERENCE_KEY);
    if (data is String) {
      return data;
    }
    if (data != null) {
      _storage.remove(LANGUAGE_PREFERENCE_KEY);
      if (kDebugMode) print('Cleared invalid language preference data: $data');
    }
    return null;
  }

  // 🚀 Méthodes pour gérer la reprise d'inscription
  Future<void> setRegistrationStep(String step) async {
    await _storage.write(REGISTRATION_STEP_KEY, step);
    if (kDebugMode) {
      print('📍 Étape d\'inscription sauvegardée: $step');
    }
  }

  String? getRegistrationStep() {
    return _storage.read<String>(REGISTRATION_STEP_KEY);
  }

  Future<void> setOtpVerified(bool verified) async {
    await _storage.write(OTP_VERIFIED_KEY, verified);
    if (kDebugMode) {
      print('✅ OTP vérifié: $verified');
    }
  }

  bool isOtpVerified() {
    return _storage.read<bool>(OTP_VERIFIED_KEY) ?? false;
  }

  bool hasIncompleteRegistration() {
    return isOtpVerified() &&
        getRegistrationStep() != null &&
        getRegistrationStep() != 'completed';
  }

  Future<void> clearIncompleteRegistration() async {
    await _storage.remove(REGISTRATION_STEP_KEY);
    await _storage.remove(OTP_VERIFIED_KEY);
    if (kDebugMode) {
      print('🗑️ Données d\'inscription incomplète supprimées');
    }
  }

  // Apple Auth methods
  void saveAppleData(Map<String, dynamic> data) {
    _storage.write(APPLE_DATA_KEY, data);
    if (kDebugMode) {
      print('🍎 Données Apple sauvegardées temporairement');
    }
  }

  Map<String, dynamic>? getAppleData() {
    return _storage.read<Map<String, dynamic>>(APPLE_DATA_KEY);
  }

  void clearAppleData() {
    _storage.remove(APPLE_DATA_KEY);
    if (kDebugMode) {
      print('🍎 Données Apple effacées');
    }
  }
}
