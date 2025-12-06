// lib/app/modules/image_search/controllers/image_search_controller.dart

import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:eachat/app/data/core/api_constants.dart';
import 'package:eachat/app/data/models/ngoma_similar_image.dart';
import 'package:eachat/app/data/services/image_search_service.dart';
import 'package:eachat/app/routes/app_pages.dart';
import 'package:eachat/app/data/models/ngoma_product.dart';
import 'package:eachat/app/data/provider/product_provider.dart';

class ImageSearchController extends GetxController {
  final ImageSearchService _imageSearchService = Get.find<ImageSearchService>();
  final ProductProvider _productProvider = Get.find<ProductProvider>();

  final isLoading = false.obs;
  final errorMessage = ''.obs;
  final selectedImage = Rxn<File>();
  final searchResults = <SimilarImage>[].obs;
  final relatedProducts = <Product>[].obs;
  final isProcessingImage = false.obs;

  // Gérer la sélection d'image depuis la galerie
  Future<void> pickImageFromGallery() async {
    try {
      final File? image = await _imageSearchService.pickImageFromGallery();
      if (image != null) {
        selectedImage.value = image;
        await searchSimilarImages();
      }
    } catch (e) {
      errorMessage.value = 'Erreur lors de la sélection de l\'image: $e';
      if (kDebugMode) {
        print('❌ Erreur pickImageFromGallery: $e');
      }
    }
  }

  // Gérer la prise de photo avec la caméra
  Future<void> takePhoto() async {
    try {
      final File? image = await _imageSearchService.takePhoto();
      if (image != null) {
        selectedImage.value = image;
        await searchSimilarImages();
      }
    } catch (e) {
      errorMessage.value = 'Erreur lors de la prise de photo: $e';
      if (kDebugMode) {
        print('❌ Erreur takePhoto: $e');
      }
    }
  }

  // Rechercher des images similaires et les produits correspondants
  Future<void> searchSimilarImages() async {
    if (selectedImage.value == null) {
      errorMessage.value = 'Aucune image sélectionnée';
      return;
    }

    try {
      isLoading.value = true;
      isProcessingImage.value = true;
      errorMessage.value = '';
      searchResults.clear();
      relatedProducts.clear();

      // Rechercher des images similaires
      final results =
          await _imageSearchService.searchSimilarImages(selectedImage.value!);

      if (results.isEmpty) {
        errorMessage.value = 'Aucun résultat trouvé';
      } else {
        searchResults.assignAll(results);

        // Charger les produits correspondants aux images trouvées
        await _loadRelatedProducts(results);
      }
    } catch (e) {
      errorMessage.value = 'Erreur de recherche: ${e.toString()}';
      if (kDebugMode) {
        print('❌ Erreur searchSimilarImages: $e');
      }
    } finally {
      isLoading.value = false;
      isProcessingImage.value = false;
    }
  }

  // Charger les produits correspondants aux images similaires
  Future<void> _loadRelatedProducts(List<SimilarImage> images) async {
    try {
      // Obtenir tous les produits disponibles
      final response = await _productProvider.getAllProducts();

      if (response.statusCode == 200) {
        final List<Product> allProducts = [];

        // Convertir les données de réponse en objets Product
        if (response.body is List) {
          final productsData = response.body as List;
          allProducts.addAll(productsData
              .map((data) => data is Product
                  ? data
                  : Product.fromJson(data as Map<String, dynamic>))
              .toList());
        }

        // Comparer les images des produits avec les images similaires trouvées
        final List<Product> matchingProducts = [];

        for (var product in allProducts) {
          for (var image in product.images) {
            final String productImageUrl = image.imageUrl.startsWith('http')
                ? image.imageUrl
                : '${ApiConstants.mediaBaseUrl}${image.imageUrl}';

            for (var searchResult in images) {
              final String searchResultUrl =
                  searchResult.image.startsWith('http')
                      ? searchResult.image
                      : '${ApiConstants.mediaBaseUrl}${searchResult.image}';

              // Vérifier si les URLs des images correspondent
              if (productImageUrl.contains(searchResultUrl) ||
                  searchResultUrl.contains(productImageUrl)) {
                matchingProducts.add(product);
                break;
              }
            }

            // Éviter les doublons
            if (matchingProducts.contains(product)) break;
          }
        }

        relatedProducts.assignAll(matchingProducts);

        if (kDebugMode) {
          print('✅ ${relatedProducts.length} produits correspondants trouvés');
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur _loadRelatedProducts: $e');
      }
    }
  }

  // Naviguer vers la page de détail d'un produit
  void navigateToProductDetail(Product product) {
    Get.toNamed(
      Routes.PRODUCTDETAIL,
      arguments: product,
    );
  }

  // Réinitialiser la recherche
  void resetSearch() {
    selectedImage.value = null;
    searchResults.clear();
    relatedProducts.clear();
    errorMessage.value = '';
  }
}
