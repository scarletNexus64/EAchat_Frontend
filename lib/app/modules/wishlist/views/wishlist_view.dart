import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import '../controllers/wishlist_controller.dart';
import 'package:eachat/app/utils/theme/app_theme_system.dart';
import 'package:eachat/app/utils/widgets/product_card.dart';

class WishlistView extends GetView<WishlistController> {
  const WishlistView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.backgroundColor,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            await controller.refreshWishlist();
          },
          color: AppThemeSystem.primaryColor,
          backgroundColor: context.surfaceColor,
          child: CustomScrollView(
            slivers: [
              _buildAppBar(context),
              _buildWishlistGrid(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAppBar(BuildContext context) {
    return SliverAppBar(
      automaticallyImplyLeading: false,
      pinned: true,
      toolbarHeight: context.deviceType == DeviceType.mobile
          ? 120
          : context.deviceType == DeviceType.tablet
              ? 135
              : context.deviceType == DeviceType.largeTablet
                  ? 150
                  : context.deviceType == DeviceType.iPadPro13
                      ? 165
                      : 150,
      backgroundColor: context.backgroundColor,
      title: Column(
        children: [
          Row(
            children: [
              IconButton(
                icon: Icon(Icons.arrow_back, color: context.primaryTextColor),
                onPressed: () => Get.back(),
              ),
              Expanded(
                child: Text(
                  'my_favorites'.tr(),
                  style: context.textStyle(
                    FontSizeType.h4,
                    fontWeight: FontWeight.bold,
                    color: context.primaryTextColor,
                    shadows: [],
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              IconButton(
                icon:
                    Icon(Icons.delete_outline, color: context.primaryTextColor),
                onPressed: () => _showClearConfirmation(context),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 50,
            child: _buildFilterChips(context),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChips(BuildContext context) {
    return Obx(
      () => ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: controller.filterCategories.length,
        itemBuilder: (context, index) {
          final category = controller.filterCategories[index];
          return Container(
            margin: const EdgeInsets.only(right: 8),
            child: FilterChip(
              selected: controller.selectedCategory.value == category,
              label: Text(
                category,
                style: context.textStyle(
                  FontSizeType.button,
                  color: controller.selectedCategory.value == category
                      ? Colors.white
                      : context.primaryTextColor,
                      shadows: [],
                ),
              ),
              backgroundColor: context.surfaceColor,
              selectedColor: AppThemeSystem.primaryColor,
              onSelected: (bool selected) {
                controller.filterByCategory(category);
              },
            ),
          );
        },
      ),
    );
  }

  Widget _buildWishlistGrid(BuildContext context) {
    return SliverToBoxAdapter(
      child: Obx(() => controller.isLoading.value
          ? Container(
              height: 200,
              alignment: Alignment.center,
              child:
                  CircularProgressIndicator(color: AppThemeSystem.primaryColor),
            )
          : controller.wishlistItems.isEmpty
              ? _buildEmptyState(context)
              : Padding(
                  padding: EdgeInsets.all(context.horizontalPadding),
                  child: GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: context.deviceType == DeviceType.mobile
                          ? 2
                          : context.deviceType == DeviceType.tablet
                              ? 2
                              : context.deviceType == DeviceType.largeTablet
                                  ? 3
                                  : context.deviceType == DeviceType.iPadPro13
                                      ? 3
                                      : 3,
                      childAspectRatio: context.deviceType == DeviceType.mobile
                          ? 0.75
                          : context.deviceType == DeviceType.tablet
                              ? 0.80
                              : context.deviceType == DeviceType.largeTablet
                                  ? 0.85
                                  : context.deviceType == DeviceType.iPadPro13
                                      ? 0.90
                                      : 0.85,
                      mainAxisSpacing: context.elementSpacing,
                      crossAxisSpacing: context.elementSpacing,
                    ),
                    itemCount: controller.wishlistItems.length,
                    itemBuilder: (context, index) {
                      final item = controller.wishlistItems[index];
                      return Dismissible(
                        key: Key(item.id.toString()),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          decoration: BoxDecoration(
                            color: Colors.red.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 20),
                          child: const Icon(
                            Icons.delete_outline,
                            color: Colors.red,
                            size: 30,
                          ),
                        ),
                        onDismissed: (_) =>
                            controller.removeFromWishlist(item.id),
                        child: ProductCard(
                          product: item,
                          onTap: () => controller.navigateToProductDetail(item),
                          showDistance: true,
                          showCertification: true,
                          showFavorite: false,
                        ),
                      );
                    },
                  ),
                )),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Container(
      height: 400,
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.favorite_border,
            size: 80,
            color: context.primaryTextColor.withValues(alpha: 0.3),
          ),
          const SizedBox(height: 16),
          Text(
            'no_favorites'.tr(),
            style: context.textStyle(
              FontSizeType.h4,
              fontWeight: FontWeight.bold,
              color: context.primaryTextColor,
              shadows: [],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'liked_items_appear_here'.tr(),
            style: context.textStyle(
              FontSizeType.body1,
              color: context.primaryTextColor.withValues(alpha: 0.7),
              shadows: [],
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  void _showClearConfirmation(BuildContext context) {
    Get.defaultDialog(
      title: 'clear_favorites'.tr(),
      titleStyle: TextStyle(
        color: context.primaryTextColor,
        fontWeight: FontWeight.bold,
      ),
      backgroundColor: context.surfaceColor,
      content: Text(
        'delete_all_favorites_confirm'.tr(),
        style: TextStyle(
          color: context.primaryTextColor,
        ),
        textAlign: TextAlign.center,
      ),
      confirm: ElevatedButton(
        onPressed: () {
          controller.clearWishlist(); // 🔥 Supprime les favoris un par un
          Get.back();
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.red,
        ),
        child: Text('delete'.tr(), style: const TextStyle(color: Colors.white)),
      ),
      cancel: TextButton(
        onPressed: () => Get.back(),
        child: Text(
          'cancel'.tr(),
          style: TextStyle(
            color: context.primaryTextColor,
          ),
        ),
      ),
    );
  }
}
