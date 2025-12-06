import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import '../../../data/core/utils.dart';

class OfflineController extends GetxController {
  final RxBool isChecking = false.obs;
  
  Future<void> checkConnection() async {
    isChecking.value = true;
    
    try {
      // Attendre un peu pour montrer le chargement
      await Future.delayed(const Duration(seconds: 1));
      
      final isConnected = await ConnectivityUtils.isInternetAvailable();
      
      if (!isConnected) {
        Get.snackbar(
          Get.context!.tr('offline_title'),
          Get.context!.tr('offline_message'),
          snackPosition: SnackPosition.BOTTOM,
          duration: const Duration(seconds: 2),
        );
      }
      // Si connecté, le ConnectivityService s'occupe de la mise à jour automatique
    } finally {
      isChecking.value = false;
    }
  }
}