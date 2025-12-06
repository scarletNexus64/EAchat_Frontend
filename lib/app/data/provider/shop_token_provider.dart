import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:eachat/app/data/core/api_constants.dart';
import 'package:eachat/app/data/storage/temp_storage_service.dart';

class ShopTokenProvider extends GetxService {
  final _tempStorage = Get.find<TempStorageService>();

  Future<Response> resolveToken(String token) async {
    try {
      final authToken = _tempStorage.getAuthToken();

      final headers = {
        ...ApiConstants.defaultHeaders,
        'Authorization': authToken ?? '',
      };

      final url = Uri.parse('${ApiConstants.baseUrl}/shop-tokens/resolve');

      final response = await http.post(
        url,
        headers: headers,
        body: json.encode({'token': token}),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return Response(
          statusCode: response.statusCode,
          body: data,
        );
      } else {
        return Response(
          statusCode: response.statusCode,
          body: json.decode(response.body),
        );
      }
    } catch (e) {
      print('❌ Error in resolveToken API call: $e');
      return Response(
        statusCode: 500,
        body: {'error': e.toString()},
      );
    }
  }

  Future<Response> generateToken(int userId) async {
    try {
      final authToken = _tempStorage.getAuthToken();

      final headers = {
        ...ApiConstants.defaultHeaders,
        'Authorization': authToken ?? '',
      };

      final url = Uri.parse('${ApiConstants.baseUrl}/shop-tokens/generate');

      final response = await http.post(
        url,
        headers: headers,
        body: json.encode({'user_id': userId}),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return Response(
          statusCode: response.statusCode,
          body: data,
        );
      } else {
        return Response(
          statusCode: response.statusCode,
          body: json.decode(response.body),
        );
      }
    } catch (e) {
      print('❌ Error in generateToken API call: $e');
      return Response(
        statusCode: 500,
        body: {'error': e.toString()},
      );
    }
  }
}
