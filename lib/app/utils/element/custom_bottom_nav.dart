import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import 'package:eachat/app/utils/theme/app_theme_system.dart';
import 'package:eachat/app/data/services/cart_service.dart';

class CustomBottomNav extends StatefulWidget {
  final int currentIndex;
  final Function(int) onTap;

  const CustomBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  State<CustomBottomNav> createState() => _CustomBottomNavState();
}

class _CustomBottomNavState extends State<CustomBottomNav> {

  @override
  Widget build(BuildContext context) {
    // Utiliser le système de thème responsive
    final deviceType = context.deviceType;
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    final isLandscape =
        MediaQuery.of(context).orientation == Orientation.landscape;

    // Calculer les dimensions responsives avec hauteur suffisante
    final navBarHeight = isLandscape
        ? (deviceType == DeviceType.mobile ? 70.0 : 80.0)
        : (deviceType == DeviceType.mobile ? 85.0 : 100.0);
    final safeBottomPadding =
        bottomPadding > 0 ? context.elementSpacing * 0.5 : 0.0;

    // Tailles responsives pour les icônes et textes
    final iconSize = deviceType == DeviceType.mobile ? 24.0 : 26.0;
    final verticalPadding = context.elementSpacing * 0.5;


    return Container(
      height: navBarHeight + safeBottomPadding,
      decoration: BoxDecoration(
        color: context.surfaceColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          // Home
          _buildNavItem(
            context: context,
            icon: Icons.home_rounded,
            label: 'home'.tr(),
            isSelected: widget.currentIndex == 0,
            onTap: () => widget.onTap(0),
            iconSize: iconSize,
            verticalPadding: verticalPadding,
          ),
          // Catégorie (ex-Explorer)
          _buildNavItem(
            context: context,
            icon: Icons.category_rounded,
            label: 'categories'.tr(),
            isSelected: widget.currentIndex == 1,
            onTap: () => widget.onTap(1),
            iconSize: iconSize,
            verticalPadding: verticalPadding,
          ),
          // Nouveau bouton Messagerie (ex-Post articles)
          _buildNavItem(
            context: context,
            icon: Icons.chat_bubble_rounded,
            label: 'messages'.tr(),
            isSelected: widget.currentIndex == 2,
            onTap: () => widget.onTap(2),
            iconSize: iconSize,
            verticalPadding: verticalPadding,
          ),
          // Cart/Panier (ex-Map)
          _buildCartNavItem(
            context: context,
            icon: Icons.shopping_cart_rounded,
            label: 'cart'.tr(),
            isSelected: widget.currentIndex == 3,
            onTap: () => widget.onTap(3),
            iconSize: iconSize,
            verticalPadding: verticalPadding,
          ),
          // Profile
          _buildNavItem(
            context: context,
            icon: Icons.person_rounded,
            label: 'profile'.tr(),
            isSelected: widget.currentIndex == 4,
            onTap: () => widget.onTap(4),
            iconSize: iconSize,
            verticalPadding: verticalPadding,
          ),
        ],
      ),
    );
  }

  Widget _buildNavItem({
    required BuildContext context,
    required IconData icon,
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
    required double iconSize,
    required double verticalPadding,
  }) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.symmetric(vertical: verticalPadding),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: EdgeInsets.all(context.elementSpacing * 0.5),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppThemeSystem.primaryColor.withValues(alpha: 0.1)
                      : Colors.transparent,
                  borderRadius: context.borderRadius(BorderRadiusType.medium),
                ),
                child: Icon(
                  icon,
                  color: isSelected
                      ? AppThemeSystem.primaryColor
                      : context.secondaryTextColor,
                  size: iconSize,
                ),
              ),
              SizedBox(height: context.elementSpacing * 0.1),
              Flexible(
                child: Text(
                  label,
                  style: context.textStyle(
                    FontSizeType.caption,
                    color: isSelected
                        ? AppThemeSystem.primaryColor
                        : context.secondaryTextColor,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                    shadows: [],
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCartNavItem({
    required BuildContext context,
    required IconData icon,
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
    required double iconSize,
    required double verticalPadding,
  }) {
    final cartService = Get.find<CartService>();
    
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.symmetric(vertical: verticalPadding),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: EdgeInsets.all(context.elementSpacing * 0.5),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppThemeSystem.primaryColor.withValues(alpha: 0.1)
                          : Colors.transparent,
                      borderRadius: context.borderRadius(BorderRadiusType.medium),
                    ),
                    child: Icon(
                      icon,
                      color: isSelected
                          ? AppThemeSystem.primaryColor
                          : context.secondaryTextColor,
                      size: iconSize,
                    ),
                  ),
                  // Badge du panier
                  Obx(() {
                    final count = cartService.cartCount;
                    if (count > 0) {
                      return Positioned(
                        right: -2,
                        top: -2,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: const BoxDecoration(
                            color: Colors.red,
                            shape: BoxShape.circle,
                          ),
                          constraints: const BoxConstraints(
                            minWidth: 16,
                            minHeight: 16,
                          ),
                          child: Text(
                            count > 99 ? '99+' : count.toString(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      );
                    }
                    return const SizedBox.shrink();
                  }),
                ],
              ),
              SizedBox(height: context.elementSpacing * 0.1),
              Flexible(
                child: Text(
                  label,
                  style: context.textStyle(
                    FontSizeType.caption,
                    color: isSelected
                        ? AppThemeSystem.primaryColor
                        : context.secondaryTextColor,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                    shadows: [],
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

}
