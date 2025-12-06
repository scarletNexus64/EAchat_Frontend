import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

/// Service pour gérer le thème de l'application (light/dark mode)
class ThemeService extends GetxController {
  static const String _themeKey = 'app_theme_mode';
  final GetStorage _storage = GetStorage();
  
  // Observable pour le mode thème
  final Rx<ThemeMode> _themeMode = ThemeMode.system.obs;
  ThemeMode get themeMode => _themeMode.value;
  
  // Observable pour savoir si le mode sombre est actif
  final RxBool _isDarkMode = false.obs;
  bool get isDarkMode => _isDarkMode.value;
  
  @override
  void onInit() {
    super.onInit();
    _loadThemeFromStorage();
  }
  
  /// Charge le thème sauvegardé depuis le storage
  void _loadThemeFromStorage() {
    final savedTheme = _storage.read(_themeKey);
    if (savedTheme != null) {
      switch (savedTheme) {
        case 'light':
          _themeMode.value = ThemeMode.light;
          _isDarkMode.value = false;
          break;
        case 'dark':
          _themeMode.value = ThemeMode.dark;
          _isDarkMode.value = true;
          break;
        default:
          _themeMode.value = ThemeMode.system;
          _updateDarkModeBasedOnSystem();
      }
    } else {
      _themeMode.value = ThemeMode.system;
      _updateDarkModeBasedOnSystem();
    }
  }
  
  /// Met à jour le mode sombre basé sur les paramètres système
  void _updateDarkModeBasedOnSystem() {
    final brightness = WidgetsBinding.instance.platformDispatcher.platformBrightness;
    _isDarkMode.value = brightness == Brightness.dark;
  }
  
  /// Change le mode thème
  void changeThemeMode(ThemeMode mode) {
    _themeMode.value = mode;
    
    switch (mode) {
      case ThemeMode.light:
        _isDarkMode.value = false;
        _storage.write(_themeKey, 'light');
        break;
      case ThemeMode.dark:
        _isDarkMode.value = true;
        _storage.write(_themeKey, 'dark');
        break;
      case ThemeMode.system:
        _updateDarkModeBasedOnSystem();
        _storage.write(_themeKey, 'system');
        break;
    }
    
    // Met à jour le thème de l'application
    Get.changeThemeMode(mode);
  }
  
  /// Toggle entre light et dark mode
  void toggleTheme() {
    if (_themeMode.value == ThemeMode.dark) {
      changeThemeMode(ThemeMode.light);
    } else {
      changeThemeMode(ThemeMode.dark);
    }
  }
  
  /// Réinitialise au thème système
  void resetToSystemTheme() {
    changeThemeMode(ThemeMode.system);
  }
}