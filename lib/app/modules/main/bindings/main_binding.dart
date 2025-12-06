import 'package:get/get.dart';
import 'package:eachat/app/data/services/event_bus_service.dart';
import 'package:eachat/app/data/services/cart_service.dart';
import 'package:eachat/app/modules/explorer/controllers/explorer_controller.dart';
import 'package:eachat/app/modules/index/controllers/home_controller.dart';
import 'package:eachat/app/modules/map/controllers/map_controller.dart';
import 'package:eachat/app/modules/profile/controllers/profile_controller.dart';
import 'package:eachat/app/modules/cart/controllers/cart_controller.dart';

import '../controllers/main_controller.dart';

class MainBinding extends Bindings {
  @override
  void dependencies() {
    Get.put(EventBusService(), permanent: true);
    Get.put(CartService(), permanent: true);
    Get.put(HomeController());
    Get.put(MainController());
    Get.put(ExplorerController());
    Get.put(NgomaMapController());
    Get.put(ProfileController());
    Get.put(CartController());
  }
}
