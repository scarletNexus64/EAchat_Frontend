import 'package:get/get.dart';

import '../controllers/premium_product_controller.dart';

class PremiumProductBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<PremiumProductController>(
      () => PremiumProductController(),
    );
  }
}
