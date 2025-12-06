// lib/app/modules/otp/bindings/otp_binding.dart
import 'package:get/get.dart';
import 'package:eachat/app/data/provider/otp_provider.dart';
import 'package:eachat/app/data/storage/temp_storage_service.dart';
import '../controllers/otp_controller.dart';
import '../../../data/services/otp_service.dart';

class OtpBinding extends Bindings {
  @override
  void dependencies() {
    if (!Get.isRegistered<OtpProvider>()) {
      Get.lazyPut<OtpProvider>(
        () => OtpProvider(),
        fenix: true,
      );
    }

    if (!Get.isRegistered<OtpService>()) {
      Get.lazyPut<OtpService>(
        () => OtpService(),
        fenix: true,
      );
    }

    if (!Get.isRegistered<TempStorageService>()) {
      Get.lazyPut<TempStorageService>(
        () => TempStorageService(),
        fenix: true,
      );
    }

    // Controller
    Get.lazyPut<OtpController>(
      () => OtpController(),
    );
  }
}
