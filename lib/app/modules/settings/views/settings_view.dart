import 'package:flutter/material.dart';
import '../controllers/settings_controller.dart';
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import 'package:eachat/app/utils/theme/app_theme_system.dart';
import 'package:eachat/app/data/services/localization_service.dart';
import 'dart:io';

class SettingsView extends GetView<SettingsController> {
  const SettingsView({super.key});

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        Get.back();
        return false;
      },
      child: Scaffold(
        backgroundColor: context.backgroundColor,
        appBar: AppBar(
          backgroundColor: context.backgroundColor,
          elevation: 0,
          automaticallyImplyLeading: false,
          leading: IconButton(
            icon: Icon(Icons.arrow_back, color: context.primaryTextColor),
            onPressed: () => Get.back(),
          ),
          title: Text(
            'settings'.tr(),
            style: context.h5.copyWith(color: context.primaryTextColor),
          ),
          centerTitle: true,
        ),
        body: ListView(
          children: [
            _buildSection(
              context,
              'account_settings'.tr(),
              [
                _buildListTile(
                  context,
                  'language'.tr(),
                  Icons.language,
                  trailing: SizedBox(
                    width: context.deviceType == DeviceType.mobile ? 120 : 140,
                    child: Obx(() {
                      final localizationService =
                          Get.find<LocalizationService>();
                      return DropdownButton<String>(
                        value: localizationService.currentLanguage.value,
                        dropdownColor: context.surfaceColor,
                        style: context.body2
                            .copyWith(color: context.primaryTextColor),
                        underline: const SizedBox(),
                        isExpanded: true,
                        items: const [
                          DropdownMenuItem<String>(
                            value: 'Français',
                            child: Text('Français'),
                          ),
                          DropdownMenuItem<String>(
                            value: 'English',
                            child: Text('English'),
                          ),
                        ],
                        onChanged: (newLanguage) async {
                          await localizationService.changeLanguage(newLanguage);
                          controller.currentLanguage.value =
                              newLanguage ?? 'Français';
                        },
                      );
                    }),
                  ),
                ),
                _buildListTile(
                  context,
                  'profile_management_setting'.tr(),
                  Icons.person_outline,
                  onTap: controller.navigateToProfile,
                ),
                _buildListTile(
                  context,
                  'notifications'.tr(),
                  Icons.notifications_none,
                  trailing: SizedBox(
                    width: context.deviceType == DeviceType.mobile ? 60 : 80,
                    child: Obx(
                      () => Switch(
                        value: controller.notificationsEnabled.value,
                        onChanged: controller.toggleNotifications,
                        activeThumbColor: AppThemeSystem.primaryColor,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            _buildSection(
              context,
              'publication_settings'.tr(),
              [
                _buildListTile(
                  context,
                  'default_location'.tr(),
                  Icons.location_on_outlined,
                  onTap: controller.navigateToLocalisationSettings,
                ),
              ],
            ),
            _buildSection(
              context,
              'payment_preferences'.tr(),
              [
                _buildListTile(
                  context,
                  Platform.isIOS
                      ? 'services_ngoma'.tr()
                      : 'ngoma_packages'.tr(),
                  Platform.isIOS ? Icons.star_outline : Icons.card_giftcard,
                  onTap: controller.navigateToPackages,
                ),
                if (!Platform.isIOS)
                  _buildListTile(
                    context,
                    'transaction_history'.tr(),
                    Icons.history,
                    onTap: controller.navigateToTransactionHistory,
                  ),
              ],
            ),
            _buildSection(
              context,
              'security'.tr(),
              [
                _buildListTile(
                  context,
                  'change_password_page.change_password'.tr(),
                  Icons.lock_outline,
                  onTap: controller.navigateToChangePassword,
                ),
                _buildDangerousListTile(
                  context,
                  'change_password_page.delete_account'.tr(),
                  Icons.delete_forever,
                  onTap: controller.showDeleteAccountDialog,
                ),
              ],
            ),
            _buildSection(
              context,
              'help_support'.tr(),
              [
                _buildListTile(
                  context,
                  'help_center'.tr(),
                  Icons.help_outline,
                  onTap: controller.navigateToHelp,
                ),
                _buildListTile(
                  context,
                  'terms_of_use'.tr(),
                  Icons.description_outlined,
                  onTap: controller.navigateToTerms,
                ),
                _buildListTile(
                  context,
                  'privacy_policy'.tr(),
                  Icons.privacy_tip_outlined,
                  onTap: controller.navigateToPrivacy,
                ),
              ],
            ),
            _buildLogoutButton(context),
          ],
        ),
      ),
    );
  }

  Widget _buildSection(
      BuildContext context, String title, List<Widget> children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
            context.horizontalPadding,
            context.sectionSpacing,
            context.horizontalPadding,
            context.elementSpacing / 1.5,
          ),
          child: Text(
            title,
            style: context.h6.copyWith(color: AppThemeSystem.primaryColor),
          ),
        ),
        Container(
          margin: EdgeInsets.symmetric(horizontal: context.horizontalPadding),
          decoration: BoxDecoration(
            color: context.surfaceColor,
            borderRadius: context.borderRadius(BorderRadiusType.medium),
          ),
          child: Column(children: children),
        ),
      ],
    );
  }

  Widget _buildListTile(
    BuildContext context,
    String title,
    IconData icon, {
    Widget? trailing,
    VoidCallback? onTap,
  }) {
    return ListTile(
      leading: Icon(icon, color: context.primaryTextColor),
      title: Text(
        title,
        style: context.body1.copyWith(color: context.primaryTextColor),
      ),
      trailing: trailing ??
          Icon(
            Icons.arrow_forward_ios,
            color: context.primaryTextColor,
            size: 16,
          ),
      onTap: onTap,
    );
  }

  Widget _buildDangerousListTile(
    BuildContext context,
    String title,
    IconData icon, {
    VoidCallback? onTap,
  }) {
    return ListTile(
      leading: Icon(icon, color: AppThemeSystem.errorColor),
      title: Text(
        title,
        style: context.body1.copyWith(
          color: AppThemeSystem.errorColor,
          fontWeight: FontWeight.w500,
        ),
      ),
      trailing: Icon(
        Icons.arrow_forward_ios,
        color: AppThemeSystem.errorColor,
        size: 16,
      ),
      onTap: onTap,
    );
  }

  Widget _buildLogoutButton(BuildContext context) {
    return Padding(
      padding: EdgeInsets.all(context.horizontalPadding),
      child: ElevatedButton(
        onPressed: controller.logout,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppThemeSystem.errorColor,
          foregroundColor: AppThemeSystem.whiteColor,
          shape: RoundedRectangleBorder(
            borderRadius: context.borderRadius(BorderRadiusType.medium),
          ),
          padding: EdgeInsets.symmetric(vertical: context.verticalPadding),
        ),
        child: Text(
          'logout'.tr(),
          style: context.button.copyWith(
            color: AppThemeSystem.whiteColor,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}
