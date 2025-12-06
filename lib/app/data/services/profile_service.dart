import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:eachat/app/data/models/ngoma_profile.dart';
import 'package:eachat/app/data/provider/profile_provider.dart';
import 'package:eachat/app/data/storage/temp_storage_service.dart';
import 'package:eachat/app/utils/string_utils.dart';

class ProfileService extends GetxService {
  final ProfileProvider _profileProvider = Get.find();
  final TempStorageService _tempStorage = Get.find();

  Future<ProfileResponse?> getUserProfile() async {
    try {
      final userId = _tempStorage.getUserId();
      if (userId == null) {
        if (kDebugMode) {
          print('❌ ProfileService: userId est null');
        }
        return null;
      }

      if (kDebugMode) {
        print('📞 Récupération du profil pour l\'utilisateur ID: $userId');
      }

      final response = await _profileProvider.getUserProfile(userId);

      if (response.statusCode == 200) {
        final data = Map<String, dynamic>.from(response.body);

        if (data.containsKey('bio')) {
          data['bio'] = StringUtils.decodeString(data['bio'] ?? '');
        }

        if (kDebugMode) {
          print('📦 Données de profil reçues: $data');
        }

        return ProfileResponse.fromJson(data);
      } else {
        if (kDebugMode) {
          print('❌ Échec de récupération du profil: ${response.statusCode}');
        }
      }

      return null;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Exception dans ProfileService: $e');
        print('❌ Trace: ${e is Error ? e.stackTrace : "Non disponible"}');
      }
      return null;
    }
  }

  Future<bool> verifyEmail(String token) async {
    try {
      final response = await _profileProvider.verifyEmail(token);

      if (response.statusCode == 200) {
        return true;
      } else {
        if (kDebugMode) {
          print('❌ Échec de vérification email: ${response.statusCode}');
        }
        return false;
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Exception dans verifyEmail: $e');
      }
      return false;
    }
  }

  Future<bool> verifyMobile(String otp) async {
    try {
      final response = await _profileProvider.verifyMobile(otp);

      if (response.statusCode == 200) {
        return true;
      } else {
        if (kDebugMode) {
          print('❌ Échec de vérification mobile: ${response.statusCode}');
        }
        return false;
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Exception dans verifyMobile: $e');
      }
      return false;
    }
  }

  Future<bool> resendVerification(String type) async {
    try {
      final response = await _profileProvider.resendVerification(type);

      if (response.statusCode == 200) {
        return true;
      } else {
        if (kDebugMode) {
          print('❌ Échec de renvoi de vérification: ${response.statusCode}');
        }
        return false;
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Exception dans resendVerification: $e');
      }
      return false;
    }
  }

  Future<ProfileResponse?> getOtherUserProfile(int userId) async {
    try {
      final response = await _profileProvider.getUserProfile(userId);

      if (response.statusCode == 200) {
        final data = Map<String, dynamic>.from(response.body);

        if (data.containsKey('bio')) {
          data['bio'] = StringUtils.decodeString(data['bio'] ?? '');
        }

        return ProfileResponse.fromJson(data);
      }

      return null;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur dans ProfileService (other user): $e');
      }
      return null;
    }
  }

  bool isRegisteredWithEmail() {
    final user = _tempStorage.getCurrentUser();
    return user?.email != null && user?.email?.isNotEmpty == true;
  }

  bool isRegisteredWithPhone() {
    final user = _tempStorage.getCurrentUser();
    return user?.mobileNumber != null && user?.mobileNumber.isNotEmpty == true;
  }
}
