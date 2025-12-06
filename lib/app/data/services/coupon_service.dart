import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:eachat/app/data/core/api_constants.dart';
import 'package:eachat/app/data/storage/temp_storage_service.dart';

class CouponService extends GetxService {
  final TempStorageService _tempStorage = Get.find<TempStorageService>();

  Future<Map<String, dynamic>> redeemCoupon({
    required String couponCode,
    required String packageType,
    required int userId,
    String? subscriptionLabel,
  }) async {
    try {
      final url = Uri.parse('${ApiConstants.baseUrl}/api/coupon/redeem');

      final Map<String, dynamic> body = {
        'coupon_code': couponCode,
        'package_type': packageType,
        'user_id': userId,
      };

      if (subscriptionLabel != null && subscriptionLabel.isNotEmpty) {
        body['subscription_label'] = subscriptionLabel;
      }

      final headers = {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      };

      final token = _tempStorage.getAuthToken();
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }

      if (kDebugMode) {
        print('📮 Redeeming coupon:');
        print('   URL: $url');
        print('   Body: $body');
      }

      final response = await http.post(
        url,
        headers: headers,
        body: jsonEncode(body),
      );

      if (kDebugMode) {
        print('📮 Response status: ${response.statusCode}');
        print('📮 Response body: ${response.body}');
      }

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'data': data['data'] ?? data,
          'message': data['message'] ?? 'Coupon activé avec succès',
        };
      } else if (response.statusCode == 400) {
        final error = jsonDecode(response.body);
        return {
          'success': false,
          'message': error['message'] ?? 'Code coupon invalide',
        };
      } else if (response.statusCode == 404) {
        return {
          'success': false,
          'message': 'Code coupon non trouvé',
        };
      } else if (response.statusCode == 409) {
        return {
          'success': false,
          'message': 'Ce coupon a déjà été utilisé',
        };
      } else {
        return {
          'success': false,
          'message': 'Erreur lors de l\'activation du coupon',
        };
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error redeeming coupon: $e');
      }
      return {
        'success': false,
        'message': 'Erreur de connexion au serveur',
      };
    }
  }

  Future<Map<String, dynamic>> checkCouponStatus({
    required String couponCode,
  }) async {
    try {
      final url =
          Uri.parse('${ApiConstants.baseUrl}/api/coupon/check/$couponCode');

      final headers = {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      };

      final token = _tempStorage.getAuthToken();
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }

      final response = await http.get(url, headers: headers);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'valid': data['valid'] ?? false,
          'package_type': data['package_type'],
          'expires_at': data['expires_at'],
          'already_used': data['already_used'] ?? false,
        };
      } else {
        return {
          'success': false,
          'valid': false,
          'message': 'Coupon non valide',
        };
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error checking coupon: $e');
      }
      return {
        'success': false,
        'valid': false,
        'message': 'Erreur de vérification',
      };
    }
  }
}
