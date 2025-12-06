import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:eachat/app/data/core/api_constants.dart';
import 'package:eachat/app/data/models/ngoma_product.dart';
import 'package:eachat/app/data/storage/temp_storage_service.dart';

/// Response model pour les endpoints paginés
class PaginatedResponse {
  final List<Product> products;
  final int page;
  final int pageSize;
  final int totalProducts;
  final int totalPages;
  final bool hasNext;
  final bool hasPrevious;
  final bool? basedOnPreferences;

  PaginatedResponse({
    required this.products,
    required this.page,
    required this.pageSize,
    required this.totalProducts,
    required this.totalPages,
    required this.hasNext,
    required this.hasPrevious,
    this.basedOnPreferences,
  });
}

/// Response model pour les endpoints nearby
class NearbyResponse {
  final List<Product> products;
  final Map<String, double>? userLocation;

  NearbyResponse({
    required this.products,
    this.userLocation,
  });
}

class ProductProviderPaginated extends GetxService {
  final _tempStorage = Get.find<TempStorageService>();

  // ==================== HOME ENDPOINTS (6 PRODUITS) ====================

  /// Récupère les 6 produits les plus récents
  Future<Response> getRecent6Products() async {
    try {
      final token = _tempStorage.getAuthToken();
      final response = await http.get(
        Uri.parse(ApiConstants.recent6Products),
        headers: {
          'Authorization': token != null ? 'Bearer $token' : '',
          'Accept': 'application/json',
        },
      );

      if (kDebugMode) {
        print('📥 Recent 6 Products Response: ${response.statusCode}');
      }

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final List<dynamic> productsData = data['products'] ?? [];

        return Response(
          statusCode: response.statusCode,
          body: {
            'products': productsData.map((p) => Product.fromJson(p)).toList(),
            'count': data['count'] ?? productsData.length,
          },
        );
      }

      return Response(
        statusCode: response.statusCode,
        statusText: response.reasonPhrase,
      );
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error getRecent6Products: $e');
      }
      return Response(
        statusCode: 500,
        statusText: 'Error: ${e.toString()}',
      );
    }
  }

  /// Récupère 6 produits favoris basés sur les préférences utilisateur
  Future<Response> getFavorite6Products({int? userId}) async {
    try {
      final token = _tempStorage.getAuthToken();

      // Construire l'URL avec le paramètre user_id si fourni
      String url = ApiConstants.favorite6Products;
      if (userId != null) {
        url += '?user_id=$userId';
      }

      final response = await http.get(
        Uri.parse(url),
        headers: {
          'Authorization': token != null ? 'Bearer $token' : '',
          'Accept': 'application/json',
        },
      );

      if (kDebugMode) {
        print('📥 Favorite 6 Products Response: ${response.statusCode}');
      }

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final List<dynamic> productsData = data['products'] ?? [];

        return Response(
          statusCode: response.statusCode,
          body: {
            'products': productsData.map((p) => Product.fromJson(p)).toList(),
            'count': data['count'] ?? productsData.length,
            'based_on_preferences': data['based_on_preferences'] ?? false,
          },
        );
      }

      return Response(
        statusCode: response.statusCode,
        statusText: response.reasonPhrase,
      );
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error getFavorite6Products: $e');
      }
      return Response(
        statusCode: 500,
        statusText: 'Error: ${e.toString()}',
      );
    }
  }

  /// Récupère 6 produits premium
  Future<Response> getPremium6Products() async {
    try {
      final token = _tempStorage.getAuthToken();
      final response = await http.get(
        Uri.parse(ApiConstants.premium6Products),
        headers: {
          'Authorization': token != null ? 'Bearer $token' : '',
          'Accept': 'application/json',
        },
      );

      if (kDebugMode) {
        print('📥 Premium 6 Products Response: ${response.statusCode}');
      }

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final List<dynamic> productsData = data['products'] ?? [];

        return Response(
          statusCode: response.statusCode,
          body: {
            'products': productsData.map((p) => Product.fromJson(p)).toList(),
            'count': data['count'] ?? productsData.length,
          },
        );
      }

      return Response(
        statusCode: response.statusCode,
        statusText: response.reasonPhrase,
      );
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error getPremium6Products: $e');
      }
      return Response(
        statusCode: 500,
        statusText: 'Error: ${e.toString()}',
      );
    }
  }

  /// Récupère 6 produits à proximité
  Future<Response> getNearby6Products({
    required double latitude,
    required double longitude,
  }) async {
    try {
      final token = _tempStorage.getAuthToken();
      final url =
          '${ApiConstants.nearby6Products}?latitude=$latitude&longitude=$longitude';

      final response = await http.get(
        Uri.parse(url),
        headers: {
          'Authorization': token != null ? 'Bearer $token' : '',
          'Accept': 'application/json',
        },
      );

      if (kDebugMode) {
        print('📥 Nearby 6 Products Response: ${response.statusCode}');
      }

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final List<dynamic> productsData = data['products'] ?? [];

        // Les produits nearby incluent distance_meters et distance_km
        return Response(
          statusCode: response.statusCode,
          body: {
            'products': productsData.map((p) => Product.fromJson(p)).toList(),
            'count': data['count'] ?? productsData.length,
            'user_location': data['user_location'],
          },
        );
      }

      return Response(
        statusCode: response.statusCode,
        statusText: response.reasonPhrase,
      );
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error getNearby6Products: $e');
      }
      return Response(
        statusCode: 500,
        statusText: 'Error: ${e.toString()}',
      );
    }
  }

  // ==================== ENDPOINTS PAGINÉS ====================

  /// Récupère tous les produits récents avec pagination
  Future<Response> getRecentProductsPaginated({
    int page = 1,
    int pageSize = 20,
  }) async {
    try {
      final token = _tempStorage.getAuthToken();
      final url =
          '${ApiConstants.recentProductsPaginated}?page=$page&page_size=$pageSize';

      final response = await http.get(
        Uri.parse(url),
        headers: {
          'Authorization': token != null ? 'Bearer $token' : '',
          'Accept': 'application/json',
        },
      );

      if (kDebugMode) {
        print('📥 Recent Products Paginated Response: ${response.statusCode}');
      }

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return Response(
          statusCode: response.statusCode,
          body: _parsePaginatedResponse(data),
        );
      }

      return Response(
        statusCode: response.statusCode,
        statusText: response.reasonPhrase,
      );
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error getRecentProductsPaginated: $e');
      }
      return Response(
        statusCode: 500,
        statusText: 'Error: ${e.toString()}',
      );
    }
  }

  /// Récupère les produits favoris avec pagination
  Future<Response> getFavoriteProductsPaginated({
    int? userId,
    int page = 1,
    int pageSize = 20,
  }) async {
    try {
      final token = _tempStorage.getAuthToken();
      String url =
          '${ApiConstants.favoriteProductsPaginated}?page=$page&page_size=$pageSize';
      if (userId != null) {
        url += '&user_id=$userId';
      }

      final response = await http.get(
        Uri.parse(url),
        headers: {
          'Authorization': token != null ? 'Bearer $token' : '',
          'Accept': 'application/json',
        },
      );

      if (kDebugMode) {
        print(
            '📥 Favorite Products Paginated Response: ${response.statusCode}');
      }

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return Response(
          statusCode: response.statusCode,
          body: _parsePaginatedResponse(data),
        );
      }

      return Response(
        statusCode: response.statusCode,
        statusText: response.reasonPhrase,
      );
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error getFavoriteProductsPaginated: $e');
      }
      return Response(
        statusCode: 500,
        statusText: 'Error: ${e.toString()}',
      );
    }
  }

  /// Récupère les produits premium avec pagination
  Future<Response> getPremiumProductsPaginated({
    int page = 1,
    int pageSize = 20,
  }) async {
    try {
      final token = _tempStorage.getAuthToken();
      final url =
          '${ApiConstants.premiumProductsPaginated}?page=$page&page_size=$pageSize';

      final response = await http.get(
        Uri.parse(url),
        headers: {
          'Authorization': token != null ? 'Bearer $token' : '',
          'Accept': 'application/json',
        },
      );

      if (kDebugMode) {
        print('📥 Premium Products Paginated Response: ${response.statusCode}');
      }

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return Response(
          statusCode: response.statusCode,
          body: _parsePaginatedResponse(data),
        );
      }

      return Response(
        statusCode: response.statusCode,
        statusText: response.reasonPhrase,
      );
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error getPremiumProductsPaginated: $e');
      }
      return Response(
        statusCode: 500,
        statusText: 'Error: ${e.toString()}',
      );
    }
  }

  /// Récupère les produits à proximité avec pagination
  Future<Response> getNearbyProductsPaginated({
    required double latitude,
    required double longitude,
    int page = 1,
    int pageSize = 20,
  }) async {
    try {
      final token = _tempStorage.getAuthToken();
      final url =
          '${ApiConstants.nearbyProductsPaginated}?latitude=$latitude&longitude=$longitude&page=$page&page_size=$pageSize';

      final response = await http.get(
        Uri.parse(url),
        headers: {
          'Authorization': token != null ? 'Bearer $token' : '',
          'Accept': 'application/json',
        },
      );

      if (kDebugMode) {
        print('📥 Nearby Products Paginated Response: ${response.statusCode}');
      }

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return Response(
          statusCode: response.statusCode,
          body: _parsePaginatedResponse(data),
        );
      }

      return Response(
        statusCode: response.statusCode,
        statusText: response.reasonPhrase,
      );
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error getNearbyProductsPaginated: $e');
      }
      return Response(
        statusCode: 500,
        statusText: 'Error: ${e.toString()}',
      );
    }
  }

  // ==================== ENDPOINTS PAR CATÉGORIE (6 PRODUITS) ====================

  /// Récupère 6 produits récents d'une catégorie
  Future<Response> getRecent6ByCategory(int categoryId) async {
    try {
      final token = _tempStorage.getAuthToken();
      final url = ApiConstants.recent6ByCategory
          .replaceAll('{id}', categoryId.toString());

      final response = await http.get(
        Uri.parse(url),
        headers: {
          'Authorization': token != null ? 'Bearer $token' : '',
          'Accept': 'application/json',
        },
      );

      if (kDebugMode) {
        print('📥 Recent 6 By Category Response: ${response.statusCode}');
      }

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return Response(
          statusCode: response.statusCode,
          body: _parseCategoryResponse(data),
        );
      }

      return Response(
        statusCode: response.statusCode,
        statusText: response.reasonPhrase,
      );
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error getRecent6ByCategory: $e');
      }
      return Response(
        statusCode: 500,
        statusText: 'Error: ${e.toString()}',
      );
    }
  }

  /// Récupère 6 produits favoris d'une catégorie
  Future<Response> getFavorite6ByCategory(int categoryId, {int? userId}) async {
    try {
      final token = _tempStorage.getAuthToken();
      String url = ApiConstants.favorite6ByCategory
          .replaceAll('{id}', categoryId.toString());
      if (userId != null) {
        url += '?user_id=$userId';
      }

      final response = await http.get(
        Uri.parse(url),
        headers: {
          'Authorization': token != null ? 'Bearer $token' : '',
          'Accept': 'application/json',
        },
      );

      if (kDebugMode) {
        print('📥 Favorite 6 By Category Response: ${response.statusCode}');
      }

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return Response(
          statusCode: response.statusCode,
          body: _parseCategoryResponse(data),
        );
      }

      return Response(
        statusCode: response.statusCode,
        statusText: response.reasonPhrase,
      );
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error getFavorite6ByCategory: $e');
      }
      return Response(
        statusCode: 500,
        statusText: 'Error: ${e.toString()}',
      );
    }
  }

  /// Récupère 6 produits premium d'une catégorie
  Future<Response> getPremium6ByCategory(int categoryId) async {
    try {
      final token = _tempStorage.getAuthToken();
      final url = ApiConstants.premium6ByCategory
          .replaceAll('{id}', categoryId.toString());

      final response = await http.get(
        Uri.parse(url),
        headers: {
          'Authorization': token != null ? 'Bearer $token' : '',
          'Accept': 'application/json',
        },
      );

      if (kDebugMode) {
        print('📥 Premium 6 By Category Response: ${response.statusCode}');
      }

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return Response(
          statusCode: response.statusCode,
          body: _parseCategoryResponse(data),
        );
      }

      return Response(
        statusCode: response.statusCode,
        statusText: response.reasonPhrase,
      );
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error getPremium6ByCategory: $e');
      }
      return Response(
        statusCode: 500,
        statusText: 'Error: ${e.toString()}',
      );
    }
  }

  /// Récupère 6 produits à proximité d'une catégorie
  Future<Response> getNearby6ByCategory(
    int categoryId, {
    required double latitude,
    required double longitude,
  }) async {
    try {
      final token = _tempStorage.getAuthToken();
      final url =
          '${ApiConstants.nearby6ByCategory.replaceAll('{id}', categoryId.toString())}?latitude=$latitude&longitude=$longitude';

      final response = await http.get(
        Uri.parse(url),
        headers: {
          'Authorization': token != null ? 'Bearer $token' : '',
          'Accept': 'application/json',
        },
      );

      if (kDebugMode) {
        print('📥 Nearby 6 By Category Response: ${response.statusCode}');
      }

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return Response(
          statusCode: response.statusCode,
          body: _parseCategoryResponse(data),
        );
      }

      return Response(
        statusCode: response.statusCode,
        statusText: response.reasonPhrase,
      );
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error getNearby6ByCategory: $e');
      }
      return Response(
        statusCode: 500,
        statusText: 'Error: ${e.toString()}',
      );
    }
  }

  // ==================== ENDPOINTS EXPLORER ====================

  /// Récupère tous les produits avec pagination
  Future<Response> getAllProductsPaginated({
    int page = 1,
    int pageSize = 20,
  }) async {
    try {
      final token = _tempStorage.getAuthToken();
      final url =
          '${ApiConstants.allProductsPaginated}?page=$page&page_size=$pageSize';

      final response = await http.get(
        Uri.parse(url),
        headers: {
          'Authorization': token != null ? 'Bearer $token' : '',
          'Accept': 'application/json',
        },
      );

      if (kDebugMode) {
        print('📥 All Products Paginated Response: ${response.statusCode}');
      }

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return Response(
          statusCode: response.statusCode,
          body: _parsePaginatedResponse(data),
        );
      }

      return Response(
        statusCode: response.statusCode,
        statusText: response.reasonPhrase,
      );
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error getAllProductsPaginated: $e');
      }
      return Response(
        statusCode: 500,
        statusText: 'Error: ${e.toString()}',
      );
    }
  }

  /// Récupère les produits d'une catégorie avec pagination
  Future<Response> getProductsByCategoryPaginated(
    int categoryId, {
    int page = 1,
    int pageSize = 20,
  }) async {
    try {
      final token = _tempStorage.getAuthToken();
      final url =
          '${ApiConstants.productsByCategoryPaginated.replaceAll('{id}', categoryId.toString())}?page=$page&page_size=$pageSize';

      final response = await http.get(
        Uri.parse(url),
        headers: {
          'Authorization': token != null ? 'Bearer $token' : '',
          'Accept': 'application/json',
        },
      );

      if (kDebugMode) {
        print(
            '📥 Products By Category Paginated Response: ${response.statusCode}');
      }

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return Response(
          statusCode: response.statusCode,
          body: _parseCategoryPaginatedResponse(data),
        );
      }

      return Response(
        statusCode: response.statusCode,
        statusText: response.reasonPhrase,
      );
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error getProductsByCategoryPaginated: $e');
      }
      return Response(
        statusCode: 500,
        statusText: 'Error: ${e.toString()}',
      );
    }
  }

  // ==================== HELPER METHODS ====================

  /// Parse la réponse paginée standard
  PaginatedResponse _parsePaginatedResponse(Map<String, dynamic> data) {
    final List<dynamic> productsData = data['products'] ?? [];
    final pagination = data['pagination'] ?? {};

    return PaginatedResponse(
      products: productsData.map<Product>((p) => Product.fromJson(p)).toList(),
      page: pagination['page'] ?? 1,
      pageSize: pagination['page_size'] ?? 20,
      totalProducts: pagination['total_products'] ?? 0,
      totalPages: pagination['total_pages'] ?? 1,
      hasNext: pagination['has_next'] ?? false,
      hasPrevious: pagination['has_previous'] ?? false,
      basedOnPreferences: data['based_on_preferences'],
    );
  }

  /// Parse la réponse des endpoints par catégorie (6 produits)
  Map<String, dynamic> _parseCategoryResponse(Map<String, dynamic> data) {
    final List<dynamic> productsData = data['products'] ?? [];

    return {
      'main_category': data['main_category'],
      'products':
          productsData.map<Product>((p) => Product.fromJson(p)).toList(),
      'count': data['count'] ?? productsData.length,
      'user_location': data['user_location'], // Pour nearby
      'based_on_preferences': data['based_on_preferences'], // Pour favorites
    };
  }

  /// Parse la réponse des endpoints par catégorie paginés
  Map<String, dynamic> _parseCategoryPaginatedResponse(
      Map<String, dynamic> data) {
    final List<dynamic> productsData = data['products'] ?? [];
    final pagination = data['pagination'] ?? {};

    return {
      'main_category': data['main_category'],
      'products':
          productsData.map<Product>((p) => Product.fromJson(p)).toList(),
      'pagination': PaginatedResponse(
        products: [], // Déjà inclus dans products
        page: pagination['page'] ?? 1,
        pageSize: pagination['page_size'] ?? 20,
        totalProducts: pagination['total_products'] ?? 0,
        totalPages: pagination['total_pages'] ?? 1,
        hasNext: pagination['has_next'] ?? false,
        hasPrevious: pagination['has_previous'] ?? false,
      ),
    };
  }
}
