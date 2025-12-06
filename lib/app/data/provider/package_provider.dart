import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import '../core/api_constants.dart';
import '../storage/temp_storage_service.dart';

class PackageProvider extends GetxService {
  final TempStorageService _tempStorage = Get.find<TempStorageService>();

  Future<Response> getAllPackages() async {
    try {
      final token = _tempStorage.getAuthToken();

      final url = Uri.parse(ApiConstants.packages);

      final headers = {
        ...ApiConstants.defaultHeaders,
      };

      if (token != null) {
        headers['Authorization'] = token;
      }

      if (kDebugMode) {
        print('🌐 Fetching packages from: $url');
      }

      final response = await http.get(url, headers: headers);

      if (kDebugMode) {
        print('📥 Response status code: ${response.statusCode}');
        print(
            '📥 Response preview: ${response.body.substring(0, min(200, response.body.length))}...');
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
        print('❌ Error in PackageProvider.getAllPackages: $e');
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
}
