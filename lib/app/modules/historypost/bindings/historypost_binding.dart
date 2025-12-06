import 'package:get/get.dart';

import '../controllers/historypost_controller.dart';

class HistorypostBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<HistorypostController>(
      () => HistorypostController(),
    );
  }
}
