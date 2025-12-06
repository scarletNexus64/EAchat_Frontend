import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:eachat/app/data/core/api_constants.dart';
import 'package:eachat/app/data/models/ngoma_subscription.dart';
import 'package:eachat/app/data/storage/temp_storage_service.dart';

class SubscriptionProvider extends GetxService {
  final _tempStorage = Get.find<TempStorageService>();

  Future<Response<List<Subscription>>> getUserSubscriptions(int? userId) async {
    try {
      final token = _tempStorage.getAuthToken();
      final targetUserId = userId ?? _tempStorage.getUserId();

      if (targetUserId == null) {
        throw 'ID utilisateur non disponible';
      }

      final response = await http.get(
        Uri.parse(
            '${ApiConstants.baseUrl}/subscriptions/user/?user_id=$targetUserId'),
        headers: {
          'Authorization': token ?? '',
          'Accept': 'application/json',
        },
      );

      if (kDebugMode) {
        print('📥 Réponse API souscriptions: ${response.statusCode}');
      }

      if (response.statusCode == 200) {
        final decodedBody = json.decode(response.body);
        List<dynamic> subscriptionsList = [];

        if (decodedBody is Map<String, dynamic> &&
            decodedBody.containsKey('subscriptions')) {
          // Format: {"subscriptions": [...]}
          subscriptionsList =
              decodedBody['subscriptions'] as List<dynamic>? ?? [];
        } else if (decodedBody is List<dynamic>) {
          // Format: [...]
          subscriptionsList = decodedBody;
        } else {
          if (kDebugMode) {
            print('⚠️ Format API souscriptions inattendu: $decodedBody');
          }
        }

        final subscriptions = subscriptionsList
            .map((json) => Subscription.fromJson(json))
            .toList();

        return Response<List<Subscription>>(
          statusCode: response.statusCode,
          body: subscriptions,
        );
      } else {
        if (kDebugMode) {
          print('❌ Erreur API souscriptions: ${response.body}');
        }

        return Response<List<Subscription>>(
          statusCode: response.statusCode,
          statusText:
              'Erreur lors de la récupération des souscriptions: ${response.body}',
        );
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Exception getUserSubscriptions: $e');
      }
      return Response<List<Subscription>>(
        statusCode: 500,
        statusText: 'Exception: $e',
      );
    }
  }
}
