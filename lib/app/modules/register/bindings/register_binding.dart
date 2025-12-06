import 'package:get/get.dart';
import 'package:eachat/app/data/provider/otp_provider.dart';
import 'package:eachat/app/data/provider/auth_provider.dart';
import 'package:eachat/app/data/storage/temp_storage_service.dart';
// import 'package:eachat/app/modules/devicesconnected/controllers/devicesconnected_controller.dart';
import '../controllers/register_controller.dart';
import '../../../data/services/otp_service.dart';

class RegisterBinding extends Bindings {
  @override
  void dependencies() {
    // Providers
    Get.lazyPut<AuthProvider>(
      () => AuthProvider(),
      fenix: true, // Garde l'instance en vie
    );

    Get.lazyPut<OtpProvider>(
      () => OtpProvider(),
      fenix: true,
    );

    // Services
    Get.lazyPut<OtpService>(
      () => OtpService(),
      fenix: true,
    );

    Get.lazyPut<TempStorageService>(
      () => TempStorageService(),
      fenix: true,
    );

    // Get.lazyPut<DevicesconnectedController>(
    //   () => DevicesconnectedController(),
    // );

    // Controller
    Get.lazyPut<RegisterController>(
      () => RegisterController(),
    );
  }
}
