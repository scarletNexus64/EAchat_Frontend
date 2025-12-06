import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:eachat/app/data/provider/api_provider.dart';
import 'package:eachat/app/data/core/api_constants.dart';

class AppleIAPApiService extends GetxService {
  final ApiProvider _apiProvider = Get.find<ApiProvider>();

  // Process Apple IAP subscription payment
  Future<Response> processSubscriptionPayment({
    required String receiptData,
    required String transactionId,
    required String productId,
    required int userId,
    required int packageId,
    String? originalTransactionId,
    String? subscriptionLabel,
    double? longitude,
    double? latitude,
    String? city,
  }) async {
    try {
      final body = {
        'receipt_data': receiptData,
        'transaction_id': transactionId,
        'product_id': productId,
        'user_id': userId,
        'package_id': packageId,
        'transaction_type': 'subscription',
      };

      if (originalTransactionId != null) {
        body['original_transaction_id'] = originalTransactionId;
      }
      if (subscriptionLabel != null) {
        body['subscription_label'] = subscriptionLabel;
      }
      if (longitude != null) {
        body['longitude'] = longitude;
      }
      if (latitude != null) {
        body['latitude'] = latitude;
      }
      if (city != null) {
        body['city'] = city;
      }

      final response = await _apiProvider.post(
        ApiConstants.appleIAPPaymentComplete,
        body,
      );

      if (kDebugMode) {
        print('📱 Apple IAP Subscription Response: ${response.statusCode}');
      }

      return response;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error processing subscription payment: $e');
      }
      rethrow;
    }
  }

  // Process Apple IAP premium payment (product boost)
  Future<Response> processPremiumPayment({
    required String receiptData,
    required String transactionId,
    required String productId,
    required int userId,
    required int productObjId,
    String? originalTransactionId,
    int? packageId,
    double? longitude,
    double? latitude,
    String? city,
  }) async {
    try {
      final body = {
        'receipt_data': receiptData,
        'transaction_id': transactionId,
        'product_id': productId,
        'user_id': userId,
        'product_obj_id': productObjId,
        'transaction_type': 'premium',
      };

      if (originalTransactionId != null) {
        body['original_transaction_id'] = originalTransactionId;
      }
      if (packageId != null) {
        body['package_id'] = packageId;
      }
      if (longitude != null) {
        body['longitude'] = longitude;
      }
      if (latitude != null) {
        body['latitude'] = latitude;
      }
      if (city != null) {
        body['city'] = city;
      }

      final response = await _apiProvider.post(
        ApiConstants.appleIAPPremiumComplete,
        body,
      );

      if (kDebugMode) {
        print('📱 Apple IAP Premium Response: ${response.statusCode}');
      }

      return response;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error processing premium payment: $e');
      }
      rethrow;
    }
  }

  // Renew Apple IAP subscription
  Future<Response> renewSubscription({
    required int subscriptionId,
    required String receiptData,
    required String transactionId,
    required String productId,
    String? originalTransactionId,
    double? longitude,
    double? latitude,
    String? city,
  }) async {
    try {
      final body = {
        'receipt_data': receiptData,
        'transaction_id': transactionId,
        'product_id': productId,
      };

      if (originalTransactionId != null) {
        body['original_transaction_id'] = originalTransactionId;
      }
      if (longitude != null) {
        body['longitude'] = longitude as String;
      }
      if (latitude != null) {
        body['latitude'] = latitude as String;
      }
      if (city != null) {
        body['city'] = city;
      }

      final response = await _apiProvider.post(
        ApiConstants.appleIAPSubscriptionRenew(subscriptionId),
        body,
      );

      if (kDebugMode) {
        print('📱 Apple IAP Renewal Response: ${response.statusCode}');
      }

      return response;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error renewing subscription: $e');
      }
      rethrow;
    }
  }

  // Check Apple IAP transaction status
  Future<Response> checkTransactionStatus({
    required String transactionId,
    bool revalidate = false,
  }) async {
    try {
      final queryParams = revalidate ? '?revalidate=true' : '';

      final response = await _apiProvider.get(
        '${ApiConstants.appleIAPTransactionStatus(transactionId)}$queryParams',
      );

      if (kDebugMode) {
        print('📱 Apple IAP Status Check Response: ${response.statusCode}');
      }

      return response;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error checking transaction status: $e');
      }
      rethrow;
    }
  }

  // Parse Apple IAP response
  Map<String, dynamic> parseAppleIAPResponse(Response response) {
    try {
      if (response.statusCode == 200 || response.statusCode == 201) {
        final body = response.body;

        return {
          'success': true,
          'transaction': body['transaction'],
          'apple_validation': body['apple_validation'],
          'service_activated': body['service_activated'] ?? false,
          'subscription_created': body['subscription_created'],
          'product_updated': body['product_updated'] ?? false,
          'message': body['message'] ?? 'Success',
        };
      } else {
        final error = response.body['error'] ?? 'Unknown error';
        final details = response.body['details'] ?? {};

        return {
          'success': false,
          'error': error,
          'details': details,
          'status_code': response.statusCode,
        };
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error parsing Apple IAP response: $e');
      }

      return {
        'success': false,
        'error': 'Failed to parse response',
        'details': e.toString(),
      };
    }
  }
}
