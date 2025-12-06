import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../core/api_constants.dart';
import 'package:eachat/app/data/storage/temp_storage_service.dart';

class ProfilePaymentProvider extends GetxService {
  Future<Response> getProfilePayment(int userId) async {
    try {
      if (kDebugMode) {
        print('🌐 Fetching profile payment for user ID: $userId');
      }

      final token = Get.find<TempStorageService>().getAuthToken();

      if (token == null) {
        if (kDebugMode) {
          print('❌ Auth token is null');
        }
        return Response(
          statusCode: 401,
          body: {'error': 'Authentication token is missing'},
        );
      }

      final headers = {
        ...ApiConstants.defaultHeaders,
        'Authorization': token,
      };

      final url = Uri.parse('${ApiConstants.profilePayment}$userId/');

      if (kDebugMode) {
        print('🔍 Request URL: $url');
        print('🔑 Using headers: $headers');
      }

      final response = await http.get(
        url,
        headers: headers,
      );

      if (kDebugMode) {
        print('📥 Response status code: ${response.statusCode}');
        print('📥 Response body: ${response.body}');
      }

      if (response.statusCode == 200) {
        final decodedBody = json.decode(response.body);
        return Response(
          statusCode: response.statusCode,
          body: decodedBody,
        );
      } else {
        return Response(
          statusCode: response.statusCode,
          body: json.decode(response.body),
        );
      }
    } catch (e, stackTrace) {
      if (kDebugMode) {
        print('❌ Error in ProfilePaymentProvider.getProfilePayment: $e');
        print('📍 Stack trace: $stackTrace');
      }
      return Response(
        statusCode: 500,
        body: {'error': 'An error occurred: ${e.toString()}'},
      );
    }
  }

  Future<Response> getAllProfilePayments() async {
    try {
      if (kDebugMode) {
        print('🌐 Fetching all profile payments');
      }

      final token = Get.find<TempStorageService>().getAuthToken();

      if (token == null) {
        if (kDebugMode) {
          print('❌ Auth token is null');
        }
        return Response(
          statusCode: 401,
          body: {'error': 'Authentication token is missing'},
        );
      }

      final headers = {
        ...ApiConstants.defaultHeaders,
        'Authorization': token,
      };

      final url = Uri.parse(ApiConstants.allProfilePayments);

      if (kDebugMode) {
        print('🔍 Request URL: $url');
        print('🔑 Using headers: $headers');
      }

      final response = await http.get(
        url,
        headers: headers,
      );

      if (kDebugMode) {
        print('📥 Response status code: ${response.statusCode}');
        print(
            '📥 Response body preview: ${response.body.substring(0, min(200, response.body.length))}...');
      }

      if (response.statusCode == 200) {
        final decodedBody = json.decode(response.body);
        return Response(
          statusCode: response.statusCode,
          body: decodedBody,
        );
      } else {
        return Response(
          statusCode: response.statusCode,
          body: json.decode(response.body),
        );
      }
    } catch (e, stackTrace) {
      if (kDebugMode) {
        print('❌ Error in ProfilePaymentProvider.getAllProfilePayments: $e');
        print('📍 Stack trace: $stackTrace');
      }
      return Response(
        statusCode: 500,
        body: {'error': 'An error occurred: ${e.toString()}'},
      );
    }
  }

  int min(int a, int b) {
    return a < b ? a : b;
  }

  Future<Response> renameSubscription(
      int subscriptionId, String newLabel) async {
    try {
      if (kDebugMode) {
        print('🌐 Renaming subscription $subscriptionId to: $newLabel');
      }

      final token = Get.find<TempStorageService>().getAuthToken();

      if (token == null) {
        if (kDebugMode) {
          print('❌ Auth token is null');
        }
        return Response(
          statusCode: 401,
          body: {'error': 'Authentication token is missing'},
        );
      }

      final headers = {
        ...ApiConstants.defaultHeaders,
        'Authorization': token,
      };

      final url = Uri.parse(
          '${ApiConstants.baseUrl}/subscriptions/$subscriptionId/rename/');

      if (kDebugMode) {
        print('🔍 Request URL: $url');
        print('🔑 Using headers: $headers');
      }

      // Utiliser PUT au lieu de PATCH
      final response = await http.put(
        url,
        headers: headers,
        body: json.encode({
          'new_label': newLabel
        }), // Utiliser 'new_label' comme attendu par l'API
      );

      if (kDebugMode) {
        print('📥 Response status code: ${response.statusCode}');
        print('📥 Response body: ${response.body}');
      }

      if (response.statusCode == 200) {
        final decodedBody = json.decode(response.body);
        return Response(
          statusCode: response.statusCode,
          body: decodedBody,
        );
      } else {
        return Response(
          statusCode: response.statusCode,
          body: json.decode(response.body),
        );
      }
    } catch (e, stackTrace) {
      if (kDebugMode) {
        print('❌ Error in ProfilePaymentProvider.renameSubscription: $e');
        print('📍 Stack trace: $stackTrace');
      }
      return Response(
        statusCode: 500,
        body: {'error': 'An error occurred: ${e.toString()}'},
      );
    }
  }
}
