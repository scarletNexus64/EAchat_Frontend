import 'package:get/get.dart';
import 'package:eachat/app/data/core/api_constants.dart';
import 'package:flutter/foundation.dart';

class ProductByCatService extends GetxService {
  final _client = GetConnect(timeout: const Duration(seconds: 30));

  Future<Response> getProductsByCategory(int categoryId) async {
    try {
      if (kDebugMode) {
        print('🔍 Fetching products by main category: $categoryId');
        print('🔗 URL: ${ApiConstants.similarProducts}$categoryId/');
      }

      final response = await _client.get(
        '${ApiConstants.similarProducts}$categoryId/',
        headers: ApiConstants.defaultHeaders,
      );

      if (kDebugMode) {
        print('✅ Response status: ${response.statusCode}');
        print(
            '📊 Products count: ${(response.body is List) ? response.body.length : (response.body is Map && response.body.containsKey('products')) ? response.body['products'].length : 'unknown'}');
      }

      return response;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error fetching products by category: $e');
      }
      return Response(statusCode: 500, statusText: e.toString());
    }
  }
}
