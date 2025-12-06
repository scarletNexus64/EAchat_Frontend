import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../core/api_constants.dart';
import '../storage/temp_storage_service.dart';
import '../models/ngoma_subcategory.dart' as sub;
import '../services/localization_service.dart';

class CategoryProvider extends GetxService {
  final _tempStorage = Get.find<TempStorageService>();
  final _localizationService = Get.find<LocalizationService>();

  Future<Response<Map<String, dynamic>>> getCategoriesHierarchy() async {
    try {
      final token = _tempStorage.getAuthToken();
      final currentLang = _localizationService.currentLocaleCode;
      
      final response = await http.get(
        Uri.parse(ApiConstants.categoriesHierarchyWithLang(currentLang)),
        headers: {
          'Authorization': token ?? '',
          'Accept': 'application/json',
        },
      ).timeout(const Duration(seconds: 10));

      if (kDebugMode) {
        print('📥 Réponse brute API hiérarchie catégories: ${response.body}');
      }

      var decodedBody = json.decode(response.body);

      if (kDebugMode) {
        print(
            "📥 Réponse complète API hiérarchie catégories: ${jsonEncode(decodedBody)}");
      }

      if (decodedBody is Map<String, dynamic>) {
        return Response(
          statusCode: response.statusCode,
          body: decodedBody,
        );
      }

      return Response(
        statusCode: response.statusCode,
        body: {'error': 'Format de réponse invalide'},
      );
    } catch (e) {
      if (kDebugMode) {
        print(
            '❌ Erreur lors de la récupération de la hiérarchie des catégories: $e');
      }
      return Response(
        statusCode: 500,
        statusText: 'Erreur: ${e.toString()}',
      );
    }
  }

  /// Méthode de compatibilité avec l'ancien système
  Future<Response<Map<String, dynamic>>> getAllCategories() async {
    try {
      final hierarchyResponse = await getCategoriesHierarchy();

      if (hierarchyResponse.statusCode == 200) {
        final hierarchy = hierarchyResponse.body!;

        if (hierarchy.containsKey('categories')) {
          final List<dynamic> categoriesData = hierarchy['categories'];
          final List<sub.Subcategory> allSubcategories = [];
          for (var categoryData in categoriesData) {
            if (categoryData.containsKey('subcategories')) {
              for (var subcategoryData in categoryData['subcategories']) {
                subcategoryData['parent_id'] = categoryData['id'];
                final subcategory = sub.Subcategory.fromJson(subcategoryData);
                allSubcategories.add(subcategory);
              }
            }
          }
          final response = {
            'categories': categoriesData,
            'subcategories': allSubcategories.map((s) => s.toJson()).toList(),
          };

          return Response(
            statusCode: 200,
            body: response,
          );
        }
      }
      return hierarchyResponse;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors de la récupération des catégories: $e');
      }
      return Response(
        statusCode: 500,
        statusText: 'Erreur: ${e.toString()}',
      );
    }
  }

  Future<Response> getProducts() async {
    try {
      final token = _tempStorage.getAuthToken();
      final response = await http.get(
        Uri.parse(ApiConstants.allProducts),
        headers: {
          'Authorization': token ?? '',
          'Accept': 'application/json',
        },
      );

      final decodedBody = json.decode(response.body);

      if (decodedBody is Map<String, dynamic> &&
          decodedBody.containsKey('products')) {
        return Response(
          statusCode: response.statusCode,
          body: decodedBody['products'],
        );
      } else if (decodedBody is List) {
        return Response(
          statusCode: response.statusCode,
          body: decodedBody,
        );
      }

      return Response(statusCode: response.statusCode, body: []);
    } catch (e) {
      return Response(
        statusCode: 500,
        statusText: 'Erreur: ${e.toString()}',
      );
    }
  }
}
