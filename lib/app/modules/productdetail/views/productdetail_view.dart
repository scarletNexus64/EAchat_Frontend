// ignore_for_file: deprecated_member_use

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import 'package:eachat/app/data/storage/temp_storage_service.dart';
import 'package:eachat/app/routes/app_pages.dart';
import 'package:eachat/app/utils/shimmerLoading.dart';
import 'package:eachat/app/utils/theme/app_theme_system.dart';
import 'package:eachat/app/utils/widgets/product_card.dart';
import '../controllers/productdetail_controller.dart';
import 'image_zoom_view.dart';
import 'package:eachat/app/data/services/auth_service.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

class ProductDetailView extends GetView<ProductdetailController> {
  const ProductDetailView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.backgroundColor,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            _buildAppBar(context),
            SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildImageSlider(context),
                  _buildProductInfo(context),
                  _buildSellerInfo(context),
                  _buildLocationInfo(context),
                  _buildRelatedProducts(context),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomBar(context),
    );
  }

  Widget _buildAppBar(BuildContext context) {
    return SliverAppBar(
      backgroundColor: context.backgroundColor,
      pinned: true,
      leading: IconButton(
        icon: Icon(Icons.arrow_back, color: context.primaryTextColor),
        onPressed: () => Get.back(),
      ),
      actions: [
        IconButton(
          icon: Obx(() => Icon(
                controller.isInWishlist.value
                    ? Icons.favorite
                    : Icons.favorite_border,
                color: controller.isInWishlist.value
                    ? Colors.amber
                    : context.primaryTextColor,
              )),
          onPressed: controller.toggleWishlist,
        ),
      ],
    );
  }

  Widget _buildImageSlider(BuildContext context) {
    return Obx(() {
      if (controller.product.value == null) {
        return const SizedBox(height: 300);
      }

      return SizedBox(
        height: context.deviceType == DeviceType.mobile
            ? 300
            : (context.deviceType == DeviceType.tablet ? 400 : 500),
        child: Stack(
          children: [
            PageView.builder(
              controller: controller.pageController,
              onPageChanged: (index) =>
                  controller.currentImageIndex.value = index,
              itemCount: controller.product.value!.images.length,
              itemBuilder: (context, index) {
                final image = controller.product.value!.images[index];
                return GestureDetector(
                  onTap: () {
                    // Ouvrir la vue de zoom avec toutes les images
                    final imageUrls = controller.product.value!.images
                        .map((img) => img.imageUrl)
                        .toList();

                    Get.to(
                      () => ImageZoomView(
                        imageUrls: imageUrls,
                        initialIndex: index,
                        heroTag: 'product-${controller.product.value!.id}',
                      ),
                      transition: Transition.fadeIn,
                      duration: const Duration(milliseconds: 300),
                    );
                  },
                  child: Container(
                    margin: EdgeInsets.symmetric(
                        horizontal: context.elementSpacing / 8),
                    decoration: BoxDecoration(
                      color: context.surfaceColor,
                    ),
                    child: Hero(
                      tag: 'product-${controller.product.value!.id}',
                      child: CachedNetworkImage(
                        imageUrl: image.imageUrl,
                        fit: BoxFit.cover,
                        placeholder: (context, url) => Center(
                          child: Container(
                            width: double.infinity,
                            height: double.infinity,
                            color: context.surfaceColor,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                // Effet de halo pulsant
                                TweenAnimationBuilder<double>(
                                  tween: Tween<double>(begin: 0.0, end: 1.0),
                                  duration: const Duration(seconds: 1),
                                  builder: (context, value, child) {
                                    return Container(
                                      width: 60 + (value * 20),
                                      height: 60 + (value * 20),
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: Colors.transparent,
                                        boxShadow: [
                                          BoxShadow(
                                            color: AppThemeSystem.primaryColor
                                                .withValues(
                                                    alpha: 0.3 * (1 - value)),
                                            blurRadius: 10 + (10 * value),
                                            spreadRadius: value * 3,
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                  // Redémarrer l'animation en continu
                                  onEnd: () {
                                    // Rebuild pour relancer l'animation
                                    controller.update();
                                  },
                                ),
                                // Indicateur de chargement
                                CircularProgressIndicator(
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                      AppThemeSystem.primaryColor),
                                  strokeWidth: 3,
                                ),
                              ],
                            ),
                          ),
                        ),
                        errorWidget: (context, error, stackTrace) {
                          return Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.broken_image_rounded,
                                  size: 50,
                                  color: Colors.grey[400],
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  'product_detail.image_not_available'.tr(),
                                  style: TextStyle(
                                    color: Colors.grey[400],
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ), // Container
                ); // GestureDetector
              },
            ),
            Positioned(
              bottom: 20,
              left: 0,
              right: 0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  controller.product.value!.images.length,
                  (index) => Container(
                    width: 8,
                    height: 8,
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: controller.currentImageIndex.value == index
                          ? AppThemeSystem.primaryColor
                          : AppThemeSystem.grey500,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    });
  }

  Widget _buildProductInfo(BuildContext context) {
    return Obx(() {
      if (controller.product.value == null) {
        return const SizedBox.shrink();
      }

      final product = controller.product.value!;

      return Padding(
        padding: EdgeInsets.all(context.horizontalPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    product.name,
                    style: context.h2.copyWith(
                      color: context.primaryTextColor,
                    ),
                  ),
                ),
                if (product.showCertification)
                  controller.buildCertificationBadge(product),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              product
                  .getPriceDisplay(), // Utilise la méthode pour afficher le prix correctement
              style: context.h4.copyWith(
                color: AppThemeSystem.primaryColor,
              ),
            ),
            SizedBox(height: context.elementSpacing),
            Text(
              '${'category'.tr()}: ${_getCategoryDisplayName(product.category)}',
              style: context.body1.copyWith(
                color: context.secondaryTextColor,
              ),
            ),
            SizedBox(height: context.elementSpacing),
            Text(
              'description'.tr(),
              style: context.h5.copyWith(
                color: context.primaryTextColor,
              ),
            ),
            SizedBox(height: context.elementSpacing / 2),
            Text(
              _decodeString(product.description ?? ''),
              style: context.body1.copyWith(
                color: context.secondaryTextColor,
                height: 1.5,
              ),
            ),
          ],
        ),
      );
    });
  }

  Widget _buildSellerInfo(BuildContext context) {
    return Obx(() {
      if (controller.product.value == null) {
        return const SizedBox.shrink();
      }

      final product = controller.product.value!;

      return Container(
        margin: EdgeInsets.all(context.horizontalPadding),
        padding: EdgeInsets.all(context.horizontalPadding),
        decoration: BoxDecoration(
          color: context.surfaceColor,
          borderRadius: context.borderRadius(BorderRadiusType.large),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.1),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            // Avatar plus grand et plus visible avec chargement amélioré
            Container(
              width: context.deviceType == DeviceType.mobile ? 60 : 70,
              height: context.deviceType == DeviceType.mobile ? 60 : 70,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppThemeSystem.primaryColor.withValues(alpha: 0.4),
                  width: 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color:
                        AppThemeSystem.primaryColor.withValues(alpha: 0.2),
                    blurRadius: 8,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: ClipOval(
                child: product.user.profile != null &&
                        product.user.profile!.isNotEmpty
                    ? CachedNetworkImage(
                        imageUrl: product.user.profile!,
                        fit: BoxFit.cover,
                        placeholder: (context, url) =>
                            _buildProfileImageLoader(),
                        errorWidget: (context, url, error) => Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppThemeSystem.primaryColor
                                .withValues(alpha: 0.1),
                          ),
                          child: Icon(
                            Icons.person,
                            color: AppThemeSystem.primaryColor,
                            size: 35,
                          ),
                        ),
                      )
                    : Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppThemeSystem.primaryColor
                              .withValues(alpha: 0.1),
                        ),
                        child: Icon(
                          Icons.person,
                          color: AppThemeSystem.primaryColor,
                          size: 35,
                        ),
                      ),
              ),
            ),
            SizedBox(width: context.elementSpacing),
            // Informations utilisateur
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '@${product.user.username}',
                    style: context.h5.copyWith(
                      color: context.primaryTextColor,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  SizedBox(height: context.elementSpacing / 4),
                  Text(
                    'product_detail.member_since_format'.tr().replaceAll(
                        '{date}', _formatDate(product.user.createdAt)),
                    style: context.caption.copyWith(
                      color: context.secondaryTextColor,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (product.user.mobileNumber.isNotEmpty) ...[
                    SizedBox(height: context.elementSpacing / 4),
                    Row(
                      children: [
                        Icon(
                          Icons.phone,
                          size: 14,
                          color: context.secondaryTextColor,
                        ),
                        SizedBox(width: context.elementSpacing / 4),
                        Expanded(
                          child: Text(
                            _formatPhoneNumber(product.user.mobileNumber),
                            style: context.caption.copyWith(
                              color: context.secondaryTextColor,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      );
    });
  }

  // Widget d'animation de chargement pour l'image de profil
  Widget _buildProfileImageLoader() {
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppThemeSystem.primaryColor.withValues(alpha: 0.05),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Cercle animé qui pulse
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0.0, end: 1.0),
            duration: const Duration(milliseconds: 1500),
            builder: (context, value, child) {
              return Container(
                width: 40 + (value * 10),
                height: 40 + (value * 10),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.transparent,
                  border: Border.all(
                    color: AppThemeSystem.primaryColor
                        .withValues(alpha: 0.3 * (1 - value)),
                    width: 2,
                  ),
                ),
              );
            },
            onEnd: () {
              // La propriété onEnd permet de redémarrer l'animation
              controller.update();
            },
          ),
          // Petit cercle de chargement au centre
          SizedBox(
            width: 25,
            height: 25,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              valueColor:
                  AlwaysStoppedAnimation<Color>(AppThemeSystem.primaryColor),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLocationInfo(BuildContext context) {
    return Obx(() {
      if (controller.product.value == null) {
        return const SizedBox.shrink();
      }

      final product = controller.product.value!;

      return GestureDetector(
        onTap: () {
          // Redirect to lite map view with product location
          Get.toNamed(Routes.LITE_MAP, arguments: {
            'latitude': product.location.latitude,
            'longitude': product.location.longitude,
            'locationName': product.location.name,
            'productName': product.name,
          });
        },
        child: Container(
          margin: EdgeInsets.symmetric(horizontal: context.horizontalPadding),
          padding: EdgeInsets.all(context.horizontalPadding),
          decoration: BoxDecoration(
            color: context.surfaceColor,
            borderRadius: context.borderRadius(BorderRadiusType.large),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.1),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                padding: EdgeInsets.all(context.elementSpacing),
                decoration: BoxDecoration(
                  color: AppThemeSystem.primaryColor.withValues(alpha: 0.2),
                  borderRadius: context.borderRadius(BorderRadiusType.medium),
                ),
                child: Icon(
                  Icons.location_on,
                  color: AppThemeSystem.primaryColor,
                  size: context.deviceType == DeviceType.mobile ? 24 : 28,
                ),
              ),
              SizedBox(width: context.elementSpacing),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _decodeString(product.location.name),
                      style: context.body1.copyWith(
                        color: context.primaryTextColor,
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    SizedBox(height: context.elementSpacing / 4),
                    Text(
                      'Tap to view on map',
                      style: context.caption.copyWith(
                        color: AppThemeSystem.primaryColor,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right,
                color: context.secondaryTextColor,
                size: 20,
              ),
            ],
          ),
        ),
      );
    });
  }

  Widget _buildRelatedProducts(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.all(context.horizontalPadding),
          child: Row(
            children: [
              Icon(
                Icons.category,
                color: AppThemeSystem.primaryColor,
                size: context.deviceType == DeviceType.mobile ? 24 : 28,
              ),
              SizedBox(width: context.elementSpacing / 2),
              Text(
                'similar_products'.tr(),
                style: context.h4.copyWith(
                  color: context.primaryTextColor,
                ),
              ),
              Spacer(),
              // Bouton "Voir tout"
              TextButton.icon(
                onPressed: () {
                  if (controller.product.value != null) {
                    Get.toNamed(Routes.EXPLORER, arguments: {
                      'categoryId': controller.product.value!.category.id,
                      'categoryName':
                          controller.product.value!.category.displayName
                    });
                  }
                },
                icon: Icon(Icons.arrow_forward,
                    color: AppThemeSystem.primaryColor, size: 16),
                label: Text(
                  'see_all'.tr(),
                  style: context.body2.copyWith(
                    color: AppThemeSystem.primaryColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),

        // Utiliser Obx() uniquement pour la liste qui doit être réactive
        SizedBox(
          height: context.deviceType == DeviceType.mobile
              ? 280
              : (context.deviceType == DeviceType.tablet ? 320 : 360),
          child: Obx(() {
            // État de chargement initial
            if (controller.isLoadingSimilarProducts.value &&
                controller.currentPage.value == 1) {
              return ListView.builder(
                padding:
                    EdgeInsets.symmetric(horizontal: context.horizontalPadding),
                scrollDirection: Axis.horizontal,
                itemCount: 4,
                itemBuilder: (context, index) =>
                    const ProductShimmerPlaceholder(),
              );
            }

            // Aucun produit similaire trouvé
            if (controller.relatedProducts.isEmpty) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.category,
                      size: 40,
                      color: context.secondaryTextColor,
                    ),
                    SizedBox(height: context.elementSpacing),
                    Text(
                      'product_detail.no_other_products_in_category'.tr(),
                      style: context.body1.copyWith(
                        color: context.secondaryTextColor,
                      ),
                    ),
                  ],
                ),
              );
            }

            // Liste des produits similaires
            return NotificationListener<ScrollNotification>(
              onNotification: (ScrollNotification scrollInfo) {
                // Vérifier si on doit charger plus de produits
                if (controller.hasMoreRelatedProducts.value &&
                    !controller.isLoadingSimilarProducts.value &&
                    scrollInfo.metrics.pixels >
                        scrollInfo.metrics.maxScrollExtent - 200) {
                  // Éviter la modification d'état pendant le build
                  Future.microtask(() {
                    controller.loadNextPage();
                  });
                }
                return false;
              },
              child: ListView.builder(
                padding:
                    EdgeInsets.symmetric(horizontal: context.horizontalPadding),
                scrollDirection: Axis.horizontal,
                itemCount: controller.relatedProducts.length +
                    (controller.hasMoreRelatedProducts.value ? 1 : 0),
                itemBuilder: (context, index) {
                  // Indicateur de chargement à la fin
                  if (index == controller.relatedProducts.length) {
                    return Container(
                      width: 100,
                      margin: EdgeInsets.only(right: context.horizontalPadding),
                      child: Center(
                        child: CircularProgressIndicator(
                          color: AppThemeSystem.primaryColor,
                        ),
                      ),
                    );
                  }

                  // Carte de produit
                  return ProductCard(
                    product: controller.relatedProducts[index],
                    size: ProductCardSize.medium,
                    margin: EdgeInsets.only(right: context.horizontalPadding),
                    heroTag:
                        'related-product-${controller.relatedProducts[index].id}',
                    showCertification: true,
                    onTap: () => controller.navigateToProductDetail(
                        controller.relatedProducts[index]),
                  );
                },
              ),
            );
          }),
        ),
      ],
    );
  }

  Widget _buildBottomBar(BuildContext context) {
    return Container(
      margin: EdgeInsets.symmetric(
          horizontal: context.horizontalPadding,
          vertical: context.elementSpacing),
      padding: EdgeInsets.all(context.horizontalPadding),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: context.borderRadius(BorderRadiusType.large),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          // Bouton Message
          Expanded(
            child: ElevatedButton(
              onPressed: () {
                // Vérifier si l'utilisateur est connecté
                final authService = Get.find<AuthService>();
                if (authService.currentUser == null) {
                  Get.snackbar(
                    'Connexion requise',
                    'Veuillez vous connecter pour envoyer un message',
                    snackPosition: SnackPosition.BOTTOM,
                    backgroundColor: Get.theme.colorScheme.error,
                    colorText: Get.theme.colorScheme.onError,
                  );
                  return;
                }

                // Vérifier que ce n'est pas son propre produit
                int? productUserId;
                int? currentUserId;

                try {
                  if (controller.product.value?.user.id != null) {
                    productUserId = int.tryParse(controller.product.value!.user.id.toString());
                  }

                  if (Get.isRegistered<TempStorageService>()) {
                    currentUserId = Get.find<TempStorageService>().getUserId();
                  }
                } catch (e) {
                  if (kDebugMode) {
                    print('❌ Erreur récupération ID: $e');
                  }
                }

                if (productUserId != null && currentUserId != null && productUserId == currentUserId) {
                  Get.snackbar(
                    'Information',
                    'Vous ne pouvez pas vous envoyer un message à vous-même',
                    snackPosition: SnackPosition.BOTTOM,
                  );
                  return;
                }

                // Naviguer vers la page de chat
                final product = controller.product.value!;
                Get.toNamed(Routes.MESSAGES, arguments: {
                  'user': product.user,
                  'fromProductDetail': true,
                  'productName': product.name,
                });
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF4B5563),
                padding:
                    EdgeInsets.symmetric(vertical: context.elementSpacing),
                shape: RoundedRectangleBorder(
                  borderRadius:
                      context.borderRadius(BorderRadiusType.medium),
                ),
                elevation: context.elevation(ElevationType.low),
              ),
              child: Icon(
                Icons.message_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
          ),
          SizedBox(width: context.elementSpacing / 2),
          // Bouton WhatsApp
          Expanded(
            child: ElevatedButton(
              onPressed: () => controller.contactSellerWhatsApp(),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF25D366),
                padding: EdgeInsets.symmetric(vertical: context.elementSpacing),
                shape: RoundedRectangleBorder(
                  borderRadius: context.borderRadius(BorderRadiusType.medium),
                ),
                elevation: context.elevation(ElevationType.low),
              ),
              child: FaIcon(
                FontAwesomeIcons.whatsapp,
                color: Colors.white,
                size: 20,
              ),
            ),
          ),
          SizedBox(width: context.elementSpacing / 2),
          // Bouton Téléphone
          Expanded(
            child: ElevatedButton(
              onPressed: () => controller.contactSellerCall(),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppThemeSystem.primaryColor,
                padding: EdgeInsets.symmetric(vertical: context.elementSpacing),
                shape: RoundedRectangleBorder(
                  borderRadius: context.borderRadius(BorderRadiusType.medium),
                ),
                elevation: context.elevation(ElevationType.low),
              ),
              child: Icon(
                Icons.phone,
                color: Colors.white,
                size: 20,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    final monthKeys = [
      'month_short.jan',
      'month_short.feb',
      'month_short.mar',
      'month_short.apr',
      'month_short.may',
      'month_short.jun',
      'month_short.jul',
      'month_short.aug',
      'month_short.sep',
      'month_short.oct',
      'month_short.nov',
      'month_short.dec'
    ];
    return '${monthKeys[date.month - 1].tr()} ${date.year}';
  }

  String _getCategoryDisplayName(dynamic category) {
    try {
      // Récupérer la langue actuelle de l'utilisateur
      final currentLocale = Get.locale?.languageCode ?? 'fr';

      // Si la catégorie a des traductions, utiliser la traduction appropriée
      if (category.translations != null &&
          category.translations[currentLocale] != null) {
        return category.translations[currentLocale];
      }

      // Sinon, utiliser le nom par défaut ou translated_name
      return category.translatedName ?? category.name ?? 'not_specified'.tr();
    } catch (e) {
      // En cas d'erreur, retourner le nom par défaut
      return category.name ?? 'not_specified'.tr();
    }
  }

  String _decodeString(String input) {
    // Table de conversion pour les caractères spéciaux courants
    final Map<String, String> replacements = {
      'Ã©': 'é',
      'Ã¨': 'è',
      'Ã ': 'à',
      'Ã¢': 'â',
      'Ã®': 'î',
      'Ã»': 'û',
      'Ã´': 'ô',
      'Ã¶': 'ö',
      'Ã«': 'ë',
      'Ã¯': 'ï',
      'Ã¼': 'ü',
      'Ã§': 'ç',
      'â': '-',
      'Ã‰': 'É',
      'Ãˆ': 'È',
      'Ã€': 'À',
      'Ã‚': 'Â',
      'ÃŽ': 'Î',
      'Ã›': 'Û',
      'Ã"': 'Ô',
      'Ã–': 'Ö',
      'Ã‹': 'Ë',
      // ignore: equal_keys_in_map
      'Ã¯': 'Ï',
      'Ãœ': 'Ü',
      'Ã‡': 'Ç'
    };

    String output = input;
    replacements.forEach((key, value) {
      output = output.replaceAll(key, value);
    });

    return output;
  }

  String _formatPhoneNumber(String phoneNumber) {
    if (phoneNumber.isEmpty) return '';

    // Clean the phone number
    String cleaned = phoneNumber.replaceAll(RegExp(r'[^\d+]'), '');

    // If it starts with +237, format it nicely
    if (cleaned.startsWith('+237')) {
      String number = cleaned.substring(4); // Remove +237
      if (number.length >= 9) {
        // Format as: +237 6XX XX XX XX
        return '+237 ${number.substring(0, 1)}${number.substring(1, 3)} ${number.substring(3, 5)} ${number.substring(5, 7)} ${number.substring(7)}';
      }
    }

    // If it starts with 237, add + and format
    if (cleaned.startsWith('237') && cleaned.length >= 12) {
      String number = cleaned.substring(3); // Remove 237
      return '+237 ${number.substring(0, 1)}${number.substring(1, 3)} ${number.substring(3, 5)} ${number.substring(5, 7)} ${number.substring(7)}';
    }

    // If it starts with 0, replace with +237 and format
    if (cleaned.startsWith('0') && cleaned.length >= 9) {
      String number = cleaned.substring(1); // Remove 0
      if (number.length >= 8) {
        return '+237 ${number.substring(0, 1)}${number.substring(1, 3)} ${number.substring(3, 5)} ${number.substring(5, 7)} ${number.substring(7)}';
      }
    }

    // Default: return the original number if formatting fails
    return phoneNumber;
  }
}
