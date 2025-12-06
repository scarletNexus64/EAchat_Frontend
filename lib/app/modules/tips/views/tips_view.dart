// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import 'package:eachat/app/modules/tips/controllers/tips_controller.dart';
import 'package:eachat/app/routes/app_pages.dart';
import 'package:eachat/app/utils/element/onbording_content.dart';
import 'package:eachat/app/utils/theme/app_theme_system.dart';

class TipsView extends GetView<TipsController> {
  const TipsView({super.key});

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: context.backgroundColor,
      body: SafeArea(
        child: Stack(
          children: [
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: context.deviceType == DeviceType.largeTablet
                    ? context.horizontalPadding * 1.2
                    : context.horizontalPadding,
              ),
              child: Column(
                children: [
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () => Get.toNamed(Routes.TAG),
                      child: Text(
                        context.tr('tips_skip'),
                        style: context.textStyle(
                          FontSizeType.body1,
                          color: AppThemeSystem.tertiaryColor,
                          fontWeight: FontWeight.w500,
                          shadows: [],
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: PageView.builder(
                      controller: controller
                          .pageController, // ✅ Ajoute le controller ici
                      itemCount: controller.onbordData.length,
                      onPageChanged: controller.setPageIndex,
                      itemBuilder: (context, index) => OnbordingContent(
                        title: controller.onbordData[index].title,
                        description: controller.onbordData[index].description,
                        image: (isDarkMode &&
                                controller.onbordData[index].imageDarkTheme !=
                                    null)
                            ? controller.onbordData[index].imageDarkTheme!
                            : controller.onbordData[index].image,
                        isTextOnTop: index.isOdd,
                      ),
                    ),
                  ),
                  // Indicateurs de page
                  Obx(() => Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children:
                            _buildDotIndicators(controller.pageIndex.value),
                      )),
                  SizedBox(height: context.sectionSpacing),
                  // Bouton d'action
                  Obx(() => controller.isLastPage
                      ? Center(
                          child: _buildGradientButton(
                            context.tr('tips_start_adventure'),
                            AppThemeSystem.primaryColor,
                            Colors.deepOrange,
                            controller.onStartAdventure,
                            context,
                          ),
                        )
                      : const SizedBox.shrink()),
                  SizedBox(height: context.elementSpacing),
                ],
              ),
            ),
            // Indicateur de glissement
            Obx(() => _buildSlideHint(
                  context,
                  controller.pageIndex.value,
                  controller.slideHintAnimation.value,
                )),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildDotIndicators(int currentIndex) {
    return List.generate(
      controller.onbordData.length,
      (index) => _buildDotIndicator(index == currentIndex),
    );
  }

  // Méthodes helper
  Widget _buildDotIndicator(bool isActive) {
    final context = Get.context!;
    final deviceType = AppThemeSystem.getDeviceType(context);

    double horizontalMargin;
    double height;
    double activeWidth;
    double inactiveWidth;
    double borderRadius;

    switch (deviceType) {
      case DeviceType.mobile:
        horizontalMargin = 4;
        height = 8;
        activeWidth = 24;
        inactiveWidth = 8;
        borderRadius = 4;
        break;
      case DeviceType.tablet:
        horizontalMargin = 5;
        height = 9;
        activeWidth = 27;
        inactiveWidth = 9;
        borderRadius = 4.5;
        break;
      case DeviceType.largeTablet:
        horizontalMargin = 6;
        height = 10;
        activeWidth = 30;
        inactiveWidth = 10;
        borderRadius = 5;
        break;
      case DeviceType.iPadPro13:
        horizontalMargin = 7;
        height = 11;
        activeWidth = 33;
        inactiveWidth = 11;
        borderRadius = 5.5;
        break;
      case DeviceType.desktop:
        horizontalMargin = 8;
        height = 12;
        activeWidth = 36;
        inactiveWidth = 12;
        borderRadius = 6;
        break;
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      margin: EdgeInsets.symmetric(horizontal: horizontalMargin),
      height: height,
      width: isActive ? activeWidth : inactiveWidth,
      decoration: BoxDecoration(
        color: isActive
            ? AppThemeSystem.primaryColor
            : AppThemeSystem.grey400.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(borderRadius),
      ),
    );
  }

  Widget _buildGradientButton(String text, Color startColor, Color endColor,
      VoidCallback onPressed, BuildContext context) {
    double maxWidth;
    switch (context.deviceType) {
      case DeviceType.mobile:
        maxWidth = double.infinity;
        break;
      case DeviceType.tablet:
        maxWidth = MediaQuery.of(context).size.width * 0.7;
        break;
      case DeviceType.largeTablet:
        maxWidth = MediaQuery.of(context).size.width * 0.6;
        break;
      case DeviceType.iPadPro13:
        maxWidth = MediaQuery.of(context).size.width * 0.5;
        break;
      case DeviceType.desktop:
        maxWidth = MediaQuery.of(context).size.width * 0.4;
        break;
    }

    return Container(
      height: context.buttonHeight,
      width: maxWidth,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [startColor, endColor],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: context.borderRadius(BorderRadiusType.medium),
        boxShadow: [
          BoxShadow(
            color: startColor.withValues(alpha: 0.3),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: context.borderRadius(BorderRadiusType.medium),
          ),
        ),
        child: Text(
          text,
          style: context.textStyle(
            FontSizeType.button,
            fontWeight: FontWeight.w600,
            color: Colors.white,
            shadows: [],
          ),
        ),
      ),
    );
  }

  Widget _buildSlideHint(
      BuildContext context, int pageIndex, double animation) {
    double bottomPosition;
    switch (context.deviceType) {
      case DeviceType.mobile:
        bottomPosition = context.sectionSpacing * 2;
        break;
      case DeviceType.tablet:
        bottomPosition = context.sectionSpacing * 2;
        break;
      case DeviceType.largeTablet:
        bottomPosition = context.sectionSpacing * 2;
        break;
      case DeviceType.iPadPro13:
        bottomPosition = context.sectionSpacing * 2;
        break;
      case DeviceType.desktop:
        bottomPosition = context.sectionSpacing * 4;
        break;
    }

    return Positioned(
      bottom: bottomPosition,
      left: 0,
      right: 0,
      child: Opacity(
        opacity: pageIndex == 0 ? 1.0 : 0.0,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Transform.translate(
              offset: Offset(20 * animation, 0),
              child: Text(
                context.tr('tips_swipe_hint'),
                style: context.textStyle(
                  FontSizeType.body1,
                  color: AppThemeSystem.primaryColor.withValues(alpha: 0.7),
                  fontWeight: FontWeight.w500,
                  shadows: [],
                ),
              ),
            ),
            SizedBox(width: context.elementSpacing * 2),
            Icon(
              Icons.arrow_forward,
              color: AppThemeSystem.primaryColor.withValues(alpha: 0.7),
              size: _getSlideHintIconSize(context),
            ),
          ],
        ),
      ),
    );
  }

  double _getSlideHintIconSize(BuildContext context) {
    switch (context.deviceType) {
      case DeviceType.mobile:
        return 20;
      case DeviceType.tablet:
        return 24;
      case DeviceType.largeTablet:
        return 28;
      case DeviceType.iPadPro13:
        return 30;
      case DeviceType.desktop:
        return 32;
    }
  }
}

@immutable
class Onbord {
  final String image, title, description;
  final String? imageDarkTheme;

  const Onbord({
    required this.image,
    required this.title,
    this.description = "",
    this.imageDarkTheme,
  });
}
