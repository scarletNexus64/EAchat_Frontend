import 'package:get/get.dart';

import '../controllers/importcni_controller.dart';

class ImportcniBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<ImportcniController>(
      () => ImportcniController(),
    );
  }
}
