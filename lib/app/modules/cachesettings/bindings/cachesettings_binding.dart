import 'package:get/get.dart';

import '../controllers/cachesettings_controller.dart';

class CachesettingsBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<CachesettingsController>(
      () => CachesettingsController(),
    );
  }
}
