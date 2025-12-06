import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:eachat/app/data/models/ngoma_product.dart';
import 'dart:convert';
import '../core/api_constants.dart';
import '../storage/temp_storage_service.dart';
import 'package:eachat/app/utils/string_utils.dart';

class ProductProvider extends GetxService {
  final _tempStorage = Get.find<TempStorageService>();

  Future<Response> getAllProducts() async {
    try {
      final token = _tempStorage.getAuthToken();
      final response = await http.get(
        Uri.parse(ApiConstants.allProducts),
        headers: {
          'Authorization': token ?? '',
          'Accept': 'application/json',
        },
      );

      if (kDebugMode) {
        print('📥 Réponse API produits Explorer: ${response.body}');
      }

      final decodedBody = json.decode(response.body);
      if (decodedBody is Map<String, dynamic> &&
          decodedBody.containsKey('products')) {
        final List<dynamic> productsData = decodedBody['products'];
        return Response(
          statusCode: response.statusCode,
          body: productsData.map((data) => Product.fromJson(data)).toList(),
        );
      } else if (decodedBody is List) {
        return Response(
          statusCode: response.statusCode,
          body: decodedBody.map((data) => Product.fromJson(data)).toList(),
        );
      }

      return Response(
        statusCode: response.statusCode,
        body: [],
      );
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur getAllProducts: $e');
      }
      return Response(
        statusCode: 500,
        statusText: 'Erreur: ${e.toString()}',
      );
    }
  }

  Future<Response> getProductById(int id) async {
    try {
      final token = _tempStorage.getAuthToken();
      final response = await http.get(
        Uri.parse('${ApiConstants.singleProducts}$id/'),
        headers: {
          'Authorization': token ?? '',
          'Accept': 'application/json',
        },
      );

      final decodedBody = json.decode(response.body);

      decodedBody['name'] = StringUtils.decodeString(decodedBody['name']);
      decodedBody['description'] =
          StringUtils.decodeString(decodedBody['description']);

      return Response(
        statusCode: response.statusCode,
        body: decodedBody,
      );
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur getProductById: $e');
      }
      return Response(
        statusCode: 500,
        statusText: 'Erreur: ${e.toString()}',
      );
    }
  }

  Future<Response> getSimilarProducts(int categoryId) async {
    try {
      final token = _tempStorage.getAuthToken();
      final response = await http.get(
        Uri.parse('${ApiConstants.similarProducts}$categoryId/'),
        headers: {
          'Authorization': token ?? '',
          'Accept': 'application/json',
        },
      );

      return Response(
        statusCode: response.statusCode,
        body: json.decode(response.body),
      );
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur getSimilarProducts: $e');
      }
      return Response(
        statusCode: 500,
        statusText: 'Erreur: ${e.toString()}',
      );
    }
  }

  Future<Response> createProduct({
    required String name,
    required int categoryId,
    required int subcategoryId,
    required String description,
    required List<File> images,
    required double price,
    required String priceType,
    String status = 'available',
    required int subscriptionId,
    int? locationId,
    bool isPublishToOthersStores = false,
  }) async {
    try {
      final token = _tempStorage.getAuthToken();
      var request = http.MultipartRequest(
        'POST',
        Uri.parse('${ApiConstants.baseUrl}/products/'),
      );
      request.headers.addAll({
        'Authorization': '$token',
        'Accept': 'application/json',
      });
      request.fields['name'] = name;
      request.fields['category_id'] = categoryId.toString();
      request.fields['subcategory_id'] = subcategoryId.toString();
      request.fields['description'] = description;
      request.fields['price'] = price.toString();
      request.fields['status'] = status;
      request.fields['subscription'] = subscriptionId.toString();
      request.fields['hidePrice'] = (priceType != 'fixed').toString();
      request.fields['price_type'] = priceType;
      request.fields['is_publish_to_others_stores'] =
          isPublishToOthersStores.toString();
      if (locationId != null) {
        request.fields['location_id'] = locationId.toString();
      }
      if (kDebugMode) {
        print('📤 Données envoyées au backend:');
        print('- name: $name');
        print('- category_id: $categoryId (ID de la catégorie parente)');
        print('- subcategory_id: $subcategoryId (ID de la sous-catégorie)');
        print('- description: $description');
        print('- price: $price');
        print('- status: $status');
        print('- subscription: $subscriptionId');
        if (locationId != null) {
          print('- location_id: $locationId');
        }
      }
      for (var image in images) {
        request.files.add(
          await http.MultipartFile.fromPath(
            'images',
            image.path,
          ),
        );
      }

      if (kDebugMode) {
        print('- images count: ${images.length}');
      }
      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (kDebugMode) {
        print('📥 Réponse du backend:');
        print('- Status code: ${response.statusCode}');
        print('- Body: ${response.body}');
      }

      return Response(
        statusCode: response.statusCode,
        body: response.body,
      );
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur création produit: $e');
      }
      return Response(
        statusCode: 500,
        statusText: 'Erreur: ${e.toString()}',
      );
    }
  }

  Future<Response> getUserProducts(int? userId) async {
    try {
      final token = _tempStorage.getAuthToken();
      final response = await http.get(
        Uri.parse('${ApiConstants.baseUrl}/products/user/$userId/'),
        headers: {
          'Authorization': token ?? '',
          'Accept': 'application/json',
        },
      );

      return Response(
        statusCode: response.statusCode,
        body: json.decode(response.body),
      );
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur getUserProducts: $e');
      }
      return Response(
        statusCode: 500,
        statusText: 'Erreur: ${e.toString()}',
      );
    }
  }

  Future<Response> deleteProduct(int productId) async {
    try {
      final token = _tempStorage.getAuthToken();
      if (token == null) {
        return Response(
          statusCode: 401,
          statusText: 'Non autorisé: Token manquant',
        );
      }

      final url =
          Uri.parse('${ApiConstants.baseUrl}/products/$productId/delete/');

      if (kDebugMode) {
        print('🗑️ Suppression du produit $productId');
      }

      final response = await http.delete(
        url,
        headers: {
          'Authorization': token,
          'Accept': 'application/json',
        },
      );

      if (kDebugMode) {
        print('🗑️ Réponse: ${response.statusCode}');
        print('🗑️ Body: ${response.body}');
      }

      return Response(
        statusCode: response.statusCode,
        body: response.body.isNotEmpty ? jsonDecode(response.body) : null,
        statusText: response.reasonPhrase,
      );
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors de la suppression du produit: $e');
      }
      return Response(
        statusCode: 500,
        statusText: 'Erreur: ${e.toString()}',
      );
    }
  }

  Future<Response> updateProduct({
    required int productId,
    required String name,
    required int categoryId,
    required int subcategoryId,
    required String description,
    required double price,
    String? priceType,
    required String status,
    required List<File> images,
    int? locationId,
    bool isPublishToOthersStores = false,
  }) async {
    try {
      final token = _tempStorage.getAuthToken();
      var request = http.MultipartRequest(
        'PUT',
        Uri.parse('${ApiConstants.baseUrl}/products/$productId/update/'),
      );
      request.headers.addAll({
        'Authorization': '$token',
        'Accept': 'application/json',
      });
      request.fields['name'] = name;
      request.fields['category_id'] = categoryId.toString();
      request.fields['subcategory_id'] = subcategoryId.toString();
      request.fields['description'] = description;
      request.fields['price'] = price.toString();
      request.fields['status'] = status;

      if (priceType != null) {
        request.fields['price_type'] = priceType;
      }

      if (price == 0 && priceType != null && priceType != 'fixed') {
        request.fields['hidePrice'] = 'true';
      }

      if (locationId != null) {
        request.fields['location_id'] = locationId.toString();
      }

      request.fields['is_publish_to_others_stores'] =
          isPublishToOthersStores.toString();

      for (var image in images) {
        request.files.add(
          await http.MultipartFile.fromPath(
            'images',
            image.path,
          ),
        );
      }

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      return Response(
        statusCode: response.statusCode,
        body: json.decode(response.body),
      );
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur updateProduct: $e');
      }
      return Response(
        statusCode: 500,
        statusText: 'Erreur: ${e.toString()}',
      );
    }
  }

  Future<Response> getPremiumProducts() async {
    final response =
        await http.get(Uri.parse('${ApiConstants.baseUrl}/products/all'));

    if (response.statusCode == 200) {
      final List<dynamic> jsonData = json.decode(response.body);

      final premiumProducts = jsonData
          .where((product) {
            return product['packages'] != null &&
                (product['packages'] as List)
                    .any((pkg) => pkg['is_premium'] == true);
          })
          .map((data) => Product.fromJson(data))
          .toList();

      return Response(statusCode: 200, body: premiumProducts);
    }

    return Response(statusCode: response.statusCode, body: []);
  }

  Future<Response> getCertifProducts() async {
    final response =
        await http.get(Uri.parse('${ApiConstants.baseUrl}/products/all'));

    if (response.statusCode == 200) {
      final List<dynamic> jsonData = json.decode(response.body);

      final certifProducts = jsonData
          .where((product) {
            return product['packages'] != null &&
                (product['packages'] as List)
                    .any((pkg) => pkg['is_certif'] == true);
          })
          .map((data) => Product.fromJson(data))
          .toList();

      return Response(statusCode: 200, body: certifProducts);
    }

    return Response(statusCode: response.statusCode, body: []);
  }

  Future<Response> getProductsByMainCategory(int mainCategoryId) async {
    try {
      if (kDebugMode) {
        print(
            '🔍 Récupération des produits par catégorie principale ID: $mainCategoryId');
      }

      final token = _tempStorage.getAuthToken();
      final response = await http.get(
        Uri.parse('${ApiConstants.productsByMainCategory}$mainCategoryId/'),
        headers: {
          'Authorization': token ?? '',
          'Accept': 'application/json',
        },
      );

      if (kDebugMode) {
        print(
            '📥 Réponse API produits par catégorie principale: ${response.statusCode}');
      }

      final decodedBody = json.decode(response.body);

      if (kDebugMode) {
        print(
            '🔢 Nombre de produits récupérés: ${decodedBody['total_products'] ?? 0}');
      }

      return Response(
        statusCode: response.statusCode,
        body: decodedBody,
      );
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur getProductsByMainCategory: $e');
      }
      return Response(
        statusCode: 500,
        statusText: 'Erreur: ${e.toString()}',
      );
    }
  }

  Future<Response> getProductsBySubCategory(int subCategoryId) async {
    try {
      if (kDebugMode) {
        print(
            '🔍 Récupération des produits par sous-catégorie ID: $subCategoryId');
      }

      final token = _tempStorage.getAuthToken();
      final response = await http.get(
        Uri.parse('${ApiConstants.productsBySubCategory}$subCategoryId/'),
        headers: {
          'Authorization': token ?? '',
          'Accept': 'application/json',
        },
      );

      if (kDebugMode) {
        print(
            '📥 Réponse API produits par sous-catégorie: ${response.statusCode}');
      }

      final decodedBody = json.decode(response.body);

      if (kDebugMode) {
        print(
            '🔢 Nombre de produits récupérés: ${decodedBody['total_products'] ?? 0}');
      }

      return Response(
        statusCode: response.statusCode,
        body: decodedBody,
      );
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur getProductsBySubCategory: $e');
      }
      return Response(
        statusCode: 500,
        statusText: 'Erreur: ${e.toString()}',
      );
    }
  }

  Future<Response> getStorageProducts() async {
    final response =
        await http.get(Uri.parse('${ApiConstants.baseUrl}/products/all'));

    if (response.statusCode == 200) {
      final List<dynamic> jsonData = json.decode(response.body);
      final storageProducts = jsonData
          .where((product) {
            return product['packages'] != null &&
                (product['packages'] as List)
                    .any((pkg) => pkg['is_storage'] == true);
          })
          .map((data) => Product.fromJson(data))
          .toList();

      return Response(statusCode: 200, body: storageProducts);
    }

    return Response(statusCode: response.statusCode, body: []);
  }
}
