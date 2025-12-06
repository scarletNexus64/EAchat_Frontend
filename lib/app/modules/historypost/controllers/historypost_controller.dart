import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:eachat/app/data/models/ngoma_product.dart';
import 'package:eachat/app/data/provider/product_provider.dart';
import 'package:eachat/app/data/storage/temp_storage_service.dart';
import 'package:eachat/app/modules/editproduct/controllers/edit_product_controller.dart';
import 'package:eachat/app/modules/editproduct/views/edit_product_view.dart';

class HistorypostController extends GetxController {
  final ProductProvider _productProvider = Get.find();
  final TempStorageService _tempStorage = Get.find();

  final dateFrom = Rxn<DateTime>();
  final dateTo = Rxn<DateTime>();
  final selectedCategory = 'Toutes les Catégories'.obs;

  final categories = <String>[].obs;
  final products = <Product>[].obs;
  final filteredProducts = <Product>[].obs;
  final isLoading = true.obs; // ✅ Ajout du loader

  @override
  void onInit() {
    super.onInit();
    loadUserProducts();
  }

  Future<void> loadUserProducts() async {
    try {
      isLoading.value = true; // ✅ Démarrer le loader

      final userId = _tempStorage.getUserId();
      final response = await _productProvider.getUserProducts(userId);

      if (response.statusCode == 200) {
        products.value = (response.body as List)
            .map((data) => Product.fromJson(data))
            .toList();

        // Extraire les catégories uniques
        final uniqueCategories = <String>{};
        for (var product in products) {
          uniqueCategories.add(product.category.name);
        }
        categories.value = ['Toutes les Catégories', ...uniqueCategories];

        filterProducts();
      }
    } catch (e) {
      if (kDebugMode) {
        print('Erreur lors du chargement des produits : $e');
      }
    } finally {
      isLoading.value = false; // ✅ Désactiver le loader
    }
  }

  void filterProducts() {
    if (kDebugMode) {
      print("📌 Liste complète des produits avant filtrage :");
    }
    for (var product in products) {
      if (kDebugMode) {
        print("🛒 Produit: ${product.name} | 📅 Date: ${product.dateId}");
      }
    }
    filteredProducts.value = products.where((product) {
      bool categoryMatch = selectedCategory.value == 'Toutes les Catégories' ||
          product.category.name == selectedCategory.value;

      bool dateMatch = true;

      // ✅ Convertir `dateId` en DateTime
      DateTime? productDate;
      try {
        productDate = product.dateId;
      } catch (e) {
        if (kDebugMode) {
          print("⚠️ Erreur de conversion de la date du produit : $e");
        }
        return false; // 🔹 Exclure les produits avec une date invalide
      }

      // ignore: unnecessary_null_comparison
      if (productDate != null) {
        if (dateFrom.value != null) {
          dateMatch = dateMatch && !productDate.isBefore(dateFrom.value!);
        }
        if (dateTo.value != null) {
          dateMatch = dateMatch &&
              !productDate.isAfter(dateTo.value!.add(const Duration(days: 1)));
        }
      } else {
        dateMatch = false;
      }

      return categoryMatch && dateMatch;
    }).toList();

    // ✅ Vérification des produits après filtrage
    if (kDebugMode) {
      print(
          "✅ Produits filtrés après application du filtre : ${filteredProducts.length}");
    }

    // ✅ Rafraîchir la liste pour mise à jour UI
    filteredProducts.refresh();
  }

  // Sélection de date
  Future<void> selectDate(bool isDateFrom) async {
    DateTime now = DateTime.now();
    DateTime firstDate = DateTime(2010);
    DateTime lastDate = DateTime(2030);

    // Définir initialDate en fonction de isDateFrom
    DateTime initialDate;
    if (isDateFrom) {
      initialDate = dateFrom.value ?? now;
    } else {
      initialDate = dateTo.value ?? now;
    }

    // S'assurer que initialDate est dans l'intervalle firstDate - lastDate
    if (initialDate.isBefore(firstDate)) {
      initialDate = firstDate;
    } else if (initialDate.isAfter(lastDate)) {
      initialDate = lastDate;
    }

    final DateTime? picked = await showDatePicker(
      context: Get.context!,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
      builder: (context, child) {
        return Theme(
          data: ThemeData.dark().copyWith(
            colorScheme: ColorScheme.dark(
              primary: Get.theme.primaryColor,
              onPrimary: Colors.white,
              surface: Colors.grey[850]!,
              onSurface: Colors.white,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      if (isDateFrom) {
        dateFrom.value = picked;
        if (dateTo.value != null && picked.isAfter(dateTo.value!)) {
          dateTo.value = picked;
        }
      } else {
        dateTo.value = picked;
        if (dateFrom.value != null && picked.isBefore(dateFrom.value!)) {
          dateFrom.value = picked;
        }
      }
      filterProducts();
    }
  }

  // Sélection de catégorie
  void setCategory(String? category) {
    if (category != null) {
      selectedCategory.value = category;
      filterProducts();
    }
  }

  void navigateToEditProduct(Product product) {
    // Naviguer avec le binding inline
    Get.to(
      () => const EditProductView(),
      binding: BindingsBuilder(() {
        Get.lazyPut(() => EditProductController());
      }),
      arguments: product,
      transition: Transition.rightToLeft,
    );
  }

  // Réinitialiser les filtres
  void resetFilters() {
    dateFrom.value = null;
    dateTo.value = null;
    selectedCategory.value = 'Toutes les Categories';
    filterProducts();
  }

  @override
  void onClose() {
    // Nettoyage si nécessaire
    super.onClose();
  }
}
