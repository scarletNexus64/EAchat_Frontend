import 'package:get/get.dart';

import '../controllers/souscribtion_controller.dart';

class SouscribtionBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<SouscribtionController>(
      () => SouscribtionController(),
    );
  }
}
