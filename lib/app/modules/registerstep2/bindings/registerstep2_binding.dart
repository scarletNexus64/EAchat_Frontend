import 'package:get/get.dart';
import 'package:eachat/app/data/provider/location_provider.dart';
import 'package:eachat/app/data/provider/auth_provider.dart';
import 'package:eachat/app/data/services/location_service.dart';
import 'package:eachat/app/data/services/auth_service.dart';
import '../controllers/registerstep2_controller.dart';

class Registerstep2Binding extends Bindings {
  @override
  void dependencies() {
    // Providers
    Get.lazyPut<LocationProvider>(
      () => LocationProvider(),
      fenix: true,
    );

    // Services
    Get.lazyPut<LocationService>(
      () => LocationService(),
      fenix: true,
    );

    Get.lazyPut<AuthProvider>(
      () => AuthProvider(),
      fenix: true,
    );

    Get.lazyPut<AuthService>(
      () => AuthService(),
      fenix: true,
    );

    // Controller
    Get.lazyPut<Registerstep2Controller>(
      () => Registerstep2Controller(),
    );
  }
}
