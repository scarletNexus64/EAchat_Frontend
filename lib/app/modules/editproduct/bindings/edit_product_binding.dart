import 'package:get/get.dart';
import 'package:eachat/app/modules/editproduct/controllers/edit_product_controller.dart';

class EditProductBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<EditProductController>(
      () => EditProductController(),
    );
  }
}
