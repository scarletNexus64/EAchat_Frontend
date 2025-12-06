import 'package:get/get.dart';

import '../controllers/paymentmodesettings_controller.dart';

class PaymentmodesettingsBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<PaymentmodesettingsController>(
      () => PaymentmodesettingsController(),
    );
  }
}
