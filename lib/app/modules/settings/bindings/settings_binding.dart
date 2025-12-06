import 'package:get/get.dart';
import 'package:eachat/app/modules/package/controllers/package_controller.dart';

import '../controllers/settings_controller.dart';

class SettingsBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<SettingsController>(
      () => SettingsController(),
    );
    Get.lazyPut<PackageController>(
      () => PackageController(),
    );
  }
}
