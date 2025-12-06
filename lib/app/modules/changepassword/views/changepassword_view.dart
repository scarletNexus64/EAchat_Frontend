import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import '../controllers/changepassword_controller.dart';
import 'package:eachat/app/utils/theme/app_theme_system.dart';

class ChangepasswordView extends GetView<ChangepasswordController> {
  const ChangepasswordView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.backgroundColor,
      appBar: AppBar(
        backgroundColor: context.backgroundColor,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: context.primaryTextColor),
          onPressed: () => Get.back(),
        ),
        title: Text(
          'change_password_page.change_password'.tr(),
          style: context.h5.copyWith(color: context.primaryTextColor),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(context.horizontalPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildHeader(context),
              SizedBox(height: context.sectionSpacing),
              _buildPasswordFields(context),
              SizedBox(height: context.sectionSpacing),
              _buildChangePasswordButton(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(context.horizontalPadding),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppThemeSystem.primaryColor.withValues(alpha: 0.2),
            Colors.transparent,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: context.borderRadius(BorderRadiusType.large),
        border: Border.all(
          color: AppThemeSystem.primaryColor.withValues(alpha: 0.2),
        ),
      ),
      child: Column(
        children: [
          Icon(
            Icons.security,
            color: AppThemeSystem.primaryColor,
            size: 48,
          ),
          SizedBox(height: context.elementSpacing),
          Text(
            'change_password_page.modify_password'.tr(),
            style: context.h4.copyWith(
              color: context.primaryTextColor,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: context.elementSpacing / 2),
          Text(
            'change_password_page.security_message'.tr(),
            style: context.body2.copyWith(
              color: context.secondaryTextColor,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildPasswordFields(BuildContext context) {
    return Obx(() => Column(
          children: [
            _buildPasswordField(
              context,
              controller: controller.oldPasswordController,
              label: 'change_password_page.old_password'.tr(),
              isVisible: controller.isOldPasswordVisible.value,
              onToggleVisibility: controller.toggleOldPasswordVisibility,
            ),
            SizedBox(height: context.elementSpacing),
            _buildPasswordField(
              context,
              controller: controller.newPasswordController,
              label: 'change_password_page.new_password'.tr(),
              isVisible: controller.isNewPasswordVisible.value,
              onToggleVisibility: controller.toggleNewPasswordVisibility,
            ),
            SizedBox(height: context.elementSpacing),
            _buildPasswordField(
              context,
              controller: controller.confirmPasswordController,
              label: 'change_password_page.confirm_new_password'.tr(),
              isVisible: controller.isConfirmPasswordVisible.value,
              onToggleVisibility: controller.toggleConfirmPasswordVisibility,
            ),
          ],
        ));
  }

  Widget _buildPasswordField(
    BuildContext context, {
    required TextEditingController controller,
    required String label,
    required bool isVisible,
    required VoidCallback onToggleVisibility,
  }) {
    return TextField(
      controller: controller,
      obscureText: !isVisible,
      style: context.body1.copyWith(color: context.primaryTextColor),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: context.body1.copyWith(color: context.secondaryTextColor),
        prefixIcon: Icon(
          Icons.lock_outline,
          color: AppThemeSystem.primaryColor,
          size: 20,
        ),
        suffixIcon: IconButton(
          icon: Icon(
            isVisible ? Icons.visibility_off : Icons.visibility,
            color: AppThemeSystem.primaryColor,
            size: 20,
          ),
          onPressed: onToggleVisibility,
        ),
        filled: true,
        fillColor: context.surfaceColor,
        border: OutlineInputBorder(
          borderRadius: context.borderRadius(BorderRadiusType.medium),
          borderSide: BorderSide(color: context.borderColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: context.borderRadius(BorderRadiusType.medium),
          borderSide: BorderSide(color: context.borderColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: context.borderRadius(BorderRadiusType.medium),
          borderSide: BorderSide(color: AppThemeSystem.primaryColor),
        ),
        contentPadding: EdgeInsets.symmetric(
          horizontal: context.horizontalPadding,
          vertical: context.verticalPadding,
        ),
      ),
    );
  }

  Widget _buildChangePasswordButton(BuildContext context) {
    return Obx(() => ElevatedButton(
          onPressed:
              controller.isLoading.value ? null : controller.changePassword,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppThemeSystem.primaryColor,
            foregroundColor: AppThemeSystem.whiteColor,
            minimumSize: Size(double.infinity, context.buttonHeight),
            shape: RoundedRectangleBorder(
              borderRadius: context.borderRadius(BorderRadiusType.medium),
            ),
          ),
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
                          AppThemeSystem.whiteColor,
                        ),
                      ),
                    ),
                    SizedBox(width: context.elementSpacing),
                    Text(
                      'processing'.tr(),
                      style: context.button.copyWith(
                        color: AppThemeSystem.whiteColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                )
              : Text(
                  'change_password_page.change_password'.tr(),
                  style: context.button.copyWith(
                    color: AppThemeSystem.whiteColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
        ));
  }
}
