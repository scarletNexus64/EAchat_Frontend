import 'package:get/get.dart';

import '../controllers/reset_otp_controller.dart';

class ResetOtpBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<ResetOtpController>(() => ResetOtpController());
  }
}