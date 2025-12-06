import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:eachat/app/data/storage/temp_storage_service.dart';
import 'package:eachat/app/data/core/api_constants.dart';

class UserPreferenceService extends GetxService {
  final Dio _dio = Dio();
  final TempStorageService _tempStorage = Get.find();

  /// Récupère les préférences utilisateur depuis le serveur avec fallback local
  Future<Map<String, dynamic>> getUserPreferences() async {
    try {
      if (!_tempStorage.isUserLoggedIn()) {
        if (kDebugMode) {
          print(
              '⚠️ UserPreferenceService: User not logged in, using local data');
        }
        return _getLocalPreferencesAsServerFormat();
      }

      final token = _tempStorage.getAuthToken();
      if (kDebugMode) {
        print('🔍 UserPreferenceService: Fetching from server...');
      }

      final response = await _dio.get(
        ApiConstants.userPreferences,
        options: Options(
          headers: {
            'Authorization': token ?? '',
            'Accept': 'application/json',
            'Content-Type': 'application/json',
          },
          sendTimeout: Duration(milliseconds: 10000), // 10 secondes
          receiveTimeout: Duration(milliseconds: 10000),
        ),
      );

      if (kDebugMode) {
        print(
            '📥 UserPreferenceService: Response status: ${response.statusCode}');
      }

      if (response.statusCode == 200) {
        final data = response.data ?? {};

        if (kDebugMode) {
          print('✅ UserPreferenceService: Preferences fetched from server');
          print('📊 Server data structure: ${data.keys.toList()}');
        }

        return data;
      } else {
        throw Exception('Server returned ${response.statusCode}');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ UserPreferenceService: Error fetching from server: $e');
        print('🔄 UserPreferenceService: Falling back to local storage');
      }

      // Fallback vers les données locales
      return _getLocalPreferencesAsServerFormat();
    }
  }

  /// Convertit les données locales au format serveur pour compatibilité
  Map<String, dynamic> _getLocalPreferencesAsServerFormat() {
    try {
      final localCategories = _tempStorage.getUserCategories() ?? [];
      final localSubcategories = _tempStorage.getUserSubcategories() ?? [];

      if (kDebugMode) {
        print(
            '📱 UserPreferenceService: Converting local data to server format');
        print('   - ${localCategories.length} categories');
        print('   - ${localSubcategories.length} subcategories');
      }

      return {
        'categories': localCategories.map((cat) => cat.toJson()).toList(),
        'subcategories':
            localSubcategories.map((subcat) => subcat.toJson()).toList(),
      };
    } catch (e) {
      if (kDebugMode) {
        print('❌ UserPreferenceService: Error converting local data: $e');
      }
      return {
        'categories': [],
        'subcategories': [],
      };
    }
  }

  /// Met à jour les préférences utilisateur avec gestion d'erreur améliorée
  Future<Map<String, dynamic>> updateUserPreferences(
      Map<int, Set<int>> selectedSubcategoriesMap) async {
    try {
      if (!_tempStorage.isUserLoggedIn()) {
        if (kDebugMode) {
          print(
              '⚠️ UserPreferenceService: User not logged in, cannot update server');
        }
        throw Exception('User not authenticated');
      }

      // Convertir au format attendu par le serveur
      final Map<String, List<int>> formattedMap = {};
      selectedSubcategoriesMap.forEach((categoryId, subcategoryIds) {
        if (subcategoryIds.isNotEmpty) {
          // Seulement les catégories avec des sous-catégories sélectionnées
          formattedMap[categoryId.toString()] = subcategoryIds.toList();
        }
      });

      if (kDebugMode) {
        print('🔄 UserPreferenceService: Updating server preferences...');
        print('📊 Formatted data: $formattedMap');
      }

      final token = _tempStorage.getAuthToken();
      final response = await _dio.post(
        ApiConstants.userPreferences,
        data: {
          'selected_subcategories_map': formattedMap,
        },
        options: Options(
          headers: {
            'Authorization': token ?? '',
            'Accept': 'application/json',
            'Content-Type': 'application/json',
          },
          sendTimeout:
              Duration(milliseconds: 15000), // 15 secondes pour la sauvegarde
          receiveTimeout: Duration(milliseconds: 15000),
        ),
      );

      if (response.statusCode == 200) {
        if (kDebugMode) {
          print(
              '✅ UserPreferenceService: Preferences updated on server successfully');
        }
        return response.data ?? {};
      } else {
        throw Exception(
            'Server returned ${response.statusCode}: ${response.statusMessage}');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ UserPreferenceService: Error updating server preferences: $e');
      }
      rethrow; // Rethrow pour que l'appelant puisse gérer l'erreur
    }
  }

  /// Ajoute une catégorie aux préférences avec gestion d'erreur
  Future<Map<String, dynamic>> addCategoryPreference(int categoryId) async {
    try {
      if (!_tempStorage.isUserLoggedIn()) {
        throw Exception('User not authenticated');
      }

      final token = _tempStorage.getAuthToken();
      if (kDebugMode) {
        print(
            '➕ UserPreferenceService: Adding category $categoryId to server...');
      }

      final response = await _dio.post(
        '${ApiConstants.userPreferences}category/$categoryId/add/',
        options: Options(
          headers: {
            'Authorization': token ?? '',
            'Accept': 'application/json',
          },
          sendTimeout: Duration(milliseconds: 10000),
          receiveTimeout: Duration(milliseconds: 10000),
        ),
      );

      if (response.statusCode == 200) {
        if (kDebugMode) {
          print(
              '✅ UserPreferenceService: Category $categoryId added to server');
        }
        return response.data ?? {};
      } else {
        throw Exception(
            'Failed to add category preference: ${response.statusCode}');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ UserPreferenceService: Error adding category preference: $e');
      }
      rethrow;
    }
  }

  /// Supprime une catégorie des préférences avec gestion d'erreur améliorée
  Future<Map<String, dynamic>> removeCategoryPreference(int categoryId) async {
    try {
      if (!_tempStorage.isUserLoggedIn()) {
        throw Exception('User not authenticated');
      }

      final token = _tempStorage.getAuthToken();
      if (kDebugMode) {
        print(
            '🗑️ UserPreferenceService: Removing category $categoryId from server...');
      }

      final response = await _dio.delete(
        '${ApiConstants.userPreferences}category/$categoryId/remove/',
        options: Options(
          headers: {
            'Authorization': token ?? '',
            'Accept': 'application/json',
            'Content-Type': 'application/json',
          },
          sendTimeout: Duration(milliseconds: 10000),
          receiveTimeout: Duration(milliseconds: 10000),
        ),
      );

      if (kDebugMode) {
        print(
            '📥 UserPreferenceService: Remove response status: ${response.statusCode}');
      }

      if (response.statusCode == 200) {
        if (kDebugMode) {
          print(
              '✅ UserPreferenceService: Category $categoryId removed from server');
        }
        return response.data ?? {};
      } else {
        throw Exception(
            'Failed to remove category preference: ${response.statusCode}');
      }
    } catch (e) {
      if (kDebugMode) {
        print(
            '❌ UserPreferenceService: Error removing category preference: $e');
      }
      rethrow;
    }
  }

  /// Ajoute une sous-catégorie aux préférences
  Future<Map<String, dynamic>> addSubcategoryPreference(
      int subcategoryId) async {
    try {
      if (!_tempStorage.isUserLoggedIn()) {
        throw Exception('User not authenticated');
      }

      final token = _tempStorage.getAuthToken();
      final response = await _dio.post(
        '${ApiConstants.userPreferences}subcategory/$subcategoryId/add/',
        options: Options(
          headers: {
            'Authorization': token ?? '',
            'Accept': 'application/json',
          },
        ),
      );

      if (response.statusCode == 200) {
        return response.data ?? {};
      } else {
        throw Exception('Failed to add subcategory preference');
      }
    } catch (e) {
      if (kDebugMode) {
        print(
            '❌ UserPreferenceService: Error adding subcategory preference: $e');
      }
      rethrow;
    }
  }

  /// Supprime une sous-catégorie des préférences
  Future<Map<String, dynamic>> removeSubcategoryPreference(
      int subcategoryId) async {
    try {
      if (!_tempStorage.isUserLoggedIn()) {
        throw Exception('User not authenticated');
      }

      final token = _tempStorage.getAuthToken();
      final response = await _dio.delete(
        '${ApiConstants.userPreferences}subcategory/$subcategoryId/remove/',
        options: Options(
          headers: {
            'Authorization': token ?? '',
            'Accept': 'application/json',
          },
        ),
      );

      if (response.statusCode == 200) {
        return response.data ?? {};
      } else {
        throw Exception('Failed to remove subcategory preference');
      }
    } catch (e) {
      if (kDebugMode) {
        print(
            '❌ UserPreferenceService: Error removing subcategory preference: $e');
      }
      rethrow;
    }
  }

  /// Récupère un résumé des préférences
  Future<Map<String, dynamic>> getPreferencesSummary() async {
    try {
      if (!_tempStorage.isUserLoggedIn()) {
        throw Exception('User not authenticated');
      }

      final token = _tempStorage.getAuthToken();
      final response = await _dio.get(
        '${ApiConstants.userPreferences}summary/',
        options: Options(
          headers: {
            'Authorization': token ?? '',
            'Accept': 'application/json',
          },
        ),
      );

      if (response.statusCode == 200) {
        return response.data ?? {};
      } else {
        throw Exception('Failed to get preferences summary');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ UserPreferenceService: Error getting preferences summary: $e');
      }
      rethrow;
    }
  }

  /// Efface toutes les préférences utilisateur
  Future<Map<String, dynamic>> clearAllPreferences() async {
    try {
      if (!_tempStorage.isUserLoggedIn()) {
        throw Exception('User not authenticated');
      }

      final token = _tempStorage.getAuthToken();
      final response = await _dio.delete(
        ApiConstants.userPreferences,
        options: Options(
          headers: {
            'Authorization': token ?? '',
            'Accept': 'application/json',
          },
        ),
      );

      if (response.statusCode == 200) {
        return response.data ?? {};
      } else {
        throw Exception('Failed to clear preferences');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ UserPreferenceService: Error clearing preferences: $e');
      }
      rethrow;
    }
  }

  /// Parse les données de préférences depuis la réponse serveur avec gestion d'erreur améliorée
  Map<int, Set<int>> parsePreferencesData(Map<String, dynamic> data) {
    final Map<int, Set<int>> result = {};

    try {
      if (kDebugMode) {
        print('🔍 UserPreferenceService: Parsing preferences data...');
        print('📊 Input data keys: ${data.keys.toList()}');
      }

      // Gestion des différents formats de réponse
      dynamic subcategoriesData;

      if (data.containsKey('subcategories')) {
        subcategoriesData = data['subcategories'];
      } else if (data.containsKey('data') && data['data'] is Map) {
        final nestedData = data['data'] as Map<String, dynamic>;
        subcategoriesData = nestedData['subcategories'];
      }

      if (subcategoriesData != null && subcategoriesData is List) {
        if (kDebugMode) {
          print(
              '🔍 UserPreferenceService: Found ${subcategoriesData.length} subcategories');
        }

        for (var subcat in subcategoriesData) {
          if (subcat is Map<String, dynamic>) {
            try {
              final parentId = subcat['parent_id'] as int;
              final subcatId = subcat['id'] as int;

              if (!result.containsKey(parentId)) {
                result[parentId] = <int>{};
              }
              result[parentId]!.add(subcatId);

              if (kDebugMode && result[parentId]!.length <= 3) {
                // Log seulement les premiers pour éviter le spam
                print('   ✓ Subcategory $subcatId → Category $parentId');
              }
            } catch (e) {
              if (kDebugMode) {
                print(
                    '⚠️ UserPreferenceService: Error parsing subcategory $subcat: $e');
              }
            }
          }
        }
      } else {
        if (kDebugMode) {
          print('⚠️ UserPreferenceService: No valid subcategories data found');
        }
      }

      if (kDebugMode) {
        print(
            '✅ UserPreferenceService: Parsed ${result.length} categories with preferences');
        result.forEach((catId, subcatIds) {
          print('   Category $catId: ${subcatIds.length} subcategories');
        });
      }

      return result;
    } catch (e) {
      if (kDebugMode) {
        print('❌ UserPreferenceService: Error parsing preferences data: $e');
        print('❌ Data structure received: $data');
      }
      return {};
    }
  }
}
