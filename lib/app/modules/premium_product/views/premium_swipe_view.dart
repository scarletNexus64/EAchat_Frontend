import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import 'package:eachat/app/data/models/ngoma_product.dart';
import 'package:eachat/app/modules/explorer/controllers/explorer_controller.dart';
import 'package:eachat/app/routes/app_pages.dart';
import 'package:eachat/app/utils/theme/app_theme_system.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_card_swiper/flutter_card_swiper.dart';

class PremiumSwipeView extends GetView<ExplorerController> {
  PremiumSwipeView({super.key});

  final CardSwiperController swiperController = CardSwiperController();
  final RxInt currentIndex = 0.obs;
  final RxMap<int, bool> favoriteStatus = <int, bool>{}.obs;
  final RxBool isDetailExpanded = false.obs;

  @override
  Widget build(BuildContext context) {
    // Load premium products
    WidgetsBinding.instance.addPostFrameCallback((_) {
      controller.loadPremiumProducts();
      _preloadFavoriteStatus();
    });

    return Scaffold(
      backgroundColor: context.backgroundColor,
      body: Obx(() {
        if (controller.isLoading.value) {
          return _buildLoadingState(context);
        }

        if (controller.premiumProducts.isEmpty) {
          return _buildEmptyState(context);
        }

        return Stack(
          children: [
            // Background gradient
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    context.surfaceColor,
                    context.backgroundColor,
                  ],
                ),
              ),
            ),

            // Main swiper cards
            CardSwiper(
              controller: swiperController,
              cardsCount: controller.premiumProducts.length,
              onSwipe: _onSwipe,
              onUndo: _onUndo,
              numberOfCardsDisplayed: 3,
              backCardOffset: const Offset(40, 40),
              padding: EdgeInsets.only(
                top: MediaQuery.of(context).padding.top + 100,
                left: 20,
                right: 20,
                bottom: 100,
              ),
              cardBuilder: (context, index, horizontalThresholdPercentage, verticalThresholdPercentage) {
                final product = controller.premiumProducts[index];
                currentIndex.value = index;
                return _buildProductCard(product, index, context);
              },
            ),

            // Top bar with stats
            _buildTopBar(context),

            // Bottom action buttons
            _buildBottomActions(context),
          ],
        );
      }),
    );
  }

  Widget _buildTopBar(BuildContext context) {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: Container(
        padding: EdgeInsets.only(
          top: MediaQuery.of(context).padding.top + 10,
          left: 20,
          right: 20,
          bottom: 10,
        ),
        decoration: BoxDecoration(
          color: context.surfaceColor.withValues(alpha: 0.95),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Logo
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppThemeSystem.primaryColor,
                        AppThemeSystem.secondaryColor,
                      ],
                    ),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.star,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  'Premium Explorer',
                  style: context.textStyle(
                    FontSizeType.h5,
                    fontWeight: FontWeight.bold,
                    color: context.primaryTextColor,
                    shadows: [],
                  ),
                ),
              ],
            ),

            // Stats
            Obx(() => Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: context.backgroundColor,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: AppThemeSystem.primaryColor.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.layers,
                    size: 16,
                    color: AppThemeSystem.primaryColor,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${currentIndex.value + 1} / ${controller.premiumProducts.length}',
                    style: context.textStyle(
                      FontSizeType.body2,
                      color: context.primaryTextColor,
                      fontWeight: FontWeight.w600,
                      shadows: [],
                    ),
                  ),
                ],
              ),
            )),
          ],
        ),
      ),
    );
  }

  Widget _buildProductCard(Product product, int index, BuildContext context) {
    return Hero(
      tag: 'premium-swipe-${product.id}',
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.15),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Product image with PageView for multiple images
              _buildImageSection(product, context),

              // Gradient overlay
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.7),
                      Colors.black.withValues(alpha: 0.9),
                    ],
                    stops: const [0.0, 0.5, 0.8, 1.0],
                  ),
                ),
              ),

              // Product information
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: _buildProductInfo(product, context),
              ),

              // Price badge
              Positioned(
                top: 20,
                left: 20,
                child: _buildPriceBadge(product, context),
              ),

              // Certification badges
              if (product.isCertified)
                Positioned(
                  top: 20,
                  right: 20,
                  child: _buildCertificationBadge(product, context),
                ),

              // Like/Dislike indicators
              _buildSwipeIndicators(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildImageSection(Product product, BuildContext context) {
    if (product.images.isEmpty) {
      return Container(
        color: AppThemeSystem.grey200,
        child: Center(
          child: Icon(
            Icons.image_not_supported,
            size: 50,
            color: AppThemeSystem.grey500,
          ),
        ),
      );
    }

    if (product.images.length == 1) {
      return CachedNetworkImage(
        imageUrl: product.images.first.imageUrl,
        fit: BoxFit.cover,
        placeholder: (context, url) => Container(
          color: AppThemeSystem.grey200,
          child: const Center(
            child: CircularProgressIndicator(),
          ),
        ),
        errorWidget: (context, url, error) => Container(
          color: AppThemeSystem.grey200,
          child: const Icon(Icons.error),
        ),
      );
    }

    // Multiple images - use PageView
    return PageView.builder(
      itemCount: product.images.length,
      itemBuilder: (context, index) {
        return CachedNetworkImage(
          imageUrl: product.images[index].imageUrl,
          fit: BoxFit.cover,
          placeholder: (context, url) => Container(
            color: AppThemeSystem.grey200,
            child: const Center(
              child: CircularProgressIndicator(),
            ),
          ),
          errorWidget: (context, url, error) => Container(
            color: AppThemeSystem.grey200,
            child: const Icon(Icons.error),
          ),
        );
      },
    );
  }

  Widget _buildProductInfo(Product product, BuildContext context) {
    return GestureDetector(
      onTap: () {
        isDetailExpanded.value = !isDetailExpanded.value;
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.3),
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Product name and category
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.name,
                        style: context.textStyle(
                          FontSizeType.h4,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          shadows: [],
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(
                            Icons.category_outlined,
                            size: 14,
                            color: Colors.white.withValues(alpha: 0.8),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            product.category.displayName,
                            style: context.textStyle(
                              FontSizeType.body2,
                              color: Colors.white.withValues(alpha: 0.8),
                              shadows: [],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                // Expand indicator
                Icon(
                  isDetailExpanded.value
                      ? Icons.keyboard_arrow_down
                      : Icons.keyboard_arrow_up,
                  color: Colors.white.withValues(alpha: 0.8),
                ),
              ],
            ),

            // Location
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(
                  Icons.location_on_outlined,
                  size: 16,
                  color: AppThemeSystem.primaryColor,
                ),
                const SizedBox(width: 4),
                Text(
                  product.location.name,
                  style: context.textStyle(
                    FontSizeType.body2,
                    color: Colors.white.withValues(alpha: 0.9),
                    shadows: [],
                  ),
                ),
              ],
            ),

            // Expandable description
            Obx(() => AnimatedCrossFade(
              firstChild: const SizedBox.shrink(),
              secondChild: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 12),
                  Text(
                    product.description?.toString() ?? 'No description',
                    style: context.textStyle(
                      FontSizeType.body2,
                      color: Colors.white.withValues(alpha: 0.8),
                      height: 1.4,
                      shadows: [],
                    ),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 12),
                  // Seller info
                  _buildSellerInfo(product, context),
                ],
              ),
              crossFadeState: isDetailExpanded.value
                  ? CrossFadeState.showSecond
                  : CrossFadeState.showFirst,
              duration: const Duration(milliseconds: 300),
            )),
          ],
        ),
      ),
    );
  }

  Widget _buildSellerInfo(Product product, BuildContext context) {
    return InkWell(
      onTap: () {
        final userId = int.parse(product.user.id.toString());
        Get.toNamed(Routes.OTHERPROFILE, arguments: {'user_id': userId});
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.2),
          ),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 20,
              backgroundImage: CachedNetworkImageProvider(
                product.user.profile.toString(),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.user.username,
                    style: context.textStyle(
                      FontSizeType.body2,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      shadows: [],
                    ),
                  ),
                  Text(
                    'Voir profil',
                    style: context.textStyle(
                      FontSizeType.caption,
                      color: AppThemeSystem.primaryColor,
                      shadows: [],
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.verified,
              color: AppThemeSystem.primaryColor,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPriceBadge(Product product, BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.black.withValues(alpha: 0.7),
            Colors.black.withValues(alpha: 0.5),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppThemeSystem.primaryColor.withValues(alpha: 0.5),
          width: 1.5,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.monetization_on,
            color: AppThemeSystem.primaryColor,
            size: 18,
          ),
          const SizedBox(width: 6),
          Text(
            product.getPriceDisplay(),
            style: context.textStyle(
              FontSizeType.body1,
              fontWeight: FontWeight.bold,
              color: Colors.white,
              shadows: [],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCertificationBadge(Product product, BuildContext context) {
    Color badgeColor;
    IconData badgeIcon;
    String badgeText;

    switch (product.getCertificationType()) {
      case 'eco':
        badgeColor = Colors.green;
        badgeIcon = Icons.eco;
        badgeText = 'ECO';
        break;
      case 'vip':
        badgeColor = Colors.amber;
        badgeIcon = Icons.workspace_premium;
        badgeText = 'VIP';
        break;
      case 'classic':
        badgeColor = Colors.blue;
        badgeIcon = Icons.verified;
        badgeText = 'CLASSIC';
        break;
      default:
        return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            badgeColor.withValues(alpha: 0.9),
            badgeColor.withValues(alpha: 0.7),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: badgeColor.withValues(alpha: 0.5),
            blurRadius: 8,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            badgeIcon,
            color: Colors.white,
            size: 16,
          ),
          const SizedBox(width: 4),
          Text(
            badgeText,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSwipeIndicators(BuildContext context) {
    return Stack(
      children: [
        // Like indicator (right)
        Positioned(
          right: 20,
          top: MediaQuery.of(context).size.height * 0.3,
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 200),
            opacity: 0,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.green.withValues(alpha: 0.9),
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white,
                  width: 3,
                ),
              ),
              child: const Icon(
                Icons.favorite,
                color: Colors.white,
                size: 30,
              ),
            ),
          ),
        ),
        // Dislike indicator (left)
        Positioned(
          left: 20,
          top: MediaQuery.of(context).size.height * 0.3,
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 200),
            opacity: 0,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.red.withValues(alpha: 0.9),
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white,
                  width: 3,
                ),
              ),
              child: const Icon(
                Icons.close,
                color: Colors.white,
                size: 30,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBottomActions(BuildContext context) {
    return Positioned(
      bottom: 30,
      left: 0,
      right: 0,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            // Undo button
            _buildActionButton(
              onTap: () => swiperController.undo(),
              icon: Icons.replay,
              color: Colors.orange,
              size: 50,
            ),

            // Dislike button
            _buildActionButton(
              onTap: () => swiperController.swipe(CardSwiperDirection.left),
              icon: Icons.close,
              color: Colors.red,
              size: 60,
              isPrimary: true,
            ),

            // Super like button
            _buildActionButton(
              onTap: () => _handleSuperLike(),
              icon: Icons.star,
              color: Colors.blue,
              size: 50,
            ),

            // Like button
            _buildActionButton(
              onTap: () => swiperController.swipe(CardSwiperDirection.right),
              icon: Icons.favorite,
              color: Colors.green,
              size: 60,
              isPrimary: true,
            ),

            // Detail button
            _buildActionButton(
              onTap: () => _viewProductDetail(),
              icon: Icons.info,
              color: Colors.purple,
              size: 50,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton({
    required VoidCallback onTap,
    required IconData icon,
    required Color color,
    required double size,
    bool isPrimary = false,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(size / 2),
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: isPrimary ? color : Colors.white,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: 0.4),
                blurRadius: 10,
                spreadRadius: 2,
              ),
            ],
            border: Border.all(
              color: isPrimary ? Colors.white : color,
              width: 2,
            ),
          ),
          child: Icon(
            icon,
            color: isPrimary ? Colors.white : color,
            size: size * 0.5,
          ),
        ),
      ),
    );
  }

  Widget _buildLoadingState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(AppThemeSystem.primaryColor),
          ),
          const SizedBox(height: 20),
          Text(
            'loading_premium_products'.tr(),
            style: context.textStyle(
              FontSizeType.body1,
              color: context.secondaryTextColor,
              shadows: [],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.star_border,
            size: 100,
            color: context.secondaryTextColor.withValues(alpha: 0.3),
          ),
          const SizedBox(height: 24),
          Text(
            'no_premium_products'.tr(),
            style: context.textStyle(
              FontSizeType.h5,
              fontWeight: FontWeight.w500,
              color: context.secondaryTextColor,
              shadows: [],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'premium_ads_coming_soon'.tr(),
            style: context.textStyle(
              FontSizeType.body1,
              color: context.secondaryTextColor.withValues(alpha: 0.7),
              shadows: [],
            ),
          ),
          const SizedBox(height: 32),
          ElevatedButton.icon(
            onPressed: () => controller.loadPremiumProducts(),
            icon: const Icon(Icons.refresh),
            label: Text('refresh'.tr()),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppThemeSystem.primaryColor,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Helper methods
  Future<void> _preloadFavoriteStatus() async {
    for (var product in controller.premiumProducts) {
      bool isFavorite = await controller.isProductInWishlist(product.id);
      favoriteStatus[product.id] = isFavorite;
    }
  }

  bool _onSwipe(
    int previousIndex,
    int? currentIndex,
    CardSwiperDirection direction,
  ) {
    if (direction == CardSwiperDirection.right) {
      // Like - add to favorites
      final product = controller.premiumProducts[previousIndex];
      controller.toggleFavorite(product);
      Get.snackbar(
        'Added to favorites',
        product.name,
        snackPosition: SnackPosition.TOP,
        backgroundColor: Colors.green.withValues(alpha: 0.9),
        colorText: Colors.white,
        duration: const Duration(seconds: 2),
        margin: const EdgeInsets.all(10),
      );
    }
    return true;
  }

  bool _onUndo(
    int? previousIndex,
    int currentIndex,
    CardSwiperDirection direction,
  ) {
    return true;
  }

  void _handleSuperLike() {
    final product = controller.premiumProducts[currentIndex.value];
    controller.toggleFavorite(product);
    controller.contactSeller(product);
  }

  void _viewProductDetail() {
    final product = controller.premiumProducts[currentIndex.value];
    controller.navigateToProductDetail(product);
  }
}