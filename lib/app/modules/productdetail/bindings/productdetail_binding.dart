import 'package:get/get.dart';
import 'package:eachat/app/data/provider/product_provider.dart';
import 'package:eachat/app/data/services/ProductByCatService.dart';

import '../controllers/productdetail_controller.dart';

class ProductdetailBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<ProductdetailController>(
      () => ProductdetailController(),
      fenix: true,
    );
    Get.lazyPut<ProductProvider>(() => ProductProvider());
    Get.lazyPut<ProductByCatService>(() => ProductByCatService());
  }
}
