import 'package:get/get.dart';
import 'package:eachat/app/data/services/user_preference_service.dart';
import '../controllers/map_controller.dart';
import 'package:eachat/app/data/services/category_service.dart';
import 'package:eachat/app/data/provider/category_provider.dart';

class MapBinding extends Bindings {
  @override
  void dependencies() {
    // Ensure CategoryProvider is available
    if (!Get.isRegistered<CategoryProvider>()) {
      Get.lazyPut<CategoryProvider>(() => CategoryProvider());
    }

    // Ensure CategoryService is available
    if (!Get.isRegistered<CategoryService>()) {
      Get.lazyPut<CategoryService>(() => CategoryService());
    }

    // Use lazyPut to create controller only when needed
    Get.lazyPut<NgomaMapController>(() => NgomaMapController());

    Get.lazyPut<UserPreferenceService>(() => UserPreferenceService());
  }
}
