import 'package:get/get.dart';

import '../controllers/registerstep1_controller.dart';

class Registerstep1Binding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<Registerstep1Controller>(
      () => Registerstep1Controller(),
    );
  }
}
