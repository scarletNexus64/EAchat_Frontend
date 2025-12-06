import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:eachat/app/data/provider/password_reset_provider.dart';

class PasswordResetService extends GetxService {
  final _passwordResetProvider = Get.find<PasswordResetProvider>();

  Future<bool> requestPasswordReset({
    required String identifier,
    required String identifierType,
  }) async {
    try {
      final response = await _passwordResetProvider.requestPasswordReset(
        identifier: identifier,
        identifierType: identifierType,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        if (kDebugMode) {
          print('✅ Demande de réinitialisation envoyée');
        }
        return true;
      } else {
        if (kDebugMode) {
          print('❌ Échec de la demande de réinitialisation: ${response.body}');
        }
        throw response.body?['message'] ?? 'Une erreur est survenue';
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Exception lors de la demande de réinitialisation: $e');
      }
      rethrow;
    }
  }

  Future<bool> verifyResetCode({
    required String identifier,
    required String token,
  }) async {
    try {
      final response = await _passwordResetProvider.verifyResetCode(
        identifier: identifier,
        token: token,
      );

      if (response.statusCode == 200) {
        if (kDebugMode) {
          print('✅ Code vérifié avec succès');
        }
        return true;
      } else {
        if (kDebugMode) {
          print('❌ Code invalide: ${response.body}');
        }
        throw response.body?['message'] ?? 'Code invalide ou expiré';
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Exception lors de la vérification du code: $e');
      }
      rethrow;
    }
  }

  Future<bool> resetPassword({
    required String identifier,
    required String token,
    required String newPassword,
    required String confirmPassword,
  }) async {
    try {
      final response = await _passwordResetProvider.resetPassword(
        identifier: identifier,
        token: token,
        newPassword: newPassword,
        confirmPassword: confirmPassword,
      );

      if (response.statusCode == 200) {
        if (kDebugMode) {
          print('✅ Mot de passe réinitialisé avec succès');
        }
        return true;
      } else {
        if (kDebugMode) {
          print('❌ Échec de la réinitialisation: ${response.body}');
        }
        throw response.body?['message'] ?? 'Une erreur est survenue';
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Exception lors de la réinitialisation du mot de passe: $e');
      }
      rethrow;
    }
  }
}
