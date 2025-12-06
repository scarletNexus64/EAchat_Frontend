import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../controllers/profilesetting_controller.dart';

class ProfileSettingLifecycleService {
  static const String _storageKey = 'profile_setting_state';
  static const String _timestampKey = 'profile_setting_timestamp';
  static const int _maxStateAge = 600000; // 10 minutes
  
  // Clés pour SharedPreferences (persistant)
  static const String _persistentEmailOtpKey = 'persistent_email_otp';
  static const String _persistentMobileOtpKey = 'persistent_mobile_otp';
  static const String _persistentEmailKey = 'persistent_profile_email';
  static const String _persistentMobileKey = 'persistent_profile_mobile';
  static const String _persistentTimestampKey = 'persistent_profile_timestamp';
  
  // Clés pour les besoins de vérification persistants
  static const String _persistentEmailVerificationKey = 'persistent_email_verification_needed';
  static const String _persistentPhoneVerificationKey = 'persistent_phone_verification_needed';
  
  final GetStorage _storage = GetStorage();
  bool _isActive = true;
  DateTime? _pausedAt;
  
  // Callbacks pour notifier le controller
  Function(Map<String, dynamic>)? onStateRestored;
  Function()? onAppResumed;
  Function()? onAppPaused;
  
  // Sauvegarde l'état des codes de vérification (double sauvegarde)
  Future<void> saveVerificationState({
    required String emailOtp,
    required String mobileOtp,
    required String email,
    required String mobile,
    Map<String, dynamic>? additionalData,
  }) async {
    try {
      if (!_isActive) return;
      
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final state = {
        'emailOtp': emailOtp,
        'mobileOtp': mobileOtp,
        'email': email,
        'mobile': mobile,
        'timestamp': timestamp,
        'additionalData': additionalData ?? {},
      };
      
      // 1. Sauvegarde rapide dans GetStorage (mémoire)
      await _storage.write(_storageKey, state);
      
      // 2. Sauvegarde persistante dans SharedPreferences (disque)
      final prefs = await SharedPreferences.getInstance();
      await Future.wait([
        prefs.setString(_persistentEmailOtpKey, emailOtp),
        prefs.setString(_persistentMobileOtpKey, mobileOtp),
        prefs.setString(_persistentEmailKey, email),
        prefs.setString(_persistentMobileKey, mobile),
        prefs.setInt(_persistentTimestampKey, timestamp),
      ]);
      
      debugPrint('💾 Profile verification state saved (double): Email OTP: $emailOtp, Mobile OTP: $mobileOtp - $timestamp');
    } catch (e) {
      debugPrint('❌ Error saving profile verification state: $e');
    }
  }
  
  // Restaure l'état des codes de vérification (avec fallback intelligent)
  Future<Map<String, dynamic>?> restoreVerificationState() async {
    try {
      // 1. D'abord essayer GetStorage (rapide, récent)
      final savedState = _storage.read(_storageKey);
      if (savedState != null) {
        final timestamp = savedState['timestamp'] as int?;
        if (timestamp != null) {
          final age = DateTime.now().millisecondsSinceEpoch - timestamp;
          if (age <= _maxStateAge) {
            debugPrint('✅ Profile verification state restored from GetStorage');
            return savedState as Map<String, dynamic>;
          }
        }
      }
      
      // 2. Si échec/expiré, essayer SharedPreferences (persistant)
      final prefs = await SharedPreferences.getInstance();
      final persistentEmailOtp = prefs.getString(_persistentEmailOtpKey);
      final persistentMobileOtp = prefs.getString(_persistentMobileOtpKey);
      final persistentEmail = prefs.getString(_persistentEmailKey);
      final persistentMobile = prefs.getString(_persistentMobileKey);
      final persistentTimestamp = prefs.getInt(_persistentTimestampKey);
      
      if (persistentEmailOtp != null && 
          persistentMobileOtp != null && 
          persistentEmail != null && 
          persistentMobile != null &&
          persistentTimestamp != null) {
        
        final fallbackState = {
          'emailOtp': persistentEmailOtp,
          'mobileOtp': persistentMobileOtp,
          'email': persistentEmail,
          'mobile': persistentMobile,
          'timestamp': persistentTimestamp,
          'additionalData': {},
        };
        
        debugPrint('✅ Profile verification state restored from SharedPreferences (fallback)');
        return fallbackState;
      }
      
      debugPrint('⚠️ No profile verification state found in either storage');
      return null;
      
    } catch (e) {
      debugPrint('❌ Error restoring profile verification state: $e');
      return null;
    }
  }
  
  // Efface l'état sauvegardé (des deux sources)
  Future<void> clearVerificationState() async {
    try {
      // 1. Nettoyer GetStorage
      await _storage.remove(_storageKey);
      await _storage.remove(_timestampKey);
      
      // 2. Nettoyer SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      await Future.wait([
        prefs.remove(_persistentEmailOtpKey),
        prefs.remove(_persistentMobileOtpKey),
        prefs.remove(_persistentEmailKey),
        prefs.remove(_persistentMobileKey),
        prefs.remove(_persistentTimestampKey),
      ]);
      
      debugPrint('🧹 Profile verification state cleared from all storages');
    } catch (e) {
      debugPrint('❌ Error clearing profile verification state: $e');
    }
  }
  
  // Nettoie UNIQUEMENT le storage persistant (après validation)
  Future<void> clearPersistentVerificationState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await Future.wait([
        prefs.remove(_persistentEmailOtpKey),
        prefs.remove(_persistentMobileOtpKey),
        prefs.remove(_persistentEmailKey),
        prefs.remove(_persistentMobileKey),
        prefs.remove(_persistentTimestampKey),
      ]);
      
      debugPrint('🧹 Persistent profile verification state cleared after validation');
    } catch (e) {
      debugPrint('❌ Error clearing persistent profile verification state: $e');
    }
  }
  
  // Vérifie si on doit restaurer l'état
  bool shouldRestoreState() {
    if (_pausedAt == null) return false;
    
    final pauseDuration = DateTime.now().difference(_pausedAt!);
    // Restaurer si l'app était en pause moins de 10 minutes
    return pauseDuration.inMinutes < 10;
  }
  
  // Gestion du clipboard pour auto-paste des codes de vérification
  Future<String?> checkClipboardForVerificationCode({int codeLength = 6}) async {
    try {
      final clipboardData = await Clipboard.getData(Clipboard.kTextPlain);
      final text = clipboardData?.text ?? '';
      
      // Vérifier si le texte ressemble à un code de vérification
      final regex = RegExp(r'^\d{' + codeLength.toString() + r'}$');
      if (regex.hasMatch(text)) {
        debugPrint('📋 Found potential verification code in clipboard: $text');
        return text;
      }
      
      // Chercher un code dans le texte
      final match = RegExp(r'\b\d{' + codeLength.toString() + r'}\b').firstMatch(text);
      if (match != null) {
        debugPrint('📋 Extracted verification code from clipboard: ${match.group(0)}');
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
    debugPrint('⏸️ ProfileSetting lifecycle: App paused at $_pausedAt');
  }
  
  void markResumed() {
    if (_pausedAt != null) {
      final pauseDuration = DateTime.now().difference(_pausedAt!);
      debugPrint('▶️ ProfileSetting lifecycle: App resumed after ${pauseDuration.inSeconds}s');
    }
    _pausedAt = null;
    onAppResumed?.call();
  }
  
  void activate() {
    _isActive = true;
  }
  
  void deactivate() {
    _isActive = false;
    clearVerificationState();
  }
  
  // Sauvegarde uniquement l'état de vérification persistant (après update du profil)
  Future<void> saveVerificationNeeds({
    required bool emailVerificationNeeded,
    required bool phoneVerificationNeeded,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await Future.wait([
        prefs.setBool(_persistentEmailVerificationKey, emailVerificationNeeded),
        prefs.setBool(_persistentPhoneVerificationKey, phoneVerificationNeeded),
        prefs.setInt(_persistentTimestampKey, DateTime.now().millisecondsSinceEpoch),
      ]);
      
      debugPrint('💾 Verification needs saved: email=$emailVerificationNeeded, phone=$phoneVerificationNeeded');
    } catch (e) {
      debugPrint('❌ Error saving verification needs: $e');
    }
  }
  
  // Récupère l'état de vérification persistant
  Future<Map<String, bool>> getVerificationNeeds() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return {
        'emailVerificationNeeded': prefs.getBool(_persistentEmailVerificationKey) ?? false,
        'phoneVerificationNeeded': prefs.getBool(_persistentPhoneVerificationKey) ?? false,
      };
    } catch (e) {
      debugPrint('❌ Error getting verification needs: $e');
      return {
        'emailVerificationNeeded': false,
        'phoneVerificationNeeded': false,
      };
    }
  }
  
  // Efface l'état de vérification d'un type spécifique (après vérification réussie)
  Future<void> clearVerificationNeed(String type) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (type == 'email') {
        await prefs.remove(_persistentEmailVerificationKey);
        await prefs.remove(_persistentEmailOtpKey);
      } else if (type == 'phone') {
        await prefs.remove(_persistentPhoneVerificationKey);
        await prefs.remove(_persistentMobileOtpKey);
      }
      
      debugPrint('🧹 Verification need cleared for: $type');
    } catch (e) {
      debugPrint('❌ Error clearing verification need: $e');
    }
  }
}

// Widget pour observer le lifecycle avec WidgetsBindingObserver natif
class ProfileSettingLifecycleWidget extends StatefulWidget {
  final Widget child;
  final ProfileSettingLifecycleService service;
  
  const ProfileSettingLifecycleWidget({
    super.key,
    required this.child,
    required this.service,
  });
  
  @override
  State<ProfileSettingLifecycleWidget> createState() => _ProfileSettingLifecycleWidgetState();
}

class _ProfileSettingLifecycleWidgetState extends State<ProfileSettingLifecycleWidget> 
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
    debugPrint('🔄 ProfileSetting Native Lifecycle: $state');
    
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
    
    // Vérifier le clipboard pour un potentiel code de vérification email (6 chiffres)
    final clipboardEmailCode = await widget.service.checkClipboardForVerificationCode(codeLength: 6);
    // Vérifier le clipboard pour un potentiel code de vérification mobile (4 chiffres) 
    final clipboardMobileCode = await widget.service.checkClipboardForVerificationCode(codeLength: 4);
    
    if ((clipboardEmailCode != null || clipboardMobileCode != null) && mounted) {
      // Notifier le controller si un code est trouvé
      if (Get.isRegistered<ProfilesettingController>()) {
        final controller = Get.find<ProfilesettingController>();
        if (clipboardEmailCode != null) {
          controller.handleClipboardEmailCode(clipboardEmailCode);
        }
        if (clipboardMobileCode != null) {
          controller.handleClipboardMobileCode(clipboardMobileCode);
        }
      }
    }
    
    // Restaurer l'état si nécessaire
    if (widget.service.shouldRestoreState()) {
      final state = await widget.service.restoreVerificationState();
      if (state != null && mounted) {
        widget.service.onStateRestored?.call(state);
      }
    }
  }
  
  void _handlePause() {
    // Sauvegarder l'état actuel via le controller
    if (Get.isRegistered<ProfilesettingController>()) {
      final controller = Get.find<ProfilesettingController>();
      controller.saveCurrentVerificationState();
    }
  }
  
  @override
  Widget build(BuildContext context) {
    return widget.child;
  }
}