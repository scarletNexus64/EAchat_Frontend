import 'package:get/get.dart';
import 'package:flutter/material.dart';
import 'package:eachat/app/data/services/cart_service.dart';
import 'package:eachat/app/data/models/cart_item.dart';

class CartController extends GetxController {
  final CartService _cartService = Get.find<CartService>();

  // Reactive variables
  RxList<CartItem> get cartItems => _cartService.cartItems.obs;
  RxInt get cartCount => _cartService.cartCount.obs;
  RxDouble get cartTotal => _cartService.cartTotal.obs;
  RxBool get isLoading => _cartService.isLoading.obs;

  @override
  void onInit() {
    super.onInit();
    loadCartItems();
  }

  /// Charge les articles du panier
  Future<void> loadCartItems() async {
    await _cartService.getCartItems();
  }

  /// Ajoute un produit au panier
  Future<bool> addToCart(int productId, {int quantity = 1}) async {
    return await _cartService.addToCart(productId, quantity: quantity);
  }

  /// Met à jour la quantité d'un article
  Future<void> updateQuantity(int cartId, int newQuantity) async {
    if (newQuantity < 1) {
      await removeItem(cartId);
      return;
    }
    
    await _cartService.updateCartItem(cartId, newQuantity);
  }

  /// Supprime un article du panier
  Future<void> removeItem(int cartId) async {
    // Afficher une confirmation
    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        title: const Text('Confirmation'),
        content: const Text('Voulez-vous vraiment supprimer cet article du panier ?'),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Get.back(result: true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _cartService.removeFromCart(cartId);
    }
  }

  /// Vide complètement le panier
  Future<void> clearCart() async {
    if (cartItems.isEmpty) {
      Get.snackbar(
        'Information',
        'Le panier est déjà vide',
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    // Afficher une confirmation
    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        title: const Text('Vider le panier'),
        content: const Text('Voulez-vous vraiment vider complètement votre panier ?'),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Get.back(result: true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Vider'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _cartService.clearCart();
    }
  }

  /// Incrémente la quantité d'un article
  Future<void> incrementQuantity(CartItem item) async {
    await updateQuantity(item.id, item.quantity + 1);
  }

  /// Décrémente la quantité d'un article
  Future<void> decrementQuantity(CartItem item) async {
    if (item.quantity > 1) {
      await updateQuantity(item.id, item.quantity - 1);
    } else {
      await removeItem(item.id);
    }
  }

  /// Vérifie si un produit est dans le panier
  bool isProductInCart(int productId) {
    return _cartService.isProductInCart(productId);
  }

  /// Récupère l'article du panier pour un produit
  CartItem? getCartItemByProductId(int productId) {
    return _cartService.getCartItemByProductId(productId);
  }

  /// Rafraîchit le panier
  Future<void> refreshCart() async {
    await loadCartItems();
  }

  /// Calcule le total du panier
  String get formattedTotal {
    return '${cartTotal.value.toStringAsFixed(0)} FCFA';
  }

  /// Vérifie si le panier est vide
  bool get isEmpty => cartItems.isEmpty;

  /// Vérifie si le panier n'est pas vide
  bool get isNotEmpty => cartItems.isNotEmpty;

  /// Récupère le nombre total d'articles
  int get totalItems => cartItems.length;

  /// Récupère la quantité totale de produits
  int get totalQuantity => cartCount.value;
}