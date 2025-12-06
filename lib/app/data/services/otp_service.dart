import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import 'package:eachat/app/data/core/api_constants.dart';
import 'package:http/http.dart' as http;
import 'package:eachat/app/utils/string_utils.dart';

class OtpService extends GetxService {
  static OtpService get to => Get.find();

  Future<Map<String, dynamic>?> generateOtp(String phoneNumber) async {
    try {
      final response = await http.post(
        Uri.parse(ApiConstants.generateOtp),
        headers: {
          'Content-Type': 'application/json',
        },
        body: json.encode({
          'identifier': phoneNumber.trim(),
          'phone_number': phoneNumber.trim(),
        }),
      );

      if (kDebugMode) {
        print('Generate OTP Response Status: ${response.statusCode}');
        print('Generate OTP Response Body: ${response.body}');
      }

      Map<String, dynamic> decodedResponse = json.decode(response.body);

      if (decodedResponse.containsKey('error')) {
        String errorMessage = decodedResponse['error'];
        decodedResponse['error'] = StringUtils.decodeString(errorMessage);
      }

      if (decodedResponse.containsKey('message')) {
        decodedResponse['message'] =
            StringUtils.decodeString(decodedResponse['message']);
      }

      return decodedResponse;
    } catch (e) {
      if (kDebugMode) {
        print('Error generating OTP: $e');
      }

      return {'error': 'otp.generation_error'.tr()};
    }
  }

  Future<Map<String, dynamic>> verifyOtp(String phoneNumber, String otp) async {
    try {
      final response = await http.post(
        Uri.parse(ApiConstants.verifyOtp),
        headers: {
          'Content-Type': 'application/json',
        },
        body: json.encode({
          'identifier': phoneNumber.trim(),
          'phone_number': phoneNumber.trim(),
          'otp': otp,
        }),
      );

      if (kDebugMode) {
        print('Verify OTP Response Status: ${response.statusCode}');
        print('Verify OTP Response Body: ${response.body}');
      }

      final data = json.decode(response.body);

      if (response.statusCode == 200) {
        return {
          'success': true,
          'message': 'otp.verification_success'.tr(),
          'data': data
        };
      }

      if (data.containsKey('error')) {
        String errorMessage = StringUtils.decodeString(data['error']);
        if (errorMessage == 'Invalid OTP') {
          errorMessage = 'otp.invalid_code'.tr();
        }

        return {'success': false, 'message': errorMessage, 'data': data};
      }

      return {
        'success': false,
        'message': data['message'] != null
            ? StringUtils.decodeString(data['message'])
            : 'otp.verification_error'.tr(),
        'data': data
      };
    } catch (e) {
      if (kDebugMode) {
        print('Error verifying OTP: $e');
      }
      return {
        'success': false,
        'message': 'otp.connection_error'.tr(),
        'error': e.toString()
      };
    }
  }
}
