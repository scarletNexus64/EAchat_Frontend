// lib/app/data/services/subscription_service.dart
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:eachat/app/data/core/api_constants.dart';
import 'package:eachat/app/data/storage/temp_storage_service.dart';

class SubscriptionService extends GetxService {
  final _tempStorage = Get.find<TempStorageService>();

  // Méthode pour déplacer des produits entre souscriptions
  Future<Response> moveProducts({
    required int sourceSubscriptionId,
    required int destinationSubscriptionId,
    required List<int> productIds,
  }) async {
    try {
      final token = _tempStorage.getAuthToken();
      if (token == null) {
        return Response(
          statusCode: 401,
          statusText: 'Unauthorized: No token provided',
        );
      }

      final url =
          Uri.parse('${ApiConstants.baseUrl}/subscriptions/move-products/');

      final body = jsonEncode({
        'source_subscription_id': sourceSubscriptionId,
        'destination_subscription_id': destinationSubscriptionId,
        'product_ids': productIds,
      });

      if (kDebugMode) {
        print('🚚 Déplacement de produits: $body');
      }

      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': token,
        },
        body: body,
      );

      if (kDebugMode) {
        print('🚚 Réponse: ${response.statusCode}');
        print('🚚 Body: ${response.body}');
      }

      return Response(
        statusCode: response.statusCode,
        body: response.body.isNotEmpty ? jsonDecode(response.body) : null,
        statusText: response.reasonPhrase,
      );
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors du déplacement des produits: $e');
      }
      return Response(
        statusCode: 500,
        statusText: 'Error: ${e.toString()}',
      );
    }
  }
}
