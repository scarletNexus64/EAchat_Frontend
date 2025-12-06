import 'package:flutter/material.dart';
import 'package:get/get.dart';

class DevicesconnectedController extends GetxController {
  final RxList<Map<String, dynamic>> devices = <Map<String, dynamic>>[].obs;
  final isLoading = true.obs;
  final isRevoking = false.obs;

  @override
  void onInit() {
    super.onInit();
    loadDevices();
  }

  Future<void> loadDevices() async {
    try {
      isLoading.value = true;
      
      // Simuler le chargement des appareils
      await Future.delayed(const Duration(seconds: 1));
      
      devices.value = [
        {
          'id': 1,
          'device_name': 'iPhone 14 Pro',
          'device_model': 'iPhone14,3',
          'device_brand': 'Apple',
          'platform': 'ios',
          'os_version': 'iOS 17.1',
          'app_version': '1.0.0',
          'last_active': DateTime.now().subtract(const Duration(minutes: 5)).toString(),
          'isCurrent': true,
        },
        {
          'id': 2,
          'device_name': 'Samsung Galaxy S23',
          'device_model': 'SM-S911B',
          'device_brand': 'Samsung',
          'platform': 'android',
          'os_version': 'Android 14',
          'app_version': '1.0.0',
          'last_active': DateTime.now().subtract(const Duration(hours: 2)).toString(),
          'isCurrent': false,
        },
      ];
    } catch (e) {
      Get.snackbar(
        'Erreur',
        'Impossible de charger les appareils: ${e.toString()}',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> revokeAccess(int deviceId) async {
    try {
      isRevoking.value = true;
      
      // Simuler la révocation
      await Future.delayed(const Duration(seconds: 1));
      
      devices.removeWhere((device) => device['id'] == deviceId);
      Get.snackbar(
        'Succès',
        'Appareil déconnecté avec succès',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.green,
        colorText: Colors.white,
      );
    } catch (e) {
      Get.snackbar(
        'Erreur',
        'Impossible de déconnecter l\'appareil: ${e.toString()}',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    } finally {
      isRevoking.value = false;
    }
  }

  String getLastActiveText(String lastActive) {
    final lastActiveDate = DateTime.parse(lastActive);
    final now = DateTime.now();
    final difference = now.difference(lastActiveDate);

    if (difference.inMinutes < 60) {
      return 'Il y a ${difference.inMinutes} minutes';
    } else if (difference.inHours < 24) {
      return 'Il y a ${difference.inHours} heures';
    } else {
      return 'Il y a ${difference.inDays} jours';
    }
  }

  IconData getPlatformIcon(String platform) {
    switch (platform) {
      case 'android':
        return Icons.phone_android;
      case 'ios':
        return Icons.phone_iphone;
      case 'web':
        return Icons.web;
      default:
        return Icons.device_unknown;
    }
  }
}