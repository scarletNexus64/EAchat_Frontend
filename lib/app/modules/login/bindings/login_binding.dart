import 'package:get/get.dart';
import 'package:eachat/app/data/provider/auth_provider.dart';
import 'package:eachat/app/data/services/auth_service.dart';
import 'package:eachat/app/modules/main/controllers/main_controller.dart';

import '../controllers/login_controller.dart';

class LoginBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<LoginController>(() => LoginController());
    Get.lazyPut<AuthProvider>(() => AuthProvider());
    Get.lazyPut<AuthService>(() => AuthService());

    // Get.lazyPut<DevicesconnectedController>(
    //   () => DevicesconnectedController(),
    // );

    Get.put(MainController());
  }
}
