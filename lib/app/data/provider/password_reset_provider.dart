import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:eachat/app/data/core/api_constants.dart';

class PasswordResetProvider extends GetxService {
  Future<Response> requestPasswordReset({
    required String identifier,
    required String identifierType,
  }) async {
    try {
      final response = await http
          .post(
        Uri.parse('${ApiConstants.baseUrl}/auth/password-reset/request/'),
        headers: {
          'Content-Type': 'application/json',
        },
        body: json.encode({
          'identifier': identifier,
          'identifier_type': identifierType,
        }),
      )
          .timeout(
        const Duration(seconds: 30),
        onTimeout: () {
          throw Exception(
              'La connexion au serveur a expiré. Veuillez réessayer.');
        },
      );

      if (kDebugMode) {
        print(
            'Réponse demande réinitialisation - Status: ${response.statusCode}');
        print('Réponse demande réinitialisation - Body: ${response.body}');
      }

      return Response(
        statusCode: response.statusCode,
        body: json.decode(response.body),
      );
    } catch (e) {
      if (kDebugMode) {
        print('Erreur lors de la demande de réinitialisation: $e');
      }

      String errorMessage = 'Une erreur est survenue. Veuillez réessayer.';

      if (e.toString().contains('SocketException') ||
          e.toString().contains('Connection refused')) {
        errorMessage =
            'Impossible de se connecter au serveur. Vérifiez votre connexion internet.';
      } else if (e.toString().contains('expiré')) {
        errorMessage = e.toString();
      }

      return Response(
        statusCode: 500,
        body: {'success': false, 'message': errorMessage},
      );
    }
  }

  Future<Response> verifyResetCode({
    required String identifier,
    required String token,
  }) async {
    try {
      final response = await http
          .post(
        Uri.parse('${ApiConstants.baseUrl}/auth/password-reset/verify/'),
        headers: {
          'Content-Type': 'application/json',
        },
        body: json.encode({
          'identifier': identifier,
          'token': token,
        }),
      )
          .timeout(
        const Duration(seconds: 30),
        onTimeout: () {
          throw Exception(
              'La connexion au serveur a expiré. Veuillez réessayer.');
        },
      );

      if (kDebugMode) {
        print('Réponse vérification code - Status: ${response.statusCode}');
        print('Réponse vérification code - Body: ${response.body}');
      }

      return Response(
        statusCode: response.statusCode,
        body: json.decode(response.body),
      );
    } catch (e) {
      if (kDebugMode) {
        print('Erreur lors de la vérification du code: $e');
      }

      String errorMessage = 'Une erreur est survenue. Veuillez réessayer.';

      if (e.toString().contains('SocketException') ||
          e.toString().contains('Connection refused')) {
        errorMessage =
            'Impossible de se connecter au serveur. Vérifiez votre connexion internet.';
      } else if (e.toString().contains('expiré')) {
        errorMessage = e.toString();
      }

      return Response(
        statusCode: 500,
        body: {'success': false, 'message': errorMessage},
      );
    }
  }

  Future<Response> resetPassword({
    required String identifier,
    required String token,
    required String newPassword,
    required String confirmPassword,
  }) async {
    try {
      final response = await http
          .post(
        Uri.parse('${ApiConstants.baseUrl}/auth/password-reset/confirm/'),
        headers: {
          'Content-Type': 'application/json',
        },
        body: json.encode({
          'identifier': identifier,
          'token': token,
          'new_password': newPassword,
          'confirm_password': confirmPassword,
        }),
      )
          .timeout(
        const Duration(seconds: 30),
        onTimeout: () {
          throw Exception(
              'La connexion au serveur a expiré. Veuillez réessayer.');
        },
      );

      if (kDebugMode) {
        print(
            'Réponse réinitialisation mot de passe - Status: ${response.statusCode}');
        print('Réponse réinitialisation mot de passe - Body: ${response.body}');
      }

      return Response(
        statusCode: response.statusCode,
        body: json.decode(response.body),
      );
    } catch (e) {
      if (kDebugMode) {
        print('Erreur lors de la réinitialisation du mot de passe: $e');
      }

      String errorMessage = 'Une erreur est survenue. Veuillez réessayer.';

      if (e.toString().contains('SocketException') ||
          e.toString().contains('Connection refused')) {
        errorMessage =
            'Impossible de se connecter au serveur. Vérifiez votre connexion internet.';
      } else if (e.toString().contains('expiré')) {
        errorMessage = e.toString();
      }

      return Response(
        statusCode: 500,
        body: {'success': false, 'message': errorMessage},
      );
    }
  }
}
