import 'package:get/get.dart' hide Trans;
import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'dart:io';

class TermsController extends GetxController {
  List<Map<String, String>> get termsData => [
        {
          'title': 'terms_introduction'.tr(),
          'content': 'terms_introduction_content'.tr()
        },
        {
          'title': 'terms_service_usage'.tr(),
          'content': 'terms_service_usage_content'.tr()
        },
        {
          'title': 'terms_user_account'.tr(),
          'content': 'terms_user_account_content'.tr()
        },
        {
          'title': 'terms_content_ip'.tr(),
          'content': 'terms_content_ip_content'.tr()
        },
        if (Platform.isIOS)
          {
            'title': 'terms_free_coupons_system'.tr(),
            'content': 'terms_free_coupons_content'.tr()
          }
        else
          {
            'title': 'terms_payments_subscriptions'.tr(),
            'content': 'terms_payments_subscriptions_content'.tr()
          },
        {
          'title': 'terms_data_protection'.tr(),
          'content': 'terms_data_protection_content'.tr()
        },
        {
          'title': 'terms_termination'.tr(),
          'content': 'terms_termination_content'.tr()
        },
        {
          'title': 'terms_modifications'.tr(),
          'content': 'terms_modifications_content'.tr()
        },
      ];

  // Dernière mise à jour des conditions
  final String lastUpdate = '22 Octobre 2025';

  void downloadTerms() {
    Get.snackbar(
      'download'.tr(),
      'download_terms'.tr(),
      backgroundColor: Colors.green,
      colorText: Colors.white,
      snackPosition: SnackPosition.BOTTOM,
    );
  }
}
