import 'package:get/get.dart';

import '../controllers/localisationsettings_controller.dart';

class LocalisationsettingsBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<LocalisationsettingsController>(
      () => LocalisationsettingsController(),
    );
  }
}
