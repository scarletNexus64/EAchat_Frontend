import 'package:get/get.dart';
import 'package:eachat/app/data/provider/category_provider.dart';
import 'package:eachat/app/data/services/user_preference_service.dart';

import '../controllers/tag_controller.dart';

class TagBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<TagController>(
      () => TagController(),
    );
    Get.lazyPut<CategoryProvider>(() => CategoryProvider());
    Get.lazyPut<UserPreferenceService>(() => UserPreferenceService());
  }
}
