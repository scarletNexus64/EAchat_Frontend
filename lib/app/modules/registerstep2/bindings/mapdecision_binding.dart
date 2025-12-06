import 'package:get/get.dart';
import '../controllers/mapdecision_controller.dart';

class MapdecisionBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<MapdecisionController>(
      () => MapdecisionController(),
    );
  }
}