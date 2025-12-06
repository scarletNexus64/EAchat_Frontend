// ignore_for_file: deprecated_member_use
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import 'package:eachat/app/data/models/ngoma_product.dart';
import 'package:eachat/app/data/services/auth_service.dart';
import 'package:eachat/app/modules/index/controllers/home_controller.dart';
import 'package:eachat/app/modules/index/controllers/home_controller_extensions.dart';
import 'package:eachat/app/modules/index/services/home_lifecycle_service.dart';
import 'package:eachat/app/modules/index/widgets/collapsible_side_menu.dart';
import 'package:eachat/app/routes/app_pages.dart';
import 'package:eachat/app/utils/shimmerLoading.dart';
import 'package:eachat/app/utils/string_utils.dart';
import 'package:eachat/app/utils/theme/app_theme_system.dart';
import 'package:eachat/app/utils/widgets/product_card.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:eachat/app/data/services/cart_service.dart';

class HomeView extends GetView<HomeController> {
  HomeView({super.key});
  
  final RxBool _isMenuVisible = false.obs;

  @override
  Widget build(BuildContext context) {
    // Simplified initialization - only when absolutely necessary
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Ajouter un délai pour éviter les conflits de setState
      Future.delayed(const Duration(milliseconds: 200), () {
        try {
          // Only reinitialize if controller is actually disposed or if this is first load
          if (controller.isControllerDisposed) {
            controller.reinitialize();
          }

          // Ensure search listener is attached for logged in users
          if (controller.isUserLoggedIn() && controller.isSearchSafe) {
            controller.ensureSearchListenerAttached();
          }
        } catch (e) {
          if (kDebugMode) {
            print('⚠️ Error in HomeView initialization: $e');
          }
        }
      });
    });

    // Nouveau layout avec menu en overlay plein écran
    return HomeLifecycleWidget(
      service: controller.lifecycleService,
      child: Scaffold(
        backgroundColor: context.backgroundColor,
        body: Stack(
          children: [
            _buildMainContent(context),
            Obx(() => FullScreenSideMenu(
              isVisible: _isMenuVisible.value,
              onClose: () {
                _isMenuVisible.value = false;
                // Ensure UI is properly restored after menu closes
                Future.delayed(const Duration(milliseconds: 350), () {
                  // Force a rebuild to ensure all gestures are properly restored
                  _isMenuVisible.refresh();
                });
              },
            )),
          ],
        ),
      ),
    );
  }
  
  Widget _buildMainContent(BuildContext context) {
    return Obx(() => GestureDetector(
      behavior: _isMenuVisible.value ? HitTestBehavior.deferToChild : HitTestBehavior.opaque,
      onTap: _isMenuVisible.value ? null : () {
        // Dismiss keyboard and autocomplete when tapping outside
        FocusScope.of(context).unfocus();
        controller.dismissAutocomplete();
      },
      child: AbsorbPointer(
        absorbing: _isMenuVisible.value,
        child: Column(
          children: [
          _buildModernHeader(context),
          Expanded(
            child: Stack(
              children: [
                RefreshIndicator(
                  onRefresh: controller.onRefresh,
                  backgroundColor: context.backgroundColor,
                  color: AppThemeSystem.primaryColor,
                  child: CustomScrollView(
                    slivers: [
                      _buildBannerSlider(context),
                      _buildQuickActionsSection(context),
                      // _buildCategoriesSection(context),
                      // _buildFlashSales(context),
                      _buildDailyDeals(context),
                      _buildRecentProducts(context),
                      _buildNearbyProducts(context),
                      _buildRecommendedSection(context),
                    ],
                  ),
                ),
                // Autocomplete dropdown overlay
                Obx(() {
                  if (!controller.showAutocomplete.value) {
                    return const SizedBox.shrink();
                  }

                  return Positioned(
                    top: 80, // Position below the search bar
                    left: 16,
                    right: 16,
                    child: Material(
                      color: Colors.transparent,
                      elevation: 8,
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        constraints: const BoxConstraints(maxHeight: 300),
                        decoration: BoxDecoration(
                          color: context.surfaceColor,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: context.borderColor,
                            width: 1,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.5),
                              blurRadius: 20,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(20),
                          child: _buildSuggestionsList(context, controller),
                        ),
                      ),
                    ),
                  );
                }),
                // Floating Action Button
                Positioned(
                  bottom: 20,
                  right: 20,
                  child: FloatingActionButton(
                    onPressed: () {
                      if (controller.isUserLoggedIn()) {
                        Get.toNamed(Routes.POST);
                      } else {
                        controller.showLoginDialog();
                      }
                    },
                    backgroundColor: AppThemeSystem.primaryColor,
                    elevation: 8,
                    heroTag: "post_fab",
                    child: const Icon(
                      Icons.add,
                      color: Colors.white,
                      size: 28,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
    ));
  }
  
  Widget _buildModernHeader(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 40, 16, 16),
      decoration: BoxDecoration(
        color: context.backgroundColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              // Menu Button
              Container(
                decoration: BoxDecoration(
                  color: AppThemeSystem.primaryColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: IconButton(
                  onPressed: () => _isMenuVisible.value = true,
                  icon: Icon(
                    Icons.menu,
                    color: AppThemeSystem.primaryColor,
                    size: 24,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              // User Info
              Expanded(
                child: Row(
                  children: [
                  ],
                ),
              ),
              // Action Buttons
              _buildNotificationButton(context),
              const SizedBox(width: 8),
              _buildFavoritesButton(context),
            ],
          ),
          const SizedBox(height: 16),
          // Search Bar
          _buildSearchTextField(context),
        ],
      ),
    );
  }

  // Section Daily Deals (Offres du Jour)
  Widget _buildDailyDeals(BuildContext context) {
    return SliverToBoxAdapter(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '🎁 Offres du Jour',
                  style: context.textStyle(
                    FontSizeType.h5,
                    fontWeight: FontWeight.bold,
                    color: context.primaryTextColor,
                    shadows: [],
                  ),
                ),
                TextButton(
                  onPressed: () => Get.toNamed(Routes.EXPLORER),
                  child: Row(
                    children: [
                      Text(
                        'Voir tout',
                        style: context.textStyle(
                          FontSizeType.button,
                          fontWeight: FontWeight.w600,
                          color: AppThemeSystem.primaryColor,
                          shadows: [],
                        ),
                      ),
                      Icon(Icons.arrow_forward_ios,
                          size: 14, color: AppThemeSystem.primaryColor),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _buildDailyDealCard(
                    context: context,
                    title: 'DEAL OF THE DAY',
                    discount: '-70%',
                    description: 'Électronique',
                    gradient: [Colors.purple.withValues(alpha: 0.8), Colors.pink.withValues(alpha: 0.8)],
                    onTap: () => Get.toNamed(Routes.EXPLORER),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildDailyDealCard(
                    context: context,
                    title: 'SUPER DEAL',
                    discount: 'Achetez 2\nObtenez 1',
                    description: 'Mode & Style',
                    gradient: [Colors.orange.withValues(alpha: 0.8), Colors.deepOrange.withValues(alpha: 0.8)],
                    onTap: () => Get.toNamed(Routes.EXPLORER),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDailyDealCard({
    required BuildContext context,
    required String title,
    required String discount,
    required String description,
    required List<Color> gradient,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          height: 120,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: gradient,
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: gradient[0].withValues(alpha: 0.3),
                blurRadius: 12,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Stack(
            children: [
              // Decorative circles
              Positioned(
                right: -20,
                top: -20,
                child: Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.1),
                  ),
                ),
              ),
              Positioned(
                left: -10,
                bottom: -10,
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.1),
                  ),
                ),
              ),
              // Content
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          discount,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            height: 1.1,
                          ),
                        ),
                      ],
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          description,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.9),
                            fontSize: 11,
                          ),
                        ),
                        Icon(
                          Icons.arrow_forward,
                          color: Colors.white.withValues(alpha: 0.9),
                          size: 16,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSuggestionsList(BuildContext context, HomeController ctrl) {
    return Obx(() {
      final suggestions = ctrl.searchSuggestions;
      final isLoading = ctrl.isLoadingAutocomplete.value;

      if (suggestions.isEmpty) {
        if (isLoading) {
          // Loading state with clear visual feedback
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppThemeSystem.primaryColor,
                  ),
                ),
                SizedBox(height: context.elementSpacing * 0.8),
                Text(
                  'searching'.tr(),
                  style: TextStyle(
                    color: context.primaryTextColor.withValues(alpha: 0.6),
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          );
        } else if (ctrl.searchController.text.length >= 2) {
          // No results found
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.search_off,
                  size: 32,
                  color: context.primaryTextColor.withValues(alpha: 0.4),
                ),
                const SizedBox(height: 8),
                Text(
                  'no_results'.tr(),
                  style: TextStyle(
                    color: context.primaryTextColor.withValues(alpha: 0.7),
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'try_other_keywords'.tr(),
                  style: TextStyle(
                    color: context.primaryTextColor.withValues(alpha: 0.5),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          );
        } else {
          return const SizedBox.shrink();
        }
      }

      // Suggestions list with optimized UI
      return ListView.separated(
        shrinkWrap: true,
        physics: const ClampingScrollPhysics(),
        padding: EdgeInsets.zero,
        itemCount: suggestions.length,
        separatorBuilder: (context, index) => Divider(
          height: 1,
          color: Colors.grey[800],
        ),
        itemBuilder: (context, index) {
          final product = suggestions[index];
          return Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => ctrl.selectSearchSuggestion(product),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  children: [
                    // Product image
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: product.images.isNotEmpty
                          ? CachedNetworkImage(
                              imageUrl: product.images[0].imageUrl,
                              width: 45,
                              height: 45,
                              fit: BoxFit.cover,
                              placeholder: (context, url) => Container(
                                width: 45,
                                height: 45,
                                color: Colors.grey[700],
                                child: Icon(
                                  Icons.image,
                                  color: Colors.grey[500],
                                  size: 20,
                                ),
                              ),
                              errorWidget: (context, url, error) => Container(
                                width: 45,
                                height: 45,
                                color: Colors.grey[700],
                                child: const Icon(Icons.error,
                                    color: Colors.white, size: 20),
                              ),
                            )
                          : Container(
                              width: 45,
                              height: 45,
                              color: Colors.grey[700],
                              child: const Icon(Icons.image_not_supported,
                                  color: Colors.white, size: 20),
                            ),
                    ),
                    const SizedBox(width: 12),
                    // Product details
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildHighlightedText(
                            context,
                            product.name,
                            ctrl.searchController.text,
                            TextStyle(
                              color: context.primaryTextColor,
                              fontSize: context.deviceType == DeviceType.mobile
                                  ? 14
                                  : context.deviceType == DeviceType.tablet
                                      ? 16
                                      : context.deviceType ==
                                              DeviceType.largeTablet
                                          ? 17
                                          : context.deviceType ==
                                                  DeviceType.iPadPro13
                                              ? 18
                                              : 17,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Text(
                                product.getPriceDisplay(),
                                style: TextStyle(
                                  color: AppThemeSystem.primaryColor,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Icon(
                                Icons.location_on,
                                color: context.primaryTextColor
                                    .withValues(alpha: 0.5),
                                size: 12,
                              ),
                              const SizedBox(width: 2),
                              Expanded(
                                child: Text(
                                  StringUtils.decodeString(
                                      product.location.name),
                                  style: TextStyle(
                                    color: context.primaryTextColor
                                        .withValues(alpha: 0.5),
                                    fontSize: 12,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    // Arrow icon for better UX
                    Icon(
                      Icons.arrow_forward_ios,
                      color: context.primaryTextColor.withValues(alpha: 0.5),
                      size: 16,
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    });
  }

  Widget _buildBannerSlider(BuildContext context) {
    return SliverToBoxAdapter(
      child: Container(
        margin: EdgeInsets.symmetric(horizontal: context.horizontalPadding, vertical: 4),
        height: context.deviceType == DeviceType.mobile
            ? 160
            : context.deviceType == DeviceType.tablet
                ? 180
                : context.deviceType == DeviceType.largeTablet
                    ? 200
                    : context.deviceType == DeviceType.iPadPro13
                        ? 220
                        : 200,
        child: Column(
          children: [
            Expanded(
              child: Obx(() {
                if (controller.isBannerLoading.value ||
                    (controller.premiumProducts.isEmpty &&
                        controller.isPremiumProductsLoading.value)) {
                  return Container(
                    decoration: BoxDecoration(
                      color: context.surfaceColor,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.1),
                          blurRadius: 15,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Center(
                      child: CircularProgressIndicator(
                        color: AppThemeSystem.primaryColor,
                        strokeWidth: 2,
                      ),
                    ),
                  );
                }
                return _buildBannerContent(context);
              }),
            ),
            const SizedBox(height: 16),
            // Indicateurs de page modernes style iOS
            Obx(() {
              final totalItems = controller.premiumProducts.isNotEmpty 
                  ? controller.premiumProducts.length 
                  : controller.banners.length;
              
              if (totalItems <= 1) return const SizedBox.shrink();
              
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(
                    totalItems > 5 ? 5 : totalItems,
                    (index) {
                      final isActive = controller.currentBannerIndex.value == index;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeInOut,
                        margin: const EdgeInsets.symmetric(horizontal: 2),
                        height: 8,
                        width: isActive ? 24 : 8,
                        decoration: BoxDecoration(
                          color: isActive 
                              ? Colors.white 
                              : Colors.white.withValues(alpha: 0.5),
                          borderRadius: BorderRadius.circular(4),
                          boxShadow: isActive ? [
                            BoxShadow(
                              color: AppThemeSystem.primaryColor.withValues(alpha: 0.3),
                              blurRadius: 4,
                              spreadRadius: 1,
                            ),
                          ] : null,
                        ),
                      );
                    },
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildBannerContent(BuildContext context) {
    return Container(
      key: const ValueKey('content'),
      child: Obx(() {
        // Vérifier si des produits premium sont disponibles
        final hasPremiumProducts = controller.premiumProducts.isNotEmpty;

        // Utiliser soit les produits premium, soit les bannières par défaut, pas les deux
        final List<dynamic> carouselItems = hasPremiumProducts
            ? controller.premiumProducts
                .take(200)
                .toList() // Limiter à 200 maximum
            : controller.banners;

        final int totalItems = carouselItems.length;

        // Afficher un état vide s'il n'y a pas d'éléments
        if (totalItems == 0) {
          return Container(
            decoration: BoxDecoration(
              color: context.backgroundColor,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Center(
              child: Text(
                'no_banner_available'.tr(),
                style: TextStyle(
                  color: context.secondaryTextColor,
                  fontSize: 16,
                ),
              ),
            ),
          );
        }

        return ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: PageView.builder(
            controller: controller.pageController,
            itemCount: totalItems,
            onPageChanged: (index) => controller.currentBannerIndex.value = index,
            itemBuilder: (context, index) {
              if (hasPremiumProducts) {
                // Affichage d'un produit premium
                final product = carouselItems[index] as Product;
                return _buildPremiumBanner(context, product);
              } else {
                // Affichage d'une bannière standard
                final banner = carouselItems[index] as Map<String, String>;
                return _buildDefaultBanner(context, banner);
              }
            },
          ),
        );
      }),
    );
  }


  Widget _buildDefaultBanner(BuildContext context, Map<String, String> banner) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
          BoxShadow(
            color: AppThemeSystem.primaryColor.withValues(alpha: 0.1),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.hardEdge,
      child: Stack(
        children: [
          // Image d'arrière-plan
          Image.asset(
            banner['image']!,
            width: double.infinity,
            height: double.infinity,
            fit: BoxFit.cover,
          ),
          // Dégradé moderne superposé
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppThemeSystem.primaryColor.withValues(alpha: 0.3),
                  Colors.black.withValues(alpha: 0.2),
                  Colors.black.withValues(alpha: 0.8),
                ],
                stops: const [0.0, 0.4, 1.0],
              ),
            ),
          ),
          // Effet de reflet moderne
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 60,
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.white.withValues(alpha: 0.15),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          // Contenu texte amélioré
          Positioned(
            bottom: 24,
            left: 24,
            right: 24,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppThemeSystem.primaryColor.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppThemeSystem.primaryColor.withValues(alpha: 0.3),
                      width: 1,
                    ),
                  ),
                  child: Text(
                    'FEATURED',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  banner['title']!,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    height: 1.2,
                    shadows: [
                      Shadow(
                        color: Colors.black,
                        blurRadius: 12,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  banner['description']!,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.95),
                    fontSize: 16,
                    height: 1.3,
                    shadows: [
                      Shadow(
                        color: Colors.black54,
                        blurRadius: 8,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showAccountBottomSheet(
      BuildContext context, HomeController controller) {
    Get.bottomSheet(
      Container(
        decoration: BoxDecoration(
          color: context.backgroundColor,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(24),
            topRight: Radius.circular(24),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.3),
              blurRadius: 16,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle indicator
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: Colors.grey.withOpacity(0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),

            // User profile section
            Container(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  Obx(() {
                    final user = controller.user.value;
                    if (user?.profile != null && user!.profile!.isNotEmpty) {
                      return CircleAvatar(
                        radius: 28,
                        backgroundColor: context.backgroundColor,
                        backgroundImage:
                            CachedNetworkImageProvider(user.profile!),
                      );
                    }
                    return Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          colors: [
                            AppThemeSystem.primaryColor.withOpacity(0.8),
                            AppThemeSystem.primaryColor.withOpacity(0.6),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: AppThemeSystem.primaryColor.withOpacity(0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.person,
                        color: Colors.white,
                        size: 28,
                      ),
                    );
                  }),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          controller.username.value,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Compte actuel',
                          style: TextStyle(
                            color: Colors.grey[400],
                            fontSize: 14,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.grey.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Icon(
                      Icons.verified_user,
                      color: AppThemeSystem.primaryColor,
                      size: 20,
                    ),
                  ),
                ],
              ),
            ),

            // Divider
            Container(
              height: 1,
              margin: const EdgeInsets.symmetric(horizontal: 20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.transparent,
                    Colors.grey.withOpacity(0.3),
                    Colors.transparent,
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Menu items
            _buildMenuItem(
              icon: Icons.people_outline,
              iconColor: Colors.grey[400]!,
              title: 'Switcher de compte',
              subtitle: 'Bientôt disponible',
              isComingSoon: true,
              onTap: null,
            ),

            const SizedBox(height: 8),

            _buildMenuItem(
              icon: Icons.logout_rounded,
              iconColor: Colors.red[400]!,
              title: 'Se déconnecter',
              subtitle: 'Fermer la session actuelle',
              isDestructive: true,
              onTap: () {
                Get.back();
                _showLogoutConfirmation(context, controller);
              },
            ),

            SizedBox(height: context.sectionSpacing * 0.8),
          ],
        ),
      ),
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      enableDrag: true,
    );
  }

  Widget _buildMenuItem({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    bool isComingSoon = false,
    bool isDestructive = false,
    VoidCallback? onTap,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.grey.withOpacity(0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDestructive
              ? Colors.red.withOpacity(0.2)
              : Colors.grey.withOpacity(0.1),
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: isComingSoon ? null : onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: iconColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    icon,
                    color: iconColor,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          color: isComingSoon
                              ? Colors.grey[500]
                              : (isDestructive
                                  ? Colors.red[400]
                                  : Colors.white),
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: TextStyle(
                          color: isComingSoon
                              ? AppThemeSystem.primaryColor.withOpacity(0.7)
                              : Colors.grey[500],
                          fontSize: 13,
                          fontStyle: isComingSoon
                              ? FontStyle.italic
                              : FontStyle.normal,
                        ),
                      ),
                    ],
                  ),
                ),
                if (isComingSoon)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppThemeSystem.primaryColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppThemeSystem.primaryColor.withOpacity(0.3),
                      ),
                    ),
                    child: Text(
                      'Bientôt',
                      style: TextStyle(
                        color: AppThemeSystem.primaryColor,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  )
                else if (!isDestructive)
                  Icon(
                    Icons.arrow_forward_ios,
                    color: Colors.grey[600],
                    size: 16,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showLogoutConfirmation(
      BuildContext context, HomeController controller) {
    Get.dialog(
      AlertDialog(
        backgroundColor: context.backgroundColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: Row(
          children: [
            Icon(Icons.logout, color: Colors.red[400], size: 24),
            const SizedBox(width: 12),
            const Text(
              'Déconnexion',
              style:
                  TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
            ),
          ],
        ),
        content: const Text(
          'Êtes-vous sûr ?',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: Text(
              'Annuler',
              style: TextStyle(color: Colors.grey[400]),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              Get.back();
              final success = await Get.find<AuthService>().logout();
              if (!success) {
                Get.snackbar(
                  'error'.tr(),
                  'Un problème est survenu lors de la déconnexion',
                  backgroundColor: Colors.red,
                  colorText: Colors.white,
                  snackPosition: SnackPosition.BOTTOM,
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red[400],
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('Déconnecter'),
          ),
        ],
      ),
    );
  }

  Widget _buildPremiumBanner(BuildContext context, Product product) {
    return GestureDetector(
      onTap: () => controller.navigateToProductDetail(product),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.2),
              blurRadius: 10,
              offset: const Offset(0, 5),
            ),
            BoxShadow(
              color: AppThemeSystem.primaryColor.withValues(alpha: 0.3),
              blurRadius: 20,
              offset: const Offset(0, 2),
            ),
          ],
          border: Border.all(
            color: AppThemeSystem.primaryColor.withValues(alpha: 0.3),
            width: 1.5,
          ),
        ),
        clipBehavior: Clip.hardEdge,
        child: Stack(
          children: [
            // Image de produit premium
            product.images.isNotEmpty
                ? CachedNetworkImage(
                    imageUrl: product.images[0].imageUrl,
                    width: double.infinity,
                    height: double.infinity,
                    fit: BoxFit.cover,
                    placeholder: (context, url) => Container(
                      color: context.backgroundColor,
                      child: Center(
                        child: CircularProgressIndicator(
                          valueColor: AlwaysStoppedAnimation<Color>(
                              AppThemeSystem.primaryColor),
                        ),
                      ),
                    ),
                    errorWidget: (context, url, error) => Container(
                      color: context.backgroundColor,
                      child: const Icon(Icons.error,
                          color: Colors.white, size: 30),
                    ),
                  )
                : Container(
                    color: context.backgroundColor,
                    child: const Center(
                      child: Icon(Icons.image_not_supported,
                          color: Colors.white, size: 40),
                    ),
                  ),

            // Dégradé premium avec reflets dorés
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppThemeSystem.primaryColor.withValues(alpha: 0.3),
                    Colors.black.withValues(alpha: 0.4),
                    Colors.black.withValues(alpha: 0.75),
                  ],
                  stops: const [0.0, 0.4, 1.0],
                ),
              ),
            ),

            // Reflet dynamique (effet premium)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 80,
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Colors.white.withValues(alpha: 0.1),
                      Colors.white.withValues(alpha: 0.05),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),

            // Badge Premium
            Positioned(
              top: 15,
              right: 15,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: AppThemeSystem.primaryColor,
                    width: 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppThemeSystem.primaryColor.withValues(alpha: 0.5),
                      blurRadius: 8,
                      spreadRadius: 0,
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.workspace_premium,
                      color: AppThemeSystem.primaryColor,
                      size: 14,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      "PREMIUM",
                      style: TextStyle(
                        color: AppThemeSystem.primaryColor,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Informations produit
            Positioned(
              bottom: 15,
              left: 15,
              right: 15,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Nom du produit
                  Text(
                    product.name,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      shadows: [
                        Shadow(
                          color: Colors.black,
                          blurRadius: 8,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),

                  const SizedBox(height: 8),

                  // Ligne d'informations
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Prix
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.6),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppThemeSystem.primaryColor
                                .withValues(alpha: 0.4),
                            width: 1,
                          ),
                        ),
                        child: Text(
                          product.getPriceDisplay(),
                          style: TextStyle(
                            color: AppThemeSystem.primaryColor,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),

                      // Emplacement
                      Row(
                        children: [
                          Icon(
                            Icons.location_on,
                            color: Colors.white.withValues(alpha: 0.9),
                            size: 14,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            product.location.name,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.9),
                              fontSize: 12,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ],
                  ),

                  const SizedBox(height: 8),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProductCard(BuildContext context, Product product, {String section = 'home'}) {
    final cartService = Get.find<CartService>();

    return ProductCard(
      product: product,
      variant: ProductCardVariant.normal,
      size: ProductCardSize.medium,
      onTap: () => controller.navigateToProductDetail(product),
      heroTag: '$section-product-${product.id}',
      showCertification: true,
      showCartIcon: true,
      onCartTap: () async {
        if (!controller.isUserLoggedIn()) {
          controller.showLoginDialog();
          return;
        }

        await cartService.addToCart(product.id);
      },
    );
  }

  Widget _buildNearbyProducts(BuildContext context) {
    return SliverToBoxAdapter(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(height: context.elementSpacing * 0.5),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '📍 Près de chez vous',
                  style: context.textStyle(
                    FontSizeType.h5,
                    fontWeight: FontWeight.bold,
                    color: context.primaryTextColor,
                    shadows: [],
                  ),
                ),
                TextButton(
                  onPressed: () => Get.toNamed(Routes.EXPLORER, arguments: {
                    'filterType': 'nearby'
                  }),
                  child: Row(
                    children: [
                      Text(
                        'see_all'.tr(),
                        style: context.textStyle(
                          FontSizeType.button,
                          fontWeight: FontWeight.w600,
                          color: AppThemeSystem.primaryColor,
                          shadows: [],
                        ),
                      ),
                      Icon(Icons.arrow_forward_ios,
                          size: 14, color: AppThemeSystem.primaryColor),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: context.elementSpacing * 0.7),
          SizedBox(
            height: context.deviceType == DeviceType.mobile
                ? 220
                : context.deviceType == DeviceType.tablet
                    ? 240
                    : context.deviceType == DeviceType.largeTablet
                        ? 260
                        : context.deviceType == DeviceType.iPadPro13
                            ? 280
                            : 260,
            child: Obx(
              () {
                return AnimatedSwitcher(
                  duration: const Duration(milliseconds: 150),
                  transitionBuilder:
                      (Widget child, Animation<double> animation) {
                    return FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0.1, 0),
                          end: Offset.zero,
                        ).animate(CurvedAnimation(
                          parent: animation,
                          curve: Curves.easeOutCubic,
                        )),
                        child: child,
                      ),
                    );
                  },
                  child: controller.isNearbyLoading.value ||
                          (controller.nearbyProducts.isEmpty &&
                              controller.isLoadingLocation.value)
                      ? ProductShimmerPlaceholder.buildFastList(count: 3)
                      : controller.nearbyProducts.isEmpty
                          ? _buildLocationPermissionUI(context)
                          : ListView.builder(
                              key: const ValueKey('nearby_products'),
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 16),
                              scrollDirection: Axis.horizontal,
                              itemCount: controller.nearbyProducts.length,
                              itemBuilder: (context, index) {
                                return _buildProductCard(
                                    context, controller.nearbyProducts[index], section: 'nearby');
                              },
                            ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentProducts(BuildContext context) {
    return SliverToBoxAdapter(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(height: context.sectionSpacing * 0.5),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '🆕 Nouveautés',
                  style: context.textStyle(
                    FontSizeType.h5,
                    fontWeight: FontWeight.bold,
                    color: context.primaryTextColor,
                    shadows: [],
                  ),
                ),
                TextButton(
                  onPressed: () => Get.toNamed(Routes.EXPLORER, arguments: {
                    'filterType': 'recent'
                  }),
                  child: Row(
                    children: [
                      Text(
                        'see_all'.tr(),
                        style: context.textStyle(
                          FontSizeType.button,
                          fontWeight: FontWeight.w600,
                          color: AppThemeSystem.primaryColor,
                          shadows: [],
                        ),
                      ),
                      Icon(Icons.arrow_forward_ios,
                          size: 14, color: AppThemeSystem.primaryColor),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: context.elementSpacing * 0.7),
          SizedBox(
            height: context.deviceType == DeviceType.mobile
                ? 220
                : context.deviceType == DeviceType.tablet
                    ? 240
                    : context.deviceType == DeviceType.largeTablet
                        ? 260
                        : context.deviceType == DeviceType.iPadPro13
                            ? 280
                            : 260,
            child: Obx(
              () {
                return AnimatedSwitcher(
                  duration: const Duration(milliseconds: 150),
                  transitionBuilder:
                      (Widget child, Animation<double> animation) {
                    return FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0.1, 0),
                          end: Offset.zero,
                        ).animate(CurvedAnimation(
                          parent: animation,
                          curve: Curves.easeOutCubic,
                        )),
                        child: child,
                      ),
                    );
                  },
                  child: controller.isRecentLoading.value ||
                          (controller.recentProducts.isEmpty &&
                              controller.isLoading.value)
                      ? ProductShimmerPlaceholder.buildFastList(count: 3)
                      : controller.recentProducts.isEmpty
                          ? _buildEmptyState(context)
                          : ListView.builder(
                              key: const ValueKey('recent_products'),
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 16),
                              scrollDirection: Axis.horizontal,
                              itemCount: controller.recentProducts.length,
                              itemBuilder: (context, index) {
                                return _buildProductCard(
                                    context, controller.recentProducts[index], section: 'recent');
                              },
                            ),
                );
              },
            ),
          ),
          SizedBox(height: context.sectionSpacing * 0.4),
        ],
      ),
    );
  }



  Widget _buildNotificationButton(BuildContext context) {
    return GetBuilder<HomeController>(
      builder: (controller) => Stack(
        children: [
          IconButton(
            icon: Icon(
              Icons.notifications_outlined,
              color: context.primaryTextColor,
              size: 28,
            ),
            onPressed: () => Get.toNamed(Routes.NOTIFICATION),
          ),
          Obx(
            () => controller.notificationController.unreadCount.value > 0
                ? Positioned(
                    right: 8,
                    top: 8,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: AppThemeSystem.primaryColor,
                        shape: BoxShape.circle,
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 18,
                        minHeight: 18,
                      ),
                      child: Text(
                        '${controller.notificationController.unreadCount.value}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  )
                : const SizedBox(),
          ),
        ],
      ),
    );
  }

  Widget _buildFavoritesButton(BuildContext context) {
    return Obx(() {
      final itemCount = controller.wishlistItemCount.value;
      return Stack(
        children: [
          IconButton(
            icon: Icon(
              Icons.favorite_border,
              color: context.primaryTextColor,
              size: 28,
            ),
            onPressed: () => Get.toNamed(Routes.WISHLIST)?.then((_) {
              controller
                  .fetchWishlistCount(); // Rafraîchir la wishlist après le retour
            }),
          ),
          if (itemCount > 0)
            Positioned(
              right: 8,
              top: 8,
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: AppThemeSystem.primaryColor,
                  shape: BoxShape.circle,
                ),
                constraints: const BoxConstraints(
                  minWidth: 18,
                  minHeight: 18,
                ),
                child: Text(
                  itemCount.toString(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
        ],
      );
    });
  }

  Widget _buildEmptyState(BuildContext context) {
    return Container(
      height: 300,
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.search_off_rounded,
            size: 80,
            color: context.primaryTextColor.withValues(alpha: 0.3),
          ),
          const SizedBox(height: 16),
          Text(
            'no_products_to_display'.tr(),
            style: context.textStyle(
              FontSizeType.h5,
              fontWeight: FontWeight.bold,
              color: context.primaryTextColor,
              shadows: [],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'try_modify_filters'.tr(),
            style: TextStyle(
              fontSize: 16,
              color: context.primaryTextColor.withValues(alpha: 0.7),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildLocationPermissionUI(BuildContext context) {
    return Center(
      child: Container(
        height: 280,
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppThemeSystem.primaryColor.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.location_off,
                size: 48,
                color: AppThemeSystem.primaryColor,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'map.location_permission_required'.tr(),
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: context.primaryTextColor,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () async {
                await controller.checkLocationPermission();
                await controller.loadNearbyProducts();
              },
              icon: Icon(Icons.location_on, size: 18),
              label: Text('map.enable_location'.tr()),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppThemeSystem.primaryColor,
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHighlightedText(
      BuildContext context, String text, String query, TextStyle baseStyle) {
    if (query.isEmpty) {
      return Text(
        text,
        style: baseStyle,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      );
    }

    final normalizedText = text.toLowerCase();
    final normalizedQuery = query.toLowerCase();
    final matchIndex = normalizedText.indexOf(normalizedQuery);

    if (matchIndex == -1) {
      return Text(
        text,
        style: baseStyle,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      );
    }

    final beforeMatch = text.substring(0, matchIndex);
    final match = text.substring(matchIndex, matchIndex + query.length);
    final afterMatch = text.substring(matchIndex + query.length);

    return RichText(
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      text: TextSpan(
        children: [
          TextSpan(text: beforeMatch, style: baseStyle),
          TextSpan(
            text: match,
            style: baseStyle.copyWith(
              color: AppThemeSystem.primaryColor,
              fontWeight: FontWeight.bold,
            ),
          ),
          TextSpan(text: afterMatch, style: baseStyle),
        ],
      ),
    );
  }

  Widget _buildSearchTextField(BuildContext context) {
    // Use GetBuilder to ensure reactive rebuilding when controller state changes
    return GetBuilder<HomeController>(
      id: 'search_field',
      builder: (ctrl) {
        // Check if controller is disposed or search is not safe
        if (ctrl.isControllerDisposed || !ctrl.isSearchSafe) {
          return Container(
            height: 50,
            decoration: BoxDecoration(
              color: context.surfaceColor,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Icon(
                    Icons.search,
                    color: context.primaryTextColor.withValues(alpha: 0.5),
                    size: 20,
                  ),
                ),
                Expanded(
                  child: Text(
                    'search'.tr(),
                    style: TextStyle(
                      color: context.primaryTextColor.withValues(alpha: 0.5),
                      fontSize: 14,
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        return Container(
          height: 50,
          decoration: BoxDecoration(
            color: context.surfaceColor,
            borderRadius: BorderRadius.circular(20),
          ),
          child: TextField(
            focusNode: ctrl.searchFocusNode,
            textAlignVertical: TextAlignVertical.center,
            style: TextStyle(
              color: context.primaryTextColor,
              fontSize: context.deviceType == DeviceType.mobile
                  ? 14
                  : context.deviceType == DeviceType.tablet
                      ? 16
                      : context.deviceType == DeviceType.largeTablet
                          ? 17
                          : context.deviceType == DeviceType.iPadPro13
                              ? 18
                              : 17,
            ),
            controller: ctrl.searchController,
            textInputAction: TextInputAction.search,
            onChanged: (value) {
              if (kDebugMode) {
                print('🔍 Search text changed: "$value"');
              }
              // Ensure listener is attached and trigger search manually if needed
              ctrl.ensureSearchListenerAttached();

              // If no listener is working, trigger debounced search manually
              if (!ctrl.hasSearchListener) {
                if (kDebugMode) {
                  print('⚠️ No listener found, triggering search manually');
                }
                // Call the debounced search directly
                Future.delayed(const Duration(milliseconds: 300), () {
                  if (value.length >= 2) {
                    ctrl.getAutocompleteSuggestions(value);
                  } else {
                    ctrl.searchSuggestions.clear();
                    ctrl.showAutocomplete.value = false;
                  }
                });
              }
            },
            onSubmitted: (value) {
              if (value.trim().isNotEmpty && ctrl.isSearchSafe) {
                ctrl.dismissAutocomplete();
                ctrl.performSearch(value);
              }
            },
            onTap: () {
              if (ctrl.isSearchSafe) {
                try {
                  if (ctrl.searchController.text.length >= 2) {
                    ctrl.showAutocomplete.value = true;
                    ctrl.update(['autocomplete']);
                  }
                } catch (e) {
                  if (kDebugMode) {
                    print('⚠️ Error in onTap: $e');
                  }
                }
              }
            },
            decoration: InputDecoration(
              isDense: true,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
              hintText: 'what_are_you_looking_for'.tr(),
              hintStyle: TextStyle(
                color: context.primaryTextColor.withValues(alpha: 0.5),
                fontSize: context.deviceType == DeviceType.mobile
                    ? 14
                    : context.deviceType == DeviceType.tablet
                        ? 16
                        : context.deviceType == DeviceType.largeTablet
                            ? 17
                            : context.deviceType == DeviceType.iPadPro13
                                ? 18
                                : 17,
              ),
              prefixIcon: Icon(
                Icons.search,
                color: context.primaryTextColor.withValues(alpha: 0.7),
                size: 20,
              ),
              suffixIcon: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Loading indicator
                  GetBuilder<HomeController>(
                      id: 'search_loading',
                      builder: (innerCtrl) {
                        if (innerCtrl.isControllerDisposed ||
                            !innerCtrl.isSearchSafe) {
                          return const SizedBox.shrink();
                        }
                        return innerCtrl.isLoadingAutocomplete.value
                            ? Container(
                                width: 20,
                                height: 20,
                                margin: const EdgeInsets.only(right: 8),
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppThemeSystem.primaryColor,
                                ),
                              )
                            : const SizedBox.shrink();
                      }),
                  // Clear button
                  GetBuilder<HomeController>(
                      id: 'search_text',
                      builder: (innerCtrl) {
                        if (innerCtrl.isControllerDisposed ||
                            !innerCtrl.isSearchSafe) {
                          return const SizedBox.shrink();
                        }
                        try {
                          return innerCtrl.searchController.text.isNotEmpty
                              ? IconButton(
                                  icon: Icon(
                                    Icons.clear,
                                    color: context.primaryTextColor
                                        .withValues(alpha: 0.7),
                                    size: 20,
                                  ),
                                  onPressed: () {
                                    if (innerCtrl.isSearchSafe) {
                                      innerCtrl.searchController.clear();
                                      innerCtrl.dismissAutocomplete();
                                    }
                                  },
                                  constraints: const BoxConstraints(),
                                  padding: EdgeInsets.zero,
                                )
                              : const SizedBox.shrink();
                        } catch (e) {
                          return const SizedBox.shrink();
                        }
                      }),
                  // Microphone
                  // Container(
                  //   margin: const EdgeInsets.all(6),
                  //   child: InkWell(
                  //     onTap: () {
                  //       if (ctrl.isUserLoggedIn()) {
                  //         ctrl.showVoiceSearchUnavailableDialog();
                  //       } else {
                  //         ctrl.showLoginDialog();
                  //       }
                  //     },
                  //     child: const Icon(
                  //       Icons.mic,
                  //       color: Color.fromARGB(191, 210, 205, 205),
                  //       size: 25,
                  //     ),
                  //   ),
                  // ),
                  // Caméra
                  Container(
                    margin: const EdgeInsets.all(6),
                    child: InkWell(
                      onTap: () {
                        if (ctrl.isUserLoggedIn()) {
                          Get.toNamed(Routes.IMAGE_SEARCH);
                        } else {
                          ctrl.showLoginDialog();
                        }
                      },
                      child: Icon(
                        Icons.camera_alt,
                        color: context.primaryTextColor.withValues(alpha: 0.7),
                        size: 25,
                      ),
                    ),
                  ),
                  // Filtres
                  Container(
                    margin: const EdgeInsets.all(10),
                    child: GestureDetector(
                      onTap: () {
                        // Navigate to explorer page and open filter bottom sheet
                        Get.toNamed(Routes.EXPLORER, arguments: {
                          'openFilter': true,
                        });
                      },
                      child: Icon(
                        Icons.filter_list,
                        color: context.primaryTextColor.withValues(alpha: 0.7),
                        size: 25,
                      ),
                    ),
                  ),
                ],
              ),
              border: InputBorder.none,
            ),
          ),
        );
      },
    );
  }

  // Section Quick Actions moderne style Amazon/Alibaba
  Widget _buildQuickActionsSection(BuildContext context) {
    return SliverToBoxAdapter(
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
        child: Row(
          children: [
            Expanded(
              child: _buildQuickActionCard(
                context: context,
                icon: Icons.flash_on,
                title: 'Flash Sale',
                subtitle: 'Jusqu\'à -70%',
                gradient: [Colors.orange.withValues(alpha: 0.8), Colors.red.withValues(alpha: 0.8)],
                onTap: () => Get.toNamed(Routes.EXPLORER, arguments: {'tab': 1}),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _buildQuickActionCard(
                context: context,
                icon: Icons.person,
                title: 'Fournisseur',
                subtitle: 'Vérifié',
                gradient: [Colors.blue.withValues(alpha: 0.8), Colors.cyan.withValues(alpha: 0.8)],
                onTap: () => Get.toNamed(Routes.PRICELIST),
              ),
            ),
            // const SizedBox(width: 8),
            // Expanded(
            //   child: _buildQuickActionCard(
            //     context: context,
            //     icon: Icons.workspace_premium,
            //     title: 'Premium',
            //     subtitle: 'Exclusif',
            //     gradient: [AppThemeSystem.primaryColor.withValues(alpha: 0.8), Colors.purple.withValues(alpha: 0.8)],
            //     onTap: () => Get.toNamed(Routes.PRICELIST, arguments: {'tab': 2}),
            //   ),
            // ),
            const SizedBox(width: 8),
            Expanded(
              child: _buildQuickActionCard(
                context: context,
                icon: Icons.support_agent,
                title: 'Support',
                subtitle: '24/7',
                gradient: [Colors.green.withValues(alpha: 0.8), Colors.teal.withValues(alpha: 0.8)],
                onTap: () => Get.toNamed(Routes.HELPSUPPORT),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActionCard({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String subtitle,
    required List<Color> gradient,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: gradient,
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: gradient[0].withValues(alpha: 0.3),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.9),
                  fontSize: 10,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Ancienne section Quick Actions (à supprimer plus tard)
  Widget _buildQuickActions(BuildContext context) {
    return SliverToBoxAdapter(
      child: Container(
        margin: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'quick_actions'.tr(),
              style: context.textStyle(
                FontSizeType.h6,
                fontWeight: FontWeight.bold,
                color: context.primaryTextColor,
                shadows: [],
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: context.surfaceColor,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildQuickActionItem(
                    icon: Icons.flash_on,
                    label: 'flash_sales'.tr(),
                    color: Colors.orange,
                    onTap: () => Get.toNamed(Routes.EXPLORER, arguments: {'tab': 1}),
                  ),
                  _buildQuickActionItem(
                    icon: Icons.local_shipping,
                    label: 'free_shipping'.tr(),
                    color: Colors.blue,
                    onTap: () => Get.toNamed(Routes.EXPLORER),
                  ),
                  _buildQuickActionItem(
                    icon: Icons.workspace_premium,
                    label: 'premium'.tr(),
                    color: AppThemeSystem.primaryColor,
                    onTap: () => Get.toNamed(Routes.EXPLORER, arguments: {'tab': 1}),
                  ),
                  _buildQuickActionItem(
                    icon: Icons.support_agent,
                    label: 'support'.tr(),
                    color: Colors.green,
                    onTap: () => controller.showVoiceSearchUnavailableDialog(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActionItem({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                color: color,
                size: 24,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: Get.context!.primaryTextColor,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  // Section Flash Sales moderne avec timer et produits
  Widget _buildFlashSales(BuildContext context) {
    return SliverToBoxAdapter(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: Column(
          children: [
            // Header avec timer
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.red.withValues(alpha: 0.9),
                    Colors.orange.withValues(alpha: 0.9),
                  ],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.red.withValues(alpha: 0.3),
                    blurRadius: 12,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.flash_on,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Text(
                              '⚡ Ventes Flash',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: const Text(
                                'HOT',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(
                              Icons.access_time,
                              color: Colors.white.withValues(alpha: 0.9),
                              size: 14,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Se termine dans • 23:59:42',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.white.withValues(alpha: 0.9),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () => Get.toNamed(Routes.EXPLORER),
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.white,
                      backgroundColor: Colors.white.withValues(alpha: 0.2),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: const Text(
                      'Voir tout',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            // Produits Flash Sales
            SizedBox(
              height: 180,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 4),
                itemCount: 5, // Produits simulés
                itemBuilder: (context, index) {
                  final discounts = ['-50%', '-30%', '-25%', '-40%', '-60%'];
                  final prices = ['\$199', '\$89', '\$156', '\$45', '\$299'];
                  final originalPrices = ['\$398', '\$127', '\$208', '\$75', '\$498'];
                  
                  return Container(
                    width: 140,
                    margin: const EdgeInsets.symmetric(horizontal: 6),
                    decoration: BoxDecoration(
                      color: context.surfaceColor,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Colors.red.withValues(alpha: 0.2),
                        width: 1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.1),
                          blurRadius: 6,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Stack(
                      children: [
                        Column(
                          children: [
                            Expanded(
                              child: Container(
                                decoration: BoxDecoration(
                                  color: Colors.grey.withValues(alpha: 0.1),
                                  borderRadius: const BorderRadius.only(
                                    topLeft: Radius.circular(12),
                                    topRight: Radius.circular(12),
                                  ),
                                ),
                                child: Center(
                                  child: Icon(
                                    Icons.image,
                                    color: Colors.grey.withValues(alpha: 0.5),
                                    size: 40,
                                  ),
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(8),
                              child: Column(
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        prices[index],
                                        style: TextStyle(
                                          color: Colors.red,
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        originalPrices[index],
                                        style: TextStyle(
                                          color: context.primaryTextColor.withValues(alpha: 0.5),
                                          fontSize: 12,
                                          decoration: TextDecoration.lineThrough,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.symmetric(vertical: 4),
                                    decoration: BoxDecoration(
                                      color: AppThemeSystem.primaryColor,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: const Text(
                                      'Acheter',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        // Badge de réduction
                        Positioned(
                          top: 8,
                          left: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.red,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              discounts[index],
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Section Recommended (nouvelles recommandations)
  Widget _buildRecommendedSection(BuildContext context) {
    return SliverToBoxAdapter(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(height: context.sectionSpacing * 0.5),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Text(
                      'recommended_for_you'.tr(),
                      style: context.textStyle(
                        FontSizeType.h5,
                        fontWeight: FontWeight.bold,
                        color: context.primaryTextColor,
                        shadows: [],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppThemeSystem.primaryColor.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'NEW',
                        style: TextStyle(
                          color: AppThemeSystem.primaryColor,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                TextButton(
                  onPressed: () => Get.toNamed(Routes.EXPLORER, arguments: {
                    'filterType': 'recommended'
                  }),
                  child: Row(
                    children: [
                      Text(
                        'see_all'.tr(),
                        style: context.textStyle(
                          FontSizeType.button,
                          fontWeight: FontWeight.w600,
                          color: AppThemeSystem.primaryColor,
                          shadows: [],
                        ),
                      ),
                      Icon(Icons.arrow_forward_ios,
                          size: 14, color: AppThemeSystem.primaryColor),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: context.elementSpacing * 0.7),
          SizedBox(
            height: context.deviceType == DeviceType.mobile
                ? 220
                : context.deviceType == DeviceType.tablet
                    ? 240
                    : context.deviceType == DeviceType.largeTablet
                        ? 260
                        : context.deviceType == DeviceType.iPadPro13
                            ? 280
                            : 260,
            child: Obx(() {
              // Utiliser les produits récents comme recommandations pour l'instant
              final recommendedProducts = controller.recentProducts.take(6).toList();
              
              return AnimatedSwitcher(
                duration: const Duration(milliseconds: 150),
                transitionBuilder: (Widget child, Animation<double> animation) {
                  return FadeTransition(
                    opacity: animation,
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0.1, 0),
                        end: Offset.zero,
                      ).animate(CurvedAnimation(
                        parent: animation,
                        curve: Curves.easeOutCubic,
                      )),
                      child: child,
                    ),
                  );
                },
                child: recommendedProducts.isEmpty
                    ? Center(
                        key: const ValueKey('recommended_empty'),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.recommend,
                              size: 64,
                              color: Colors.grey[700],
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'no_recommendations_yet'.tr(),
                              style: TextStyle(
                                color: Colors.grey[400],
                                fontSize: 16,
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        key: const ValueKey('recommended_list'),
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        scrollDirection: Axis.horizontal,
                        itemCount: recommendedProducts.length,
                        itemBuilder: (context, index) {
                          return _buildProductCard(
                              context, recommendedProducts[index], section: 'recommended');
                        },
                      ),
              );
            }),
          ),
          SizedBox(height: context.sectionSpacing * 0.6),
        ],
      ),
    );
  }

  // Section des catégories
  Widget _buildCategoriesSection(BuildContext context) {
    return SliverToBoxAdapter(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '📂 Catégories',
                  style: context.textStyle(
                    FontSizeType.h5,
                    fontWeight: FontWeight.bold,
                    color: context.primaryTextColor,
                    shadows: [],
                  ),
                ),
                TextButton(
                  onPressed: () => Get.toNamed(Routes.EXPLORER),
                  child: Row(
                    children: [
                      Text(
                        'Voir tout',
                        style: context.textStyle(
                          FontSizeType.button,
                          fontWeight: FontWeight.w600,
                          color: AppThemeSystem.primaryColor,
                          shadows: [],
                        ),
                      ),
                      Icon(Icons.arrow_forward_ios,
                          size: 14, color: AppThemeSystem.primaryColor),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: context.surfaceColor,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: context.deviceType == DeviceType.mobile ? 4 : 6,
                  childAspectRatio: context.deviceType == DeviceType.mobile ? 0.9 : 1.0,
                  crossAxisSpacing: context.deviceType == DeviceType.mobile ? 8 : 12,
                  mainAxisSpacing: context.deviceType == DeviceType.mobile ? 8 : 12,
                ),
                itemCount: _getMainCategories().length,
                itemBuilder: (context, index) {
                  final category = _getMainCategories()[index];
                  return _buildCategoryItem(
                    context: context,
                    icon: category['icon'] as IconData,
                    label: category['label'] as String,
                    color: category['color'] as Color,
                    subcategories: category['subcategories'] as List<Map<String, dynamic>>,
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryItem({
    required BuildContext context,
    required IconData icon,
    required String label,
    required Color color,
    required List<Map<String, dynamic>> subcategories,
  }) {
    final isTablet = context.deviceType != DeviceType.mobile;
    final iconSize = isTablet ? 28.0 : 20.0;
    final fontSize = isTablet ? 12.0 : 10.0;
    final padding = isTablet ? 12.0 : 6.0;
    
    return InkWell(
      onTap: () => _showCategoryBottomSheet(context, label, subcategories),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: EdgeInsets.all(padding),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: color.withValues(alpha: 0.2),
            width: 1,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              flex: 2,
              child: Container(
                padding: EdgeInsets.all(padding),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  icon,
                  color: color,
                  size: iconSize,
                ),
              ),
            ),
            SizedBox(height: padding / 2),
            Flexible(
              flex: 1,
              child: Text(
                label,
                style: TextStyle(
                  fontSize: fontSize,
                  fontWeight: FontWeight.w600,
                  color: context.primaryTextColor,
                ),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Map<String, dynamic>> _getMainCategories() {
    return [
      {
        'icon': Icons.phone_android,
        'label': 'Électronique',
        'color': Colors.blue,
        'subcategories': [
          {'name': 'Téléphones & Accessoires', 'icon': Icons.smartphone},
          {'name': 'Ordinateurs & Tablettes', 'icon': Icons.laptop},
          {'name': 'Électronique grand public', 'icon': Icons.tv},
        ],
      },
      {
        'icon': Icons.checkroom,
        'label': 'Mode',
        'color': Colors.purple,
        'subcategories': [
          {'name': 'Vêtements Homme', 'icon': Icons.man},
          {'name': 'Vêtements Femme', 'icon': Icons.woman},
          {'name': 'Chaussures', 'icon': Icons.sports_basketball},
          {'name': 'Accessoires de Mode', 'icon': Icons.watch},
        ],
      },
      {
        'icon': Icons.home,
        'label': 'Maison',
        'color': Colors.green,
        'subcategories': [
          {'name': 'Mobilier', 'icon': Icons.chair},
          {'name': 'Décoration intérieure', 'icon': Icons.lightbulb},
          {'name': 'Cuisine & Salle à manger', 'icon': Icons.kitchen},
          {'name': 'Jardin & Extérieur', 'icon': Icons.grass},
        ],
      },
      {
        'icon': Icons.child_care,
        'label': 'Bébé & Jouets',
        'color': Colors.pink,
        'subcategories': [
          {'name': 'Jouets & Loisirs', 'icon': Icons.toys},
          {'name': 'Articles de puériculture', 'icon': Icons.baby_changing_station},
        ],
      },
      {
        'icon': Icons.spa,
        'label': 'Beauté & Santé',
        'color': Colors.cyan,
        'subcategories': [
          {'name': 'Maquillage & Parfums', 'icon': Icons.face_retouching_natural},
          {'name': 'Soins du visage & du corps', 'icon': Icons.face},
          {'name': 'Cheveux & Coiffure', 'icon': Icons.content_cut},
          {'name': 'Hygiène personnelle', 'icon': Icons.clean_hands},
        ],
      },
      {
        'icon': Icons.build,
        'label': 'Bricolage',
        'color': Colors.orange,
        'subcategories': [
          {'name': 'Matériaux de construction', 'icon': Icons.construction},
          {'name': 'Outils électriques', 'icon': Icons.power},
          {'name': 'Sécurité domestique', 'icon': Icons.security},
        ],
      },
      {
        'icon': Icons.directions_car,
        'label': 'Automobile',
        'color': Colors.red,
        'subcategories': [
          {'name': 'Accessoires voiture', 'icon': Icons.car_repair},
          {'name': 'Pièces détachées', 'icon': Icons.settings},
          {'name': 'Équipements moto', 'icon': Icons.motorcycle},
        ],
      },
      {
        'icon': Icons.restaurant,
        'label': 'Alimentation',
        'color': Colors.amber,
        'subcategories': [
          {'name': 'Épicerie', 'icon': Icons.shopping_basket},
          {'name': 'Produits frais', 'icon': Icons.eco},
          {'name': 'Produits africains', 'icon': Icons.public},
          {'name': 'Boissons', 'icon': Icons.local_drink},
        ],
      },
    ];
  }

  void _showCategoryBottomSheet(BuildContext context, String categoryName, List<Map<String, dynamic>> subcategories) {
    Get.bottomSheet(
      Container(
        decoration: BoxDecoration(
          color: context.backgroundColor,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(24),
            topRight: Radius.circular(24),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: Colors.grey.withOpacity(0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            // Header
            Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  Icon(
                    Icons.category,
                    color: AppThemeSystem.primaryColor,
                    size: 24,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      categoryName,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: context.primaryTextColor,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Get.back(),
                    icon: Icon(
                      Icons.close,
                      color: context.primaryTextColor,
                    ),
                  ),
                ],
              ),
            ),
            // Subcategories
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                padding: const EdgeInsets.only(bottom: 20),
                itemCount: subcategories.length,
                itemBuilder: (context, index) {
                  final subcategory = subcategories[index];
                  return ListTile(
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppThemeSystem.primaryColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        subcategory['icon'] as IconData,
                        color: AppThemeSystem.primaryColor,
                        size: 20,
                      ),
                    ),
                    title: Text(
                      subcategory['name'] as String,
                      style: TextStyle(
                        color: context.primaryTextColor,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    trailing: Icon(
                      Icons.arrow_forward_ios,
                      size: 16,
                      color: context.primaryTextColor.withValues(alpha: 0.5),
                    ),
                    onTap: () {
                      Get.back();
                      // Navigate to category products
                      Get.toNamed(Routes.EXPLORER, arguments: {
                        'category': categoryName,
                        'subcategory': subcategory['name'],
                      });
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
    );
  }

  void _showAllCategoriesBottomSheet(BuildContext context) {
    Get.bottomSheet(
      Container(
        height: MediaQuery.of(context).size.height * 0.85,
        decoration: BoxDecoration(
          color: context.backgroundColor,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(24),
            topRight: Radius.circular(24),
          ),
        ),
        child: Column(
          children: [
            // Handle
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: Colors.grey.withOpacity(0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            // Header
            Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  Icon(
                    Icons.apps,
                    color: AppThemeSystem.primaryColor,
                    size: 24,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'categories'.tr(),
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: context.primaryTextColor,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Get.back(),
                    icon: Icon(
                      Icons.close,
                      color: context.primaryTextColor,
                    ),
                  ),
                ],
              ),
            ),
            // Categories Grid
            Expanded(
              child: GridView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: context.deviceType == DeviceType.mobile ? 3 : 4,
                  childAspectRatio: context.deviceType == DeviceType.mobile ? 1.0 : 1.1,
                  crossAxisSpacing: context.deviceType == DeviceType.mobile ? 12 : 16,
                  mainAxisSpacing: context.deviceType == DeviceType.mobile ? 12 : 16,
                ),
                itemCount: _getAllCategories().length,
                itemBuilder: (context, index) {
                  final category = _getAllCategories()[index];
                  return _buildExpandedCategoryItem(
                    context: context,
                    icon: category['icon'] as IconData,
                    label: category['label'] as String,
                    color: category['color'] as Color,
                    subcategories: category['subcategories'] as List<Map<String, dynamic>>,
                  );
                },
              ),
            ),
          ],
        ),
      ),
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
    );
  }

  Widget _buildExpandedCategoryItem({
    required BuildContext context,
    required IconData icon,
    required String label,
    required Color color,
    required List<Map<String, dynamic>> subcategories,
  }) {
    final isTablet = context.deviceType != DeviceType.mobile;
    final iconSize = isTablet ? 28.0 : 22.0;
    final fontSize = isTablet ? 13.0 : 10.0;
    final subTextSize = isTablet ? 11.0 : 8.0;
    final padding = isTablet ? 16.0 : 10.0;
    final iconPadding = isTablet ? 12.0 : 8.0;
    
    return InkWell(
      onTap: () {
        Get.back();
        _showCategoryBottomSheet(context, label, subcategories);
      },
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: EdgeInsets.all(padding),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: color.withValues(alpha: 0.2),
            width: 1,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Icon container with fixed size
            Container(
              height: isTablet ? 50.0 : 40.0,
              width: isTablet ? 50.0 : 40.0,
              padding: EdgeInsets.all(iconPadding),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: FittedBox(
                child: Icon(
                  icon,
                  color: color,
                  size: iconSize,
                ),
              ),
            ),
            SizedBox(height: padding / 2),
            // Text container with overflow protection
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: fontSize,
                      fontWeight: FontWeight.w600,
                      color: context.primaryTextColor,
                    ),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  SizedBox(height: 2),
                  Text(
                    '${subcategories.length}',
                    style: TextStyle(
                      fontSize: subTextSize,
                      color: context.primaryTextColor.withValues(alpha: 0.6),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Map<String, dynamic>> _getAllCategories() {
    return [
      {
        'icon': Icons.phone_android,
        'label': 'Électronique & High-Tech',
        'color': Colors.blue,
        'subcategories': [
          {'name': 'Téléphones & Accessoires', 'icon': Icons.smartphone},
          {'name': 'Smartphones', 'icon': Icons.phone_iphone},
          {'name': 'Coques & Étuis', 'icon': Icons.phone_android},
          {'name': 'Écouteurs & Casques', 'icon': Icons.headphones},
          {'name': 'Chargeurs & Câbles', 'icon': Icons.cable},
          {'name': 'Power Banks', 'icon': Icons.battery_charging_full},
          {'name': 'Ordinateurs & Tablettes', 'icon': Icons.laptop},
          {'name': 'Laptops', 'icon': Icons.laptop_mac},
          {'name': 'Tablettes', 'icon': Icons.tablet},
          {'name': 'Claviers, Souris & Accessoires', 'icon': Icons.keyboard},
          {'name': 'Disques durs & Clés USB', 'icon': Icons.storage},
          {'name': 'Moniteurs', 'icon': Icons.monitor},
          {'name': 'Électronique grand public', 'icon': Icons.tv},
          {'name': 'Télévisions & Projecteurs', 'icon': Icons.tv},
          {'name': 'Appareils photo & Drones', 'icon': Icons.camera_alt},
          {'name': 'Consoles & Jeux vidéo', 'icon': Icons.videogame_asset},
          {'name': 'Smartwatches & Bracelets connectés', 'icon': Icons.watch},
        ],
      },
      {
        'icon': Icons.checkroom,
        'label': 'Mode & Accessoires',
        'color': Colors.purple,
        'subcategories': [
          {'name': 'Vêtements Homme', 'icon': Icons.man},
          {'name': 'T-shirts & Polos', 'icon': Icons.style},
          {'name': 'Pantalons & Jeans', 'icon': Icons.style},
          {'name': 'Chemises', 'icon': Icons.style},
          {'name': 'Costumes & Vestes', 'icon': Icons.style},
          {'name': 'Vêtements Femme', 'icon': Icons.woman},
          {'name': 'Robes & Jupes', 'icon': Icons.style},
          {'name': 'Tops & Blouses', 'icon': Icons.style},
          {'name': 'Jeans & Pantalons', 'icon': Icons.style},
          {'name': 'Lingerie & Pyjamas', 'icon': Icons.style},
          {'name': 'Chaussures', 'icon': Icons.sports_basketball},
          {'name': 'Homme', 'icon': Icons.man},
          {'name': 'Femme', 'icon': Icons.woman},
          {'name': 'Enfants', 'icon': Icons.child_care},
          {'name': 'Accessoires de Mode', 'icon': Icons.watch},
          {'name': 'Montres & Bijoux', 'icon': Icons.watch},
          {'name': 'Sacs & Portefeuilles', 'icon': Icons.backpack},
          {'name': 'Lunettes & Ceintures', 'icon': Icons.remove_red_eye},
          {'name': 'Chapeaux & Écharpes', 'icon': Icons.style},
        ],
      },
      {
        'icon': Icons.home,
        'label': 'Maison, Jardin & Décoration',
        'color': Colors.green,
        'subcategories': [
          {'name': 'Mobilier', 'icon': Icons.chair},
          {'name': 'Canapés & Fauteuils', 'icon': Icons.chair},
          {'name': 'Lits & Matelas', 'icon': Icons.bed},
          {'name': 'Tables & Chaises', 'icon': Icons.table_restaurant},
          {'name': 'Bureaux & Rangements', 'icon': Icons.desk},
          {'name': 'Décoration intérieure', 'icon': Icons.lightbulb},
          {'name': 'Luminaires', 'icon': Icons.lightbulb},
          {'name': 'Tableaux & Miroirs', 'icon': Icons.image},
          {'name': 'Rideaux & Tapis', 'icon': Icons.texture},
          {'name': 'Plantes & Fleurs artificielles', 'icon': Icons.local_florist},
          {'name': 'Cuisine & Salle à manger', 'icon': Icons.kitchen},
          {'name': 'Ustensiles de cuisine', 'icon': Icons.kitchen},
          {'name': 'Vaisselle', 'icon': Icons.dinner_dining},
          {'name': 'Électroménager', 'icon': Icons.kitchen},
          {'name': 'Jardin & Extérieur', 'icon': Icons.grass},
          {'name': 'Mobilier d\'extérieur', 'icon': Icons.chair},
          {'name': 'Outils de jardin', 'icon': Icons.agriculture},
          {'name': 'Barbecues', 'icon': Icons.outdoor_grill},
        ],
      },
      {
        'icon': Icons.child_care,
        'label': 'Bébé, Enfant & Jouets',
        'color': Colors.pink,
        'subcategories': [
          {'name': 'Jouets & Loisirs', 'icon': Icons.toys},
          {'name': 'Vêtements Bébé & Enfant', 'icon': Icons.child_care},
          {'name': 'Jeux éducatifs', 'icon': Icons.school},
          {'name': 'Jeux de construction', 'icon': Icons.build},
          {'name': 'Peluches', 'icon': Icons.pets},
          {'name': 'Véhicules & Drones pour enfants', 'icon': Icons.toys},
          {'name': 'Articles de puériculture', 'icon': Icons.baby_changing_station},
          {'name': 'Poussettes & Sièges auto', 'icon': Icons.baby_changing_station},
          {'name': 'Lits bébé', 'icon': Icons.bed},
          {'name': 'Biberons & Tétines', 'icon': Icons.baby_changing_station},
        ],
      },
      {
        'icon': Icons.spa,
        'label': 'Beauté, Santé & Bien-être',
        'color': Colors.cyan,
        'subcategories': [
          {'name': 'Maquillage & Parfums', 'icon': Icons.face_retouching_natural},
          {'name': 'Soins du visage & du corps', 'icon': Icons.face},
          {'name': 'Cheveux & Coiffure', 'icon': Icons.content_cut},
          {'name': 'Hygiène personnelle', 'icon': Icons.clean_hands},
          {'name': 'Santé & Bien-être', 'icon': Icons.health_and_safety},
          {'name': 'Produits naturels', 'icon': Icons.eco},
          {'name': 'Suppléments & Vitamines', 'icon': Icons.medical_services},
          {'name': 'Appareils de massage', 'icon': Icons.spa},
        ],
      },
      {
        'icon': Icons.build,
        'label': 'Bricolage, Outils & Sécurité',
        'color': Colors.orange,
        'subcategories': [
          {'name': 'Matériaux de construction', 'icon': Icons.construction},
          {'name': 'Sécurité domestique', 'icon': Icons.security},
          {'name': 'Outils électriques', 'icon': Icons.power},
          {'name': 'Caméras & Alarmes', 'icon': Icons.camera_outdoor},
          {'name': 'Serrures intelligentes', 'icon': Icons.lock},
          {'name': 'Équipements industriels', 'icon': Icons.factory},
          {'name': 'Machines & pièces détachées', 'icon': Icons.precision_manufacturing},
        ],
      },
      {
        'icon': Icons.directions_car,
        'label': 'Automobile & Moto',
        'color': Colors.red,
        'subcategories': [
          {'name': 'Accessoires voiture', 'icon': Icons.car_repair},
          {'name': 'Pièces détachées', 'icon': Icons.settings},
          {'name': 'Entretien & lavage', 'icon': Icons.local_car_wash},
          {'name': 'Équipements moto', 'icon': Icons.motorcycle},
          {'name': 'Pneus & Batteries', 'icon': Icons.auto_fix_high},
        ],
      },
      {
        'icon': Icons.restaurant,
        'label': 'Alimentation & Produits locaux',
        'color': Colors.amber,
        'subcategories': [
          {'name': 'Épicerie', 'icon': Icons.shopping_basket},
          {'name': 'Riz, Pâtes & Céréales', 'icon': Icons.grain},
          {'name': 'Condiments & Épices', 'icon': Icons.set_meal},
          {'name': 'Huiles & Sauces', 'icon': Icons.emoji_food_beverage},
          {'name': 'Produits frais', 'icon': Icons.eco},
          {'name': 'Fruits & Légumes', 'icon': Icons.local_grocery_store},
          {'name': 'Viandes & Poissons', 'icon': Icons.restaurant},
          {'name': 'Produits africains', 'icon': Icons.public},
          {'name': 'Beurre de karité', 'icon': Icons.eco},
          {'name': 'Miel & Cacao', 'icon': Icons.local_drink},
          {'name': 'Plantes médicinales', 'icon': Icons.local_pharmacy},
          {'name': 'Boissons', 'icon': Icons.local_drink},
          {'name': 'Jus & Eaux', 'icon': Icons.local_drink},
          {'name': 'Café & Thé', 'icon': Icons.local_cafe},
        ],
      },
      {
        'icon': Icons.work,
        'label': 'Bureau & Fournitures scolaires',
        'color': Colors.indigo,
        'subcategories': [
          {'name': 'Papeterie', 'icon': Icons.edit},
          {'name': 'Mobilier de bureau', 'icon': Icons.desk},
          {'name': 'Informatique & Imprimantes', 'icon': Icons.print},
          {'name': 'Sacs scolaires & Accessoires', 'icon': Icons.backpack},
        ],
      },
      {
        'icon': Icons.sports_soccer,
        'label': 'Sport, Loisirs & Voyage',
        'color': Colors.teal,
        'subcategories': [
          {'name': 'Vêtements de sport', 'icon': Icons.sports},
          {'name': 'Équipements', 'icon': Icons.fitness_center},
          {'name': 'Fitness & Musculation', 'icon': Icons.fitness_center},
          {'name': 'Camping & Randonnée', 'icon': Icons.hiking},
          {'name': 'Valises & Accessoires de voyage', 'icon': Icons.luggage},
        ],
      },
      {
        'icon': Icons.pets,
        'label': 'Animaux domestiques',
        'color': Colors.brown,
        'subcategories': [
          {'name': 'Nourriture', 'icon': Icons.restaurant},
          {'name': 'Accessoires & jouets', 'icon': Icons.toys},
          {'name': 'Soins & Hygiène', 'icon': Icons.clean_hands},
          {'name': 'Dressage', 'icon': Icons.school},
        ],
      },
      {
        'icon': Icons.local_offer,
        'label': 'Services & Offres spéciales',
        'color': Colors.deepOrange,
        'subcategories': [
          {'name': 'Abonnements', 'icon': Icons.subscriptions},
          {'name': 'Fournisseur vérifié', 'icon': Icons.person},
          {'name': 'Coupons & Réductions', 'icon': Icons.local_offer},
          {'name': 'Produits sponsorisés / Boostés', 'icon': Icons.star},
        ],
      },
    ];
  }
}
