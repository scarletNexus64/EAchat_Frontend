import 'package:get/get.dart';
import 'package:eachat/app/data/provider/category_provider.dart';
import 'package:eachat/app/data/services/category_service.dart';

import '../controllers/home_controller.dart';

class HomeBinding extends Bindings {
  @override
  void dependencies() {
    // Make HomeController permanent to prevent disposal issues
    Get.put<HomeController>(
      HomeController(),
      permanent: true,
    );
    Get.lazyPut<CategoryProvider>(() => CategoryProvider());
    Get.lazyPut<CategoryService>(
      () => CategoryService(),
      fenix:
          true, // Permet de garder l'instance en vie même après la fermeture de la page
    );
  }
}
