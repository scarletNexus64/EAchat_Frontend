import 'package:get/get.dart' hide Trans;
import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';

class PrivacyController extends GetxController {
  List<Map<String, String>> get privacyData => [
    {
      'title': 'privacy_data_collection'.tr(),
      'content': 'privacy_data_collection_content'.tr()
    },
    {
      'title': 'privacy_data_usage'.tr(),
      'content': 'privacy_data_usage_content'.tr()
    },
    {
      'title': 'privacy_data_protection'.tr(),
      'content': 'privacy_data_protection_content'.tr()
    },
    {
      'title': 'privacy_data_sharing'.tr(),
      'content': 'privacy_data_sharing_content'.tr()
    },
    {
      'title': 'privacy_cookies_tracking'.tr(),
      'content': 'privacy_cookies_tracking_content'.tr()
    },
    {
      'title': 'privacy_your_rights'.tr(),
      'content': 'privacy_your_rights_content'.tr()
    },
    {
      'title': 'privacy_data_retention'.tr(),
      'content': 'privacy_data_retention_content'.tr()
    },
    {
      'title': 'privacy_contact'.tr(),
      'content': 'privacy_contact_content'.tr()
    },
  ];

  final String lastUpdate = '22 Octobre 2025';

  void downloadPrivacyPolicy() {
    Get.snackbar(
      'download'.tr(),
      'download_privacy_policy'.tr(),
      backgroundColor: Colors.green,
      colorText: Colors.white,
      snackPosition: SnackPosition.BOTTOM,
    );
  }
}
