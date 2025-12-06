import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import 'package:eachat/app/utils/theme/app_theme_system.dart';
import 'package:eachat/app/routes/app_pages.dart';
import 'package:eachat/app/modules/index/controllers/home_controller.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:eachat/app/data/storage/temp_storage_service.dart';

class FullScreenSideMenu extends StatefulWidget {
  final bool isVisible;
  final VoidCallback onClose;

  const FullScreenSideMenu({
    super.key,
    required this.isVisible,
    required this.onClose,
  });

  @override
  State<FullScreenSideMenu> createState() => _FullScreenSideMenuState();
}

class _FullScreenSideMenuState extends State<FullScreenSideMenu>
    with TickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    
    _slideAnimation = Tween<Offset>(
      begin: const Offset(-1.0, 0.0),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));
    
    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 0.5,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));
  }

  @override
  void didUpdateWidget(FullScreenSideMenu oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isVisible != oldWidget.isVisible) {
      if (widget.isVisible) {
        _animationController.forward();
      } else {
        _animationController.reverse();
      }
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.isVisible && _animationController.isDismissed) {
      return const SizedBox.shrink();
    }

    return Stack(
      children: [
        // Background overlay
        AnimatedBuilder(
          animation: _fadeAnimation,
          builder: (context, child) {
            return Container(
              width: double.infinity,
              height: double.infinity,
              color: Colors.black.withValues(alpha: _fadeAnimation.value),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: widget.isVisible ? widget.onClose : null,
                child: Container(),
              ),
            );
          },
        ),
        // Side menu
        SlideTransition(
          position: _slideAnimation,
          child: Container(
            width: 300,
            height: double.infinity,
            decoration: BoxDecoration(
              color: context.backgroundColor,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.3),
                  blurRadius: 20,
                  offset: const Offset(5, 0),
                ),
              ],
            ),
            child: Column(
              children: [
                _buildHeader(context),
                Expanded(child: _buildMenuItems(context)),
                _buildFooter(context),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHeader(BuildContext context) {
    final controller = Get.find<HomeController>();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppThemeSystem.primaryColor.withValues(alpha: 0.1),
            AppThemeSystem.primaryColor.withValues(alpha: 0.05),
          ],
        ),
      ),
      child: Column(
        children: [
          const SizedBox(height: 40), // Status bar spacing
          Row(
            children: [
              // Close button
              Container(
                decoration: BoxDecoration(
                  color: AppThemeSystem.primaryColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: IconButton(
                  onPressed: widget.onClose,
                  icon: Icon(
                    Icons.close,
                    color: AppThemeSystem.primaryColor,
                    size: 24,
                  ),
                ),
              ),
              const Spacer(),
            ],
          ),
          const SizedBox(height: 20),
          // User profile section
          Row(
            children: [
              Obx(() {
                final user = controller.user.value;
                final isLoggedIn = controller.isUserLoggedIn();

                return SizedBox(
                  width: 60,
                  height: 60,
                  child: isLoggedIn &&
                          user != null &&
                          user.profile != null &&
                          user.profile!.isNotEmpty
                      ? CircleAvatar(
                          radius: 30,
                          backgroundColor: AppThemeSystem.primaryColor
                              .withValues(alpha: 0.1),
                          backgroundImage: CachedNetworkImageProvider(
                            user.profile!,
                          ),
                        )
                      : CircleAvatar(
                          radius: 30,
                          backgroundColor: AppThemeSystem.primaryColor
                              .withValues(alpha: 0.1),
                          child: Icon(
                            Icons.person,
                            color: AppThemeSystem.primaryColor,
                            size: 30,
                          ),
                        ),
                );
              }),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Obx(() {
                      final username = controller.username.value.isNotEmpty 
                          ? controller.username.value 
                          : 'guest'.tr();
                      
                      return Text(
                        '${'hello_user'.tr()} $username',
                        style: TextStyle(
                          color: context.primaryTextColor,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                        overflow: TextOverflow.ellipsis,
                      );
                    }),
                    const SizedBox(height: 4),
                    Text(
                      'welcome_back'.tr(),
                      style: TextStyle(
                        color: context.primaryTextColor.withValues(alpha: 0.7),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMenuItems(BuildContext context) {
    final menuItems = [
      MenuItemData(
        icon: Icons.home_outlined,
        title: 'home'.tr(),
        route: Routes.HOME,
        isActive: Get.currentRoute == Routes.HOME,
      ),
      MenuItemData(
        icon: Icons.explore_outlined,
        title: 'explorer'.tr(),
        route: Routes.EXPLORER,
      ),
      MenuItemData(
        icon: Icons.favorite_outline,
        title: 'wishlist'.tr(),
        route: Routes.WISHLIST,
      ),
      // MenuItemData(
      //   icon: Icons.shopping_cart_outlined,
      //   title: 'cart'.tr(),
      //   route: Routes.NOTIFICATION, // Using available route
      // ),
      MenuItemData(
        icon: Icons.notifications_outlined,
        title: 'notifications'.tr(),
        route: Routes.NOTIFICATION,
      ),
      MenuItemData(
        icon: Icons.chat_outlined,
        title: 'messages'.tr(),
        route: Routes.MESSAGES, // Using available route
      ),
      MenuItemData(
        icon: Icons.person_outline,
        title: 'profile'.tr(),
        route: Routes.PROFILE,
      ),
      MenuItemData(
        icon: Icons.settings_outlined,
        title: 'settings'.tr(),
        route: Routes.SETTINGS,
      ),
    ];

    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      children: [
        ...menuItems.map((item) => _buildMenuItem(context, item)),
        const Divider(height: 32),
        _buildMenuItem(
          context,
          MenuItemData(
            icon: Icons.help_outline,
            title: 'help'.tr(),
            route: Routes.PROFILE, // Using available route
          ),
        ),
        _buildMenuItem(
          context,
          MenuItemData(
            icon: Icons.info_outline,
            title: 'about'.tr(),
            route: Routes.PROFILE, // Using available route
          ),
        ),
      ],
    );
  }

  Widget _buildMenuItem(BuildContext context, MenuItemData item) {
    final isActive = item.isActive ?? Get.currentRoute == item.route;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      decoration: BoxDecoration(
        color: isActive
            ? AppThemeSystem.primaryColor.withValues(alpha: 0.1)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        border: isActive
            ? Border.all(
                color: AppThemeSystem.primaryColor.withValues(alpha: 0.3),
                width: 1,
              )
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            if (item.route != null) {
              widget.onClose(); // Close menu first
              // Add a small delay to ensure menu animation completes
              Future.delayed(const Duration(milliseconds: 150), () {
                // Special handling for profile route which requires user ID
                if (item.route == Routes.PROFILE) {
                  final tempStorage = Get.find<TempStorageService>();
                  final userId = tempStorage.getUserId();
                  if (userId != null) {
                    Get.toNamed('${Routes.PROFILE}/$userId');
                  } else {
                    Get.snackbar(
                      'error'.tr(),
                      'Please login to view your profile',
                      snackPosition: SnackPosition.BOTTOM,
                    );
                  }
                } else {
                  Get.toNamed(item.route!);
                }
              });
            }
          },
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Icon(
                  item.icon,
                  color: isActive
                      ? AppThemeSystem.primaryColor
                      : context.primaryTextColor.withValues(alpha: 0.7),
                  size: 24,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    item.title,
                    style: TextStyle(
                      color: isActive
                          ? AppThemeSystem.primaryColor
                          : context.primaryTextColor,
                      fontSize: 14,
                      fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFooter(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(
            color: context.primaryTextColor.withValues(alpha: 0.1),
            width: 1,
          ),
        ),
      ),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppThemeSystem.primaryColor.withValues(alpha: 0.1),
                  AppThemeSystem.primaryColor.withValues(alpha: 0.05),
                ],
              ),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppThemeSystem.primaryColor.withValues(alpha: 0.2),
              ),
            ),
            child: Column(
              children: [
                Icon(
                  Icons.workspace_premium,
                  color: AppThemeSystem.primaryColor,
                  size: 24,
                ),
                const SizedBox(height: 8),
                Text(
                  'Mise à niveau Premium',
                  style: TextStyle(
                    color: AppThemeSystem.primaryColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'v1.0.0',
                style: TextStyle(
                  color: context.primaryTextColor.withValues(alpha: 0.5),
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class MenuItemData {
  final IconData icon;
  final String title;
  final String? route;
  final bool? isActive;

  MenuItemData({
    required this.icon,
    required this.title,
    this.route,
    this.isActive,
  });
}