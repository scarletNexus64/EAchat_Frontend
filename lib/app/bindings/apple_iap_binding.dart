import 'package:get/get.dart';
import 'package:eachat/app/data/provider/api_provider.dart';
import 'package:eachat/app/data/services/apple_iap_service.dart';
import 'package:eachat/app/data/services/apple_iap_api_service.dart';
import 'dart:io';

class AppleIAPBinding extends Bindings {
  @override
  void dependencies() {
    // Initialize ApiProvider first (if not already initialized)
    if (!Get.isRegistered<ApiProvider>()) {
      Get.put(ApiProvider());
    }

    // Initialize Payment with Apple Wallet_ID
    if (Platform.isIOS) {
      Get.lazyPut<AppleIAPApiService>(() => AppleIAPApiService());
      Get.lazyPut<AppleIAPService>(() => AppleIAPService());
    }
  }
}
