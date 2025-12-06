import 'package:get/get.dart';
import 'package:eachat/app/data/storage/temp_storage_service.dart';
import '../controllers/welcome_controller.dart';

class WelcomeBinding extends Bindings {
  @override
  void dependencies() {
    Get.put(WelcomeController());
    Get.put(TempStorageService());
  }
}
