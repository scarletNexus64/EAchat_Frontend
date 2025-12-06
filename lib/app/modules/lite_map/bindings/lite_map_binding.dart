import 'package:get/get.dart';

import '../controllers/lite_map_controller.dart';

class LiteMapBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<LiteMapController>(
      () => LiteMapController(),
    );
  }
}
