// otp_view.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import 'package:eachat/app/utils/theme/app_theme_system.dart';
import '../controllers/otp_controller.dart';
import '../services/otp_lifecycle_service.dart';

class OtpView extends GetView<OtpController> {
  const OtpView({super.key});

  @override
  Widget build(BuildContext context) {
    return OtpLifecycleWidget(
      service: controller.lifecycleService,
      child: WillPopScope(
        onWillPop: () async {
          controller.handleBackNavigation();
          return false; // Empêcher la navigation par défaut
        },
        child: Scaffold(
          backgroundColor: context.backgroundColor,
          body: Stack(
            children: [
              // Background utilisant le thème natif
              _buildBackground(context),

              // Animated background circles
              ...List.generate(3, (index) {
                return Positioned(
                  top: index * 200.0,
                  right: -50 + (index * 30),
                  child: TweenAnimationBuilder(
                    duration: Duration(seconds: 2 + index),
                    tween: Tween<double>(begin: 0, end: 1),
                    builder: (context, double value, child) {
                      return Transform.scale(
                        scale: 0.8 + (value * 0.2),
                        child: Container(
                          width: 150,
                          height: 150,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              colors: [
                                AppThemeSystem.primaryColor
                                    .withValues(alpha: 0.1),
                                AppThemeSystem.primaryColor
                                    .withValues(alpha: 0.05),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                );
              }),

              // Main content
              SafeArea(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                        horizontal: context.horizontalPadding),
                    child: Form(
                      key: controller.formKey,
                      child: Column(
                        children: [
                          SizedBox(height: context.elementSpacing),

                          // Back button section
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              IconButton(
                                onPressed: controller.handleBackNavigation,
                                style: IconButton.styleFrom(
                                  backgroundColor: context.surfaceColor
                                      .withValues(alpha: 0.8),
                                  padding: EdgeInsets.all(
                                      context.elementSpacing * 0.75),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: context
                                        .borderRadius(BorderRadiusType.medium),
                                  ),
                                ),
                                icon: Icon(
                                  Icons.arrow_back_ios_new_rounded,
                                  color: context.primaryTextColor,
                                  size: 20,
                                ),
                              ),
                              const Spacer(),
                            ],
                          ),

                          SizedBox(height: context.elementSpacing),

                          // Logo section with animation
                          Center(
                            child: Container(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: AppThemeSystem.primaryColor
                                        .withValues(alpha: 0.2),
                                    blurRadius: 20,
                                    spreadRadius: 5,
                                  ),
                                ],
                              ),
                              child: TweenAnimationBuilder(
                                duration: const Duration(milliseconds: 1200),
                                tween: Tween<double>(begin: 0, end: 1),
                                builder: (context, double value, child) {
                                  return Transform.scale(
                                    scale: value,
                                    child: Image.asset(
                                      'assets/images/logo.png',
                                      height:
                                          MediaQuery.of(context).size.height *
                                              0.15,
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),

                          SizedBox(height: context.sectionSpacing * 1.5),

                          // Title section
                          FadeTransition(
                            opacity: Tween<double>(begin: 0, end: 1).animate(
                              CurvedAnimation(
                                parent: ModalRoute.of(context)!.animation!,
                                curve: const Interval(0.2, 0.8,
                                    curve: Curves.easeOut),
                              ),
                            ),
                            child: Column(
                              children: [
                                Text(
                                  'verification'.tr(),
                                  style: context
                                      .textStyle(
                                    FontSizeType.h2,
                                    fontWeight: FontWeight.bold,
                                    color: context.primaryTextColor,
                                    shadows: [],
                                  )
                                      .copyWith(
                                    shadows: [
                                      Shadow(
                                        color: AppThemeSystem.primaryColor
                                            .withValues(alpha: 0.3),
                                        offset: const Offset(0, 2),
                                        blurRadius: 4,
                                      ),
                                    ],
                                  ),
                                ),
                                SizedBox(height: context.elementSpacing),
                                Text(
                                  'enter_code_whatsapp'.tr(),
                                  style: context.textStyle(
                                    FontSizeType.body1,
                                    color: context.secondaryTextColor,
                                    shadows: [],
                                  ),
                                ),
                              ],
                            ),
                          ),

                          SizedBox(height: context.sectionSpacing * 2),

                          // OTP Input Fields
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: List.generate(
                              4, // Changé de 6 à 4
                              (index) => Container(
                                width: context.buttonHeight * 1.2,
                                height: context.buttonHeight * 1.2,
                                margin: EdgeInsets.symmetric(
                                  horizontal: context.elementSpacing * 0.5,
                                ),
                                decoration: BoxDecoration(
                                  color: context.surfaceColor
                                      .withValues(alpha: 0.8),
                                  borderRadius: context
                                      .borderRadius(BorderRadiusType.medium),
                                  border: Border.all(
                                    color: controller.focusNodes[index].hasFocus
                                        ? AppThemeSystem.primaryColor
                                        : AppThemeSystem.primaryColor
                                            .withValues(alpha: 0.2),
                                    width: 1.5,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color:
                                          Colors.black.withValues(alpha: 0.2),
                                      spreadRadius: 1,
                                      blurRadius: 15,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: TextFormField(
                                  controller:
                                      controller.digitControllers[index],
                                  focusNode: controller.focusNodes[index],
                                  onChanged: (value) =>
                                      controller.onDigitChanged(value, index),
                                  style: context.textStyle(
                                    FontSizeType.h3,
                                    color: context.primaryTextColor,
                                    fontWeight: FontWeight.bold,
                                    shadows: [],
                                  ),
                                  keyboardType: TextInputType.number,
                                  textAlign: TextAlign.center,
                                  inputFormatters: [
                                    LengthLimitingTextInputFormatter(1),
                                    FilteringTextInputFormatter.digitsOnly,
                                  ],
                                  decoration: const InputDecoration(
                                    border: InputBorder.none,
                                    counterText: '',
                                  ),
                                ),
                              ),
                            ),
                          ),

                          SizedBox(height: context.elementSpacing * 2),

                          // Verify Button
                          SizedBox(
                            width: double.infinity,
                            height: context.buttonHeight,
                            child: Obx(
                              () => MaterialButton(
                                onPressed: controller.isLoading.value
                                    ? null
                                    : controller.verifyOtp,
                                shape: RoundedRectangleBorder(
                                  borderRadius: context
                                      .borderRadius(BorderRadiusType.large),
                                ),
                                color: AppThemeSystem.primaryColor,
                                elevation: 8,
                                highlightElevation: 2,
                                child: Container(
                                  decoration: BoxDecoration(
                                    borderRadius: context
                                        .borderRadius(BorderRadiusType.large),
                                    gradient: LinearGradient(
                                      colors: [
                                        AppThemeSystem.primaryColor,
                                        AppThemeSystem.primaryColor
                                            .withValues(alpha: 0.8),
                                      ],
                                    ),
                                  ),
                                  child: Center(
                                    child: controller.isLoading.value
                                        ? const SizedBox(
                                            width: 24,
                                            height: 24,
                                            child: CircularProgressIndicator(
                                              color: Colors.white,
                                              strokeWidth: 2.5,
                                            ),
                                          )
                                        : Text(
                                            'verify'.tr(),
                                            style: context.textStyle(
                                              FontSizeType.button,
                                              fontWeight: FontWeight.w600,
                                              color: Colors.white,
                                              shadows: [],
                                            ),
                                          ),
                                  ),
                                ),
                              ),
                            ),
                          ),

                          SizedBox(height: context.elementSpacing * 1.5),

                          // Resend Code Button
                          TextButton(
                            onPressed: controller.resendOtp,
                            child: Text(
                              'resend_code'.tr(),
                              style: context
                                  .textStyle(
                                    FontSizeType.body1,
                                    color: AppThemeSystem.primaryColor,
                                    fontWeight: FontWeight.w500,
                                    shadows: [],
                                  )
                                  .copyWith(
                                    decoration: TextDecoration.underline,
                                    decorationColor: AppThemeSystem.primaryColor
                                        .withValues(alpha: 0.3),
                                  ),
                            ),
                          ),

                          SizedBox(height: context.elementSpacing),

                          // Change phone number button
                          TextButton(
                            onPressed: controller.changePhoneNumber,
                            style: TextButton.styleFrom(
                              padding: EdgeInsets.symmetric(
                                horizontal: context.elementSpacing,
                                vertical: context.elementSpacing * 0.5,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.edit_outlined,
                                  color: context.secondaryTextColor,
                                  size: 18,
                                ),
                                SizedBox(width: context.elementSpacing * 0.5),
                                Text(
                                  'change_phone_number'.tr(),
                                  style: context.textStyle(
                                    FontSizeType.body2,
                                    color: context.secondaryTextColor,
                                    fontWeight: FontWeight.w400,
                                    shadows: [],
                                  ),
                                ),
                              ],
                            ),
                          ),

                          // State indicator (for debugging - remove in production)
                          Obx(() => controller.hasRestoredState.value
                              ? Container(
                                  margin: const EdgeInsets.only(top: 20),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.green.withValues(alpha: 0.2),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color:
                                          Colors.green.withValues(alpha: 0.5),
                                    ),
                                  ),
                                  child: Text(
                                    'state_restored'.tr(),
                                    style: TextStyle(
                                      color: Colors.green,
                                      fontSize: 12,
                                    ),
                                  ),
                                )
                              : const SizedBox.shrink()),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Méthode pour le background utilisant le thème natif
  Widget _buildBackground(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            context.backgroundColor,
            context.backgroundColor.withValues(alpha: 0.9),
            context.backgroundColor,
          ],
        ),
      ),
    );
  }
}
