import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import 'package:eachat/app/utils/theme/app_theme_system.dart';
import 'package:eachat/app/modules/cart/controllers/cart_controller.dart';
import 'package:eachat/app/data/models/cart_item.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:eachat/app/data/storage/temp_storage_service.dart';
import 'package:eachat/app/routes/app_pages.dart';

class CartView extends GetView<CartController> {
  const CartView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.backgroundColor,
      appBar: AppBar(
        title: Text(
          'cart'.tr(),
          style: context.textStyle(
            FontSizeType.h5,
            fontWeight: FontWeight.bold,
            color: context.primaryTextColor,
            shadows: [],
          ),
        ),
        backgroundColor: context.backgroundColor,
        elevation: 0,
        centerTitle: true,
        automaticallyImplyLeading: false,
        actions: [
          // Afficher le bouton supprimer seulement si connecté et panier non vide
          _isUserAuthenticated()
              ? Obx(() => controller.isNotEmpty
                  ? IconButton(
                      icon: Icon(
                        Icons.delete_outline_rounded,
                        color: Colors.red[400],
                      ),
                      onPressed: controller.clearCart,
                    )
                  : const SizedBox.shrink())
              : const SizedBox.shrink(),
        ],
      ),
      body: _isUserAuthenticated() ? _buildAuthenticatedCart(context) : _buildOfflineMode(context),
    );
  }

  /// Vérifie si l'utilisateur est authentifié
  bool _isUserAuthenticated() {
    try {
      if (Get.isRegistered<TempStorageService>()) {
        final tempStorage = Get.find<TempStorageService>();
        final token = tempStorage.getAuthToken();
        final user = tempStorage.getCurrentUser();
        return token != null && user != null;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  /// Interface pour utilisateur connecté
  Widget _buildAuthenticatedCart(BuildContext context) {
    return Obx(() {
      if (controller.isLoading.value) {
        return const Center(
          child: CircularProgressIndicator(),
        );
      }

      if (controller.isEmpty) {
        return _buildEmptyCart(context);
      }

      return Column(
        children: [
          Expanded(
            child: RefreshIndicator(
              onRefresh: controller.refreshCart,
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: controller.cartItems.length,
                itemBuilder: (context, index) {
                  final item = controller.cartItems[index];
                  return _buildCartItemCard(context, item);
                },
              ),
            ),
          ),
          _buildCartSummary(context),
        ],
      );
    });
  }

  Widget _buildEmptyCart(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppThemeSystem.primaryColor.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.shopping_cart_outlined,
              size: 80,
              color: AppThemeSystem.primaryColor,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'cart_empty'.tr(),
            style: context.textStyle(
              FontSizeType.h5,
              fontWeight: FontWeight.bold,
              color: context.primaryTextColor,
              shadows: [],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'add_products_to_cart'.tr(),
            style: context.textStyle(
              FontSizeType.body2,
              color: context.secondaryTextColor,
              shadows: [],
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 32),
          ElevatedButton.icon(
            onPressed: () {
              Get.offAllNamed('/main', arguments: {'initialIndex': 0});
            },
            icon: const Icon(Icons.home_rounded),
            label: Text('browse_products'.tr()),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppThemeSystem.primaryColor,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCartItemCard(BuildContext context, CartItem item) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            // Image du produit
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: item.productDetail.images.isNotEmpty
                  ? CachedNetworkImage(
                      imageUrl: item.productDetail.images.first,
                      width: 60,
                      height: 60,
                      fit: BoxFit.cover,
                      placeholder: (context, url) => Container(
                        width: 60,
                        height: 60,
                        color: Colors.grey[200],
                        child: const Icon(Icons.image, color: Colors.grey),
                      ),
                      errorWidget: (context, url, error) => Container(
                        width: 60,
                        height: 60,
                        color: Colors.grey[200],
                        child: const Icon(Icons.broken_image, color: Colors.grey),
                      ),
                    )
                  : Container(
                      width: 60,
                      height: 60,
                      color: Colors.grey[200],
                      child: const Icon(Icons.image, color: Colors.grey),
                    ),
            ),
            const SizedBox(width: 12),
            
            // Détails du produit
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.productDetail.name,
                    style: context.textStyle(
                      FontSizeType.body1,
                      fontWeight: FontWeight.w600,
                      color: context.primaryTextColor,
                      shadows: [],
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  if (item.productDetail.price != null && item.productDetail.priceType == 'fixed') ...[
                    Text(
                      '${item.productDetail.price} FCFA',
                      style: context.textStyle(
                        FontSizeType.body2,
                        color: AppThemeSystem.primaryColor,
                        fontWeight: FontWeight.w600,
                        shadows: [],
                      ),
                    ),
                    const SizedBox(height: 4),
                  ],
                  Text(
                    'Vendeur: ${item.productDetail.user.firstname} ${item.productDetail.user.lastname}',
                    style: context.textStyle(
                      FontSizeType.caption,
                      color: context.secondaryTextColor,
                      shadows: [],
                    ),
                  ),
                ],
              ),
            ),
            
            // Contrôles de quantité
            Column(
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      onPressed: () => controller.decrementQuantity(item),
                      icon: Icon(
                        Icons.remove_circle_outline,
                        color: context.secondaryTextColor,
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 32,
                        minHeight: 32,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey[300]!),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        '${item.quantity}',
                        style: context.textStyle(
                          FontSizeType.body2,
                          fontWeight: FontWeight.w600,
                          shadows: [],
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => controller.incrementQuantity(item),
                      icon: Icon(
                        Icons.add_circle_outline,
                        color: AppThemeSystem.primaryColor,
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 32,
                        minHeight: 32,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (item.totalPrice != null)
                  Text(
                    '${item.totalPrice!.toStringAsFixed(0)} FCFA',
                    style: context.textStyle(
                      FontSizeType.body2,
                      fontWeight: FontWeight.bold,
                      color: AppThemeSystem.primaryColor,
                      shadows: [],
                    ),
                  ),
                const SizedBox(height: 4),
                IconButton(
                  onPressed: () => controller.removeItem(item.id),
                  icon: Icon(
                    Icons.delete_outline,
                    color: Colors.red[400],
                    size: 20,
                  ),
                  constraints: const BoxConstraints(
                    minWidth: 24,
                    minHeight: 24,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCartSummary(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.backgroundColor,
        border: Border(
          top: BorderSide(color: Colors.grey[200]!),
        ),
      ),
      child: SafeArea(
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Total (${controller.totalQuantity} articles)',
                  style: context.textStyle(
                    FontSizeType.body1,
                    fontWeight: FontWeight.w600,
                    color: context.primaryTextColor,
                    shadows: [],
                  ),
                ),
                Obx(() => Text(
                      controller.formattedTotal,
                      style: context.textStyle(
                        FontSizeType.h6,
                        fontWeight: FontWeight.bold,
                        color: AppThemeSystem.primaryColor,
                        shadows: [],
                      ),
                    )),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  // TODO: Naviguer vers le checkout
                  Get.snackbar(
                    'Information',
                    'Fonctionnalité de commande à venir',
                    snackPosition: SnackPosition.BOTTOM,
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppThemeSystem.primaryColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  'Commander',
                  style: context.textStyle(
                    FontSizeType.body1,
                    fontWeight: FontWeight.w600,
                    shadows: [],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Mode hors ligne pour utilisateurs non connectés
  Widget _buildOfflineMode(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppThemeSystem.primaryColor.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.wifi_off_rounded,
                size: 80,
                color: AppThemeSystem.primaryColor,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Mode hors ligne',
              style: context.textStyle(
                FontSizeType.h4,
                fontWeight: FontWeight.bold,
                color: context.primaryTextColor,
                shadows: [],
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Connectez-vous pour accéder à votre panier et synchroniser vos articles',
              style: context.textStyle(
                FontSizeType.body1,
                color: context.secondaryTextColor,
                shadows: [],
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  Get.toNamed(Routes.LOGIN);
                },
                icon: const Icon(Icons.login_rounded, color: Colors.white),
                label: Text(
                  'Se connecter',
                  style: context.textStyle(
                    FontSizeType.body1,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                    shadows: [],
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppThemeSystem.primaryColor,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 2,
                ),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  Get.offAllNamed('/main', arguments: {'initialIndex': 0});
                },
                icon: Icon(
                  Icons.home_rounded,
                  color: AppThemeSystem.primaryColor,
                ),
                label: Text(
                  'Continuer la navigation',
                  style: context.textStyle(
                    FontSizeType.body1,
                    fontWeight: FontWeight.w600,
                    color: AppThemeSystem.primaryColor,
                    shadows: [],
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: AppThemeSystem.primaryColor),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.blue.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Colors.blue.withValues(alpha: 0.3),
                ),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.info_outline,
                        color: Colors.blue,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Fonctionnalités disponibles une fois connecté :',
                          style: context.textStyle(
                            FontSizeType.body2,
                            fontWeight: FontWeight.w600,
                            color: Colors.blue,
                            shadows: [],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _buildFeatureItem(context, Icons.shopping_cart, 'Sauvegarder vos articles'),
                  _buildFeatureItem(context, Icons.sync, 'Synchronisation multi-appareils'),
                  _buildFeatureItem(context, Icons.payment, 'Passer des commandes'),
                  _buildFeatureItem(context, Icons.history, 'Historique des achats'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFeatureItem(BuildContext context, IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(
            icon,
            size: 16,
            color: Colors.blue.withValues(alpha: 0.7),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: context.textStyle(
                FontSizeType.caption,
                color: Colors.blue.withValues(alpha: 0.8),
                shadows: [],
              ),
            ),
          ),
        ],
      ),
    );
  }
}