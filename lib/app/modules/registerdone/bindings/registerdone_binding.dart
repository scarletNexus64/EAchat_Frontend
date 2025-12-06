import 'package:get/get.dart';
import 'package:eachat/app/data/provider/location_provider.dart';
import 'package:eachat/app/data/services/location_service.dart';
import 'package:eachat/app/data/storage/temp_storage_service.dart';
// import 'package:eachat/app/modules/devicesconnected/controllers/devicesconnected_controller.dart';
import '../controllers/registerdone_controller.dart';

class RegisterdoneBinding extends Bindings {
  @override
  void dependencies() {
    // 1. D'abord le provider
    Get.lazyPut<LocationProvider>(
      () => LocationProvider(),
      fenix: true,
    );

    // 2. Puis storage service
    Get.lazyPut<TempStorageService>(
      () => TempStorageService(),
      fenix: true,
    );

    // 3. Puis location service qui dépend du provider
    Get.lazyPut<LocationService>(
      () => LocationService(),
      fenix: true,
    );

    // 4. Enfin le controller qui dépend des services
    Get.lazyPut<RegisterdoneController>(
      () => RegisterdoneController(),
    );

    // Get.lazyPut<DevicesconnectedController>(
    //   () => DevicesconnectedController(),
    // );
  }
}
