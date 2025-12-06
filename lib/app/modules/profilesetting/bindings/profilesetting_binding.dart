import 'package:get/get.dart';
import 'package:eachat/app/data/provider/profile_setting_provider.dart';
import 'package:eachat/app/data/services/profile_setting_service.dart';

import '../controllers/profilesetting_controller.dart';

class ProfilesettingBinding extends Bindings {
  @override
  void dependencies() {
    // Enregistrer le provider et le service
    if (!Get.isRegistered<ProfileSettingProvider>()) {
      Get.put(ProfileSettingProvider(), permanent: true);
    }

    if (!Get.isRegistered<ProfileSettingService>()) {
      Get.put(ProfileSettingService(), permanent: true);
    }

    // Enregistrer le controller
    Get.lazyPut<ProfilesettingController>(
      () => ProfilesettingController(),
    );
  }
}
