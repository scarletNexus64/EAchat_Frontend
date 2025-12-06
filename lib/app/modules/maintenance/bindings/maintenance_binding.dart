// Fichier: app/modules/maintenance/bindings/maintenance_binding.dart

import 'package:get/get.dart';
import 'package:eachat/app/data/services/maintenance_service.dart';
import '../controllers/maintenance_controller.dart';

class MaintenanceBinding extends Bindings {
  @override
  void dependencies() {
    // S'assurer que le service est disponible
    if (!Get.isRegistered<MaintenanceService>()) {
      Get.put(MaintenanceService(), permanent: true);
    }

    // Instancier le controller
    Get.lazyPut<MaintenanceController>(
      () => MaintenanceController(),
    );
  }
}
