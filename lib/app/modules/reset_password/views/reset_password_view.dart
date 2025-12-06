import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import 'package:eachat/app/utils/theme/app_theme_system.dart';
import '../controllers/reset_password_controller.dart';

class ResetPasswordView extends GetView<ResetPasswordController> {
  const ResetPasswordView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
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
                      width:
                          context.deviceType == DeviceType.mobile ? 120 : 150,
                      height:
                          context.deviceType == DeviceType.mobile ? 120 : 150,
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
              padding: EdgeInsets.all(context.horizontalPadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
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
                            child: Container(
                              padding:
                                  EdgeInsets.all(context.elementSpacing * 1.5),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    AppThemeSystem.primaryColor
                                        .withValues(alpha: 0.2),
                                    AppThemeSystem.secondaryColor
                                        .withValues(alpha: 0.1),
                                  ],
                                ),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.lock_reset_rounded,
                                color: AppThemeSystem.primaryColor,
                                size: context.deviceType == DeviceType.mobile
                                    ? 60
                                    : 80,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),

                  SizedBox(height: context.sectionSpacing),

                  // Title section
                  Center(
                    child: Container(
                      padding: EdgeInsets.all(context.elementSpacing * 1.5),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            AppThemeSystem.primaryColor.withValues(alpha: 0.1),
                            AppThemeSystem.secondaryColor
                                .withValues(alpha: 0.05),
                          ],
                        ),
                        borderRadius:
                            context.borderRadius(BorderRadiusType.large),
                        border: Border.all(
                          color: AppThemeSystem.primaryColor
                              .withValues(alpha: 0.2),
                          width: 1.5,
                        ),
                      ),
                      child: Column(
                        children: [
                          Text(
                            'new_password'.tr(),
                            style: context.h2.copyWith(
                              color: context.primaryTextColor,
                              fontWeight: FontWeight.bold,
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
                            'create_secure_password'.tr(),
                            style: context.body1.copyWith(
                              color: context.secondaryTextColor,
                              height: 1.3,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ),

                  SizedBox(height: context.sectionSpacing),

                  // Password Field
                  Obx(() => _buildPasswordField(
                        context,
                        controller: controller.passwordController,
                        label: 'new_password'.tr(),
                        isVisible: controller.isPasswordVisible.value,
                        onToggleVisibility: controller.togglePasswordVisibility,
                        onChanged: (_) => controller.clearError(),
                      )),

                  SizedBox(height: context.elementSpacing),

                  // Password Strength
                  _buildPasswordStrengthIndicator(context),

                  SizedBox(height: context.elementSpacing),

                  // Password Requirements
                  _buildPasswordRequirements(context),

                  SizedBox(height: context.elementSpacing * 1.5),

                  // Confirm Password Field
                  Obx(() => _buildPasswordField(
                        context,
                        controller: controller.confirmPasswordController,
                        label: 'password.confirm_password'.tr(),
                        isVisible: controller.isConfirmPasswordVisible.value,
                        onToggleVisibility:
                            controller.toggleConfirmPasswordVisibility,
                        onChanged: (_) => controller.clearError(),
                      )),

                  SizedBox(height: context.elementSpacing),

                  // Error message
                  Obx(() => controller.showError.value
                      ? _buildErrorMessage(context)
                      : const SizedBox.shrink()),

                  SizedBox(height: context.sectionSpacing),

                  // Reset Button
                  _buildResetButton(context),

                  SizedBox(height: context.sectionSpacing),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPasswordStrengthIndicator(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(context.elementSpacing),
      decoration: BoxDecoration(
        color: context.surfaceColor.withValues(alpha: 0.7),
        borderRadius: context.borderRadius(BorderRadiusType.medium),
        border: Border.all(
          color: AppThemeSystem.infoColor.withValues(alpha: 0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Obx(() => Text(
                    '${'password_security'.tr()}: ${controller.passwordStrengthLevel.value}',
                    style: context.body2.copyWith(
                      color: _getPasswordStrengthColor(
                          controller.passwordStrength.value),
                      fontWeight: FontWeight.w500,
                    ),
                  )),
              Obx(() => Text(
                    '${controller.passwordStrength.value}%',
                    style: context.caption.copyWith(
                      color: context.secondaryTextColor,
                    ),
                  )),
            ],
          ),
          SizedBox(height: context.elementSpacing * 0.5),
          ClipRRect(
            borderRadius: context.borderRadius(BorderRadiusType.small),
            child: Obx(() => LinearProgressIndicator(
                  value: controller.passwordStrength.value / 100,
                  backgroundColor: context.borderColor,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    _getPasswordStrengthColor(
                        controller.passwordStrength.value),
                  ),
                  minHeight: 8,
                )),
          ),
        ],
      ),
    );
  }

  Color _getPasswordStrengthColor(int strength) {
    if (strength < 40) {
      return AppThemeSystem.errorColor;
    } else if (strength < 70) {
      return AppThemeSystem.warningColor;
    } else if (strength < 90) {
      return Colors.lightGreen;
    } else {
      return AppThemeSystem.successColor;
    }
  }

  Widget _buildPasswordRequirements(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(context.elementSpacing),
      decoration: BoxDecoration(
        color: context.surfaceColor.withValues(alpha: 0.5),
        borderRadius: context.borderRadius(BorderRadiusType.medium),
        border: Border.all(
          color: context.borderColor,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'password_requirements'.tr(),
            style: context.subtitle2.copyWith(
              color: context.secondaryTextColor,
              fontWeight: FontWeight.w500,
            ),
          ),
          SizedBox(height: context.elementSpacing * 0.5),
          Row(
            children: [
              Expanded(
                child: _buildRequirementItem(
                  context,
                  controller.hasMinLength,
                  'at_least_6_chars'.tr(),
                ),
              ),
              Expanded(
                child: _buildRequirementItem(
                  context,
                  controller.hasUpperCase,
                  'at_least_1_uppercase'.tr(),
                ),
              ),
            ],
          ),
          SizedBox(height: context.elementSpacing * 0.3),
          Row(
            children: [
              Expanded(
                child: _buildRequirementItem(
                  context,
                  controller.hasNumber,
                  'at_least_1_digit'.tr(),
                ),
              ),
              Expanded(
                child: _buildRequirementItem(
                  context,
                  controller.hasSpecialChar,
                  'at_least_1_special'.tr(),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRequirementItem(
      BuildContext context, RxBool condition, String text) {
    return Obx(() => Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              condition.value
                  ? Icons.check_circle_rounded
                  : Icons.circle_outlined,
              color: condition.value
                  ? AppThemeSystem.successColor
                  : context.secondaryTextColor,
              size: 16,
            ),
            SizedBox(width: context.elementSpacing * 0.3),
            Expanded(
              child: Text(
                text,
                style: context.caption.copyWith(
                  color: condition.value
                      ? AppThemeSystem.successColor
                      : context.secondaryTextColor,
                  fontWeight:
                      condition.value ? FontWeight.w500 : FontWeight.normal,
                ),
              ),
            ),
          ],
        ));
  }

  Widget _buildErrorMessage(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(context.elementSpacing),
      decoration: BoxDecoration(
        color: AppThemeSystem.errorColor.withValues(alpha: 0.1),
        borderRadius: context.borderRadius(BorderRadiusType.medium),
        border: Border.all(
          color: AppThemeSystem.errorColor.withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.error_outline_rounded,
            color: AppThemeSystem.errorColor,
            size: 18,
          ),
          SizedBox(width: context.elementSpacing * 0.5),
          Expanded(
            child: Text(
              controller.errorMessage.value,
              style: context.body2.copyWith(
                color: AppThemeSystem.errorColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPasswordField(
    BuildContext context, {
    required TextEditingController controller,
    required String label,
    required bool isVisible,
    required VoidCallback onToggleVisibility,
    required Function(String) onChanged,
  }) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: context.borderRadius(BorderRadiusType.medium),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: TextField(
        controller: controller,
        obscureText: !isVisible,
        onChanged: onChanged,
        style: context.body1.copyWith(
          color: context.primaryTextColor,
          fontWeight: FontWeight.w500,
        ),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: context.body1.copyWith(
            color: context.secondaryTextColor,
          ),
          prefixIcon: Container(
            margin: EdgeInsets.all(context.elementSpacing * 0.5),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppThemeSystem.primaryColor.withValues(alpha: 0.8),
                  AppThemeSystem.secondaryColor.withValues(alpha: 0.8),
                ],
              ),
              borderRadius: context.borderRadius(BorderRadiusType.small),
            ),
            child: Icon(
              Icons.lock_outline_rounded,
              color: Colors.white,
              size: 20,
            ),
          ),
          suffixIcon: Container(
            margin: EdgeInsets.all(context.elementSpacing * 0.5),
            decoration: BoxDecoration(
              color: context.surfaceColor,
              borderRadius: context.borderRadius(BorderRadiusType.small),
            ),
            child: IconButton(
              icon: Icon(
                isVisible
                    ? Icons.visibility_off_rounded
                    : Icons.visibility_rounded,
                color: AppThemeSystem.primaryColor,
                size: 20,
              ),
              onPressed: onToggleVisibility,
            ),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: context.borderRadius(BorderRadiusType.medium),
            borderSide: BorderSide(
              color: AppThemeSystem.primaryColor.withValues(alpha: 0.2),
              width: 1.5,
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: context.borderRadius(BorderRadiusType.medium),
            borderSide: BorderSide(
              color: AppThemeSystem.primaryColor,
              width: 2,
            ),
          ),
          filled: true,
          fillColor: context.surfaceColor.withValues(alpha: 0.9),
          contentPadding: EdgeInsets.symmetric(
            horizontal: context.horizontalPadding,
            vertical: context.elementSpacing * 1.2,
          ),
        ),
      ),
    );
  }

  Widget _buildResetButton(BuildContext context) {
    return Obx(() => Container(
          decoration: BoxDecoration(
            borderRadius: context.borderRadius(BorderRadiusType.large),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: controller.isLoading.value
                  ? [
                      AppThemeSystem.grey400,
                      AppThemeSystem.grey500,
                    ]
                  : [
                      AppThemeSystem.primaryColor,
                      AppThemeSystem.secondaryColor,
                      AppThemeSystem.tertiaryColor,
                    ],
              stops: const [0.0, 0.5, 1.0],
            ),
            boxShadow: controller.isLoading.value
                ? []
                : [
                    BoxShadow(
                      color: AppThemeSystem.primaryColor.withValues(alpha: 0.4),
                      blurRadius: 20,
                      spreadRadius: 2,
                      offset: const Offset(0, 8),
                    ),
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap:
                  controller.isLoading.value ? null : controller.resetPassword,
              borderRadius: context.borderRadius(BorderRadiusType.large),
              child: SizedBox(
                height: context.buttonHeight * 1.2,
                child: Center(
                  child: controller.isLoading.value
                      ? Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  Colors.white,
                                ),
                              ),
                            ),
                            SizedBox(width: context.elementSpacing),
                            Text(
                              'processing'.tr(),
                              style: context.button.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        )
                      : Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.save_rounded,
                              color: Colors.white,
                              size: 20,
                            ),
                            SizedBox(width: context.elementSpacing * 0.5),
                            Text(
                              'save'.tr(),
                              style: context.button.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ),
          ),
        ));
  }

  // Méthode pour le background utilisant le thème natif
  Widget _buildBackground(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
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
