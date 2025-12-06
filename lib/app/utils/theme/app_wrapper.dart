import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:eachat/app/data/services/theme_service.dart';
import 'package:eachat/app/utils/theme/app_theme_system.dart';

/// Wrapper principal de l'application avec gestion réactive du thème
class AppWrapper extends StatelessWidget {
  final String initialRoute;
  final List<GetPage> getPages;
  final Bindings? initialBinding;
  final List<LocalizationsDelegate<dynamic>>? localizationsDelegates;
  final Iterable<Locale> supportedLocales;
  final Locale? locale;

  const AppWrapper({
    super.key,
    required this.initialRoute,
    required this.getPages,
    this.initialBinding,
    this.localizationsDelegates,
    required this.supportedLocales,
    this.locale,
  });

  @override
  Widget build(BuildContext context) {
    return GetBuilder<ThemeService>(
      init: ThemeService(),
      builder: (themeService) {
        return GetMaterialApp(
          debugShowCheckedModeBanner: false,
          title: "Ngoma",
          initialRoute: initialRoute,
          getPages: getPages,
          initialBinding: initialBinding,
          localizationsDelegates: localizationsDelegates,
          supportedLocales: supportedLocales,
          locale: locale,
          theme: AppThemeSystem.getLightTheme(),
          darkTheme: AppThemeSystem.getDarkTheme(),
          themeMode: themeService.themeMode,
          builder: (context, child) {
            return child!;
          },
        );
      },
    );
  }
}
