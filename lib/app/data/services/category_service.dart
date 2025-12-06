import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:eachat/app/data/provider/category_provider.dart';
import 'package:eachat/app/data/storage/temp_storage_service.dart';
import '../models/ngoma_category.dart' as cat;
import '../models/ngoma_subcategory.dart' as sub;

class CategoryService extends GetxService {
  final _categoryProvider = Get.find<CategoryProvider>();
  final _tempStorage = Get.find<TempStorageService>();

  final RxList<cat.Category> userCategories = <cat.Category>[].obs;
  final RxList<cat.Category> allCategories = <cat.Category>[].obs;
  final RxList<sub.Subcategory> allSubcategories = <sub.Subcategory>[].obs;

  Future<List<cat.Category>> getUserCategories() async {
    final List<cat.Category>? savedCategories =
        _tempStorage.getUserCategories();

    if (savedCategories != null) {
      userCategories.value = savedCategories;
    }

    return userCategories;
  }

  Future<Map<String, dynamic>> getCategoriesHierarchy() async {
    try {
      final response = await _categoryProvider.getCategoriesHierarchy();

      if (response.statusCode == 200 && response.body != null) {
        final Map<String, dynamic> data = response.body as Map<String, dynamic>;

        if (data.containsKey('categories')) {
          final List<dynamic> categoriesData = data['categories'];
          final List<cat.Category> categories = [];
          final List<sub.Subcategory> subcategories = [];

          for (var categoryData in categoriesData) {
            final category = cat.Category.fromHierarchyJson(categoryData);
            categories.add(category);
            subcategories.addAll(category.subcategories);
          }

          allCategories.value = categories;
          allSubcategories.value = subcategories;

          if (kDebugMode) {
            print(
                '✅ ${categories.length} catégories principales chargées avec hiérarchie');
            print('✅ ${subcategories.length} sous-catégories extraites');
          }

          return {'categories': categories, 'subcategories': subcategories};
        }
      }

      return {
        'categories': <cat.Category>[],
        'subcategories': <sub.Subcategory>[]
      };
    } catch (e) {
      if (kDebugMode) {
        print(
            '❌ Erreur lors de la récupération de la hiérarchie des catégories: $e');
      }
      return {
        'categories': <cat.Category>[],
        'subcategories': <sub.Subcategory>[]
      };
    }
  }

  Future<Map<String, dynamic>> getAllCategoriesAndSubcategories() async {
    try {
      return await getCategoriesHierarchy();
    } catch (e) {
      if (kDebugMode) {
        print(
            '❌ Erreur lors de la récupération des catégories et sous-catégories: $e');
      }
      return {
        'categories': <cat.Category>[],
        'subcategories': <sub.Subcategory>[]
      };
    }
  }

  Future<List<cat.Category>> getAllCategories() async {
    try {
      final result = await getCategoriesHierarchy();
      final categories = result['categories'] as List<cat.Category>;

      if (kDebugMode) {
        print(
            '🔍 getAllCategories() appelé, récupération de ${categories.length} catégories');
      }

      return categories;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur dans getAllCategories(): $e');
      }
      return [];
    }
  }

  Future<void> addUserCategory(cat.Category category) async {
    if (!userCategories.any((c) => c.id == category.id)) {
      userCategories.add(category);
      await _saveUserCategories();
    }
  }

  Future<void> removeUserCategory(cat.Category category) async {
    try {
      userCategories.removeWhere((c) => c.id == category.id);
      await _saveUserCategories();
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors de la suppression de la catégorie: $e');
      }
      rethrow;
    }
  }

  Future<void> _saveUserCategories() async {
    await _tempStorage.saveUserCategories(userCategories);
  }

  List<sub.Subcategory> getSubcategoriesForCategory(int categoryId) {
    final category = allCategories.firstWhere((cat) => cat.id == categoryId,
        orElse: () => cat.Category(id: 0, name: ''));

    if (category.id != 0 && category.subcategories.isNotEmpty) {
      return category.subcategories;
    }

    return allSubcategories.where((sub) => sub.parentId == categoryId).toList();
  }

  Future<void> reloadCategories() async {
    if (kDebugMode) {
      print('🔄 CategoryService: Rechargement forcé des catégories');
    }

    allCategories.clear();
    allSubcategories.clear();

    await getCategoriesHierarchy();
  }
}
