import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:eachat/app/modules/otp/controllers/otp_controller.dart';

class AppLifecycleService extends GetxService with WidgetsBindingObserver {
  static AppLifecycleService get to => Get.find();

  final Rx<AppLifecycleState> _currentState = AppLifecycleState.resumed.obs;
  AppLifecycleState get currentState => _currentState.value;

  final Map<String, dynamic> _savedStates = {};
  final RxBool isInBackground = false.obs;
  final RxBool wasRecentlyInBackground = false.obs;

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    debugPrint('🔄 AppLifecycleService initialized');
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    super.onClose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _currentState.value = state;

    switch (state) {
      case AppLifecycleState.resumed:
        _onAppResumed();
        break;
      case AppLifecycleState.inactive:
        _onAppInactive();
        break;
      case AppLifecycleState.paused:
        _onAppPaused();
        break;
      case AppLifecycleState.detached:
        _onAppDetached();
        break;
      case AppLifecycleState.hidden:
        _onAppHidden();
        break;
    }
  }

  void _onAppResumed() {
    debugPrint('📱 App resumed from background');
    isInBackground.value = false;

    if (wasRecentlyInBackground.value) {
      wasRecentlyInBackground.value = false;
      _restoreAppState();
    }
  }

  void _onAppInactive() {
    debugPrint('📱 App inactive (transitioning)');
  }

  void _onAppPaused() {
    debugPrint('📱 App paused (in background)');
    isInBackground.value = true;
    wasRecentlyInBackground.value = true;
    _saveAppState();
  }

  void _onAppDetached() {
    debugPrint('📱 App detached');
  }

  void _onAppHidden() {
    debugPrint('📱 App hidden');
  }

  void _saveAppState() {
    try {
      final currentRoute = Get.currentRoute;
      _savedStates['lastRoute'] = currentRoute;
      _savedStates['timestamp'] = DateTime.now().millisecondsSinceEpoch;

      if (Get.isRegistered<OtpController>() &&
          Get.currentRoute.contains('otp')) {
        final otpController = Get.find<OtpController>();
        _savedStates['otpValues'] = otpController.digitControllers
            .map((controller) => controller.text)
            .toList();
        _savedStates['phoneNumber'] = otpController.phoneNumber.value;
      }

      debugPrint('💾 App state saved: $_savedStates');
    } catch (e) {
      debugPrint('❌ Error saving app state: $e');
    }
  }

  void _restoreAppState() {
    try {
      if (_savedStates.isEmpty) return;

      final savedTimestamp = _savedStates['timestamp'] as int?;
      if (savedTimestamp != null) {
        final timeDiff = DateTime.now().millisecondsSinceEpoch - savedTimestamp;
        if (timeDiff > 300000) {
          debugPrint('⏰ Saved state expired (> 5 minutes)');
          _savedStates.clear();
          return;
        }
      }

      if (Get.currentRoute.contains('otp') &&
          _savedStates.containsKey('otpValues')) {
        _restoreOtpState();
      }

      debugPrint('✅ App state restored');
    } catch (e) {
      debugPrint('❌ Error restoring app state: $e');
    }
  }

  void _restoreOtpState() {
    if (!Get.isRegistered<OtpController>()) return;

    final otpController = Get.find<OtpController>();
    final savedOtpValues = _savedStates['otpValues'] as List<dynamic>?;
    final savedPhoneNumber = _savedStates['phoneNumber'] as String?;

    if (savedOtpValues != null && savedOtpValues.length == 4) {
      for (int i = 0; i < 4; i++) {
        otpController.digitControllers[i].text = savedOtpValues[i].toString();
      }
    }

    if (savedPhoneNumber != null) {
      otpController.phoneNumber.value = savedPhoneNumber;
    }

    debugPrint('📱 OTP state restored');
  }

  void saveState(String key, dynamic value) {
    _savedStates[key] = value;
  }

  T? getState<T>(String key) {
    return _savedStates[key] as T?;
  }

  void clearState() {
    _savedStates.clear();
  }

  bool get hasRecentlySwitchedApps {
    final timestamp = _savedStates['timestamp'] as int?;
    if (timestamp == null) return false;

    final timeDiff = DateTime.now().millisecondsSinceEpoch - timestamp;
    return timeDiff < 30000;
  }
}
