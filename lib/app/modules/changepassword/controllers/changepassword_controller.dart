import 'package:get/get.dart' hide Trans;
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:easy_localization/easy_localization.dart';
import 'package:eachat/app/data/core/api_constants.dart';
import 'package:eachat/app/data/storage/temp_storage_service.dart';
import 'package:eachat/app/utils/theme/app_theme_system.dart';

class ChangepasswordController extends GetxController {
  final oldPasswordController = TextEditingController();
  final newPasswordController = TextEditingController();
  final confirmPasswordController = TextEditingController();

  final isLoading = false.obs;
  final isOldPasswordVisible = false.obs;
  final isNewPasswordVisible = false.obs;
  final isConfirmPasswordVisible = false.obs;

  final TempStorageService _tempStorage = Get.find();

  void toggleOldPasswordVisibility() =>
      isOldPasswordVisible.value = !isOldPasswordVisible.value;
  void toggleNewPasswordVisibility() =>
      isNewPasswordVisible.value = !isNewPasswordVisible.value;
  void toggleConfirmPasswordVisibility() =>
      isConfirmPasswordVisible.value = !isConfirmPasswordVisible.value;

  Future<void> changePassword() async {
    if (!validateInputs()) return;

    isLoading.value = true;

    final token = _tempStorage.getAuthToken();

    final url = Uri.parse(ApiConstants.updatePassword);
    final body = jsonEncode({
      "old_password": oldPasswordController.text,
      "password": newPasswordController.text,
      "confirm_password": confirmPasswordController.text
    });

    try {
      final response = await http.put(
        url,
        headers: {
          "Authorization": token ?? '',
          "Content-Type": "application/json",
        },
        body: body,
      );

      if (response.statusCode == 200) {
        Get.back();
        _showSuccessDialog();
      } else {
        final responseBody = jsonDecode(response.body);
        final errorMessage = responseBody['old_password']?[0] ??
            responseBody['password']?[0] ??
            responseBody['detail'] ??
            'change_password_page.error_title'.tr();
        _showErrorDialog(errorMessage);
      }
    } catch (e) {
      _showErrorDialog('change_password_page.error_title'.tr());
    } finally {
      isLoading.value = false;
    }
  }

  bool validateInputs() {
    if (oldPasswordController.text.isEmpty ||
        newPasswordController.text.isEmpty ||
        confirmPasswordController.text.isEmpty) {
      _showErrorDialog('change_password_page.fill_all_fields'.tr());
      return false;
    }

    if (newPasswordController.text != confirmPasswordController.text) {
      _showErrorDialog('change_password_page.passwords_dont_match'.tr());
      return false;
    }

    if (newPasswordController.text.length < 6) {
      _showErrorDialog('change_password_page.password_min_length_error'.tr());
      return false;
    }

    return true;
  }

  void _showSuccessDialog() {
    Get.dialog(
      Dialog(
        backgroundColor: Colors.transparent,
        child: Builder(
          builder: (context) => Container(
            padding:
                EdgeInsets.all(AppThemeSystem.getElementSpacing(context) * 2),
            decoration: BoxDecoration(
              color: AppThemeSystem.getSurfaceColor(context),
              borderRadius: BorderRadius.circular(
                  AppThemeSystem.getBorderRadius(
                      context, BorderRadiusType.large)),
              border: Border.all(
                  color: AppThemeSystem.primaryColor.withValues(alpha: 0.3)),
              boxShadow: [
                BoxShadow(
                  color: AppThemeSystem.primaryColor.withValues(alpha: 0.2),
                  blurRadius: 20,
                  spreadRadius: 2,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding:
                      EdgeInsets.all(AppThemeSystem.getElementSpacing(context)),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppThemeSystem.successColor.withValues(alpha: 0.2),
                        AppThemeSystem.successColor.withValues(alpha: 0.1),
                      ],
                    ),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.check_circle_outline,
                    color: AppThemeSystem.successColor,
                    size: AppThemeSystem.getDeviceType(context) ==
                            DeviceType.mobile
                        ? 48
                        : 64,
                  ),
                ),
                SizedBox(
                    height: AppThemeSystem.getElementSpacing(context) * 1.5),
                Text(
                  'change_password_page.success_title'.tr(),
                  style: AppThemeSystem.getTextStyle(
                    context,
                    FontSizeType.h4,
                    fontWeight: FontWeight.bold,
                    color: AppThemeSystem.getPrimaryTextColor(context),
                  ),
                ),
                SizedBox(
                    height: AppThemeSystem.getElementSpacing(context) * 0.5),
                Text(
                  'change_password_page.success_message'.tr(),
                  textAlign: TextAlign.center,
                  style: AppThemeSystem.getTextStyle(
                    context,
                    FontSizeType.body2,
                    color: AppThemeSystem.getSecondaryTextColor(context),
                  ),
                ),
                SizedBox(height: AppThemeSystem.getElementSpacing(context) * 2),
                Container(
                  width: double.infinity,
                  height: AppThemeSystem.getButtonHeight(context),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppThemeSystem.primaryColor,
                        AppThemeSystem.secondaryColor,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(
                        AppThemeSystem.getBorderRadius(
                            context, BorderRadiusType.medium)),
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => Get.back(),
                      borderRadius: BorderRadius.circular(
                          AppThemeSystem.getBorderRadius(
                              context, BorderRadiusType.medium)),
                      child: Center(
                        child: Text(
                          'change_password_page.continue_button'.tr(),
                          style: AppThemeSystem.getTextStyle(
                            context,
                            FontSizeType.button,
                            fontWeight: FontWeight.bold,
                            color: AppThemeSystem.whiteColor,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      barrierDismissible: false,
    );
  }

  void _showErrorDialog(String message) {
    Get.dialog(
      Dialog(
        backgroundColor: Colors.transparent,
        child: Builder(
          builder: (context) => Container(
            padding:
                EdgeInsets.all(AppThemeSystem.getElementSpacing(context) * 2),
            decoration: BoxDecoration(
              color: AppThemeSystem.getSurfaceColor(context),
              borderRadius: BorderRadius.circular(
                  AppThemeSystem.getBorderRadius(
                      context, BorderRadiusType.large)),
              border: Border.all(
                  color: AppThemeSystem.errorColor.withValues(alpha: 0.3)),
              boxShadow: [
                BoxShadow(
                  color: AppThemeSystem.errorColor.withValues(alpha: 0.2),
                  blurRadius: 20,
                  spreadRadius: 2,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding:
                      EdgeInsets.all(AppThemeSystem.getElementSpacing(context)),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppThemeSystem.errorColor.withValues(alpha: 0.2),
                        AppThemeSystem.errorColor.withValues(alpha: 0.1),
                      ],
                    ),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.error_outline,
                    color: AppThemeSystem.errorColor,
                    size: AppThemeSystem.getDeviceType(context) ==
                            DeviceType.mobile
                        ? 48
                        : 64,
                  ),
                ),
                SizedBox(
                    height: AppThemeSystem.getElementSpacing(context) * 1.5),
                Text(
                  'change_password_page.error_title'.tr(),
                  style: AppThemeSystem.getTextStyle(
                    context,
                    FontSizeType.h4,
                    fontWeight: FontWeight.bold,
                    color: AppThemeSystem.getPrimaryTextColor(context),
                  ),
                ),
                SizedBox(
                    height: AppThemeSystem.getElementSpacing(context) * 0.5),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: AppThemeSystem.getTextStyle(
                    context,
                    FontSizeType.body2,
                    color: AppThemeSystem.getSecondaryTextColor(context),
                  ),
                ),
                SizedBox(height: AppThemeSystem.getElementSpacing(context) * 2),
                Container(
                  width: double.infinity,
                  height: AppThemeSystem.getButtonHeight(context),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppThemeSystem.errorColor,
                        AppThemeSystem.errorColor.withValues(alpha: 0.8),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(
                        AppThemeSystem.getBorderRadius(
                            context, BorderRadiusType.medium)),
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => Get.back(),
                      borderRadius: BorderRadius.circular(
                          AppThemeSystem.getBorderRadius(
                              context, BorderRadiusType.medium)),
                      child: Center(
                        child: Text(
                          'change_password_page.ok_button'.tr(),
                          style: AppThemeSystem.getTextStyle(
                            context,
                            FontSizeType.button,
                            fontWeight: FontWeight.bold,
                            color: AppThemeSystem.whiteColor,
                          ),
                        ),
                      ),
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

  @override
  void onClose() {
    oldPasswordController.dispose();
    newPasswordController.dispose();
    confirmPasswordController.dispose();
    super.onClose();
  }
}
