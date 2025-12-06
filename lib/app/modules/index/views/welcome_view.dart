// ignore_for_file: deprecated_member_use

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import 'package:eachat/app/routes/app_pages.dart';
import 'package:eachat/app/utils/theme/app_theme_system.dart';
import 'package:eachat/app/data/services/localization_service.dart';
import 'package:permission_handler/permission_handler.dart';
import '../controllers/welcome_controller.dart';

class WelcomeView extends GetView<WelcomeController> {
  const WelcomeView({super.key});

  Future<void> _checkNotificationPermission() async {
    try {
      final status = await Permission.notification.status;
      if (status.isDenied) {
        // Demander la permission avec une boîte de dialogue native
        await Permission.notification.request();
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error checking notification permission: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkNotificationPermission();
    });

    return Scaffold(
      backgroundColor: context.backgroundColor,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Gradient wallpaper natif selon le thème
          _buildThemeWallpaper(context, isDark),
          // Pattern géométrique subtil
          _buildGeometricPattern(context, isDark),
          SafeArea(
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: context.horizontalPadding,
                vertical: context.verticalPadding,
              ),
              child: Column(
                children: [
                  // Sélecteur de langue
                  _buildLanguageSelector(context, isDark),
                  
                  // Section principale scrollable
                  Expanded(
                    child: SingleChildScrollView(
                      child: Column(
                        children: [
                          SizedBox(height: context.elementSpacing),
                          
                          // Logo principal
                          _buildHeroLogo(context, isDark),
                          SizedBox(height: context.elementSpacing),
                          
                          // Titre principal
                          _buildHeroTitle(context),
                          SizedBox(height: context.elementSpacing * 0.5),
                          
                          // Sous-titre
                          _buildHeroSubtitle(context),
                          SizedBox(height: context.elementSpacing * 1.2),
                          
                          // Statistiques/avantages en grid
                          _buildFeaturesGrid(context, isDark),
                          
                          SizedBox(height: context.elementSpacing * 1.5),
                          
                          // Description courte
                          // _buildBottomDescription(context),
                          // SizedBox(height: context.elementSpacing),
                          
                          // Boutons d'action
                          _buildActionButtons(context),
                          SizedBox(height: context.verticalPadding),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Fonction supprimée car remplacée par le grid

  // Section du sélecteur de langue
  Widget _buildLanguageSelector(BuildContext context, bool isDark) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: isDark 
                ? AppThemeSystem.grey800.withValues(alpha: 0.8)
                : AppThemeSystem.whiteColor.withValues(alpha: 0.9),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
                color: isDark
                    ? AppThemeSystem.grey600.withValues(alpha: 0.3)
                    : AppThemeSystem.grey300.withValues(alpha: 0.5)),
            boxShadow: [
              BoxShadow(
                color: (isDark ? Colors.black : AppThemeSystem.grey400)
                    .withValues(alpha: 0.2),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Obx(() {
            final localizationService = Get.find<LocalizationService>();
            return DropdownButton<String>(
              value: localizationService.currentLanguage.value,
              dropdownColor: Colors.grey[850],
              style: context.textStyle(FontSizeType.caption,
                  color: context.primaryTextColor, shadows: []),
              underline: const SizedBox(),
              icon: Icon(Icons.keyboard_arrow_down,
                  color: context.primaryTextColor, size: 16),
              items: [
                DropdownMenuItem<String>(
                  value: 'Français',
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Image.asset('assets/flags/fr.png',
                          width: 16,
                          height: 12,
                          errorBuilder: (context, error, stackTrace) =>
                              const Text('🇫🇷')),
                      const SizedBox(width: 6),
                      Text('french'.tr()),
                    ],
                  ),
                ),
                DropdownMenuItem<String>(
                  value: 'English',
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Image.asset('assets/flags/en.png',
                          width: 16,
                          height: 12,
                          errorBuilder: (context, error, stackTrace) =>
                              const Text('🇺🇸')),
                      const SizedBox(width: 6),
                      Text('english'.tr()),
                    ],
                  ),
                ),
              ],
              onChanged: (newLanguage) async {
                await localizationService.changeLanguage(newLanguage);
                controller.currentLanguage.value = newLanguage ?? 'Français';
              },
            );
          }),
        ),
      ],
    );
  }

  // Logo principal de la section hero
  Widget _buildHeroLogo(BuildContext context, bool isDark) {
    return ScaleTransition(
      scale: controller.pulseAnimation,
      child: Container(
        padding: EdgeInsets.all(context.elementSpacing * 0.8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          color: isDark 
              ? AppThemeSystem.darkCardColor.withValues(alpha: 0.8)
              : AppThemeSystem.whiteColor.withValues(alpha: 0.9),
          boxShadow: [
            BoxShadow(
              color: AppThemeSystem.primaryColor.withValues(alpha: 0.2),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Image.asset(
          'assets/images/logo.png',
          height: context.isTabletOrLarger ? 80 : 70,
          width: context.isTabletOrLarger ? 120 : 100,
          fit: BoxFit.contain,
          errorBuilder: (context, error, stackTrace) {
            // Fallback si le logo n'est pas trouvé
            return Container(
              height: context.isTabletOrLarger ? 80 : 70,
              width: context.isTabletOrLarger ? 120 : 100,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                gradient: LinearGradient(
                  colors: [
                    AppThemeSystem.primaryColor,
                    AppThemeSystem.secondaryColor,
                  ],
                ),
              ),
              child: Center(
                child: Text(
                  'EA',
                  style: context.textStyle(
                    FontSizeType.h2,
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    shadows: [],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  // Titre principal
  Widget _buildHeroTitle(BuildContext context) {
    return Column(
      children: [
        ShaderMask(
          shaderCallback: (bounds) => LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppThemeSystem.primaryColor,
              AppThemeSystem.secondaryColor,
              AppThemeSystem.tertiaryColor,
            ],
          ).createShader(bounds),
          // child: Text(
          //   "estuaire_achat".tr().replaceAll('\\n', '\n'),
          //   textAlign: TextAlign.center,
          //   style: context.textStyle(
          //     FontSizeType.h1,
          //     color: Colors.white,
          //     fontWeight: FontWeight.w900,
          //     shadows: [],
          //   ),
          // ),
        ),
        // SizedBox(height: context.elementSpacing * 0.3),
        // Text(
        //   "estuaire_achat".tr(),
        //   style: context.textStyle(
        //     FontSizeType.h4,
        //     color: AppThemeSystem.primaryColor,
        //     fontWeight: FontWeight.w700,
        //     shadows: [],
        //   ),
        // ),
      ],
    );
  }

  // Sous-titre
  Widget _buildHeroSubtitle(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: context.horizontalPadding * 0.5),
      child: Text(
        "marketplace_subtitle".tr().replaceAll('\\n', '\n'),
        textAlign: TextAlign.center,
        style: context.textStyle(
          FontSizeType.body1,
          color: context.secondaryTextColor,
          fontWeight: FontWeight.w400,
          shadows: [],
          height: 1.4,
        ),
      ),
    );
  }

  // Grid des fonctionnalités
  Widget _buildFeaturesGrid(BuildContext context, bool isDark) {
    final features = [
      {'icon': Icons.inventory_2_rounded, 'title': 'bulk_sourcing'.tr(), 'desc': ''},
      {'icon': Icons.local_shipping_rounded, 'title': 'fast_delivery'.tr(), 'desc': ''},
      {'icon': Icons.verified_rounded, 'title': 'verified_suppliers'.tr(), 'desc': ''},
      {'icon': Icons.savings_rounded, 'title': 'wholesale_prices'.tr(), 'desc': ''},
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.symmetric(horizontal: context.horizontalPadding * 0.3),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: context.elementSpacing * 0.8,
        mainAxisSpacing: context.elementSpacing * 0.8,
        childAspectRatio: context.isTabletOrLarger ? 1.3 : 1.2,
      ),
      itemCount: features.length,
      itemBuilder: (context, index) {
        final feature = features[index];
        return SlideTransition(
          position: controller.floatAnimation,
          child: _buildFeatureCard(context, isDark, feature),
        );
      },
    );
  }

  // Card des fonctionnalités
  Widget _buildFeatureCard(BuildContext context, bool isDark, Map<String, dynamic> feature) {
    return Container(
      padding: EdgeInsets.all(context.elementSpacing * 0.8),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark ? [
            AppThemeSystem.darkCardColor,
            AppThemeSystem.darkCardColor.withValues(alpha: 0.8),
          ] : [
            AppThemeSystem.whiteColor,
            AppThemeSystem.grey50,
          ],
        ),
        borderRadius: context.borderRadius(BorderRadiusType.medium),
        border: Border.all(
          color: isDark
              ? AppThemeSystem.grey700.withValues(alpha: 0.3)
              : AppThemeSystem.grey200,
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: (isDark ? Colors.black : AppThemeSystem.grey400)
                .withValues(alpha: 0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: EdgeInsets.all(context.elementSpacing * 0.6),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [
                  AppThemeSystem.primaryColor.withValues(alpha: 0.15),
                  AppThemeSystem.secondaryColor.withValues(alpha: 0.1),
                ],
              ),
            ),
            child: Icon(
              feature['icon'],
              color: AppThemeSystem.primaryColor,
              size: context.isTabletOrLarger ? 28 : 24,
            ),
          ),
          SizedBox(height: context.elementSpacing * 0.5),
          Text(
            feature['title'].toString().replaceAll('\\n', '\n'),
            textAlign: TextAlign.center,
            style: context.textStyle(
              FontSizeType.caption,
              color: context.primaryTextColor,
              fontWeight: FontWeight.w600,
              shadows: [],
            ),
          ),
          SizedBox(height: context.elementSpacing * 0.2),
          Text(
            feature['desc'].toString().replaceAll('\\n', '\n'),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: context.textStyle(
              FontSizeType.overline,
              color: context.secondaryTextColor,
              shadows: [],
            ),
          ),
        ],
      ),
    );
  }

  // Description du bas
  // Widget _buildBottomDescription(BuildContext context) {
  //   return Padding(
  //     padding: EdgeInsets.symmetric(horizontal: context.horizontalPadding),
  //     child: Text(
  //       "ready_to_start".tr(),
  //       textAlign: TextAlign.center,
  //       style: context.textStyle(
  //         FontSizeType.body2,
  //         color: context.secondaryTextColor,
  //         shadows: [],
  //       ),
  //     ),
  //   );
  // }

  // Boutons d'action
  Widget _buildActionButtons(BuildContext context) {
    return Column(
      children: [
        _buildGradientButton(
          "start_sourcing".tr(),
          AppThemeSystem.primaryColor,
          AppThemeSystem.secondaryColor,
          () => Get.find<WelcomeController>().onExplorePressed(),
          context,
        ),
        SizedBox(height: context.elementSpacing),
        _buildOutlinedButton(
          "sign_in".tr(),
          () => Get.toNamed(Routes.LOGIN),
          context,
        ),
      ],
    );
  }

  Widget _buildGradientButton(String text, Color color1, Color color2,
      VoidCallback onPressed, BuildContext context) {
    return Container(
      width: double.infinity,
      height: context.buttonHeight,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [color1, color2, AppThemeSystem.tertiaryColor],
        ),
        borderRadius: context.borderRadius(BorderRadiusType.circular),
        boxShadow: [
          BoxShadow(
            color: color1.withValues(alpha: 0.3),
            spreadRadius: 1,
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          foregroundColor: Colors.white,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: context.borderRadius(BorderRadiusType.circular),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.shopping_cart_checkout_rounded, size: 20),
            SizedBox(width: 8),
            Text(
              text,
              style: context.textStyle(
                FontSizeType.button,
                fontWeight: FontWeight.bold,
                color: Colors.white,
                shadows: [],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOutlinedButton(
      String text, VoidCallback onPressed, BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: double.infinity,
      height: context.buttonHeight,
      decoration: BoxDecoration(
        borderRadius: context.borderRadius(BorderRadiusType.circular),
        border: Border.all(
          color: isDark ? AppThemeSystem.grey400 : AppThemeSystem.grey600,
          width: 1.5,
        ),
        color: isDark
            ? AppThemeSystem.darkCardColor.withValues(alpha: 0.3)
            : AppThemeSystem.whiteColor.withValues(alpha: 0.5),
      ),
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          foregroundColor: context.primaryTextColor,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: context.borderRadius(BorderRadiusType.circular),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.login_rounded, size: 20),
            SizedBox(width: 8),
            Text(
              text,
              style: context.textStyle(
                FontSizeType.button,
                fontWeight: FontWeight.bold,
                color: context.primaryTextColor,
                shadows: [],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Wallpaper thématique avec gradients natifs
  Widget _buildThemeWallpaper(BuildContext context, bool isDark) {
    if (isDark) {
      return Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppThemeSystem.darkBackgroundColor,
              AppThemeSystem.darkCardColor,
              const Color(0xFF1a1f2e),
              AppThemeSystem.darkBackgroundColor,
            ],
            stops: const [0.0, 0.3, 0.7, 1.0],
          ),
        ),
      );
    } else {
      return Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppThemeSystem.backgroundColor,
              AppThemeSystem.whiteColor,
              AppThemeSystem.primaryColor.withValues(alpha: 0.05),
              AppThemeSystem.secondaryColor.withValues(alpha: 0.03),
            ],
            stops: const [0.0, 0.4, 0.7, 1.0],
          ),
        ),
      );
    }
  }

  // Pattern géométrique subtil
  Widget _buildGeometricPattern(BuildContext context, bool isDark) {
    return CustomPaint(
      painter: GeometricPatternPainter(
        color: isDark
            ? AppThemeSystem.grey800.withValues(alpha: 0.1)
            : AppThemeSystem.grey200.withValues(alpha: 0.15),
      ),
      child: Container(),
    );
  }
}

// Painter pour le pattern géométrique
class GeometricPatternPainter extends CustomPainter {
  final Color color;

  GeometricPatternPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;

    const spacing = 50.0;
    
    // Dessiner des lignes diagonales
    for (double i = -size.height; i < size.width + size.height; i += spacing) {
      canvas.drawLine(
        Offset(i, 0),
        Offset(i + size.height, size.height),
        paint,
      );
    }

    // Dessiner des cercles décoratifs
    final circlePaint = Paint()
      ..color = color.withValues(alpha: 0.05)
      ..style = PaintingStyle.fill;

    canvas.drawCircle(
      Offset(size.width * 0.85, size.height * 0.15),
      100,
      circlePaint,
    );

    canvas.drawCircle(
      Offset(size.width * 0.15, size.height * 0.85),
      80,
      circlePaint,
    );
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}
