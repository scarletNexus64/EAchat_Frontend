import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:eachat/app/data/core/api_constants.dart';
import 'package:eachat/app/data/storage/temp_storage_service.dart';

class ProfileCheckService extends GetxService {
  final GetConnect _connect = GetConnect();
  final TempStorageService _tempStorage = Get.find();

  ProfileCheckService() {
    _connect.timeout = const Duration(seconds: 30);
  }

  Future<bool> checkPhoneNumber() async {
    try {
      final userId = _tempStorage.getUserId();
      if (userId == null) {
        if (kDebugMode) {
          print('❌ ProfileCheckService: userId est null');
        }
        return false;
      }

      if (kDebugMode) {
        print(
            '📞 Vérification du numéro de téléphone pour l\'utilisateur ID: $userId');
      }

      final response = await _connect.post(
        ApiConstants.checkPhoneNumber,
        {"user_id": userId},
        headers: ApiConstants.defaultHeaders,
      );

      if (response.statusCode == 200) {
        final data = response.body;
        final hasPhoneNumber = data['has_phone_number'] ?? false;

        if (kDebugMode) {
          print('📱 Résultat de vérification du numéro: $hasPhoneNumber');
        }

        return hasPhoneNumber;
      } else {
        if (kDebugMode) {
          print('❌ Échec de vérification du numéro: ${response.statusCode}');
        }
        return false;
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors de la vérification du numéro: $e');
      }
      return false;
    }
  }
}
