import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import 'package:eachat/app/utils/theme/app_theme_system.dart';
import '../controllers/registerdone_controller.dart';

class RegisterdoneView extends GetView<RegisterdoneController> {
  const RegisterdoneView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.backgroundColor,
      body: Stack(
        children: [
          // Background gradient adaptatif selon le thème
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: Theme.of(context).brightness == Brightness.dark
                    ? [
                        context.backgroundColor,
                        AppThemeSystem.darkCardColor,
                        context.backgroundColor,
                      ]
                    : [
                        context.backgroundColor,
                        AppThemeSystem.grey200,
                        context.backgroundColor,
                      ],
              ),
            ),
          ),

          // Main content
          SafeArea(
            child: Center(
              child: Padding(
                padding:
                    EdgeInsets.symmetric(horizontal: context.horizontalPadding),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Success animation
                    AnimatedBuilder(
                      animation: controller.animationController,
                      builder: (context, child) {
                        return Transform.scale(
                          scale: controller.scaleAnimation.value,
                          child: Transform.rotate(
                            angle: controller.rotateAnimation.value,
                            child: Container(
                              width: context.deviceType == DeviceType.mobile
                                  ? 180
                                  : 220,
                              height: context.deviceType == DeviceType.mobile
                                  ? 180
                                  : 220,
                              padding:
                                  EdgeInsets.all(context.elementSpacing * 1.25),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: AppThemeSystem.primaryColor,
                                  width: 2,
                                ),
                              ),
                              child: Hero(
                                tag: 'success_icon',
                                child: Image.asset(
                                  'assets/icons/sucess.png',
                                  fit: BoxFit.contain,
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),

                    SizedBox(height: context.sectionSpacing),

                    // Welcome text
                    AnimatedBuilder(
                      animation: controller.animationController,
                      builder: (context, child) {
                        return FadeTransition(
                          opacity: controller.fadeAnimation,
                          child: Column(
                            children: [
                              Text(
                                'welcome_to_family'.tr(),
                                style: context.h2.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: context.primaryTextColor,
                                ),
                                textAlign: TextAlign.center,
                              ),
                              SizedBox(height: context.elementSpacing * 0.5),
                              ShaderMask(
                                shaderCallback: (bounds) =>
                                    const LinearGradient(
                                  colors: [
                                    Colors.orangeAccent,
                                    Colors.deepOrange
                                  ],
                                ).createShader(bounds),
                                child: Text(
                                  "Estuaire Achat",
                                  style: TextStyle(
                                    fontFamily: 'Norican',
                                    color: context.primaryTextColor,
                                    fontSize:
                                        context.deviceType == DeviceType.mobile
                                            ? context.h1.fontSize! * 1.2
                                            : context.h1.fontSize! * 1.5,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),

                    SizedBox(height: context.elementSpacing * 1.5),

                    // Description
                    AnimatedBuilder(
                      animation: controller.animationController,
                      builder: (context, child) {
                        return FadeTransition(
                          opacity: controller.fadeAnimation,
                          child: Text(
                            'ready_for_unique_experience'.tr(),
                            style: context.body1.copyWith(
                              color: context.secondaryTextColor,
                              letterSpacing: 0.3,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        );
                      },
                    ),

                    SizedBox(height: context.sectionSpacing * 2),

                    // Start button
                    AnimatedBuilder(
                      animation: controller.animationController,
                      builder: (context, child) {
                        return FadeTransition(
                          opacity: controller.fadeAnimation,
                          child: SlideTransition(
                            position: Tween<Offset>(
                              begin: const Offset(0, 0.5),
                              end: Offset.zero,
                            ).animate(CurvedAnimation(
                              parent: controller.animationController,
                              curve: Curves.easeOut,
                            )),
                            child: Container(
                              width: double.infinity,
                              height: context.buttonHeight,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    AppThemeSystem.primaryColor,
                                    AppThemeSystem.primaryColor
                                        .withValues(alpha: 0.8),
                                  ],
                                ),
                                borderRadius: context
                                    .borderRadius(BorderRadiusType.medium),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppThemeSystem.primaryColor
                                        .withValues(alpha: 0.4),
                                    blurRadius: 8,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: MaterialButton(
                                onPressed: controller.isLoading.value
                                    ? null
                                    : controller.startJourney,
                                shape: RoundedRectangleBorder(
                                  borderRadius: context
                                      .borderRadius(BorderRadiusType.medium),
                                ),
                                child: Obx(() => controller.isLoading.value
                                    ? SizedBox(
                                        width: 24,
                                        height: 24,
                                        child: CircularProgressIndicator(
                                          color: Colors.white,
                                          strokeWidth: 2.5,
                                        ),
                                      )
                                    : Text(
                                        'start_adventure'.tr(),
                                        style: context.button.copyWith(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w600,
                                          letterSpacing: 0.8,
                                        ),
                                      )),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
