import 'package:get/get.dart';

class CachesettingsController extends GetxController {
  final imageCacheSize = '0 MB'.obs;
  final apiCacheSize = '0 MB'.obs;
  final userDataCacheSize = '0 MB'.obs;
  final totalCacheSize = '0 MB'.obs;
  final isClearing = false.obs;

  @override
  void onInit() {
    super.onInit();
    _calculateCacheSizes();
  }

  void _calculateCacheSizes() {
    // Simuler le calcul des tailles de cache
    imageCacheSize.value = '12.5 MB';
    apiCacheSize.value = '3.2 MB';
    userDataCacheSize.value = '1.8 MB';
    totalCacheSize.value = '17.5 MB';
  }

  void clearImageCache() {
    // Simuler le nettoyage du cache des images
    imageCacheSize.value = '0 MB';
    _updateTotalCacheSize();
    Get.snackbar('Success', 'Image cache cleared');
  }

  void clearApiCache() {
    // Simuler le nettoyage du cache API
    apiCacheSize.value = '0 MB';
    _updateTotalCacheSize();
    Get.snackbar('Success', 'API cache cleared');
  }

  Future<void> clearAllCache() async {
    isClearing.value = true;
    
    // Simuler le nettoyage
    await Future.delayed(const Duration(seconds: 2));
    
    imageCacheSize.value = '0 MB';
    apiCacheSize.value = '0 MB';
    userDataCacheSize.value = '0 MB';
    totalCacheSize.value = '0 MB';
    
    isClearing.value = false;
    Get.snackbar('Success', 'All cache cleared');
  }

  void _updateTotalCacheSize() {
    // Recalculer la taille totale
    totalCacheSize.value = '${double.parse(imageCacheSize.value.split(' ')[0]) + 
                                double.parse(apiCacheSize.value.split(' ')[0]) + 
                                double.parse(userDataCacheSize.value.split(' ')[0])} MB';
  }
}
