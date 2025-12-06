import 'package:get/get.dart' hide Trans;
import 'package:eachat/app/data/provider/api_provider.dart';
import 'package:eachat/app/data/models/cart_item.dart';
import 'package:eachat/app/data/core/ngoma_exception.dart';
import 'package:eachat/app/data/storage/temp_storage_service.dart';

class CartService extends GetxService {
  static CartService get to => Get.find();

  final ApiProvider _apiProvider = Get.find<ApiProvider>();
  
  // Observable variables
  final RxList<CartItem> _cartItems = <CartItem>[].obs;
  final RxInt _cartCount = 0.obs;
  final RxDouble _cartTotal = 0.0.obs;
  final RxBool _isLoading = false.obs;

  // Getters
  List<CartItem> get cartItems => _cartItems;
  int get cartCount => _cartCount.value;
  double get cartTotal => _cartTotal.value;
  bool get isLoading => _isLoading.value;

  @override
  void onInit() {
    super.onInit();
    getCartItems();
  }

  /// Récupère les articles du panier
  Future<void> getCartItems() async {
    try {
      _isLoading.value = true;
      
      final response = await _apiProvider.get('/api/cart/');
      
      if (response.statusCode == 200) {
        final Map<String, dynamic> data = response.body;
        
        if (data['success'] == true) {
          final cartData = data['data'];
          
          // Mettre à jour la liste des articles
          _cartItems.clear();
          if (cartData['items'] != null) {
            for (var item in cartData['items']) {
              _cartItems.add(CartItem.fromJson(item));
            }
          }
          
          // Mettre à jour les totaux
          _cartCount.value = cartData['total_quantity'] ?? 0;
          _cartTotal.value = double.tryParse(cartData['total_price'] ?? '0') ?? 0.0;
          
          print('Cart loaded: ${_cartItems.length} items, total: ${_cartTotal.value}');
        } else {
          throw NgomaException(message: data['message'] ?? 'Erreur lors du chargement du panier');
        }
      } else {
        throw NgomaException(message: 'Erreur réseau: ${response.statusCode}');
      }
    } catch (e) {
      print('Error getting cart items: $e');
      if (e is! NgomaException) {
        throw NgomaException(message: 'Erreur lors du chargement du panier');
      }
      rethrow;
    } finally {
      _isLoading.value = false;
    }
  }

  /// Ajoute un produit au panier
  Future<bool> addToCart(int productId, {int quantity = 1}) async {
    try {
      _isLoading.value = true;
      
      // Vérification de l'authentification
      final tempStorage = Get.find<TempStorageService>();
      final token = tempStorage.getAuthToken();
      final user = tempStorage.getCurrentUser();
      
      print('🔍 Debug Auth - Token: ${token != null ? 'EXISTS' : 'NULL'}');
      print('🔍 Debug Auth - User: ${user != null ? user.username : 'NULL'}');
      
      if (token == null || user == null) {
        throw NgomaException(message: 'Vous devez être connecté pour ajouter des produits au panier');
      }
      
      final body = {
        'product_id': productId,
        'quantity': quantity,
      };
      
      print('🛒 Envoi requête addToCart avec productId: $productId');
      final response = await _apiProvider.post('/api/cart/add/', body);
      
      if (response.statusCode == 200 || response.statusCode == 201) {
        final Map<String, dynamic> data = response.body;
        
        if (data['success'] == true) {
          // Recharger le panier pour avoir les données à jour
          await getCartItems();
          
          Get.snackbar(
            'Succès',
            data['message'] ?? 'Produit ajouté au panier',
            snackPosition: SnackPosition.BOTTOM,
            backgroundColor: Get.theme.primaryColor,
            colorText: Get.theme.colorScheme.onPrimary,
          );
          
          return true;
        } else {
          throw NgomaException(message: data['message'] ?? 'Erreur lors de l\'ajout');
        }
      } else {
        throw NgomaException(message: 'Erreur réseau: ${response.statusCode}');
      }
    } catch (e) {
      print('Error adding to cart: $e');
      
      String errorMessage = 'Erreur lors de l\'ajout au panier';
      if (e is NgomaException) {
        errorMessage = e.message;
        print('NgomaException details: ${e.message}');
      }
      
      // Vérifier si c'est un problème d'authentification
      if (e.toString().contains('403')) {
        errorMessage = 'Vous devez être connecté pour ajouter des produits au panier';
        print('🔒 Erreur 403: Problème d\'authentification détecté');
      }
      
      Get.snackbar(
        'Erreur',
        errorMessage,
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Get.theme.colorScheme.error,
        colorText: Get.theme.colorScheme.onError,
      );
      
      return false;
    } finally {
      _isLoading.value = false;
    }
  }

  /// Met à jour la quantité d'un article du panier
  Future<bool> updateCartItem(int cartId, int quantity) async {
    try {
      _isLoading.value = true;
      
      final body = {'quantity': quantity};
      
      final response = await _apiProvider.put('/api/cart/$cartId/update/', body);
      
      if (response.statusCode == 200) {
        final Map<String, dynamic> data = response.body;
        
        if (data['success'] == true) {
          // Recharger le panier
          await getCartItems();
          
          Get.snackbar(
            'Succès',
            'Quantité mise à jour',
            snackPosition: SnackPosition.BOTTOM,
            backgroundColor: Get.theme.primaryColor,
            colorText: Get.theme.colorScheme.onPrimary,
          );
          
          return true;
        } else {
          throw NgomaException(message: data['message'] ?? 'Erreur lors de la mise à jour');
        }
      } else {
        throw NgomaException(message: 'Erreur réseau: ${response.statusCode}');
      }
    } catch (e) {
      print('Error updating cart item: $e');
      
      String errorMessage = 'Erreur lors de la mise à jour';
      if (e is NgomaException) {
        errorMessage = e.message;
      }
      
      Get.snackbar(
        'Erreur',
        errorMessage,
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Get.theme.colorScheme.error,
        colorText: Get.theme.colorScheme.onError,
      );
      
      return false;
    } finally {
      _isLoading.value = false;
    }
  }

  /// Supprime un article du panier
  Future<bool> removeFromCart(int cartId) async {
    try {
      _isLoading.value = true;
      
      final response = await _apiProvider.delete('/api/cart/$cartId/remove/');
      
      if (response.statusCode == 200) {
        final Map<String, dynamic> data = response.body;
        
        if (data['success'] == true) {
          // Recharger le panier
          await getCartItems();
          
          Get.snackbar(
            'Succès',
            'Article supprimé du panier',
            snackPosition: SnackPosition.BOTTOM,
            backgroundColor: Get.theme.primaryColor,
            colorText: Get.theme.colorScheme.onPrimary,
          );
          
          return true;
        } else {
          throw NgomaException(message: data['message'] ?? 'Erreur lors de la suppression');
        }
      } else {
        throw NgomaException(message: 'Erreur réseau: ${response.statusCode}');
      }
    } catch (e) {
      print('Error removing from cart: $e');
      
      String errorMessage = 'Erreur lors de la suppression';
      if (e is NgomaException) {
        errorMessage = e.message;
      }
      
      Get.snackbar(
        'Erreur',
        errorMessage,
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Get.theme.colorScheme.error,
        colorText: Get.theme.colorScheme.onError,
      );
      
      return false;
    } finally {
      _isLoading.value = false;
    }
  }

  /// Vide complètement le panier
  Future<bool> clearCart() async {
    try {
      _isLoading.value = true;
      
      final response = await _apiProvider.delete('/api/cart/clear/');
      
      if (response.statusCode == 200) {
        final Map<String, dynamic> data = response.body;
        
        if (data['success'] == true) {
          // Vider les données locales
          _cartItems.clear();
          _cartCount.value = 0;
          _cartTotal.value = 0.0;
          
          Get.snackbar(
            'Succès',
            'Panier vidé avec succès',
            snackPosition: SnackPosition.BOTTOM,
            backgroundColor: Get.theme.primaryColor,
            colorText: Get.theme.colorScheme.onPrimary,
          );
          
          return true;
        } else {
          throw NgomaException(message: data['message'] ?? 'Erreur lors du vidage du panier');
        }
      } else {
        throw NgomaException(message: 'Erreur réseau: ${response.statusCode}');
      }
    } catch (e) {
      print('Error clearing cart: $e');
      
      String errorMessage = 'Erreur lors du vidage du panier';
      if (e is NgomaException) {
        errorMessage = e.message;
      }
      
      Get.snackbar(
        'Erreur',
        errorMessage,
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Get.theme.colorScheme.error,
        colorText: Get.theme.colorScheme.onError,
      );
      
      return false;
    } finally {
      _isLoading.value = false;
    }
  }

  /// Récupère uniquement le nombre d'articles dans le panier
  Future<void> getCartCount() async {
    try {
      final response = await _apiProvider.get('/api/cart/count/');
      
      if (response.statusCode == 200) {
        final Map<String, dynamic> data = response.body;
        
        if (data['success'] == true) {
          _cartCount.value = data['data']['cart_count'] ?? 0;
        }
      }
    } catch (e) {
      print('Error getting cart count: $e');
    }
  }

  /// Vérifie si un produit est dans le panier
  bool isProductInCart(int productId) {
    return _cartItems.any((item) => item.productDetail.id == productId);
  }

  /// Récupère l'article du panier pour un produit donné
  CartItem? getCartItemByProductId(int productId) {
    try {
      return _cartItems.firstWhere((item) => item.productDetail.id == productId);
    } catch (e) {
      return null;
    }
  }
}