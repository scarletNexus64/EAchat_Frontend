import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../controllers/otp_controller.dart';

class OtpLifecycleService {
  static const String _storageKey = 'otp_state';
  static const String _timestampKey = 'otp_timestamp';
  static const int _maxStateAge = 300000; // 5 minutes
  
  // Clés pour SharedPreferences (persistant)
  static const String _persistentOtpKey = 'persistent_otp_values';
  static const String _persistentPhoneKey = 'persistent_otp_phone';
  static const String _persistentTimestampKey = 'persistent_otp_timestamp';
  
  final GetStorage _storage = GetStorage();
  bool _isActive = true;
  DateTime? _pausedAt;
  
  // Callbacks pour notifier le controller
  Function(List<String>)? onStateRestored;
  Function()? onAppResumed;
  Function()? onAppPaused;
  
  // Sauvegarde l'état des codes OTP (double sauvegarde)
  Future<void> saveOtpState({
    required List<String> otpValues,
    required String phoneNumber,
    Map<String, dynamic>? additionalData,
  }) async {
    try {
      if (!_isActive) return;
      
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final state = {
        'otpValues': otpValues,
        'phoneNumber': phoneNumber,
        'timestamp': timestamp,
        'additionalData': additionalData ?? {},
      };
      
      // 1. Sauvegarde rapide dans GetStorage (mémoire)
      await _storage.write(_storageKey, state);
      
      // 2. Sauvegarde persistante dans SharedPreferences (disque)
      final prefs = await SharedPreferences.getInstance();
      await Future.wait([
        prefs.setStringList(_persistentOtpKey, otpValues),
        prefs.setString(_persistentPhoneKey, phoneNumber),
        prefs.setInt(_persistentTimestampKey, timestamp),
      ]);
      
      debugPrint('💾 OTP state saved (double): ${otpValues.join()} - $timestamp');
    } catch (e) {
      debugPrint('❌ Error saving OTP state: $e');
    }
  }
  
  // Restaure l'état des codes OTP (avec fallback intelligent)
  Future<Map<String, dynamic>?> restoreOtpState() async {
    try {
      // 1. D'abord essayer GetStorage (rapide, récent)
      final savedState = _storage.read(_storageKey);
      if (savedState != null) {
        final timestamp = savedState['timestamp'] as int?;
        if (timestamp != null) {
          final age = DateTime.now().millisecondsSinceEpoch - timestamp;
          if (age <= _maxStateAge) {
            debugPrint('✅ OTP state restored from GetStorage');
            return savedState as Map<String, dynamic>;
          }
        }
      }
      
      // 2. Si échec/expiré, essayer SharedPreferences (persistant)
      final prefs = await SharedPreferences.getInstance();
      final persistentOtpValues = prefs.getStringList(_persistentOtpKey);
      final persistentPhone = prefs.getString(_persistentPhoneKey);
      final persistentTimestamp = prefs.getInt(_persistentTimestampKey);
      
      if (persistentOtpValues != null && 
          persistentPhone != null && 
          persistentTimestamp != null) {
        
        final fallbackState = {
          'otpValues': persistentOtpValues,
          'phoneNumber': persistentPhone,
          'timestamp': persistentTimestamp,
          'additionalData': {},
        };
        
        debugPrint('✅ OTP state restored from SharedPreferences (fallback)');
        return fallbackState;
      }
      
      debugPrint('⚠️ No OTP state found in either storage');
      return null;
      
    } catch (e) {
      debugPrint('❌ Error restoring OTP state: $e');
      return null;
    }
  }
  
  // Efface l'état sauvegardé (des deux sources)
  Future<void> clearOtpState() async {
    try {
      // 1. Nettoyer GetStorage
      await _storage.remove(_storageKey);
      await _storage.remove(_timestampKey);
      
      // 2. Nettoyer SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      await Future.wait([
        prefs.remove(_persistentOtpKey),
        prefs.remove(_persistentPhoneKey),
        prefs.remove(_persistentTimestampKey),
      ]);
      
      debugPrint('🧹 OTP state cleared from all storages');
    } catch (e) {
      debugPrint('❌ Error clearing OTP state: $e');
    }
  }
  
  // Nettoie UNIQUEMENT le storage persistant (après validation OTP)
  Future<void> clearPersistentOtpState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await Future.wait([
        prefs.remove(_persistentOtpKey),
        prefs.remove(_persistentPhoneKey),
        prefs.remove(_persistentTimestampKey),
      ]);
      
      debugPrint('🧹 Persistent OTP state cleared after validation');
    } catch (e) {
      debugPrint('❌ Error clearing persistent OTP state: $e');
    }
  }
  
  // Vérifie si on doit restaurer l'état
  bool shouldRestoreState() {
    if (_pausedAt == null) return false;
    
    final pauseDuration = DateTime.now().difference(_pausedAt!);
    // Restaurer si l'app était en pause moins de 5 minutes
    return pauseDuration.inMinutes < 5;
  }
  
  // Gestion du clipboard pour auto-paste
  Future<String?> checkClipboardForOtp() async {
    try {
      final clipboardData = await Clipboard.getData(Clipboard.kTextPlain);
      final text = clipboardData?.text ?? '';
      
      // Vérifier si le texte ressemble à un OTP (4 chiffres)
      if (RegExp(r'^\d{4}$').hasMatch(text)) {
        debugPrint('📋 Found potential OTP in clipboard: $text');
        return text;
      }
      
      // Chercher un code à 4 chiffres dans le texte
      final match = RegExp(r'\b\d{4}\b').firstMatch(text);
      if (match != null) {
        debugPrint('📋 Extracted OTP from clipboard: ${match.group(0)}');
        return match.group(0);
      }
    } catch (e) {
      debugPrint('❌ Error checking clipboard: $e');
    }
    return null;
  }
  
  // Marqueurs de cycle de vie
  void markPaused() {
    _pausedAt = DateTime.now();
    onAppPaused?.call();
    debugPrint('⏸️ OTP lifecycle: App paused at $_pausedAt');
  }
  
  void markResumed() {
    if (_pausedAt != null) {
      final pauseDuration = DateTime.now().difference(_pausedAt!);
      debugPrint('▶️ OTP lifecycle: App resumed after ${pauseDuration.inSeconds}s');
    }
    _pausedAt = null;
    onAppResumed?.call();
  }
  
  void activate() {
    _isActive = true;
  }
  
  void deactivate() {
    _isActive = false;
    clearOtpState();
  }
}

// Widget pour observer le lifecycle avec WidgetsBindingObserver natif
class OtpLifecycleWidget extends StatefulWidget {
  final Widget child;
  final OtpLifecycleService service;
  
  const OtpLifecycleWidget({
    super.key,
    required this.child,
    required this.service,
  });
  
  @override
  State<OtpLifecycleWidget> createState() => _OtpLifecycleWidgetState();
}

class _OtpLifecycleWidgetState extends State<OtpLifecycleWidget> 
    with WidgetsBindingObserver {
  
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.service.activate();
  }
  
  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.service.deactivate();
    super.dispose();
  }
  
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    debugPrint('🔄 OTP Native Lifecycle: $state');
    
    switch (state) {
      case AppLifecycleState.resumed:
        // L'app est revenue au premier plan
        widget.service.markResumed();
        _handleResume();
        break;
        
      case AppLifecycleState.inactive:
        // L'app est inactive (transition)
        break;
        
      case AppLifecycleState.paused:
        // L'app est en arrière-plan
        widget.service.markPaused();
        _handlePause();
        break;
        
      case AppLifecycleState.detached:
        // L'app va être détruite
        widget.service.deactivate();
        break;
        
      case AppLifecycleState.hidden:
        // L'app est cachée (iOS)
        break;
    }
  }
  
  void _handleResume() async {
    // Attendre un peu pour que l'UI soit prête
    await Future.delayed(const Duration(milliseconds: 300));
    
    // Vérifier le clipboard pour un potentiel OTP
    final clipboardOtp = await widget.service.checkClipboardForOtp();
    if (clipboardOtp != null && mounted) {
      // Notifier le controller si un OTP est trouvé
      if (Get.isRegistered<OtpController>()) {
        final controller = Get.find<OtpController>();
        controller.handleClipboardOtp(clipboardOtp);
      }
    }
    
    // Restaurer l'état si nécessaire
    if (widget.service.shouldRestoreState()) {
      final state = await widget.service.restoreOtpState();
      if (state != null && mounted) {
        final otpValues = (state['otpValues'] as List).cast<String>();
        widget.service.onStateRestored?.call(otpValues);
      }
    }
  }
  
  void _handlePause() {
    // Sauvegarder l'état actuel via le controller
    if (Get.isRegistered<OtpController>()) {
      final controller = Get.find<OtpController>();
      controller.saveCurrentState();
    }
  }
  
  @override
  Widget build(BuildContext context) {
    return widget.child;
  }
}