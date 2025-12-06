import 'package:get/get.dart';
import 'package:eachat/app/data/provider/product_provider.dart';

import '../controllers/post_controller.dart';

class PostBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<PostController>(
      () => PostController(),
    );
    Get.lazyPut<ProductProvider>(() => ProductProvider());
  }
}
