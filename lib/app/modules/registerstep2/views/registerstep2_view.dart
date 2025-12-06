import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import 'package:eachat/app/utils/theme/app_theme_system.dart';
import 'package:eachat/app/utils/translation_helper.dart';
import '../controllers/registerstep2_controller.dart';

class Registerstep2View extends GetView<Registerstep2Controller> {
  const Registerstep2View({super.key});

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
                      SizedBox(height: context.sectionSpacing),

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
                                decoration: BoxDecoration(
                                  color: AppThemeSystem.primaryColor,
                                  borderRadius: BorderRadius.circular(2),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      SizedBox(height: context.sectionSpacing),

                      // Title section
                      Text(
                        'profile.profile'.tr(),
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

                      SizedBox(height: context.elementSpacing),

                      Text(
                        'registration.step_2_of_2'.tr(),
                        style: context.body1.copyWith(
                          color: context.secondaryTextColor,
                          letterSpacing: 0.3,
                        ),
                      ),

                      SizedBox(height: context.sectionSpacing),

                      // Profile Image Section
                      Column(
                        children: [
                          Center(
                            child: Obx(() => GestureDetector(
                                  onTap: () => _showImageOptionsDialog(context),
                                  child: Stack(
                                    alignment: Alignment.bottomRight,
                                    children: [
                                      Container(
                                        width: context.deviceType ==
                                                DeviceType.mobile
                                            ? 120
                                            : 140,
                                        height: context.deviceType ==
                                                DeviceType.mobile
                                            ? 120
                                            : 140,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: context.surfaceColor
                                              .withValues(alpha: 0.8),
                                          border: Border.all(
                                            color: AppThemeSystem.primaryColor
                                                .withValues(alpha: 0.2),
                                            width: 2,
                                          ),
                                          image: controller.selectedProfileImage
                                                      .value !=
                                                  null
                                              ? DecorationImage(
                                                  image: FileImage(
                                                    controller
                                                        .selectedProfileImage
                                                        .value!,
                                                  ),
                                                  fit: BoxFit.cover,
                                                )
                                              : DecorationImage(
                                                  image: AssetImage(
                                                    controller.getUserGender() ==
                                                                'Masculin' ||
                                                            controller
                                                                    .getUserGender() ==
                                                                'male'
                                                        ? 'assets/icons/default_male_profile.png'
                                                        : 'assets/icons/default_female_profile.png',
                                                  ),
                                                  fit: BoxFit.cover,
                                                ),
                                        ),
                                      ),
                                      Container(
                                        padding: EdgeInsets.all(
                                            context.elementSpacing * 0.5),
                                        decoration: BoxDecoration(
                                          color: AppThemeSystem.primaryColor,
                                          shape: BoxShape.circle,
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.black
                                                  .withValues(alpha: 0.3),
                                              blurRadius: 4,
                                              offset: const Offset(0, 2),
                                            ),
                                          ],
                                        ),
                                        child: Icon(
                                          Icons.edit,
                                          color: context.primaryTextColor,
                                          size: 18,
                                        ),
                                      ),
                                    ],
                                  ),
                                )),
                          ),
                        ],
                      ),

                      SizedBox(height: context.sectionSpacing),

                      // Username field
                      Text(
                        'user_info.username'.tr(),
                        style: context.body1.copyWith(
                          color: context.secondaryTextColor,
                          fontWeight: FontWeight.w500,
                        ),
                      ),

                      SizedBox(height: context.elementSpacing * 0.75),

                      Obx(() => Container(
                            decoration: BoxDecoration(
                              color:
                                  context.surfaceColor.withValues(alpha: 0.8),
                              borderRadius:
                                  context.borderRadius(BorderRadiusType.medium),
                              border: Border.all(
                                color: controller.hasUsernameError.value
                                    ? Colors.red.withValues(alpha: 0.5)
                                    : AppThemeSystem.primaryColor
                                        .withValues(alpha: 0.2),
                                width: 1.5,
                              ),
                            ),
                            child: TextFormField(
                              controller: controller.usernameController,
                              validator: controller.validateUsername,
                              style: context.body1.copyWith(
                                color: context.primaryTextColor,
                              ),
                              decoration: InputDecoration(
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: context.horizontalPadding,
                                  vertical: context.elementSpacing,
                                ),
                                border: InputBorder.none,
                                hintText: 'user_info.enter_username'.tr(),
                                prefixText: '@',
                                prefixStyle: context.body1.copyWith(
                                  color: context.primaryTextColor,
                                ),
                                hintStyle: context.body1.copyWith(
                                  color: context.secondaryTextColor,
                                ),
                              ),
                            ),
                          )),

                      // Username error message
                      Obx(() => controller.hasUsernameError.value
                          ? Padding(
                              padding: EdgeInsets.only(
                                top: context.elementSpacing * 0.5,
                                left: context.elementSpacing * 0.75,
                              ),
                              child: Text(
                                controller.usernameErrorMessage.value,
                                style: context.body2.copyWith(
                                  color: AppThemeSystem.errorColor,
                                ),
                              ),
                            )
                          : const SizedBox.shrink()),

                      SizedBox(height: context.elementSpacing * 1.5),

                      // Account Type
                      Text(
                        'user_info.account_type'.tr(),
                        style: context.body1.copyWith(
                          color: context.secondaryTextColor,
                          fontWeight: FontWeight.w500,
                        ),
                      ),

                      SizedBox(height: context.elementSpacing * 0.75),

                      Obx(() => Row(
                            children: [
                              Expanded(
                                child: _buildAccountTypeButton(
                                  context,
                                  'user_info.personal'.tr(),
                                  controller.accountType.value == 'Personnel',
                                  () => controller.setAccountType('Personnel'),
                                ),
                              ),
                              SizedBox(width: context.elementSpacing),
                              Expanded(
                                child: _buildAccountTypeButton(
                                  context,
                                  'user_info.business'.tr(),
                                  controller.accountType.value == 'Entreprise',
                                  () => controller.setAccountType('Entreprise'),
                                ),
                              ),
                            ],
                          )),

                      SizedBox(height: context.elementSpacing * 1.5),

                      // Bio
                      Text(
                        'user_info.bio'.tr(),
                        style: context.body1.copyWith(
                          color: context.secondaryTextColor,
                          fontWeight: FontWeight.w500,
                        ),
                      ),

                      SizedBox(height: context.elementSpacing * 0.75),

                      Container(
                        decoration: BoxDecoration(
                          color: context.surfaceColor.withValues(alpha: 0.8),
                          borderRadius:
                              context.borderRadius(BorderRadiusType.medium),
                          border: Border.all(
                            color: AppThemeSystem.primaryColor
                                .withValues(alpha: 0.2),
                            width: 1.5,
                          ),
                        ),
                        child: TextFormField(
                          controller: controller.bioController,
                          maxLines: 4,
                          style: context.body1.copyWith(
                            color: context.primaryTextColor,
                          ),
                          decoration: InputDecoration(
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: context.horizontalPadding,
                              vertical: context.elementSpacing,
                            ),
                            border: InputBorder.none,
                            hintText: 'user_info.tell_us_about_you'.tr(),
                            hintStyle: context.body1.copyWith(
                              color: context.secondaryTextColor,
                            ),
                          ),
                        ),
                      ),

                      SizedBox(height: context.elementSpacing * 1.5),

                      // Location Selection Component
                      Text(
                        'location.location'.tr(),
                        style: context.body1.copyWith(
                          color: context.secondaryTextColor,
                          fontWeight: FontWeight.w500,
                        ),
                      ),

                      SizedBox(height: context.elementSpacing * 0.75),

                      // Enhanced Location Card
                      Container(
                        decoration: BoxDecoration(
                          color: context.surfaceColor.withValues(alpha: 0.8),
                          borderRadius:
                              context.borderRadius(BorderRadiusType.medium),
                          border: Border.all(
                            color: AppThemeSystem.primaryColor
                                .withValues(alpha: 0.2),
                            width: 1.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.2),
                              spreadRadius: 1,
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius:
                                context.borderRadius(BorderRadiusType.medium),
                            onTap: controller.openMapSelection,
                            child: Padding(
                              padding: EdgeInsets.all(context.elementSpacing),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      // Map Preview Placeholder or Thumbnail
                                      Container(
                                        width: 80,
                                        height: 80,
                                        decoration: BoxDecoration(
                                          borderRadius: context.borderRadius(
                                              BorderRadiusType.medium),
                                          color: context.borderColor,
                                          image: controller
                                                  .hasLocationSelected.value
                                              ? DecorationImage(
                                                  image: AssetImage(
                                                      'assets/images/map_thumbnail.png'),
                                                  fit: BoxFit.cover,
                                                )
                                              : null,
                                        ),
                                        child: controller
                                                .hasLocationSelected.value
                                            ? null
                                            : Icon(
                                                Icons.map_outlined,
                                                color:
                                                    context.secondaryTextColor,
                                                size: 36,
                                              ),
                                      ),
                                      SizedBox(width: context.elementSpacing),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Obx(() => Text(
                                                  controller.hasLocationSelected
                                                          .value
                                                      ? controller
                                                          .selectedLocation
                                                          .value
                                                          .name
                                                      : 'location.location_not_selected'
                                                          .tr(),
                                                  style: context.body1.copyWith(
                                                    color: context
                                                        .primaryTextColor,
                                                    fontWeight: FontWeight.w500,
                                                  ),
                                                )),
                                            SizedBox(
                                                height: context.elementSpacing *
                                                    0.25),
                                            Obx(() => controller
                                                    .hasLocationSelected.value
                                                ? Text(
                                                    '${'common.details'.tr()}: ${controller.selectedLocation.value.details}',
                                                    style:
                                                        context.body2.copyWith(
                                                      color: context
                                                          .secondaryTextColor,
                                                    ),
                                                    maxLines: 2,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  )
                                                : Text(
                                                    'location.select_location_on_map'
                                                        .tr(),
                                                    style:
                                                        context.body2.copyWith(
                                                      color: context
                                                          .secondaryTextColor,
                                                    ),
                                                  )),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  SizedBox(height: context.elementSpacing),
                                  // Coordinates if available
                                  Obx(() => controller.hasLocationSelected.value
                                      ? Row(
                                          children: [
                                            Icon(
                                              Icons.location_on,
                                              color: context.secondaryTextColor,
                                              size: 16,
                                            ),
                                            SizedBox(
                                                width: context.elementSpacing *
                                                    0.25),
                                            Text(
                                              'Lat: ${controller.selectedLocation.value.latitude.toStringAsFixed(6)}, Long: ${controller.selectedLocation.value.longitude.toStringAsFixed(6)}',
                                              style: context.caption.copyWith(
                                                color:
                                                    context.secondaryTextColor,
                                              ),
                                            ),
                                          ],
                                        )
                                      : SizedBox.shrink()),
                                  SizedBox(height: context.elementSpacing),
                                  // Action Button
                                  Container(
                                    width: double.infinity,
                                    decoration: BoxDecoration(
                                      color: AppThemeSystem.primaryColor
                                          .withValues(alpha: 0.2),
                                      borderRadius: context.borderRadius(
                                          BorderRadiusType.medium),
                                    ),
                                    child: Padding(
                                      padding: EdgeInsets.symmetric(
                                        vertical: context.elementSpacing * 0.75,
                                      ),
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Icon(
                                            Icons.map,
                                            color: AppThemeSystem.primaryColor,
                                            size: 20,
                                          ),
                                          SizedBox(
                                              width:
                                                  context.elementSpacing * 0.5),
                                          Text(
                                            controller.hasLocationSelected.value
                                                ? 'location.modify_location'
                                                    .tr()
                                                : 'location.select_on_map'.tr(),
                                            style: context.body1.copyWith(
                                              color: context.primaryTextColor,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),

                      SizedBox(height: context.elementSpacing * 1.5),

                      // Category Selection Component
                      Text(
                        'user_info.activity_category'.tr(),
                        style: context.body1.copyWith(
                          color: context.secondaryTextColor,
                          fontWeight: FontWeight.w500,
                        ),
                      ),

                      SizedBox(height: context.elementSpacing * 0.75),

                      Obx(() => Container(
                            decoration: BoxDecoration(
                              color:
                                  context.surfaceColor.withValues(alpha: 0.8),
                              borderRadius:
                                  context.borderRadius(BorderRadiusType.medium),
                              border: Border.all(
                                color: AppThemeSystem.primaryColor
                                    .withValues(alpha: 0.2),
                                width: 1.5,
                              ),
                            ),
                            child: DropdownButtonFormField<int>(
                              initialValue:
                                  controller.selectedCategoryId.value > 0
                                      ? controller.selectedCategoryId.value
                                      : null,
                              hint: Text(
                                'user_info.select_your_category'.tr(),
                                style: context.body1.copyWith(
                                  color: context.secondaryTextColor,
                                ),
                              ),
                              icon: Icon(
                                Icons.arrow_drop_down_rounded,
                                color: AppThemeSystem.primaryColor,
                              ),
                              decoration: InputDecoration(
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: context.horizontalPadding,
                                  vertical: context.elementSpacing,
                                ),
                                border: InputBorder.none,
                              ),
                              dropdownColor: Theme.of(context).brightness ==
                                      Brightness.dark
                                  ? Colors.grey[850]
                                  : Colors.grey[100],
                              style: context.body1.copyWith(
                                color: context.primaryTextColor,
                              ),
                              items: controller.categories.map((category) {
                                return DropdownMenuItem<int>(
                                  value: category.id,
                                  child: Text(
                                    TranslationHelper.getCategoryDisplayName(
                                        category),
                                    style: context.body1.copyWith(
                                      color: context.primaryTextColor,
                                    ),
                                  ),
                                );
                              }).toList(),
                              onChanged: controller.onCategorySelected,
                              isExpanded: true,
                            ),
                          )),

                      SizedBox(height: context.sectionSpacing * 1.5),

                      // Finish button
                      SizedBox(
                        width: double.infinity,
                        height: context.buttonHeight,
                        child: Obx(
                          () => MaterialButton(
                            onPressed: (controller.isLoading.value ||
                                    controller.isSubmitting.value ||
                                    controller.hasUsernameError.value)
                                ? null
                                : controller.handleFinish,
                            shape: RoundedRectangleBorder(
                              borderRadius:
                                  context.borderRadius(BorderRadiusType.medium),
                            ),
                            color: controller.hasUsernameError.value
                                ? Colors.grey
                                : AppThemeSystem.primaryColor,
                            disabledColor: Colors.grey,
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: context
                                    .borderRadius(BorderRadiusType.medium),
                                gradient: controller.hasUsernameError.value
                                    ? null
                                    : LinearGradient(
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
                                        width: 24,
                                        height: 24,
                                        child: CircularProgressIndicator(
                                          color: context.primaryTextColor,
                                          strokeWidth: 2.5,
                                        ),
                                      )
                                    : Text(
                                        'common.finish'.tr(),
                                        style: context.button.copyWith(
                                          color: context.primaryTextColor,
                                          fontWeight: FontWeight.w600,
                                          letterSpacing: 0.8,
                                        ),
                                      ),
                              ),
                            ),
                          ),
                        ),
                      ),

                      SizedBox(height: context.sectionSpacing),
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

  Widget _buildAccountTypeButton(
    BuildContext context,
    String text,
    bool isSelected,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(vertical: context.elementSpacing),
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

  void _showImageOptionsDialog(BuildContext context) {
    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Theme.of(context).brightness == Brightness.dark
              ? Colors.grey[900]
              : Colors.white,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(20),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(
                Icons.photo_library,
                color: AppThemeSystem.primaryColor,
              ),
              title: Text(
                'photo.choose_from_gallery'.tr(),
                style: context.body1.copyWith(
                  color: AppThemeSystem.primaryColor,
                ),
              ),
              onTap: () {
                Get.back();
                controller.pickImage();
              },
            ),
            Divider(
              color: context.borderColor,
            ),
            ListTile(
              leading: Icon(
                Icons.camera_alt,
                color: AppThemeSystem.primaryColor,
              ),
              title: Text(
                'photo.take_photo'.tr(),
                style: context.body1.copyWith(
                  color: AppThemeSystem.primaryColor,
                ),
              ),
              onTap: () {
                Get.back();
                controller.takePhoto();
              },
            ),
            if (controller.selectedProfileImage.value != null) ...[
              const Divider(
                color: Colors.grey,
              ),
              ListTile(
                leading: Icon(
                  Icons.crop,
                  color: AppThemeSystem.primaryColor,
                ),
                title: Text(
                  'photo.crop_photo'.tr(),
                  style: context.body1.copyWith(
                    color: AppThemeSystem.primaryColor,
                  ),
                ),
                onTap: () {
                  Get.back();
                  controller.cropImage();
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}
