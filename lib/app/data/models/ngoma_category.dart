import 'package:flutter/foundation.dart';
import 'package:eachat/app/utils/string_utils.dart';
import 'ngoma_subcategory.dart' as sub;

class Category {
  final int id;
  final String name;
  final String? translatedName;
  final String logo;
  final bool active;
  final int priority;
  final List<int> subcategoryIds;
  final Map<String, String>? translations;

  List<sub.Subcategory> _subcategories = [];

  List<sub.Subcategory> get subcategories => _subcategories;

  Category({
    required this.id,
    required this.name,
    this.translatedName,
    this.logo = '',
    this.active = true,
    this.priority = 1,
    this.subcategoryIds = const [],
    List<sub.Subcategory>? subcategories,
    this.translations,
  }) {
    if (subcategories != null) {
      _subcategories = subcategories;
    }
  }

  factory Category.fromHierarchyJson(Map<String, dynamic> json) {
    if (kDebugMode) {
      print(
          '🏗️ Category.fromHierarchyJson pour: ${json['name']} (ID: ${json['id']})');
    }

    List<sub.Subcategory> subcats = [];
    List<int> subcatIds = [];

    if (json.containsKey('subcategories') && json['subcategories'] != null) {
      if (kDebugMode) {
        print(
            '🔍 Traitement de ${(json['subcategories'] as List).length} sous-catégories pour ${json['name']}');
      }

      try {
        subcats = (json['subcategories'] as List).map((subcatJson) {
          if (kDebugMode) {
            print('🔍 Processing subcategory: ${subcatJson['name']}');
            print('🔍 Subcategory JSON: $subcatJson');
          }

          final Map<String, dynamic> subcatJsonCopy =
              Map<String, dynamic>.from(subcatJson);

          if (!subcatJsonCopy.containsKey('parent_id')) {
            subcatJsonCopy['parent_id'] = json['id'];
          }

          if (subcatJson.containsKey('translations')) {
            subcatJsonCopy['translations'] = subcatJson['translations'];
          }

          if (kDebugMode) {
            print('🔍 Subcategory JSON after cleanup: $subcatJsonCopy');
          }

          final subcat = sub.Subcategory.fromJson(subcatJsonCopy);
          subcatIds.add(subcat.id);
          return subcat;
        }).toList();

        if (kDebugMode) {
          print(
              '✅ ${subcats.length} sous-catégories créées pour ${json['name']}');
        }
      } catch (e, stackTrace) {
        if (kDebugMode) {
          print(
              '❌ ERREUR lors de la création des sous-catégories pour ${json['name']}: $e');
          print('📍 Stack trace: $stackTrace');
        }
        rethrow;
      }
    }

    Map<String, String>? translations;
    if (json.containsKey('translations') && json['translations'] != null) {
      translations = Map<String, String>.from(json['translations']);
    }

    return Category(
      id: json['id'],
      name: _safeDecodeString(json['name']),
      translatedName: json['translated_name'] != null
          ? _safeDecodeString(json['translated_name'])
          : null,
      logo: json['logo'] ?? '',
      active: json['active'] ?? true,
      priority: json['priority'] ?? 1,
      subcategoryIds: subcatIds,
      subcategories: subcats,
      translations: translations,
    );
  }

  factory Category.fromJson(Map<String, dynamic> json) {
    final Map<String, dynamic> jsonCopy = Map<String, dynamic>.from(json);

    Map<String, String>? translations;
    if (jsonCopy.containsKey('translations') &&
        jsonCopy['translations'] != null) {
      translations = Map<String, String>.from(jsonCopy['translations']);
    }

    List<int> subcatIds = [];
    List<sub.Subcategory> subcats = [];

    if (jsonCopy.containsKey('subcategories') &&
        jsonCopy['subcategories'] != null) {
      if ((jsonCopy['subcategories'] as List).isNotEmpty) {
        var firstItem = (jsonCopy['subcategories'] as List).first;
        if (firstItem is int) {
          subcatIds = (jsonCopy['subcategories'] as List).cast<int>();
        } else if (firstItem is Map) {
          subcatIds = (jsonCopy['subcategories'] as List)
              .map((subcat) => subcat['id'] as int)
              .toList();

          subcats = (jsonCopy['subcategories'] as List).map((subcatJson) {
            final Map<String, dynamic> subcatJsonCopy =
                Map<String, dynamic>.from(subcatJson);

            if (!subcatJsonCopy.containsKey('parent_id')) {
              subcatJsonCopy['parent_id'] = jsonCopy['id'];
            }

            if (subcatJson.containsKey('translations')) {
              subcatJsonCopy['translations'] = subcatJson['translations'];
            }

            return sub.Subcategory.fromJson(subcatJsonCopy);
          }).toList();
        }
      }
    }

    return Category(
      id: jsonCopy['id'],
      name: _safeDecodeString(jsonCopy['name']),
      translatedName: jsonCopy['translated_name'] != null
          ? _safeDecodeString(jsonCopy['translated_name'])
          : null,
      logo: jsonCopy['logo'] ?? '',
      active: jsonCopy['active'] ?? true,
      priority: jsonCopy['priority'] ?? 1,
      subcategoryIds: subcatIds,
      subcategories: subcats,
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
      'priority': priority,
      'subcategories': subcategoryIds,
      'translations': translations,
    };
  }

  Category copyWith({
    int? id,
    String? name,
    String? translatedName,
    String? logo,
    bool? active,
    int? priority,
    List<int>? subcategoryIds,
    List<sub.Subcategory>? subcategories,
    Map<String, String>? translations,
  }) {
    return Category(
      id: id ?? this.id,
      name: name ?? this.name,
      translatedName: translatedName ?? this.translatedName,
      logo: logo ?? this.logo,
      active: active ?? this.active,
      priority: priority ?? this.priority,
      subcategoryIds: subcategoryIds ?? this.subcategoryIds,
      subcategories: subcategories ?? _subcategories,
      translations: translations ?? this.translations,
    );
  }

  void setSubcategories(List<sub.Subcategory> subcategories) {
    _subcategories = subcategories;
  }

  String get priorityLevel {
    if (priority <= 3) return 'Haute';
    if (priority <= 6) return 'Moyenne';
    return 'Faible';
  }

  String get displayName {
    return translatedName ?? name;
  }

  String getTranslatedName(String locale) {
    if (translations != null && translations!.containsKey(locale)) {
      return translations![locale]!;
    }
    return translatedName ?? name;
  }

  static String _safeDecodeString(dynamic value) {
    try {
      if (kDebugMode) {
        print(
            '🔍 _safeDecodeString called with: $value (type: ${value.runtimeType})');
      }
      final result = StringUtils.decodeString(value);
      if (kDebugMode) {
        print('✅ _safeDecodeString result: $result');
      }
      return result;
    } catch (e, stackTrace) {
      if (kDebugMode) {
        print('❌ _safeDecodeString error: $e');
        print('📍 Value causing error: $value (type: ${value.runtimeType})');
        print('📍 Stack trace: $stackTrace');
      }
      return value?.toString() ?? '';
    }
  }
}
