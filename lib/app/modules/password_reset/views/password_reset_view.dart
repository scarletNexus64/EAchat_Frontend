import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import 'package:intl_phone_number_input/intl_phone_number_input.dart';
import 'package:eachat/app/utils/theme/app_theme_system.dart';
import '../controllers/password_reset_controller.dart';

class PasswordResetView extends GetView<PasswordResetController> {
  const PasswordResetView({super.key});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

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
              child: Padding(
                padding:
                    EdgeInsets.symmetric(horizontal: context.horizontalPadding),
                child: Column(
                  children: [
                    SizedBox(height: context.sectionSpacing),

                    // Logo section with animation
                    _buildLogo(context),

                    SizedBox(height: context.sectionSpacing * 1.2),

                    // Title section
                    _buildTitle(context),

                    SizedBox(height: context.sectionSpacing * 1.2),

                    // Tabs for email/phone selection
                    _buildTabSelector(context),

                    SizedBox(height: context.elementSpacing * 1.5),

                    // Input fields depending on selected tab
                    Obx(() => controller.resetType.value == 'email'
                        ? _buildEmailInput(context)
                        : _buildPhoneInput(context)),

                    SizedBox(height: context.elementSpacing * 1.5),

                    // Error message
                    Obx(() => controller.showError.value
                        ? _buildErrorMessage(context)
                        : const SizedBox.shrink()),

                    SizedBox(
                        height: controller.showError.value
                            ? context.elementSpacing
                            : 0),

                    // Reset Button
                    _buildResetButton(context),

                    SizedBox(height: context.elementSpacing * 1.5),

                    // Back to login button
                    _buildBackToLoginButton(),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLogo(BuildContext context) {
    return Center(
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: AppThemeSystem.primaryColor.withValues(alpha: 0.2),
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
                height: MediaQuery.of(context).size.height * 0.15,
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildTitle(BuildContext context) {
    return FadeTransition(
      opacity: Tween<double>(begin: 0, end: 1).animate(
        CurvedAnimation(
          parent: ModalRoute.of(context)!.animation!,
          curve: const Interval(0.2, 0.8, curve: Curves.easeOut),
        ),
      ),
      child: Column(
        children: [
          Text(
            'forgot_password_title'.tr(),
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
                  color: AppThemeSystem.primaryColor.withValues(alpha: 0.3),
                  offset: const Offset(0, 2),
                  blurRadius: 4,
                ),
              ],
            ),
          ),
          SizedBox(height: context.elementSpacing),
          Text(
            'reset_password_desc'.tr(),
            style: context.textStyle(
              FontSizeType.body1,
              color: context.secondaryTextColor,
              shadows: [],
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildTabSelector(BuildContext context) {
    return Container(
      height: context.buttonHeight,
      decoration: BoxDecoration(
        color: context.surfaceColor.withValues(alpha: 0.5),
        borderRadius: context.borderRadius(BorderRadiusType.large),
      ),
      child: Obx(
        () => Row(
          children: [
            // Email tab
            Expanded(
              child: GestureDetector(
                onTap: () => controller.setResetType('email'),
                child: Container(
                  decoration: BoxDecoration(
                    color: controller.resetType.value == 'email'
                        ? AppThemeSystem.primaryColor
                        : Colors.transparent,
                    borderRadius: context.borderRadius(BorderRadiusType.large),
                  ),
                  child: Center(
                    child: Text(
                      'email'.tr(),
                      style: context.textStyle(
                        FontSizeType.body1,
                        color: controller.resetType.value == 'email'
                            ? Colors.white
                            : context.secondaryTextColor,
                        fontWeight: FontWeight.w600,
                        shadows: [],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            // Phone tab
            Expanded(
              child: GestureDetector(
                onTap: () => controller.setResetType('phone'),
                child: Container(
                  decoration: BoxDecoration(
                    color: controller.resetType.value == 'phone'
                        ? AppThemeSystem.primaryColor
                        : Colors.transparent,
                    borderRadius: context.borderRadius(BorderRadiusType.large),
                  ),
                  child: Center(
                    child: Text(
                      'phone_number'.tr(),
                      style: context.textStyle(
                        FontSizeType.body1,
                        color: controller.resetType.value == 'phone'
                            ? Colors.white
                            : context.secondaryTextColor,
                        fontWeight: FontWeight.w600,
                        shadows: [],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmailInput(BuildContext context) {
    return Container(
      decoration: _inputBoxDecoration(context),
      child: TextFormField(
        controller: controller.emailController,
        style: _inputTextStyle(context),
        decoration: _inputDecoration(
          context,
          hintText: 'enter_email'.tr(),
          prefixIcon:
              Icon(Icons.email_outlined, color: AppThemeSystem.primaryColor),
        ),
        keyboardType: TextInputType.emailAddress,
        validator: controller.validateEmail,
        onChanged: (_) => controller.clearError(),
      ),
    );
  }

  Widget _buildPhoneInput(BuildContext context) {
    return Container(
      decoration: _inputBoxDecoration(context),
      child: Theme(
        data: _phoneSelectorTheme(context),
        child: ClipRRect(
          borderRadius: context.borderRadius(BorderRadiusType.medium),
          child: InternationalPhoneNumberInput(
            onInputChanged: controller.onPhoneNumberChanged,
            selectorConfig: const SelectorConfig(
              selectorType: PhoneInputSelectorType.BOTTOM_SHEET,
              setSelectorButtonAsPrefixIcon: true,
              leadingPadding: 15,
              useEmoji: true,
              trailingSpace: false,
            ),
            ignoreBlank: true,
            autoValidateMode: AutovalidateMode.disabled,
            selectorTextStyle: context.textStyle(
              FontSizeType.body1,
              color: AppThemeSystem.primaryColor,
              shadows: [],
            ),
            initialValue: controller.selectedCountry.value,
            textFieldController: controller.phoneController,
            formatInput: true,
            keyboardType: TextInputType.phone,
            inputDecoration: _inputDecoration(
              context,
              hintText: 'phone_number'.tr(),
              prefixIcon: Icon(Icons.phone_outlined,
                  color: AppThemeSystem.primaryColor),
            ),
            textStyle: _inputTextStyle(context),
            searchBoxDecoration: InputDecoration(
              filled: true,
              fillColor: context.surfaceColor,
              border: OutlineInputBorder(
                borderRadius: context.borderRadius(BorderRadiusType.medium),
                borderSide: BorderSide.none,
              ),
              hintText: 'auth.search_country'.tr(),
              hintStyle: context.textStyle(
                FontSizeType.body1,
                color: context.secondaryTextColor,
                shadows: [],
              ),
              prefixIcon:
                  Icon(Icons.search, color: AppThemeSystem.primaryColor),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildErrorMessage(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(top: context.elementSpacing * 0.5),
      child: Row(
        children: [
          Icon(Icons.error_outline, color: AppThemeSystem.errorColor, size: 18),
          SizedBox(width: context.elementSpacing * 0.5),
          Expanded(
            child: Text(
              controller.errorMessage.value,
              style: context.textStyle(
                FontSizeType.body2,
                color: AppThemeSystem.errorColor,
                shadows: [],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResetButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: context.buttonHeight,
      child: Obx(
        () => ElevatedButton(
          onPressed:
              controller.isLoading.value ? null : controller.requestReset,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppThemeSystem.primaryColor,
            foregroundColor: Colors.white,
            elevation: 8,
            shape: RoundedRectangleBorder(
              borderRadius: context.borderRadius(BorderRadiusType.large),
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
                  'send_code'.tr(),
                  style: context.textStyle(
                    FontSizeType.button,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                    shadows: [],
                  ),
                ),
        ),
      ),
    );
  }

  Widget _buildBackToLoginButton() {
    return Builder(
      builder: (context) => TextButton(
        onPressed: () => Get.back(),
        style: TextButton.styleFrom(
          padding: EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 10,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: context.borderRadius(BorderRadiusType.medium),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.arrow_back_rounded,
              size: 18,
              color: AppThemeSystem.primaryColor,
            ),
            const SizedBox(width: 8),
            Text(
              "back_to_login".tr(),
              style: context.textStyle(
                FontSizeType.body1,
                color: AppThemeSystem.primaryColor,
                fontWeight: FontWeight.w500,
                shadows: [],
              ),
            ),
          ],
        ),
      ),
    );
  }

  BoxDecoration _inputBoxDecoration(BuildContext context) {
    return BoxDecoration(
      color: context.surfaceColor.withValues(alpha: 0.7),
      borderRadius: context.borderRadius(BorderRadiusType.medium),
      border: Border.all(
        color: AppThemeSystem.primaryColor.withValues(alpha: 0.25),
        width: 1.0,
      ),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.3),
          spreadRadius: 0,
          blurRadius: 10,
          offset: const Offset(0, 4),
        ),
      ],
    );
  }

  InputDecoration _inputDecoration(
    BuildContext context, {
    required String hintText,
    Widget? prefixIcon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      contentPadding: EdgeInsets.symmetric(
        horizontal: context.horizontalPadding,
        vertical: context.elementSpacing,
      ),
      border: InputBorder.none,
      hintText: hintText,
      hintStyle: context.textStyle(
        FontSizeType.body1,
        color: context.secondaryTextColor,
        shadows: [],
      ),
      prefixIcon: prefixIcon,
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: Colors.transparent,
    );
  }

  TextStyle _inputTextStyle(BuildContext context) {
    return context.textStyle(
      FontSizeType.body1,
      color: context.primaryTextColor,
      shadows: [],
    );
  }

  ThemeData _phoneSelectorTheme(BuildContext context) {
    return Theme.of(context).copyWith(
      canvasColor: context.backgroundColor,
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: context.backgroundColor,
        modalBackgroundColor: context.backgroundColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: context.borderRadius(BorderRadiusType.large).topLeft,
          ),
        ),
      ),
      textTheme: Theme.of(context).textTheme.apply(
            bodyColor: context.primaryTextColor,
            displayColor: context.primaryTextColor,
          ),
      listTileTheme: ListTileThemeData(
        textColor: context.primaryTextColor,
        iconColor: context.secondaryTextColor,
      ),
      dividerTheme: DividerThemeData(
        color: context.borderColor,
        thickness: 0.5,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppThemeSystem.primaryColor.withValues(alpha: 0.2),
        labelStyle: TextStyle(color: context.primaryTextColor),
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
