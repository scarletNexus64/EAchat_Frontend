import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:eachat/app/data/core/api_constants.dart';
import 'dart:convert';

import 'package:eachat/app/data/models/ngoma_otp.dart';

class OtpProvider extends GetxService {
  static OtpProvider get to => Get.find();

  Future<Response<OtpResponse>> generateOtp(String identifier) async {
    try {
      final response = await http.post(
        Uri.parse(ApiConstants.generateOtp),
        headers: ApiConstants.defaultHeaders,
        body: json.encode({
          'identifier': identifier,
        }),
      );

      print('Status Code: ${response.statusCode}');
      print('Response Body: ${response.body}');

      if (response.statusCode == 201 || response.statusCode == 200) {
        final responseData = json.decode(response.body);

        return Response(
          statusCode: response.statusCode,
          body: OtpResponse(
              identifier: identifier,
              smsSent: responseData['sms_sent'] ?? false,
              message: responseData['message'] ??
                  'Vérifiez votre téléphone pour le code'),
        );
      } else {
        throw 'Erreur ${response.statusCode}: ${response.body}';
      }
    } catch (e) {
      print('Error generating OTP: $e');
      return Response(
        statusCode: 500,
        body: OtpResponse(identifier: identifier),
        statusText: 'Erreur lors de la génération de l\'OTP: ${e.toString()}',
      );
    }
  }

  Future<Response<OtpResponse>> verifyOtp(String identifier, String otp) async {
    try {
      final response = await http.post(
        Uri.parse(ApiConstants.verifyOtp),
        headers: ApiConstants.defaultHeaders,
        body: json.encode({
          'identifier': identifier,
          'otp': otp,
        }),
      );

      if (kDebugMode) {
        print('Verify OTP Response Status: ${response.statusCode}');
        print('Verify OTP Response Body: ${response.body}');
      }

      if (response.statusCode == 201 || response.statusCode == 200) {
        final responseData = json.decode(response.body);

        return Response(
          statusCode: response.statusCode,
          body: OtpResponse(
              identifier: identifier,
              smsSent: false,
              message: responseData['status'] ?? 'Vérification réussie'),
        );
      } else {
        if (kDebugMode) {
          print('Erreur HTTP: ${response.statusCode}');
        }
        throw 'Erreur ${response.statusCode}: ${response.body}';
      }
    } catch (e) {
      if (kDebugMode) {
        print('Exception VerifyOTP: $e');
      }
      return Response(
          statusCode: 500,
          body: OtpResponse(identifier: identifier),
          statusText: 'Erreur lors de la vérification de l\'OTP');
    }
  }
}
