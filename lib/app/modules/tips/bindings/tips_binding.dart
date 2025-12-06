import 'package:get/get.dart';
import 'package:eachat/app/data/storage/temp_storage_service.dart';

import '../controllers/tips_controller.dart';

class TipsBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<TipsController>(
      () => TipsController(),
    );
    Get.put(TempStorageService());
  }
}
