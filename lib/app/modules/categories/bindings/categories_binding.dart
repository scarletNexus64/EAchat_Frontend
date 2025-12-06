import 'package:get/get.dart';
import 'package:eachat/app/data/services/category_service.dart';
import '../controllers/categories_controller.dart';

class CategoriesBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<CategoriesController>(
      () => CategoriesController(),
    );
    Get.lazyPut<CategoryService>(() => CategoryService());
  }
}
