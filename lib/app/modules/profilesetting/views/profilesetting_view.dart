// profilesetting_view.dart
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import 'package:eachat/app/modules/profilesetting/services/profilesetting_lifecycle_service.dart';
import 'package:eachat/app/routes/app_pages.dart';
import 'package:eachat/app/utils/theme/app_theme_system.dart';
import 'package:eachat/app/utils/translation_helper.dart';
import 'package:eachat/app/data/models/ngoma_category.dart' as cat;
import '../controllers/profilesetting_controller.dart';

class ProfilesettingView extends GetView<ProfilesettingController> {
  const ProfilesettingView({super.key});

  @override
  Widget build(BuildContext context) {
    return ProfileSettingLifecycleWidget(
      service: controller.profileLifecycleService,
      child: Scaffold(
        backgroundColor: context.backgroundColor,
        appBar: AppBar(
          backgroundColor: context.backgroundColor,
          elevation: 0,
          leading: IconButton(
            icon: Icon(Icons.arrow_back, color: context.primaryTextColor),
            onPressed: () => Get.back(),
          ),
          title: Text('profile_settings.edit_profile'.tr(),
              style: context.h5.copyWith(color: context.primaryTextColor)),
          centerTitle: true,
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: context.horizontalPadding,
                vertical: context.verticalPadding,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: context.isTabletOrLarger ? 700 : double.infinity,
                  ),
                  child: Column(
                    children: [
                      SizedBox(height: context.elementSpacing),
                      _buildProfileImage(context),
                      SizedBox(height: context.sectionSpacing),
                      _buildForm(context),
                      SizedBox(height: context.sectionSpacing * 2.5),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
        floatingActionButton: _buildSaveButton(context),
      ),
    );
  }

  Widget _buildProfileImage(BuildContext context) {
    final avatarSize = context.deviceType == DeviceType.mobile
        ? 60.0
        : context.deviceType == DeviceType.tablet
            ? 80.0
            : 100.0;

    return Center(
      child: Stack(
        children: [
          Obx(() => CircleAvatar(
                radius: avatarSize,
                backgroundColor: context.surfaceColor,
                backgroundImage: controller.pickedImage.value != null
                    ? FileImage(controller.pickedImage.value!)
                    : controller.imageUrl.value.isNotEmpty
                        ? NetworkImage(controller.imageUrl.value)
                            as ImageProvider
                        : const AssetImage(
                            'assets/icons/default_male_profile.png'),
              )),
          Positioned(
            bottom: 0,
            right: 0,
            child: GestureDetector(
              onTap: controller.updateProfilePicture,
              child: Container(
                height: avatarSize * 0.7,
                width: avatarSize * 0.7,
                decoration: BoxDecoration(
                  color: AppThemeSystem.primaryColor,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.camera_alt,
                  color: AppThemeSystem.whiteColor,
                  size: avatarSize * 0.4,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildForm(BuildContext context) {
    return Form(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildUsernameField(context),
          // Toujours afficher les deux champs
          _buildEmailField(context),
          _buildPhoneField(context),

          _buildTextField(context, 'user_info.bio'.tr(),
              controller.bioController, Icons.info,
              maxLines: 3),
          _buildDropdown(context),
          SizedBox(height: context.elementSpacing),
          _buildCategorySelector(context),
          SizedBox(height: context.elementSpacing),
          _buildLocationInfo(context),
        ],
      ),
    );
  }

  Widget _buildEmailField(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Étiquette et description
          Text(
            'email'.tr(),
            style:
                context.subtitle1.copyWith(color: context.secondaryTextColor),
          ),
          const SizedBox(height: 4),

          // Champ de saisie avec indicateur
          Row(
            children: [
              // Champ de saisie d'email
              Expanded(
                child: Obx(() => TextField(
                      controller: controller.emailController,
                      enabled: !controller.emailIsRegistrationMethod
                          .value, // Désactivé si c'était la méthode d'inscription
                      keyboardType: TextInputType.emailAddress,
                      style: TextStyle(
                        color: controller.emailIsRegistrationMethod.value
                            ? context.secondaryTextColor
                            : context.primaryTextColor,
                      ),
                      decoration: InputDecoration(
                        hintText: 'exemple@email.com',
                        hintStyle: context.body2
                            .copyWith(color: context.secondaryTextColor),
                        prefixIcon: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Padding(
                              padding: const EdgeInsets.all(12.0),
                              child: Icon(Icons.email,
                                  color: AppThemeSystem.primaryColor, size: 20),
                            ),
                            if (controller.emailIsRegistrationMethod.value)
                              Positioned(
                                right: 4,
                                bottom: 4,
                                child: Container(
                                  padding: const EdgeInsets.all(2),
                                  decoration: BoxDecoration(
                                    color: AppThemeSystem.successColor,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                        color: context.surfaceColor, width: 1),
                                  ),
                                  child: const Icon(
                                    Icons.lock,
                                    color: AppThemeSystem.whiteColor,
                                    size: 10,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        filled: true,
                        fillColor: controller.emailIsRegistrationMethod.value
                            ? context.surfaceColor.withOpacity(0.7)
                            : context.surfaceColor,
                        border: OutlineInputBorder(
                          borderRadius:
                              context.borderRadius(BorderRadiusType.medium),
                          borderSide: BorderSide(color: context.borderColor),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius:
                              context.borderRadius(BorderRadiusType.medium),
                          borderSide: BorderSide(color: context.borderColor),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius:
                              context.borderRadius(BorderRadiusType.medium),
                          borderSide:
                              BorderSide(color: AppThemeSystem.primaryColor),
                        ),
                        disabledBorder: OutlineInputBorder(
                          borderRadius:
                              context.borderRadius(BorderRadiusType.medium),
                          borderSide: BorderSide(color: context.surfaceColor),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 16),
                      ),
                    )),
              ),
              const SizedBox(width: 8),

              // Badge de vérification (affiché seulement si l'email est rempli ET (le profil a été mis à jour OU l'email a changé))
              Obx(() {
                if (kDebugMode) {
                  print(
                      '📧 Condition email: verified=${controller.emailVerified.value}, empty=${controller.email.value.isEmpty}, isRegistrationMethod=${controller.emailIsRegistrationMethod.value}, isProfileUpdated=${controller.isProfileUpdated.value}');
                }
                return controller.email.value.isNotEmpty &&
                        (controller.showVerificationStatus.value ||
                            controller.isProfileUpdated.value ||
                            controller.emailVerificationNeeded.value)
                    ? Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: controller.emailVerified.value
                              ? AppThemeSystem.successColor
                                  .withValues(alpha: 0.2)
                              : AppThemeSystem.errorColor
                                  .withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              controller.emailVerified.value
                                  ? Icons.verified
                                  : Icons.warning,
                              color: controller.emailVerified.value
                                  ? AppThemeSystem.successColor
                                  : AppThemeSystem.errorColor,
                              size: 18,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              controller.emailVerified.value
                                  ? 'profile_settings.verified'.tr()
                                  : 'profile_settings.not_verified'.tr(),
                              style: context.caption.copyWith(
                                color: controller.emailVerified.value
                                    ? AppThemeSystem.successColor
                                    : AppThemeSystem.errorColor,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      )
                    : const SizedBox.shrink();
              }),
            ],
          ),

          // Méthode d'inscription - Affichage informatif
          Obx(() => controller.emailIsRegistrationMethod.value &&
                  controller.email.value.isNotEmpty
              ? Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline,
                          color: AppThemeSystem.infoColor, size: 16),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'profile_settings.email_used_for_registration'.tr(),
                          style: context.caption.copyWith(
                            color: AppThemeSystem.infoColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              : const SizedBox.shrink()),

          // Message de vérification - Affiché si l'email n'est pas vérifié, n'est pas la méthode d'inscription,
          // et (le profil a été mis à jour OU l'email a besoin de vérification persistante)
          Obx(() {
            return (!controller.emailVerified.value &&
                    controller.email.value.isNotEmpty &&
                    !controller.emailIsRegistrationMethod.value &&
                    (controller.isProfileUpdated.value ||
                        controller.emailVerificationNeeded.value))
                ? Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Row(
                      children: [
                        Icon(Icons.info_outline,
                            color: AppThemeSystem.warningColor, size: 16),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'profile_settings.email_not_verified_message'.tr(),
                            style: TextStyle(
                              color: AppThemeSystem.warningColor,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () =>
                              controller.showEmailVerificationDialog(),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 8),
                            foregroundColor: AppThemeSystem.primaryColor,
                            backgroundColor: AppThemeSystem.primaryColor
                                .withValues(alpha: 0.1),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          child: Text(
                            'profile_settings.verify'.tr(),
                            style: TextStyle(
                              color: AppThemeSystem.primaryColor,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                : const SizedBox.shrink();
          }),
        ],
      ),
    );
  }

  Widget _buildPhoneField(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Étiquette et description
          Text(
            'phone_number'.tr(),
            style:
                context.subtitle1.copyWith(color: context.secondaryTextColor),
          ),
          const SizedBox(height: 4),

          // Champ de saisie avec indicateur
          Row(
            children: [
              // Champ de saisie de téléphone avec icône
              Expanded(
                child: Stack(
                  children: [
                    // Champ de saisie pour les chiffres
                    Obx(() => TextField(
                          controller: controller.phoneController,
                          enabled: !controller.phoneIsRegistrationMethod.value,
                          keyboardType: TextInputType.phone,
                          style: TextStyle(
                            color: controller.phoneIsRegistrationMethod.value
                                ? context.secondaryTextColor
                                : context.primaryTextColor,
                          ),
                          decoration: InputDecoration(
                            hintText: 'xxxxxxxx',
                            hintStyle: context.body2
                                .copyWith(color: context.secondaryTextColor),
                            filled: true,
                            fillColor: controller
                                    .phoneIsRegistrationMethod.value
                                ? context.surfaceColor.withValues(alpha: 0.7)
                                : context.surfaceColor,
                            prefixIcon: Icon(
                              Icons.phone,
                              color: controller.phoneIsRegistrationMethod.value
                                  ? context.secondaryTextColor
                                  : AppThemeSystem.primaryColor,
                            ),
                            border: OutlineInputBorder(
                              borderRadius:
                                  context.borderRadius(BorderRadiusType.medium),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius:
                                  context.borderRadius(BorderRadiusType.medium),
                              borderSide:
                                  BorderSide(color: context.borderColor),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius:
                                  context.borderRadius(BorderRadiusType.medium),
                              borderSide: BorderSide(
                                  color: AppThemeSystem.primaryColor),
                            ),
                            disabledBorder: OutlineInputBorder(
                              borderRadius:
                                  context.borderRadius(BorderRadiusType.medium),
                              borderSide:
                                  BorderSide(color: context.borderColor),
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 16),
                          ),
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(
                                9), // Limite à 9 chiffres après +237
                          ],
                          onChanged: (value) {
                            if (!controller.phoneIsRegistrationMethod.value) {
                              // On ne stocke que les chiffres dans controller.phone.value
                              // Le préfixe +237 sera ajouté uniquement au moment de l'envoi
                              controller.phone.value = value;
                            }
                          },
                        )),

                    // Icône de verrouillage si c'est la méthode d'inscription
                    Obx(() => controller.phoneIsRegistrationMethod.value
                        ? Positioned(
                            right: 12,
                            top: 12,
                            child: Container(
                              padding: const EdgeInsets.all(2),
                              decoration: BoxDecoration(
                                color: AppThemeSystem.successColor,
                                shape: BoxShape.circle,
                                border: Border.all(
                                    color: context.surfaceColor, width: 1),
                              ),
                              child: const Icon(
                                Icons.lock,
                                color: AppThemeSystem.whiteColor,
                                size: 10,
                              ),
                            ),
                          )
                        : const SizedBox.shrink()),
                  ],
                ),
              ),

              // Badge de vérification (affiché seulement si le numéro est rempli ET (le profil a été mis à jour OU le téléphone a changé))
              const SizedBox(width: 8),
              Obx(() {
                if (kDebugMode) {
                  print(
                      '📱 Condition phone: verified=${controller.mobileVerified.value}, empty=${controller.phone.value.isEmpty}, isRegistrationMethod=${controller.phoneIsRegistrationMethod.value}, isProfileUpdated=${controller.isProfileUpdated.value}');
                }
                return controller.phone.value.isNotEmpty &&
                        (controller.showVerificationStatus.value ||
                            controller.isProfileUpdated.value ||
                            controller.phoneVerificationNeeded.value)
                    ? Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: controller.mobileVerified.value
                              ? AppThemeSystem.successColor
                                  .withValues(alpha: 0.2)
                              : AppThemeSystem.errorColor
                                  .withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              controller.mobileVerified.value
                                  ? Icons.verified
                                  : Icons.warning,
                              color: controller.mobileVerified.value
                                  ? AppThemeSystem.successColor
                                  : AppThemeSystem.errorColor,
                              size: 18,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              controller.mobileVerified.value
                                  ? 'profile_settings.verified'.tr()
                                  : 'profile_settings.not_verified'.tr(),
                              style: context.caption.copyWith(
                                color: controller.mobileVerified.value
                                    ? AppThemeSystem.successColor
                                    : AppThemeSystem.errorColor,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      )
                    : const SizedBox.shrink();
              }),
            ],
          ),

          // Méthode d'inscription - Affichage informatif
          Obx(() => controller.phoneIsRegistrationMethod.value &&
                  controller.phone.value.isNotEmpty
              ? Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline,
                          color: AppThemeSystem.infoColor, size: 16),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'profile_settings.phone_used_for_registration'.tr(),
                          style: context.caption.copyWith(
                            color: AppThemeSystem.infoColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              : const SizedBox.shrink()),

          // Message de vérification - Affiché si le numéro n'est pas vérifié, n'est pas la méthode d'inscription,
          // et (le profil a été mis à jour OU le téléphone a besoin de vérification persistante)
          Obx(() {
            return (!controller.mobileVerified.value &&
                    controller.phone.value.isNotEmpty &&
                    !controller.phoneIsRegistrationMethod.value &&
                    (controller.isProfileUpdated.value ||
                        controller.phoneVerificationNeeded.value))
                ? Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Row(
                      children: [
                        Icon(Icons.info_outline,
                            color: AppThemeSystem.warningColor, size: 16),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'profile_settings.phone_not_verified_message'.tr(),
                            style: TextStyle(
                              color: AppThemeSystem.warningColor,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () =>
                              controller.showMobileVerificationDialog(),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 8),
                            foregroundColor: AppThemeSystem.primaryColor,
                            backgroundColor: AppThemeSystem.primaryColor
                                .withValues(alpha: 0.1),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          child: Text(
                            'profile_settings.verify'.tr(),
                            style: TextStyle(
                              color: AppThemeSystem.primaryColor,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                : const SizedBox.shrink();
          }),
        ],
      ),
    );
  }

  Widget _buildUsernameField(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'user_info.username'.tr(),
            style:
                context.subtitle1.copyWith(color: context.secondaryTextColor),
          ),
          const SizedBox(height: 8),

          // Champ de saisie avec indicateur
          Stack(
            children: [
              TextField(
                controller: controller.usernameController,
                enabled: false,
                style: TextStyle(color: context.secondaryTextColor),
                decoration: InputDecoration(
                  contentPadding: const EdgeInsets.only(
                      left: 48, right: 48, top: 16, bottom: 16),
                  prefixIcon:
                      Icon(Icons.person, color: context.secondaryTextColor),
                  prefixText: '@',
                  prefixStyle: TextStyle(color: context.secondaryTextColor),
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
                    borderSide: BorderSide(
                        color: AppThemeSystem.primaryColor, width: 2),
                  ),
                  filled: true,
                  fillColor: context.surfaceColor,
                ),
              ),

              // Indicateur de statut à droite
              Positioned(
                right: 12,
                top: 0,
                bottom: 0,
                child: Center(
                  child: Obx(() {
                    // Si on vérifie
                    if (controller.isCheckingUsername.value) {
                      return const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(
                              AppThemeSystem.infoColor),
                        ),
                      );
                    }

                    // Si le username est différent de l'original
                    if (controller.username.value !=
                            controller.originalUsername.value &&
                        controller.username.value.isNotEmpty) {
                      return Icon(
                        controller.usernameAvailable.value
                            ? Icons.check_circle
                            : Icons.cancel,
                        color: controller.usernameAvailable.value
                            ? AppThemeSystem.successColor
                            : AppThemeSystem.errorColor,
                        size: 24,
                      );
                    }

                    return const SizedBox.shrink();
                  }),
                ),
              ),
            ],
          ),

          // Message d'erreur ou de succès
          Obx(() {
            if (controller.usernameError.value.isNotEmpty &&
                controller.username.value !=
                    controller.originalUsername.value) {
              return Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  controller.usernameError.value,
                  style: context.caption.copyWith(
                    color: controller.usernameAvailable.value
                        ? AppThemeSystem.successColor
                        : AppThemeSystem.errorColor,
                  ),
                ),
              );
            }
            return const SizedBox.shrink();
          }),

          // Info sur le changement de username
          Obx(() {
            if (controller.username.value !=
                    controller.originalUsername.value &&
                controller.username.value.isNotEmpty &&
                controller.usernameAvailable.value) {
              return Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Row(
                  children: [
                    Icon(Icons.info_outline,
                        color: AppThemeSystem.infoColor, size: 16),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'profile_settings.username_will_be_updated'.tr(),
                        style: context.caption.copyWith(
                          color: AppThemeSystem.infoColor,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }
            return const SizedBox.shrink();
          }),
        ],
      ),
    );
  }

  Widget _buildTextField(BuildContext context, String label,
      TextEditingController controller, IconData icon,
      {int maxLines = 1, bool readOnly = false, String? helperText}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextField(
        controller: controller,
        readOnly: readOnly,
        maxLines: maxLines,
        style: TextStyle(
          color:
              readOnly ? context.secondaryTextColor : context.primaryTextColor,
        ),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(color: context.secondaryTextColor),
          helperText: helperText,
          helperStyle:
              context.caption.copyWith(color: context.secondaryTextColor),
          helperMaxLines: 2,
          prefixIcon: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12.0),
            child: Icon(icon, color: AppThemeSystem.primaryColor, size: 20),
          ),
          filled: true,
          fillColor: readOnly
              ? context.surfaceColor.withValues(alpha: 0.7)
              : context.surfaceColor,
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
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        ),
      ),
    );
  }

  Widget _buildDropdown(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('profile_settings.account_type'.tr(),
            style:
                context.subtitle1.copyWith(color: context.secondaryTextColor)),
        const SizedBox(height: 8),
        Obx(() => DropdownButtonFormField<String>(
              initialValue: controller.normalizedAccountType,
              dropdownColor: context.surfaceColor,
              style: TextStyle(color: context.primaryTextColor),
              items: ['Personal', 'Enterprise']
                  .map((e) => DropdownMenuItem(
                      value: e,
                      child: Text(e,
                          style: TextStyle(color: context.primaryTextColor))))
                  .toList(),
              decoration: InputDecoration(
                prefixIcon: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12.0),
                  child: Icon(Icons.business,
                      color: AppThemeSystem.primaryColor, size: 20),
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
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
              ),
              onChanged: controller.updateAccountType,
            )),
      ],
    );
  }

  Widget _buildCategorySelector(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('category'.tr(),
              style: context.subtitle1
                  .copyWith(color: context.secondaryTextColor)),
          const SizedBox(height: 8),
          Obx(() {
            final categories = controller.availableCategories;

            if (categories.isEmpty) {
              return Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: context.surfaceColor,
                  borderRadius: context.borderRadius(BorderRadiusType.medium),
                  border: Border.all(color: context.borderColor),
                ),
                child: Center(
                  child: Text(
                    'profile_settings.loading_categories'.tr(),
                    style: TextStyle(color: context.secondaryTextColor),
                  ),
                ),
              );
            }

            // Créer la liste d'items du dropdown avec traduction
            List<DropdownMenuItem<int>> dropdownItems =
                categories.map((category) {
              // Créer un objet Category temporaire pour la traduction
              final categoryObj = cat.Category(
                id: category['id'] as int,
                name: category['name'] as String,
                translations: category['translations'] as Map<String, String>?,
              );

              return DropdownMenuItem<int>(
                value: category['id'] as int,
                child: Text(
                  TranslationHelper.getCategoryDisplayName(categoryObj),
                  style: TextStyle(color: context.primaryTextColor),
                ),
              );
            }).toList();

            // Ajouter une option "Sélectionnez une catégorie" si aucune n'est sélectionnée
            if (controller.selectedCategoryId.value == 0) {
              dropdownItems.insert(
                  0,
                  DropdownMenuItem<int>(
                    value: 0,
                    child: Text(
                      'profile_settings.select_category'.tr(),
                      style: TextStyle(color: context.secondaryTextColor),
                    ),
                  ));
            }

            return DropdownButtonFormField<int>(
              initialValue: controller.selectedCategoryId.value == 0 &&
                      dropdownItems.isNotEmpty
                  ? dropdownItems.first.value
                  : controller.selectedCategoryId.value,
              dropdownColor: context.surfaceColor,
              decoration: InputDecoration(
                prefixIcon: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12.0),
                  child: Icon(Icons.category,
                      color: AppThemeSystem.primaryColor, size: 20),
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
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              ),
              items: dropdownItems,
              onChanged: (value) {
                if (value != null && value > 0) {
                  controller.selectedCategoryId.value = value;
                }
              },
            );
          }),
        ],
      ),
    );
  }

  Widget _buildSaveButton(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    // Boutton adaptatif selon la taille de l'écran
    final buttonWidth = screenWidth < 360
        ? screenWidth * 0.8
        : (screenWidth < 600 ? screenWidth * 0.7 : 400.0);

    return Obx(() => SizedBox(
          width: buttonWidth,
          child: ElevatedButton(
            onPressed:
                controller.isLoading.value ? null : controller.updateProfile,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppThemeSystem.primaryColor,
              shape: RoundedRectangleBorder(
                borderRadius: context.borderRadius(BorderRadiusType.medium),
              ),
              elevation: 5,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: controller.isLoading.value
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        color: AppThemeSystem.whiteColor,
                        strokeWidth: 2,
                      ),
                    )
                  : Text(
                      'profile_settings.update_profile'.tr(),
                      style: context.button.copyWith(
                          fontWeight: FontWeight.bold,
                          color: AppThemeSystem.whiteColor),
                      textAlign: TextAlign.center,
                    ),
            ),
          ),
        ));
  }

  Widget _buildLocationInfo(BuildContext context) {
    return InkWell(
      onTap: () => Get.toNamed(Routes.LOCALISATIONSETTINGS),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppThemeSystem.infoColor.withValues(alpha: 0.2),
          borderRadius: context.borderRadius(BorderRadiusType.medium),
          border: Border.all(
              color: AppThemeSystem.infoColor.withValues(alpha: 0.5)),
        ),
        child: Row(
          children: [
            Icon(
              Icons.location_on,
              color: AppThemeSystem.infoColor,
              size: 24,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'location_label'.tr(),
                    style: context.subtitle1.copyWith(
                      color: context.primaryTextColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'profile_settings.click_to_modify_location'.tr(),
                    style: context.body2.copyWith(
                      color: context.secondaryTextColor,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward,
              color: context.primaryTextColor,
            ),
          ],
        ),
      ),
    );
  }
}
