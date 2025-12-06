import 'package:get/get.dart';
import 'package:eachat/app/data/provider/product_provider.dart';

import '../controllers/wishlist_controller.dart';

class WishlistBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<WishlistController>(
      () => WishlistController(),
    );
    Get.lazyPut<ProductProvider>(() => ProductProvider());
  }
}
