// lib/app/modules/image_search/bindings/image_search_binding.dart

import 'package:get/get.dart';
import 'package:eachat/app/data/services/image_search_service.dart';
import 'package:eachat/app/modules/image_search/controllers/image_search_controller.dart';

class ImageSearchBinding extends Bindings {
  @override
  void dependencies() {
    // Si le service n'est pas déjà enregistré, enregistrez-le
    if (!Get.isRegistered<ImageSearchService>()) {
      Get.put<ImageSearchService>(ImageSearchService());
    }

    // Enregistrer le contrôleur
    Get.lazyPut<ImageSearchController>(
      () => ImageSearchController(),
    );
  }
}
