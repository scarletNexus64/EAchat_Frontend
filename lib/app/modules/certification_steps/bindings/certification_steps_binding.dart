import 'package:get/get.dart';
import '../controllers/certification_steps_controller.dart';

class CertificationStepsBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<CertificationStepsController>(
      () => CertificationStepsController(),
    );
  }
}