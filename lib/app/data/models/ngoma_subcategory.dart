import 'package:flutter/foundation.dart';
import 'package:eachat/app/utils/string_utils.dart';
import 'ngoma_category.dart' as cat;

class Subcategory {
  final int id;
  final String name;
  final String? translatedName;
  final String logo;
  final bool active;
  final int parentId;
  final bool is_product_category;
  final Map<String, String>? translations;

  cat.Category? _parentCategory;

  cat.Category? get category => _parentCategory;

  Subcategory({
    required this.id,
    required this.name,
    this.translatedName,
    this.logo = '',
    this.active = true,
    required this.parentId,
    this.is_product_category = false,
    cat.Category? parentCategory,
    this.translations,
  }) : _parentCategory = parentCategory;

  factory Subcategory.fromJson(Map<String, dynamic> json) {
    final Map<String, dynamic> jsonCopy = Map<String, dynamic>.from(json);

    if (kDebugMode) {
      print(
          "📌 Sous-catégorie détectée: ${jsonCopy['name']} - AVANT nettoyage");
      print("🔍 JSON original: $jsonCopy");
    }

    Map<String, String>? translations;
    if (jsonCopy.containsKey('translations') &&
        jsonCopy['translations'] != null) {
      translations = Map<String, String>.from(jsonCopy['translations']);
    }

    if (kDebugMode) {
      print("🔍 JSON après extraction des translations: $jsonCopy");
    }

    int parentCategoryId;
    cat.Category? parentCategory;

    if (jsonCopy.containsKey('parent_id')) {
      parentCategoryId = jsonCopy['parent_id'];
    } else if (jsonCopy.containsKey('category_id')) {
      parentCategoryId = jsonCopy['category_id'];
    } else if (jsonCopy.containsKey('category') &&
        jsonCopy['category'] != null) {
      final categoryData = jsonCopy['category'];
      parentCategoryId = categoryData['id'];

      parentCategory = cat.Category(
          id: categoryData['id'],
          name: _safeDecodeString(categoryData['name']),
          logo: categoryData['logo'] ?? '',
          active: categoryData['active'] ?? true);
    } else {
      if (kDebugMode) {
        print(
            "⚠️ Aucun parent trouvé pour la sous-catégorie ${jsonCopy['name']}");
      }
      parentCategoryId = 0;
    }

    return Subcategory(
      id: jsonCopy['id'],
      name: _safeDecodeString(jsonCopy['name']),
      translatedName: jsonCopy['translated_name'] != null
          ? _safeDecodeString(jsonCopy['translated_name'])
          : null,
      logo: jsonCopy['logo'] ?? '',
      active: jsonCopy['active'] ?? true,
      parentId: parentCategoryId,
      is_product_category: jsonCopy['is_product_category'] ?? false,
      parentCategory: parentCategory,
      translations: translations,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'translated_name': translatedName,
      'logo': logo,
      'active': active,
      'parent_id': parentId,
      'is_product_category': is_product_category,
      'translations': translations,
    };
  }

  set category(cat.Category? value) {
    _parentCategory = value;
  }

  int get categoryId => parentId;

  String get categoryName => category?.displayName ?? "Catégorie $parentId";

  String get displayName {
    return translatedName ?? name;
  }

  static String _safeDecodeString(dynamic value) {
    try {
      if (kDebugMode) {
        print(
            '🔍 Subcategory _safeDecodeString called with: $value (type: ${value.runtimeType})');
      }
      final result = StringUtils.decodeString(value);
      if (kDebugMode) {
        print('✅ Subcategory _safeDecodeString result: $result');
      }
      return result;
    } catch (e, stackTrace) {
      if (kDebugMode) {
        print('❌ Subcategory _safeDecodeString error: $e');
        print('📍 Value causing error: $value (type: ${value.runtimeType})');
        print('📍 Stack trace: $stackTrace');
      }
      return value?.toString() ?? '';
    }
  }
}
