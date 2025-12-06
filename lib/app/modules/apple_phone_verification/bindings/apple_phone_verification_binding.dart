import 'package:get/get.dart';

import '../controllers/apple_phone_verification_controller.dart';

class ApplePhoneVerificationBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<ApplePhoneVerificationController>(
      () => ApplePhoneVerificationController(),
    );
  }
}