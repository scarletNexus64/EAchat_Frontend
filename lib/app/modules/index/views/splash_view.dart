// splash_view.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import 'package:eachat/app/utils/theme/app_theme_system.dart';
import '../controllers/splash_controller.dart';

class SplashView extends GetView<SplashController> {
  const SplashView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.backgroundColor,
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: context.horizontalPadding),
          child: Column(
            children: [
              // Logo section
              Expanded(
                flex: 2,
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Logo avec animation subtile
                      AnimatedScale(
                        scale: 1.0,
                        duration: const Duration(milliseconds: 800),
                        child: Image.asset(
                          'assets/images/logo.png',
                          height: context.isTabletOrLarger ? 140 : 120,
                          width: context.isTabletOrLarger ? 140 : 120,
                        ),
                      ),
                      SizedBox(height: context.sectionSpacing),
                      // Nom de l'app
                      Text(
                        'Estuaire Achat',
                        style: context.textStyle(
                          FontSizeType.h2,
                          color: AppThemeSystem.primaryColor,
                          fontWeight: FontWeight.bold,
                          shadows: [],
                        ).copyWith(letterSpacing: 2),
                      ),
                      SizedBox(height: context.elementSpacing),
                      Text(
                        context.tr('splash_tagline'),
                        style: context.textStyle(
                          FontSizeType.body1,
                          color: context.secondaryTextColor,
                          fontWeight: FontWeight.w300,
                          shadows: [],
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),

              // Progress section
              Expanded(
                flex: 1,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Texte de progression
                    Obx(() => Text(
                          controller.progressText.value,
                          style: context.textStyle(
                            FontSizeType.body1,
                            color: context.primaryTextColor,
                            fontWeight: FontWeight.w500,
                            shadows: [],
                          ),
                          textAlign: TextAlign.center,
                        )),

                    SizedBox(height: context.sectionSpacing),

                    // Progress bar container
                    Container(
                      width: double.infinity,
                      height: context.isTabletOrLarger ? 8 : 6,
                      decoration: BoxDecoration(
                        color: context.borderColor.withValues(alpha: 0.3),
                        borderRadius:
                            context.borderRadius(BorderRadiusType.medium),
                      ),
                      child: Stack(
                        children: [
                          // Progress bar principale
                          Obx(() => AnimatedContainer(
                                duration: const Duration(milliseconds: 500),
                                curve: Curves.easeInOut,
                                width: MediaQuery.of(context).size.width *
                                    controller.progressValue.value *
                                    0.8,
                                height: context.isTabletOrLarger ? 8 : 6,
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
                                      blurRadius: 12,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                              )),
                          // Animation de brillance qui passe
                          Obx(
                            () => controller.progressValue.value > 0.1 &&
                                    controller.progressValue.value < 1.0
                                ? AnimatedPositioned(
                                    duration:
                                        const Duration(milliseconds: 1500),
                                    left: (MediaQuery.of(context).size.width *
                                            0.8 *
                                            controller.progressValue.value) -
                                        20,
                                    child: Container(
                                      width: 20,
                                      height: context.isTabletOrLarger ? 8 : 6,
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          colors: [
                                            context.primaryTextColor
                                                .withValues(alpha: 0.0),
                                            context.primaryTextColor
                                                .withValues(alpha: 0.5),
                                            context.primaryTextColor
                                                .withValues(alpha: 0.0),
                                          ],
                                        ),
                                        borderRadius: context.borderRadius(
                                            BorderRadiusType.medium),
                                      ),
                                    ),
                                  )
                                : const SizedBox(),
                          ),
                        ],
                      ),
                    ),

                    SizedBox(height: context.elementSpacing),

                    // Pourcentage
                    Obx(() => Text(
                          '${(controller.progressValue.value * 100).toInt()}%',
                          style: context.textStyle(
                            FontSizeType.caption,
                            color: AppThemeSystem.primaryColor,
                            fontWeight: FontWeight.w600,
                            shadows: [],
                          ),
                        )),

                    SizedBox(height: context.sectionSpacing),

                    // Indicateur de chargement avec animation
                    Obx(
                      () => controller.progressValue.value < 1.0
                          ? SizedBox(
                              width: context.isTabletOrLarger ? 28 : 24,
                              height: context.isTabletOrLarger ? 28 : 24,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppThemeSystem.primaryColor,
                              ),
                            )
                          : Icon(
                              Icons.check_circle,
                              color: AppThemeSystem.successColor,
                              size: context.isTabletOrLarger ? 28 : 24,
                            ),
                    ),
                  ],
                ),
              ),

              // Footer section
              Padding(
                padding: EdgeInsets.only(bottom: context.sectionSpacing),
                child: Column(
                  children: [
                    Text(
                      context.tr('splash_preparing'),
                      style: context.textStyle(
                        FontSizeType.caption,
                        color: context.secondaryTextColor,
                        fontWeight: FontWeight.w400,
                        shadows: [],
                      ),
                    ),
                    SizedBox(height: context.elementSpacing),
                    _BuildAnimatedDots(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BuildAnimatedDots extends StatefulWidget {
  @override
  _BuildAnimatedDotsState createState() => _BuildAnimatedDotsState();
}

class _BuildAnimatedDotsState extends State<_BuildAnimatedDots>
    with TickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    )..repeat();

    _animation = Tween<double>(
      begin: 0.2,
      end: 0.8,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _buildDot(0),
            const SizedBox(width: 8),
            _buildDot(1),
            const SizedBox(width: 8),
            _buildDot(2),
          ],
        );
      },
    );
  }

  Widget _buildDot(int index) {
    double animationValue = _animation.value;
    double opacity;

    // Créer un effet de vague qui passe d'un point à l'autre
    if (animationValue < 0.33) {
      opacity = index == 0 ? animationValue * 3 : 0.2;
    } else if (animationValue < 0.66) {
      opacity = index == 1 ? (animationValue - 0.33) * 3 : 0.2;
    } else {
      opacity = index == 2 ? (animationValue - 0.66) * 3 : 0.2;
    }

    opacity = opacity.clamp(0.2, 0.8);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: 4,
      height: 4,
      decoration: BoxDecoration(
        color: AppThemeSystem.primaryColor.withValues(alpha: opacity),
        shape: BoxShape.circle,
      ),
    );
  }
}
