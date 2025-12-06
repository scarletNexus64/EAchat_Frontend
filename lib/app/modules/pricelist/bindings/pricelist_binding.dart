import 'package:get/get.dart';
import 'package:eachat/app/data/provider/package_provider.dart';
import 'package:eachat/app/data/services/package_service.dart';
import 'package:eachat/app/modules/package/controllers/package_controller.dart';

import '../controllers/pricelist_controller.dart';

class PricelistBinding extends Bindings {
  @override
  void dependencies() {
    // Register provider and service if not already registered
    if (!Get.isRegistered<PackageProvider>()) {
      Get.lazyPut<PackageProvider>(() => PackageProvider());
    }

    if (!Get.isRegistered<PackageService>()) {
      Get.lazyPut<PackageService>(() => PackageService());
    }

    if (!Get.isRegistered<PackageController>()) {
      Get.lazyPut<PackageController>(() => PackageController());
    }

    Get.lazyPut<PricelistController>(
      () => PricelistController(),
    );
  }
}
