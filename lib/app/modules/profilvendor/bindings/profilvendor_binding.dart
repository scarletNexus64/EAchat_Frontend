// profilvendor_binding.dart
import 'package:get/get.dart';
import 'package:eachat/app/data/provider/profile_payment_provider.dart';
import 'package:eachat/app/data/services/profile_payment_service.dart';
import 'package:eachat/app/data/services/product_audience_service.dart';
import '../controllers/profilvendor_controller.dart';

class ProfilvendorBinding extends Bindings {
  @override
  void dependencies() {
    // Register provider
    Get.put<ProfilePaymentProvider>(ProfilePaymentProvider(), permanent: true);

    // Register services
    Get.put<ProfilePaymentService>(ProfilePaymentService(), permanent: true);
    Get.put<ProductAudienceService>(ProductAudienceService(), permanent: true);

    // Register controller
    Get.put<ProfilvendorController>(ProfilvendorController());
  }
}
