import 'package:get/get.dart';
import 'package:eachat/app/data/provider/category_provider.dart';
import 'package:eachat/app/data/services/apple_unified_service.dart';
import '../controllers/apple_registration_controller.dart';

class AppleRegistrationBinding extends Bindings {
  @override
  void dependencies() {
    // Enregistrer le service unifié Apple
    if (!Get.isRegistered<AppleUnifiedService>()) {
      Get.put(AppleUnifiedService(), permanent: true);
    }

    // Enregistrer le provider de catégories
    if (!Get.isRegistered<CategoryProvider>()) {
      Get.put(CategoryProvider());
    }

    // Enregistrer le contrôleur
    Get.lazyPut<AppleRegistrationController>(
      () => AppleRegistrationController(),
    );
  }
}
