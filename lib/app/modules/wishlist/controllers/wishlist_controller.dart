import 'package:flutter/foundation.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';

import 'package:flutter/material.dart';
import 'package:eachat/app/data/models/ngoma_product.dart';
import 'package:eachat/app/data/provider/wishlist_provider.dart';
import 'package:eachat/app/routes/app_pages.dart';

class WishlistController extends GetxController {
  final wishlistItems = <Product>[].obs;
  final isLoading = false.obs;
  final selectedCategory = 'all'.tr().obs;
  final filterCategories = <String>[].obs;
  final WishlistProvider _wishlistProvider = Get.find();

  @override
  void onInit() {
    super.onInit();
    loadWishlistItems();
  }

  Future<void> loadWishlistItems() async {
    try {
      isLoading.value = true;
      final response = await _wishlistProvider.getWishlistItems();

      if (response.statusCode == 200) {
        final List<dynamic> wishlistData = response.body['wishlists'];
        wishlistItems.value = wishlistData
            .map((data) => Product.fromJson(data['product']))
            .toList();
        _updateCategories();
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur loadWishlistItems: $e');
      }
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> refreshWishlist() async {
    try {
      isLoading.value = true;
      final response = await _wishlistProvider.getWishlistItems();

      if (response.statusCode == 200) {
        final List<dynamic> wishlistData = response.body['wishlists'];
        final allItems = wishlistData
            .map((data) => Product.fromJson(data['product']))
            .toList();

        if (selectedCategory == 'all'.tr()) {
          wishlistItems.value = allItems;
        } else {
          wishlistItems.value = allItems
              .where((item) => item.category.name == selectedCategory)
              .toList();
        }
        _updateCategories();
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur refreshWishlist: $e');
      }
    } finally {
      isLoading.value = false;
    }
  }

  void _updateCategories() {
    final categories = <String>{'all'.tr()};
    for (var item in wishlistItems) {
      categories.add(item.category.name);
    }
    filterCategories.value = categories.toList();
  }

  Future<void> removeFromWishlist(int productId) async {
    try {
      isLoading.value = true;
      final response = await _wishlistProvider.removeFromWishlist(productId);

      if (response.statusCode == 200 || response.statusCode == 204) {
        wishlistItems.removeWhere((item) => item.id == productId);
        wishlistItems.refresh(); // 🔄 Rafraîchir la liste pour GetX
      } else {
        Get.snackbar(
            'Erreur', 'Impossible de supprimer l\'élément de la wishlist');
      }
    } catch (e) {
      Get.snackbar('Erreur', 'Une erreur est survenue: $e');
    } finally {
      isLoading.value = false;
    }
  }

  void filterByCategory(String category) {
    selectedCategory.value = category;
    refreshWishlist();
  }

  String getTimeAgo(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inMinutes < 60) {
      return 'Il y a ${difference.inMinutes} min';
    } else if (difference.inHours < 24) {
      return 'Il y a ${difference.inHours}h';
    } else if (difference.inDays < 7) {
      return 'Il y a ${difference.inDays}j';
    } else {
      return '${date.day}/${date.month}/${date.year}';
    }
  }

  void removeAllItems() {
    wishlistItems.clear();
    Get.back();
    Get.snackbar(
      'Favoris vidés',
      'Tous les articles ont été supprimés de vos favoris',
      backgroundColor: Colors.grey[850],
      colorText: Colors.white,
      duration: const Duration(seconds: 2),
    );
  }

  Future<void> clearWishlist() async {
    try {
      isLoading.value = true;

      // Vérifier s'il y a des favoris à supprimer
      if (wishlistItems.isEmpty) {
        Get.snackbar('Info', 'Votre wishlist est déjà vide.');
        return;
      }

      // Créer une copie de la liste pour éviter les modifications en direct
      final List<Product> wishlistCopy = List.from(wishlistItems);

      // Supprimer chaque produit un par un
      for (var product in wishlistCopy) {
        final response = await _wishlistProvider.removeFromWishlist(product.id);
        if (response.statusCode == 200 || response.statusCode == 204) {
          wishlistItems.removeWhere((item) => item.id == product.id);
        } else {
          Get.snackbar('Erreur', 'Impossible de supprimer ${product.name}');
        }
      }

      // Rafraîchir la liste après suppression
      wishlistItems.refresh();

      Get.snackbar('Succès', 'Tous les favoris ont été supprimés.');
    } catch (e) {
      Get.snackbar('Erreur', 'Une erreur est survenue: $e');
    } finally {
      isLoading.value = false;
    }
  }

  String formatPrice(double price) {
    final formatter = NumberFormat('#,##0', 'fr_FR');
    return '${formatter.format(price)} FCFA';
  }

  String formatDistance(double distance) {
    return '${distance.toStringAsFixed(1)}km';
  }

  // Méthodes de tri
  void sortByDate() {
    wishlistItems.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    wishlistItems.refresh();
  }

  void sortByPrice({bool ascending = true}) {
    wishlistItems.sort((a, b) =>
        ascending ? a.price.compareTo(b.price) : b.price.compareTo(a.price));
    wishlistItems.refresh();
  }

  Widget buildCertificationBadge(Product product) {
    if (!product.showCertification) return const SizedBox.shrink();

    String tooltipMessage;
    IconData iconData;

    switch (product.accountType) {
      case AccountType.premium_gold:
        tooltipMessage = "Vendeur Premium Gold";
        iconData = Icons.verified;
        break;
      case AccountType.premium_silver:
        tooltipMessage = "Vendeur Premium Silver";
        iconData = Icons.verified_outlined;
        break;
      case AccountType.basic:
        tooltipMessage = "Vendeur Vérifié";
        iconData = Icons.check_circle_outline;
        break;
      default:
        return const SizedBox.shrink();
    }

    return Tooltip(
      message: tooltipMessage,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: const BoxDecoration(
          color: Colors.black26,
          shape: BoxShape.circle,
        ),
        child: Icon(
          iconData,
          color: product.getCertificationColor(),
          size: 25,
        ),
      ),
    );
  }

  void navigateToProductDetail(Product product) {
    Get.toNamed(
      Routes.PRODUCTDETAIL,
      arguments: product,
    );
  }
}
