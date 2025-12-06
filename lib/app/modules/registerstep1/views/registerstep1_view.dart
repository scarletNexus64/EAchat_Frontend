import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import 'package:eachat/app/modules/registerstep1/views/simplifiedDatePicker.dart';
import 'package:eachat/app/utils/theme/app_theme_system.dart';
import '../controllers/registerstep1_controller.dart';

class Registerstep1View extends GetView<Registerstep1Controller> {
  const Registerstep1View({super.key});

  @override
  Widget build(BuildContext context) {
    // Responsive calculations
    final isSmallScreen = context.deviceType == DeviceType.mobile;
    final isLandscape =
        MediaQuery.of(context).size.width > MediaQuery.of(context).size.height;

    // Spacing factor for landscape
    final spacingFactor = isLandscape ? 0.5 : 1.0;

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
                  context.backgroundColor.withValues(alpha: 0.9),
                  context.backgroundColor,
                ],
              ),
            ),
          ),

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
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(height: context.sectionSpacing * spacingFactor),

                      // Progress indicator
                      Container(
                        width: double.infinity,
                        height: 4,
                        decoration: BoxDecoration(
                          color: context.borderColor,
                          borderRadius: BorderRadius.circular(2),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Container(
                                decoration: BoxDecoration(
                                  color: AppThemeSystem.primaryColor,
                                  borderRadius: BorderRadius.circular(2),
                                ),
                              ),
                            ),
                            Expanded(
                              child: Container(
                                color: context.borderColor,
                              ),
                            ),
                          ],
                        ),
                      ),

                      SizedBox(height: context.sectionSpacing * spacingFactor),

                      // Title section
                      Text(
                        'personal_info'.tr(),
                        style: context.h2.copyWith(
                          fontWeight: FontWeight.bold,
                          color: context.primaryTextColor,
                          letterSpacing: -0.5,
                          height: 1.1,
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

                      SizedBox(height: context.elementSpacing * spacingFactor),

                      Text(
                        'step_1_of_2'.tr(),
                        style: context.body1.copyWith(
                          color: context.secondaryTextColor,
                          letterSpacing: 0.3,
                        ),
                      ),

                      SizedBox(height: context.sectionSpacing * spacingFactor),

                      // Responsive layout based on orientation and screen size
                      isLandscape && !isSmallScreen
                          ? Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Left column
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      // Last name
                                      _buildTextField(
                                        context,
                                        controller: controller.nomController,
                                        label: 'user_info.last_name'.tr(),
                                        validator: controller.validateNom,
                                        isSmall: isSmallScreen,
                                      ),

                                      SizedBox(
                                          height: context.elementSpacing *
                                              0.5 *
                                              spacingFactor),

                                      // Gender
                                      _buildGenderSection(context,
                                          isSmallScreen, spacingFactor),
                                    ],
                                  ),
                                ),

                                SizedBox(width: context.elementSpacing * 2),

                                // Right column
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      // First name
                                      _buildTextField(
                                        context,
                                        controller: controller.prenomController,
                                        label: 'user_info.first_name'.tr(),
                                        validator: controller.validatePrenom,
                                        isSmall: isSmallScreen,
                                      ),

                                      SizedBox(
                                          height: context.elementSpacing *
                                              0.5 *
                                              spacingFactor),

                                      // Date of birth
                                      SimplifiedDatePicker(
                                        label: 'date_of_birth'.tr(),
                                        initialDate:
                                            controller.dateNaissance.value,
                                        onDateSelected:
                                            controller.onDateSelected,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Vertical layout for portrait or small screens
                                // Last name
                                _buildTextField(
                                  context,
                                  controller: controller.nomController,
                                  label: 'user_info.last_name'.tr(),
                                  validator: controller.validateNom,
                                  isSmall: isSmallScreen,
                                ),

                                SizedBox(
                                    height: context.elementSpacing *
                                        0.5 *
                                        spacingFactor),

                                // First name
                                _buildTextField(
                                  context,
                                  controller: controller.prenomController,
                                  label: 'user_info.first_name'.tr(),
                                  validator: controller.validatePrenom,
                                  isSmall: isSmallScreen,
                                ),

                                SizedBox(
                                    height: context.elementSpacing *
                                        0.5 *
                                        spacingFactor),

                                // Gender
                                _buildGenderSection(
                                    context, isSmallScreen, spacingFactor),

                                SizedBox(
                                    height: context.elementSpacing *
                                        0.5 *
                                        spacingFactor),

                                // Date of birth
                                SimplifiedDatePicker(
                                  label: 'user_info.date_of_birth'.tr(),
                                  initialDate: controller.dateNaissance.value,
                                  onDateSelected: controller.onDateSelected,
                                ),
                              ],
                            ),

                      SizedBox(height: context.sectionSpacing * spacingFactor),

                      // Next Button
                      SizedBox(
                        width: double.infinity,
                        height: context.buttonHeight,
                        child: Obx(
                          () => MaterialButton(
                            onPressed: controller.isLoading.value
                                ? null
                                : controller.handleNext,
                            shape: RoundedRectangleBorder(
                              borderRadius:
                                  context.borderRadius(BorderRadiusType.medium),
                            ),
                            color: AppThemeSystem.primaryColor,
                            disabledColor: Colors.grey,
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: context
                                    .borderRadius(BorderRadiusType.medium),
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
                                    ? SizedBox(
                                        width: isSmallScreen ? 20 : 24,
                                        height: isSmallScreen ? 20 : 24,
                                        child: CircularProgressIndicator(
                                          color: Colors.white,
                                          strokeWidth:
                                              isSmallScreen ? 2.0 : 2.5,
                                          backgroundColor: Colors.white
                                              .withValues(alpha: 0.2),
                                        ),
                                      )
                                    : Text(
                                        'next'.tr(),
                                        style: context.button.copyWith(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w600,
                                          letterSpacing: 0.8,
                                        ),
                                      ),
                              ),
                            ),
                          ),
                        ),
                      ),

                      // Bottom space for navigation gestures
                      SizedBox(
                          height: MediaQuery.of(context).padding.bottom +
                              context.elementSpacing),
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

  Widget _buildTextField(
    BuildContext context, {
    required TextEditingController controller,
    required String label,
    required String? Function(String?) validator,
    String? prefixText,
    bool isSmall = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: context.body1.copyWith(
            color: context.secondaryTextColor,
            fontWeight: FontWeight.w500,
          ),
        ),
        SizedBox(height: context.elementSpacing * 0.5),
        Container(
          decoration: BoxDecoration(
            color: context.surfaceColor.withValues(alpha: 0.8),
            borderRadius: context.borderRadius(BorderRadiusType.medium),
            border: Border.all(
              color: AppThemeSystem.primaryColor.withValues(alpha: 0.2),
              width: 1.5,
            ),
          ),
          child: TextFormField(
            controller: controller,
            validator: validator,
            style: context.body1.copyWith(
              color: context.primaryTextColor,
            ),
            decoration: InputDecoration(
              contentPadding: EdgeInsets.symmetric(
                horizontal: context.horizontalPadding,
                vertical: context.elementSpacing,
              ),
              border: InputBorder.none,
              prefixText: prefixText,
              prefixStyle: context.body1.copyWith(
                color: context.primaryTextColor,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildGenderSection(
      BuildContext context, bool isSmallScreen, double spacingFactor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'user_info.gender'.tr(),
          style: context.body1.copyWith(
            color: context.secondaryTextColor,
            fontWeight: FontWeight.w500,
          ),
        ),
        SizedBox(height: context.elementSpacing * 0.5 * spacingFactor),
        Obx(() => Row(
              children: [
                Expanded(
                  child: _buildGenderButton(
                    context,
                    'user_info.male'.tr(),
                    controller.selectedGender.value == 'Masculin',
                    () => controller.setGender('Masculin'),
                    isSmall: isSmallScreen,
                  ),
                ),
                SizedBox(width: context.elementSpacing),
                Expanded(
                  child: _buildGenderButton(
                    context,
                    'user_info.female'.tr(),
                    controller.selectedGender.value == 'Féminin',
                    () => controller.setGender('Féminin'),
                    isSmall: isSmallScreen,
                  ),
                ),
              ],
            )),
      ],
    );
  }

  Widget _buildGenderButton(
    BuildContext context,
    String text,
    bool isSelected,
    VoidCallback onTap, {
    bool isSmall = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(
          vertical: context.elementSpacing,
        ),
        decoration: BoxDecoration(
          color: isSelected
              ? AppThemeSystem.primaryColor
              : context.surfaceColor.withValues(alpha: 0.8),
          borderRadius: context.borderRadius(BorderRadiusType.medium),
          border: Border.all(
            color: isSelected
                ? AppThemeSystem.primaryColor
                : AppThemeSystem.primaryColor.withValues(alpha: 0.2),
            width: 1.5,
          ),
        ),
        child: Center(
          child: Text(
            text,
            style: context.body1.copyWith(
              color: isSelected ? Colors.white : context.primaryTextColor,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}
