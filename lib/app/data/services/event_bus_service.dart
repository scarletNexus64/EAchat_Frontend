import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

class EventBusService extends GetxService {
  final _categoriesUpdated = RxBool(false);
  
  final _categoryRemoved = Rx<int?>(null);
  
  Stream<bool> get onCategoriesUpdated => _categoriesUpdated.stream;
  Stream<int?> get onCategoryRemoved => _categoryRemoved.stream;
  
  void emitCategoriesUpdated() {
    if (kDebugMode) {
      print('🔔 EventBus: Émission événement categoriesUpdated');
    }
    _categoriesUpdated.value = !_categoriesUpdated.value;
  }
  
  void emitCategoryRemoved(int categoryId) {
    if (kDebugMode) {
      print('🔔 EventBus: Émission événement categoryRemoved id=$categoryId');
    }
    _categoryRemoved.value = categoryId;
  }
  
  @override
  void onInit() {
    super.onInit();
    if (kDebugMode) {
      print('✅ EventBusService initialisé');
    }
  }
}