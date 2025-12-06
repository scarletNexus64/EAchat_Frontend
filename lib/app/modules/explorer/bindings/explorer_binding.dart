import 'package:get/get.dart';
import 'package:eachat/app/data/provider/product_provider.dart';
import 'package:eachat/app/data/provider/category_provider.dart';
import 'package:eachat/app/data/services/user_preference_service.dart';

import '../controllers/explorer_controller.dart';

class ExplorerBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<ExplorerController>(
      () => ExplorerController(),
    );
    Get.lazyPut<ProductProvider>(() => ProductProvider());
    Get.lazyPut<CategoryProvider>(() => CategoryProvider());
    Get.lazyPut<UserPreferenceService>(() => UserPreferenceService());
  }
}
