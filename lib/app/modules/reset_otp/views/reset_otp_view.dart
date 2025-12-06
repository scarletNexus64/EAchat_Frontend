import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import 'package:eachat/app/utils/theme/app_theme_system.dart';
import '../controllers/reset_otp_controller.dart';

class ResetOtpView extends GetView<ResetOtpController> {
  const ResetOtpView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.backgroundColor,
      body: Stack(
        children: [
          // Background gradient
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  context.backgroundColor,
                  Colors.black.withValues(alpha: 0.8),
                  context.backgroundColor,
                ],
              ),
            ),
          ),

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
                            AppThemeSystem.primaryColor.withValues(alpha: 0.1),
                            AppThemeSystem.primaryColor.withValues(alpha: 0.05),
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
                padding:
                    EdgeInsets.symmetric(horizontal: context.horizontalPadding),
                child: Form(
                  key: controller.formKey,
                  child: Column(
                    children: [
                      SizedBox(height: context.sectionSpacing),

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
                                      MediaQuery.of(context).size.height * 0.15,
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
                            curve:
                                const Interval(0.2, 0.8, curve: Curves.easeOut),
                          ),
                        ),
                        child: Column(
                          children: [
                            Text(
                              'verification_code'.tr(),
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
                            Obx(() => Text(
                                  '${'enter_code_received'.tr()} ${controller.identifierType.value == 'email' ? 'email'.tr() : 'SMS'}',
                                  style: context.textStyle(
                                    FontSizeType.body1,
                                    color: context.secondaryTextColor,
                                    shadows: [],
                                  ),
                                  textAlign: TextAlign.center,
                                )),
                          ],
                        ),
                      ),

                      SizedBox(height: context.sectionSpacing * 2),

                      // OTP Input Fields
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(
                          4,
                          (index) => Container(
                            width: context.buttonHeight * 1.2,
                            height: context.buttonHeight * 1.2,
                            margin: EdgeInsets.symmetric(
                              horizontal: context.elementSpacing * 0.5,
                            ),
                            decoration: BoxDecoration(
                              color:
                                  context.surfaceColor.withValues(alpha: 0.8),
                              borderRadius:
                                  context.borderRadius(BorderRadiusType.medium),
                              border: Border.all(
                                color: controller.focusNodes[index].hasFocus
                                    ? AppThemeSystem.primaryColor
                                    : AppThemeSystem.primaryColor
                                        .withValues(alpha: 0.2),
                                width: 1.5,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.2),
                                  spreadRadius: 1,
                                  blurRadius: 15,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: TextFormField(
                              controller: controller.digitControllers[index],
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
                          () => ElevatedButton(
                            onPressed: controller.isLoading.value
                                ? null
                                : controller.verifyOtp,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppThemeSystem.primaryColor,
                              foregroundColor: Colors.white,
                              elevation: 8,
                              shape: RoundedRectangleBorder(
                                borderRadius: context
                                    .borderRadius(BorderRadiusType.large),
                              ),
                            ),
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
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
