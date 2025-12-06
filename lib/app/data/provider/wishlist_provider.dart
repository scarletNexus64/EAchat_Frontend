import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:eachat/app/data/core/api_constants.dart';
import 'package:eachat/app/data/storage/temp_storage_service.dart';
import 'package:http/http.dart' as http;
import 'package:eachat/app/modules/index/controllers/home_controller.dart';
import 'package:eachat/app/utils/string_utils.dart';

class WishlistProvider extends GetxService {
  final TempStorageService _tempStorage = Get.find();

  Future<Response> addToWishlist(int productId) async {
    try {
      final token = _tempStorage.getAuthToken();
      final userId = _tempStorage.getUserId();

      if (userId == null) {
        return Response(statusCode: 401, statusText: 'Non autorisé');
      }

      var request = http.MultipartRequest(
        'POST',
        Uri.parse('${ApiConstants.baseUrl}/wishlists/add/'),
      );

      request.headers['Authorization'] = token ?? '';
      request.fields['product_id'] = productId.toString();
      request.fields['user_id'] = userId.toString();

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        final homeController = Get.find<HomeController>();
        homeController.fetchWishlistCount();
      }

      return Response(
        statusCode: response.statusCode,
        body: json.decode(response.body),
      );
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur addToWishlist: $e');
      }
      return Response(statusCode: 500, statusText: e.toString());
    }
  }

  Future<Response> removeFromWishlist(int productId) async {
    try {
      final token = _tempStorage.getAuthToken();

      final response = await http.delete(
        Uri.parse('${ApiConstants.baseUrl}/wishlists/product/$productId/'),
        headers: {
          'Authorization': token ?? '',
          'Accept': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final homeController = Get.find<HomeController>();
        homeController.fetchWishlistCount();
      }

      return Response(
        statusCode: response.statusCode,
        body: response.statusCode == 204 ? null : json.decode(response.body),
      );
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur removeFromWishlist: $e');
      }
      return Response(statusCode: 500, statusText: e.toString());
    }
  }

  Future<bool> isProductInWishlist(int productId) async {
    try {
      final token = _tempStorage.getAuthToken();
      final response = await http.get(
        Uri.parse('${ApiConstants.baseUrl}/wishlists/'),
        headers: {
          'Authorization': token ?? '',
          'Accept': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final decodedBody = json.decode(response.body);

        if (decodedBody is Map<String, dynamic> &&
            decodedBody.containsKey('wishlists')) {
          final List<dynamic> wishlistItems = decodedBody['wishlists'];
          return wishlistItems
              .any((item) => item['product']['id'] == productId);
        } else if (decodedBody is List) {
          return decodedBody.any((item) => item['product']['id'] == productId);
        }
      }

      return false;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur isProductInWishlist: $e');
      }
      return false;
    }
  }

  Future<Response> getWishlistItems() async {
    try {
      final token = _tempStorage.getAuthToken();
      final response = await http.get(
        Uri.parse('${ApiConstants.baseUrl}/wishlists/'),
        headers: {
          'Authorization': token ?? '',
          'Accept': 'application/json',
        },
      );

      var decodedBody = json.decode(response.body);

      if (decodedBody is Map<String, dynamic> &&
          decodedBody.containsKey('wishlists')) {
        decodedBody['wishlists'] = decodedBody['wishlists'].map((item) {
          if (item.containsKey('product')) {
            item['product']['name'] =
                StringUtils.decodeString(item['product']['name'] ?? '');
            item['product']['description'] =
                StringUtils.decodeString(item['product']['description'] ?? '');
          }
          return item;
        }).toList();
      } else if (decodedBody is List) {
        decodedBody = decodedBody.map((item) {
          if (item.containsKey('product')) {
            item['product']['name'] =
                StringUtils.decodeString(item['product']['name'] ?? '');
            item['product']['description'] =
                StringUtils.decodeString(item['product']['description'] ?? '');
          }
          return item;
        }).toList();
      }

      return Response(statusCode: response.statusCode, body: decodedBody);
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur getWishlistItems: $e');
      }
      return Response(statusCode: 500, statusText: e.toString());
    }
  }

  Future<Response> clearWishlist() async {
    try {
      final token = _tempStorage.getAuthToken();
      final response = await http.delete(
        Uri.parse('${ApiConstants.baseUrl}/wishlists/clear/'),
        headers: {
          'Authorization': token ?? '',
          'Accept': 'application/json',
        },
      );

      return Response(
        statusCode: response.statusCode,
        body: response.statusCode == 204 ? null : json.decode(response.body),
      );
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur clearWishlist: $e');
      }
      return Response(statusCode: 500, statusText: e.toString());
    }
  }
}
