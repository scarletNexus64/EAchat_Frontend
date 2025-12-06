import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import 'package:eachat/app/data/models/ngoma_user.dart';
import 'package:eachat/app/data/models/ngoma_product.dart';
import 'package:eachat/app/modules/explorer/controllers/explorer_controller.dart';
import 'package:eachat/app/routes/app_pages.dart';
import 'package:eachat/app/utils/theme/app_theme_system.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shimmer/shimmer.dart';
import 'package:tiktoklikescroller/tiktoklikescroller.dart';
import 'package:flutter_svg/svg.dart';

class PremiumProductView extends GetView<ExplorerController> {
  PremiumProductView({super.key});

  // Définir des variables observables pour suivre l'état des favoris et les animations
  final RxInt doubleTapIndex = (-1).obs;
  final RxBool isHeartAnimating = false.obs;
  final RxBool isPriceAnimating = false.obs;
  final RxBool isBadgeAnimating = false.obs;
  // Map pour stocker l'état des favoris par ID de produit
  final RxMap<int, bool> favoriteStatus = <int, bool>{}.obs;
  // Pour les indicateurs de page
  final RxInt currentImageIndex = 0.obs;
  final PageController pageController = PageController();
  // Variables pour les animations sophistiquées
  final RxDouble cardScale = 1.0.obs;
  final RxDouble contentOpacity = 1.0.obs;

  @override
  Widget build(BuildContext context) {
    // Assurez-vous que les produits premium sont chargés
    WidgetsBinding.instance.addPostFrameCallback((_) {
      controller.loadPremiumProducts();
      _preloadFavoriteStatus();
    });

    return Scaffold(
      backgroundColor: AppThemeSystem.blackColor,
      body: Obx(() {
        if (controller.isLoading.value) {
          return _buildLoadingState(context);
        }

        if (controller.premiumProducts.isEmpty) {
          return _buildEmptyState(context);
        }

        return Stack(
          children: [
            // Le carrousel principal des produits
            TikTokStyleFullPageScroller(
              contentSize: controller.premiumProducts.length,
              swipePositionThreshold: 0.2,
              swipeVelocityThreshold: 800,
              animationDuration: const Duration(milliseconds: 250),
              builder: (context, index) {
                final product = controller.premiumProducts[index];
                return RepaintBoundary(
                  child: _buildProductCard(product, index, context),
                );
              },
            ),
          ],
        );
      }),
    );
  }

  // Préchargez l'état des favoris pour tous les produits premium
  Future<void> _preloadFavoriteStatus() async {
    for (var product in controller.premiumProducts) {
      bool isFavorite = await controller.isProductInWishlist(product.id);
      favoriteStatus[product.id] = isFavorite;
    }
  }

  // Animation de feedback lors des transitions d'images
  void _triggerImageTransitionFeedback() {
    // Vibration légère pour le feedback haptique
    Future.delayed(const Duration(milliseconds: 50), () {
      // Animation subtile des indicateurs
      isPriceAnimating.value = true;
      Future.delayed(const Duration(milliseconds: 200), () {
        isPriceAnimating.value = false;
      });
    });
  }

  Widget _buildLoadingState(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppThemeSystem.blackColor,
            AppThemeSystem.grey900,
          ],
        ),
      ),
      child: Shimmer.fromColors(
        baseColor: AppThemeSystem.grey800,
        highlightColor: AppThemeSystem.grey700,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Logo animation
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppThemeSystem.whiteColor,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppThemeSystem.primaryColor.withValues(alpha: 0.4),
                    blurRadius: 25,
                    spreadRadius: 8,
                  ),
                  BoxShadow(
                    color: AppThemeSystem.secondaryColor.withValues(alpha: 0.2),
                    blurRadius: 15,
                    spreadRadius: 3,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 40),
            // Product card shimmer
            Container(
              width: double.infinity,
              height: 70,
              margin: const EdgeInsets.symmetric(horizontal: 40, vertical: 8),
              decoration: BoxDecoration(
                color: AppThemeSystem.whiteColor,
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            Container(
              width: double.infinity,
              height: 40,
              margin: const EdgeInsets.symmetric(horizontal: 70, vertical: 8),
              decoration: BoxDecoration(
                color: AppThemeSystem.whiteColor,
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            const SizedBox(height: 30),
            // Action buttons shimmer
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: const BoxDecoration(
                    color: AppThemeSystem.whiteColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 30),
                Container(
                  width: 50,
                  height: 50,
                  decoration: const BoxDecoration(
                    color: AppThemeSystem.whiteColor,
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppThemeSystem.primaryColor.withValues(alpha: 0.9),
            AppThemeSystem.secondaryColor.withValues(alpha: 0.8),
            AppThemeSystem.blackColor,
          ],
          stops: const [0.0, 0.5, 1.0],
        ),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  colors: [
                    AppThemeSystem.primaryColor.withValues(alpha: 0.3),
                    AppThemeSystem.secondaryColor.withValues(alpha: 0.2),
                    AppThemeSystem.tertiaryColor.withValues(alpha: 0.1),
                  ],
                ),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppThemeSystem.primaryColor.withValues(alpha: 0.4),
                    blurRadius: 25,
                    spreadRadius: 8,
                  ),
                  BoxShadow(
                    color: AppThemeSystem.secondaryColor.withValues(alpha: 0.3),
                    blurRadius: 15,
                    spreadRadius: 3,
                  )
                ],
              ),
              child: Icon(
                Icons.workspace_premium,
                size: 80,
                color: AppThemeSystem.primaryColor,
              ),
            ),
            const SizedBox(height: 32),
            Text(
              "no_premium_products".tr(),
              style: context
                  .textStyle(
                FontSizeType.h3,
                fontWeight: FontWeight.w600,
                color: AppThemeSystem.whiteColor,
                shadows: [],
              )
                  .copyWith(
                shadows: [
                  Shadow(
                    color: AppThemeSystem.blackColor.withValues(alpha: 0.5),
                    blurRadius: 5,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: EdgeInsets.symmetric(
                  horizontal: context.horizontalPadding * 2),
              child: Text(
                "premium_ads_coming_soon".tr(),
                style: context.textStyle(
                  FontSizeType.body1,
                  color: AppThemeSystem.whiteColor.withValues(alpha: 0.9),
                  height: 1.5,
                  shadows: [],
                ),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 48),
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(30),
                gradient: LinearGradient(
                  colors: [
                    AppThemeSystem.whiteColor,
                    AppThemeSystem.whiteColor.withValues(alpha: 0.95),
                  ],
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppThemeSystem.primaryColor.withValues(alpha: 0.5),
                    blurRadius: 15,
                    spreadRadius: 3,
                  ),
                  BoxShadow(
                    color: AppThemeSystem.secondaryColor.withValues(alpha: 0.3),
                    blurRadius: 8,
                    spreadRadius: 1,
                  ),
                ],
              ),
              child: ElevatedButton.icon(
                onPressed: () => controller.loadPremiumProducts(),
                style: ElevatedButton.styleFrom(
                  foregroundColor: AppThemeSystem.primaryColor,
                  backgroundColor: AppThemeSystem.whiteColor,
                  padding: EdgeInsets.symmetric(
                    horizontal: context.horizontalPadding * 1.5,
                    vertical: context.elementSpacing,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                ),
                icon: Icon(Icons.refresh, color: AppThemeSystem.primaryColor),
                label: Text(
                  "refresh".tr(),
                  style: context.textStyle(
                    FontSizeType.button,
                    color: AppThemeSystem.primaryColor,
                    fontWeight: FontWeight.bold,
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

  Widget _buildProductCard(Product product, int index, BuildContext context) {
    // Initialiser l'état du favori si pas encore fait
    if (!favoriteStatus.containsKey(product.id)) {
      // Valeur par défaut pendant que nous vérifions
      favoriteStatus[product.id] = false;
      controller.isProductInWishlist(product.id).then((value) {
        favoriteStatus[product.id] = value;
      });
    }

    // Récupérer la taille de l'écran pour le design responsive
    final Size screenSize = MediaQuery.of(context).size;
    final double statusBarHeight = MediaQuery.of(context).padding.top;

    return GestureDetector(
      onDoubleTap: () async {
        // Animations multiples pour un feedback visuel riche
        isPriceAnimating.value = true;
        isBadgeAnimating.value = true;

        // Mise à jour immédiate de l'état du favori (UI)
        favoriteStatus[product.id] = !favoriteStatus.containsKey(product.id)
            ? true
            : !favoriteStatus[product.id]!;

        // Mettre à jour le backend
        await controller.toggleFavorite(product);

        // Déclencher l'animation du cœur central
        doubleTapIndex.value = index;
        isHeartAnimating.value = true;

        Future.delayed(const Duration(milliseconds: 800), () {
          isHeartAnimating.value = false;
          doubleTapIndex.value = -1;
          isPriceAnimating.value = false;
          isBadgeAnimating.value = false;
        });
      },
      onTap: () {
        // Animation de tap avec scale
        cardScale.value = 0.95;
        Future.delayed(const Duration(milliseconds: 150), () {
          cardScale.value = 1.0;
        });
        controller.navigateToProductDetail(product);
      },
      onTapDown: (_) => cardScale.value = 0.98,
      onTapUp: (_) => cardScale.value = 1.0,
      onTapCancel: () => cardScale.value = 1.0,
      child: Obx(() => AnimatedScale(
            scale: cardScale.value,
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
            child: Container(
              width: screenSize.width,
              height: screenSize.height,
              color: AppThemeSystem.blackColor,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // Galerie d'images avec PageView si produit a plusieurs images
                  _buildImageGallery(product, screenSize),

                  // Overlay gradients pour la lisibilité
                  _buildOverlayGradients(),

                  // Contenu du produit (informations détaillées)
                  _buildAnimatedProductContent(product, context, screenSize),

                  // Animation de cœur lors du double tap
                  _buildHeartAnimation(index),

                  // Prix badge
                  Positioned(
                    top: statusBarHeight + 60,
                    left: 16,
                    child: _buildAnimatedPriceBadge(product, context),
                  ),

                  // Badges et indicateurs
                  Positioned(
                    top: statusBarHeight + 60,
                    right: 16,
                    child: _buildAnimatedPremiumBadge(context),
                  ),

                  // Indicateurs image (si plusieurs images)
                  if (product.images.length > 1)
                    Positioned(
                      bottom: 200,
                      left: 0,
                      right: 0,
                      child: _buildImageIndicators(product),
                    ),

                  // Swipe indicators
                  _buildSwipeIndicators(context, product),
                ],
              ),
            ),
          )),
    );
  }

  Widget _buildImageGallery(Product product, Size screenSize) {
    if (product.images.length <= 1) {
      // Si une seule image, afficher directement
      return Hero(
        tag: 'premium-${product.id}',
        child: SizedBox(
          width: screenSize.width,
          height: screenSize.height,
          child: CachedNetworkImage(
            imageUrl: product.images.first.imageUrl,
            fit: BoxFit.cover,
            alignment: Alignment.center,
            placeholder: (context, url) => Container(
              color: AppThemeSystem.blackColor,
              child: _buildImagePlaceholder(),
            ),
            errorWidget: (context, url, error) => Container(
              color: AppThemeSystem.blackColor,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.broken_image,
                        color: AppThemeSystem.whiteColor.withValues(alpha: 0.6),
                        size: 60),
                    const SizedBox(height: 16),
                    Text(
                      "Image non disponible",
                      style: TextStyle(
                          color:
                              AppThemeSystem.whiteColor.withValues(alpha: 0.6)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    } else {
      // Si plusieurs images, utiliser PageView avec transitions améliorées
      return PageView.builder(
        controller: pageController,
        onPageChanged: (index) {
          currentImageIndex.value = index;
          // Animation de feedback lors du changement d'image
          _triggerImageTransitionFeedback();
        },
        itemCount: product.images.length,
        itemBuilder: (context, imageIndex) {
          return AnimatedBuilder(
            animation: pageController,
            builder: (context, child) {
              double value = 1.0;
              if (pageController.position.haveDimensions &&
                  pageController.page != null) {
                double pageValue = pageController.page!;
                value = pageValue - imageIndex;
                value = (1 - (value.abs() * 0.3)).clamp(0.0, 1.0);
              }

              return Transform.scale(
                scale: Curves.easeOut.transform(value),
                child: Opacity(
                  opacity: value.clamp(0.0, 1.0),
                  child: Hero(
                    tag: 'premium-${product.id}-$imageIndex',
                    child: Container(
                      width: screenSize.width,
                      height: screenSize.height,
                      decoration: BoxDecoration(
                        boxShadow: [
                          BoxShadow(
                            color: AppThemeSystem.blackColor
                                .withValues(alpha: 0.3),
                            blurRadius: 20 * (1 - value),
                            spreadRadius: 5 * (1 - value),
                          ),
                        ],
                      ),
                      child: CachedNetworkImage(
                        imageUrl: product.images[imageIndex].imageUrl,
                        fit: BoxFit.cover,
                        alignment: Alignment.center,
                        placeholder: (context, url) => Container(
                          color: AppThemeSystem.blackColor,
                          child: _buildImagePlaceholder(),
                        ),
                        errorWidget: (context, url, error) => Container(
                          color: AppThemeSystem.blackColor,
                          child: Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.broken_image,
                                    color: AppThemeSystem.whiteColor
                                        .withValues(alpha: 0.6),
                                    size: 60),
                                const SizedBox(height: 16),
                                Text(
                                  "Image non disponible",
                                  style: TextStyle(
                                      color: AppThemeSystem.whiteColor
                                          .withValues(alpha: 0.6)),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          );
        },
      );
    }
  }

  Widget _buildImagePlaceholder() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(
            valueColor:
                AlwaysStoppedAnimation<Color>(AppThemeSystem.primaryColor),
            strokeWidth: 2,
          ),
          const SizedBox(height: 16),
          Text(
            "Chargement de l'image...",
            style: TextStyle(
              color: AppThemeSystem.whiteColor.withValues(alpha: 0.7),
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOverlayGradients() {
    return Builder(builder: (context) {
      final isDark = Theme.of(context).brightness == Brightness.dark;
      final shadowColor = isDark
          ? AppThemeSystem.blackColor
          : AppThemeSystem.darkBackgroundColor;

      return Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              shadowColor.withValues(alpha: 0.4),
              Colors.transparent,
              Colors.transparent,
              shadowColor.withValues(alpha: 0.8),
            ],
            stops: const [0.0, 0.2, 0.7, 1.0],
          ),
        ),
      );
    });
  }

  Widget _buildAnimatedProductContent(
      Product product, BuildContext context, Size screenSize) {
    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: Obx(() => AnimatedOpacity(
            duration: const Duration(milliseconds: 500),
            opacity: contentOpacity.value.clamp(0.0, 1.0),
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0.0, end: 1.0),
              duration: const Duration(milliseconds: 800),
              curve: Curves.easeOutCubic,
              builder: (context, slideValue, child) {
                return Transform.translate(
                  offset: Offset(0, 50 * (1 - slideValue)),
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          (Theme.of(context).brightness == Brightness.dark
                                  ? AppThemeSystem.blackColor
                                  : AppThemeSystem.darkBackgroundColor)
                              .withValues(alpha: 0.7),
                          (Theme.of(context).brightness == Brightness.dark
                                  ? AppThemeSystem.blackColor
                                  : AppThemeSystem.darkBackgroundColor)
                              .withValues(alpha: 0.9),
                        ],
                        stops: const [0.0, 0.5, 1.0],
                      ),
                    ),
                    child: Container(
                      padding: EdgeInsets.only(
                        left: context.horizontalPadding,
                        right: context.horizontalPadding,
                        top: context.elementSpacing * 2,
                        bottom: MediaQuery.of(context).padding.bottom +
                            context.elementSpacing * 2,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Titre du produit avec animation staggered
                          TweenAnimationBuilder<double>(
                            tween: Tween<double>(begin: 0.0, end: 1.0),
                            duration: Duration(milliseconds: 600 + (100)),
                            curve: Curves.easeOutBack,
                            builder: (context, titleValue, child) {
                              return Transform.translate(
                                offset: Offset(-30 * (1 - titleValue), 0),
                                child: Opacity(
                                  opacity: titleValue.clamp(0.0, 1.0),
                                  child: Text(
                                    product.name,
                                    style: context
                                        .textStyle(
                                      context.deviceType == DeviceType.mobile
                                          ? FontSizeType.h4
                                          : FontSizeType.h3,
                                      fontWeight: FontWeight.bold,
                                      color: AppThemeSystem.whiteColor,
                                      shadows: [],
                                    )
                                        .copyWith(
                                      letterSpacing: 0.5,
                                      shadows: [
                                        Shadow(
                                          offset: const Offset(0, 1),
                                          blurRadius: 3,
                                          color: AppThemeSystem.blackColor
                                              .withValues(alpha: 0.7),
                                        ),
                                      ],
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              );
                            },
                          ),

                          SizedBox(height: context.elementSpacing),

                          // Catégorie et emplacement avec animation
                          TweenAnimationBuilder<double>(
                            tween: Tween<double>(begin: 0.0, end: 1.0),
                            duration: Duration(milliseconds: 700 + (150)),
                            curve: Curves.easeOutBack,
                            builder: (context, categoryValue, child) {
                              return Transform.translate(
                                offset: Offset(-20 * (1 - categoryValue), 0),
                                child: Opacity(
                                  opacity: categoryValue.clamp(0.0, 1.0),
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.category_outlined,
                                        color: AppThemeSystem.primaryColor,
                                        size: 16,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        product.category.displayName,
                                        style: context.textStyle(
                                          FontSizeType.body2,
                                          color: AppThemeSystem.whiteColor
                                              .withValues(alpha: 0.9),
                                          fontWeight: FontWeight.w500,
                                          shadows: [],
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      Icon(
                                        Icons.location_on_outlined,
                                        color: AppThemeSystem.primaryColor,
                                        size: 16,
                                      ),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          product.location.name,
                                          style: context.textStyle(
                                            FontSizeType.body2,
                                            color: AppThemeSystem.whiteColor
                                                .withValues(alpha: 0.9),
                                            fontWeight: FontWeight.w500,
                                            shadows: [],
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),

                          SizedBox(height: context.elementSpacing),

                          // Description avec animation
                          TweenAnimationBuilder<double>(
                            tween: Tween<double>(begin: 0.0, end: 1.0),
                            duration: Duration(milliseconds: 800 + (200)),
                            curve: Curves.easeOutBack,
                            builder: (context, descValue, child) {
                              return Transform.translate(
                                offset: Offset(-15 * (1 - descValue), 0),
                                child: Opacity(
                                  opacity: descValue.clamp(0.0, 1.0),
                                  child: Text(
                                    product.description?.toString() ??
                                        'Aucune description disponible',
                                    style: context
                                        .textStyle(
                                          FontSizeType.body1,
                                          color: AppThemeSystem.whiteColor
                                              .withValues(alpha: 0.9),
                                          height: 1.4,
                                          shadows: [],
                                        )
                                        .copyWith(letterSpacing: 0.3),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              );
                            },
                          ),

                          SizedBox(height: context.elementSpacing * 1.5),

                          // Profil vendeur et actions avec animation
                          TweenAnimationBuilder<double>(
                            tween: Tween<double>(begin: 0.0, end: 1.0),
                            duration: Duration(milliseconds: 900 + (250)),
                            curve: Curves.easeOutBack,
                            builder: (context, actionsValue, child) {
                              return Transform.translate(
                                offset: Offset(0, 20 * (1 - actionsValue)),
                                child: Opacity(
                                  opacity: actionsValue.clamp(0.0, 1.0),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      _buildSellerProfile(
                                          product.user, context),
                                      _buildActionButtons(product, context),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          )),
    );
  }

  Widget _buildHeartAnimation(int index) {
    return Obx(() {
      return AnimatedOpacity(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
        opacity: (doubleTapIndex.value == index && isHeartAnimating.value)
            ? 0.85
            : 0.0,
        child: Center(
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(
              begin: 0.0,
              end: (doubleTapIndex.value == index && isHeartAnimating.value)
                  ? 1.0
                  : 0.0,
            ),
            duration: const Duration(milliseconds: 500),
            curve: Curves.elasticOut,
            builder: (context, value, child) {
              return Transform.scale(
                scale: value,
                child: Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    color: AppThemeSystem.whiteColor.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Icon(
                      Icons.favorite,
                      color: AppThemeSystem.errorColor.withValues(alpha: 0.9),
                      size: 80,
                      shadows: [
                        Shadow(
                          color:
                              AppThemeSystem.blackColor.withValues(alpha: 0.5),
                          blurRadius: 15,
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      );
    });
  }

  Widget _buildAnimatedPriceBadge(Product product, BuildContext context) {
    return Obx(() => TweenAnimationBuilder<double>(
          tween: Tween<double>(
            begin: 1.0,
            end: isPriceAnimating.value ? 1.15 : 1.0,
          ),
          duration: const Duration(milliseconds: 300),
          curve: Curves.elasticOut,
          builder: (context, scale, child) {
            return Transform.scale(
              scale: scale,
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: context.elementSpacing,
                  vertical: context.elementSpacing * 0.6,
                ),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppThemeSystem.blackColor.withValues(alpha: 0.8),
                      AppThemeSystem.blackColor.withValues(alpha: 0.6),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(
                    color: isPriceAnimating.value
                        ? AppThemeSystem.primaryColor
                        : AppThemeSystem.primaryColor.withValues(alpha: 0.8),
                    width: isPriceAnimating.value ? 3 : 2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppThemeSystem.primaryColor.withValues(
                        alpha: isPriceAnimating.value ? 0.7 : 0.4,
                      ),
                      blurRadius: isPriceAnimating.value ? 15 : 8,
                      spreadRadius: isPriceAnimating.value ? 3 : 1,
                    ),
                    BoxShadow(
                      color: AppThemeSystem.blackColor.withValues(alpha: 0.5),
                      blurRadius: 4,
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TweenAnimationBuilder<double>(
                      tween: Tween<double>(
                        begin: 0.0,
                        end: isPriceAnimating.value ? 1.0 : 0.0,
                      ),
                      duration: const Duration(milliseconds: 400),
                      builder: (context, rotation, child) {
                        return Transform.rotate(
                          angle:
                              rotation * 6.28, // 2 * pi pour rotation complète
                          child: Icon(
                            Icons.monetization_on_outlined,
                            color: AppThemeSystem.primaryColor,
                            size: 18,
                          ),
                        );
                      },
                    ),
                    const SizedBox(width: 6),
                    Text(
                      product.getPriceDisplay(),
                      style: context.textStyle(
                        FontSizeType.body1,
                        color: AppThemeSystem.whiteColor,
                        fontWeight: FontWeight.bold,
                        shadows: [],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ));
  }

  Widget _buildAnimatedPremiumBadge(BuildContext context) {
    return Obx(() => TweenAnimationBuilder<double>(
          tween: Tween<double>(
            begin: 1.0,
            end: isBadgeAnimating.value ? 1.1 : 1.0,
          ),
          duration: const Duration(milliseconds: 400),
          curve: Curves.elasticOut,
          builder: (context, scale, child) {
            return Transform.scale(
              scale: scale,
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: context.elementSpacing,
                  vertical: context.elementSpacing * 0.6,
                ),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppThemeSystem.primaryColor.withValues(alpha: 0.9),
                      AppThemeSystem.secondaryColor.withValues(alpha: 0.8),
                      AppThemeSystem.tertiaryColor.withValues(alpha: 0.7),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(
                    color: isBadgeAnimating.value
                        ? AppThemeSystem.whiteColor
                        : AppThemeSystem.whiteColor.withValues(alpha: 0.3),
                    width: isBadgeAnimating.value ? 2 : 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppThemeSystem.primaryColor.withValues(
                        alpha: isBadgeAnimating.value ? 0.8 : 0.6,
                      ),
                      blurRadius: isBadgeAnimating.value ? 20 : 12,
                      spreadRadius: isBadgeAnimating.value ? 4 : 2,
                    ),
                    BoxShadow(
                      color: AppThemeSystem.secondaryColor.withValues(
                        alpha: isBadgeAnimating.value ? 0.6 : 0.4,
                      ),
                      blurRadius: isBadgeAnimating.value ? 12 : 6,
                      spreadRadius: isBadgeAnimating.value ? 2 : 1,
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TweenAnimationBuilder<double>(
                      tween: Tween<double>(
                        begin: 0.0,
                        end: isBadgeAnimating.value ? 1.0 : 0.0,
                      ),
                      duration: const Duration(milliseconds: 600),
                      curve: Curves.bounceOut,
                      builder: (context, bounce, child) {
                        return Transform.scale(
                          scale: 1.0 + (bounce * 0.3),
                          child: Icon(
                            Icons.workspace_premium,
                            color: AppThemeSystem.whiteColor,
                            size: 18,
                          ),
                        );
                      },
                    ),
                    const SizedBox(width: 6),
                    ShaderMask(
                      shaderCallback: (bounds) => LinearGradient(
                        colors: isBadgeAnimating.value
                            ? [
                                AppThemeSystem.whiteColor,
                                AppThemeSystem.whiteColor
                                    .withValues(alpha: 0.8),
                                AppThemeSystem.whiteColor,
                              ]
                            : [
                                AppThemeSystem.whiteColor,
                                AppThemeSystem.whiteColor
                              ],
                      ).createShader(bounds),
                      child: Text(
                        "PREMIUM",
                        style: context
                            .textStyle(
                          FontSizeType.caption,
                          color: AppThemeSystem.whiteColor,
                          fontWeight: FontWeight.bold,
                          shadows: [],
                        )
                            .copyWith(
                          letterSpacing: 0.8,
                          shadows: [
                            Shadow(
                              color: AppThemeSystem.blackColor
                                  .withValues(alpha: 0.3),
                              blurRadius: 2,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ));
  }

  Widget _buildImageIndicators(Product product) {
    return Obx(() {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: AppThemeSystem.blackColor.withValues(alpha: 0.4),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: AppThemeSystem.primaryColor.withValues(alpha: 0.3),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: AppThemeSystem.blackColor.withValues(alpha: 0.6),
              blurRadius: 10,
              spreadRadius: 2,
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: List.generate(
            product.images.length,
            (index) => TweenAnimationBuilder<double>(
              tween: Tween<double>(
                begin: currentImageIndex.value == index ? 0.0 : 1.0,
                end: currentImageIndex.value == index ? 1.0 : 0.0,
              ),
              duration: const Duration(milliseconds: 400),
              curve: Curves.elasticOut,
              builder: (context, animation, child) {
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: currentImageIndex.value == index
                      ? 20 + (animation * 5)
                      : 8,
                  height: 8 + (animation * 2),
                  decoration: BoxDecoration(
                    gradient: currentImageIndex.value == index
                        ? LinearGradient(
                            colors: [
                              AppThemeSystem.primaryColor,
                              AppThemeSystem.secondaryColor,
                              AppThemeSystem.primaryColor,
                            ],
                          )
                        : null,
                    color: currentImageIndex.value != index
                        ? AppThemeSystem.whiteColor.withValues(alpha: 0.5)
                        : null,
                    borderRadius: BorderRadius.circular(5),
                    boxShadow: currentImageIndex.value == index
                        ? [
                            BoxShadow(
                              color: AppThemeSystem.primaryColor
                                  .withValues(alpha: 0.7),
                              blurRadius: 6 + (animation * 4),
                              spreadRadius: 1 + animation,
                            ),
                            BoxShadow(
                              color: AppThemeSystem.secondaryColor
                                  .withValues(alpha: 0.4),
                              blurRadius: 3 + (animation * 2),
                              spreadRadius: animation,
                            ),
                          ]
                        : [],
                  ),
                );
              },
            ),
          ),
        ),
      );
    });
  }

  Widget _buildSwipeIndicators(BuildContext context, Product product) {
    // Ne montrer que si plusieurs images ou plusieurs produits
    if (product.images.length <= 1 && controller.premiumProducts.length <= 1) {
      return const SizedBox.shrink();
    }

    return Stack(
      children: [
        // Indicateur horizontal (pour multiple images)
        if (product.images.length > 1)
          Positioned(
            top: MediaQuery.of(context).size.height / 2,
            left: 10,
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppThemeSystem.blackColor.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.swipe,
                    color: AppThemeSystem.whiteColor.withValues(alpha: 0.7),
                    size: 16,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    "${currentImageIndex.value + 1}/${product.images.length}",
                    style: TextStyle(
                      color: AppThemeSystem.whiteColor.withValues(alpha: 0.7),
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),

        // Indicateur vertical (pour passer au produit suivant)
        if (controller.premiumProducts.length > 1)
          Positioned(
            right: 10,
            bottom: 180,
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppThemeSystem.blackColor.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                children: [
                  Icon(
                    Icons.keyboard_arrow_up,
                    color: AppThemeSystem.whiteColor.withValues(alpha: 0.7),
                    size: 16,
                  ),
                  const SizedBox(height: 4),
                  RotatedBox(
                    quarterTurns: 1,
                    child: Icon(
                      Icons.swipe,
                      color: AppThemeSystem.whiteColor.withValues(alpha: 0.7),
                      size: 16,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildSellerProfile(User seller, BuildContext context) {
    return Material(
      color: AppThemeSystem.whiteColor.withValues(alpha: 0.0),
      child: InkWell(
        onTap: () {
          final userId = int.parse(seller.id.toString());
          Get.toNamed(Routes.OTHERPROFILE, arguments: {'user_id': userId});
        },
        borderRadius: BorderRadius.circular(40),
        child: Ink(
          decoration: BoxDecoration(
            color: AppThemeSystem.blackColor.withValues(alpha: 0.3),
            borderRadius: BorderRadius.circular(40),
            border: Border.all(
              color: AppThemeSystem.primaryColor.withValues(alpha: 0.3),
              width: 1,
            ),
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: context.elementSpacing * 0.8,
              vertical: context.elementSpacing * 0.5,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppThemeSystem.primaryColor.withValues(alpha: 0.6),
                      width: 2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppThemeSystem.blackColor.withValues(alpha: 0.4),
                        blurRadius: 4,
                      ),
                    ],
                  ),
                  child: Hero(
                    tag: 'seller-${seller.id}',
                    child: CircleAvatar(
                      backgroundImage: CachedNetworkImageProvider(
                        seller.profile.toString(),
                      ),
                      radius: 18,
                      backgroundColor: AppThemeSystem.grey800,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Text(
                          seller.username,
                          style: context.textStyle(
                            FontSizeType.body2,
                            fontWeight: FontWeight.bold,
                            color: AppThemeSystem.whiteColor,
                            shadows: [],
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          Icons.verified,
                          color: AppThemeSystem.primaryColor,
                          size: 14,
                        ),
                      ],
                    ),
                    Text(
                      "Voir profil",
                      style: context.textStyle(
                        FontSizeType.overline,
                        color:
                            AppThemeSystem.primaryColor.withValues(alpha: 0.8),
                            shadows: [],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActionButtons(Product product, BuildContext context) {
    return Row(
      children: [
        _buildWhatsAppButton(
          onTap: () => controller.contactSeller(product),
          context: context,
        ),
        const SizedBox(width: 12),
        _buildFavoriteButton(product, context),
      ],
    );
  }

  Widget _buildWhatsAppButton({
    required VoidCallback onTap,
    required BuildContext context,
  }) {
    return Material(
      color: AppThemeSystem.whiteColor.withValues(alpha: 0.0),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(30),
        child: Tooltip(
          message: 'Contacter sur WhatsApp',
          child: Ink(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                colors: [
                  const Color(0xFF25D366),
                  const Color(0xFF128C7E),
                ],
              ),
              shape: BoxShape.circle,
              border: Border.all(
                color: AppThemeSystem.whiteColor.withValues(alpha: 0.3),
                width: 2,
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF25D366).withValues(alpha: 0.6),
                  blurRadius: 8,
                  spreadRadius: 2,
                ),
                BoxShadow(
                  color: AppThemeSystem.blackColor.withValues(alpha: 0.3),
                  blurRadius: 4,
                ),
              ],
            ),
            child: Padding(
              padding: EdgeInsets.all(context.elementSpacing),
              child: SvgPicture.asset(
                'assets/icons/whatsapp.svg',
                height: 22,
                width: 22,
                colorFilter: const ColorFilter.mode(
                    AppThemeSystem.whiteColor, BlendMode.srcIn),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFavoriteButton(Product product, BuildContext context) {
    return Obx(() {
      final isFavorite = favoriteStatus[product.id] ?? false;

      return Material(
        color: AppThemeSystem.whiteColor.withValues(alpha: 0.0),
        child: InkWell(
          onTap: () async {
            // Mettre à jour l'UI immédiatement
            favoriteStatus[product.id] = !isFavorite;
            // Puis mettre à jour le backend
            await controller.toggleFavorite(product);
          },
          borderRadius: BorderRadius.circular(30),
          child: Tooltip(
            message: isFavorite ? 'Retirer des favoris' : 'Ajouter aux favoris',
            child: Ink(
              decoration: BoxDecoration(
                color: AppThemeSystem.blackColor.withValues(alpha: 0.4),
                shape: BoxShape.circle,
                border: Border.all(
                  color: isFavorite
                      ? AppThemeSystem.errorColor.withValues(alpha: 0.7)
                      : AppThemeSystem.primaryColor.withValues(alpha: 0.4),
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: isFavorite
                        ? AppThemeSystem.errorColor.withValues(alpha: 0.4)
                        : AppThemeSystem.blackColor.withValues(alpha: 0.3),
                    blurRadius: 4,
                  ),
                ],
              ),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                padding: EdgeInsets.all(context.elementSpacing),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  transitionBuilder:
                      (Widget child, Animation<double> animation) {
                    return ScaleTransition(
                      scale: animation,
                      child: child,
                    );
                  },
                  child: Icon(
                    isFavorite ? Icons.favorite : Icons.favorite_border,
                    key: ValueKey<bool>(isFavorite),
                    color: isFavorite
                        ? AppThemeSystem.errorColor
                        : AppThemeSystem.whiteColor,
                    size: 22,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    });
  }
}
