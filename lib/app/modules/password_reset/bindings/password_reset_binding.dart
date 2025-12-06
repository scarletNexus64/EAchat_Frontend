import 'package:get/get.dart';
import 'package:eachat/app/data/provider/password_reset_provider.dart';
import 'package:eachat/app/data/services/password_reset_service.dart';

import '../controllers/password_reset_controller.dart';

class PasswordResetBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<PasswordResetProvider>(() => PasswordResetProvider());
    Get.lazyPut<PasswordResetService>(() => PasswordResetService());
    Get.lazyPut<PasswordResetController>(() => PasswordResetController());
  }
}
