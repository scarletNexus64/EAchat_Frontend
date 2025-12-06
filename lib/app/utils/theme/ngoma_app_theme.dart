import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:eachat/app/utils/theme/ngoma_theme.dart';

class NgomaAppTheme {
  static ThemeData lightThemeData(BuildContext context) {
    return ThemeData.light().copyWith(
        primaryColor: ngoma.primaryColor,
        scaffoldBackgroundColor: ngoma.whiteColor,
        appBarTheme: appBarTheme.copyWith(
            backgroundColor: ngoma.whiteColor, titleSpacing: 0),
        hoverColor: ngoma.whiteColor,
        focusColor: ngoma.whiteColor,
        splashColor: ngoma.whiteColor,
        iconTheme: const IconThemeData(color: ngoma.grey100),
        colorScheme: const ColorScheme.light().copyWith(
          primary: ngoma.primaryColor,
          secondary: ngoma.secondaryColor,
          error: ngoma.redColor,
          onSecondary: ngoma.backColor,
          onInverseSurface: ngoma.grey100,
          onPrimary: ngoma.okColor, // Added success color
        ),
        drawerTheme: DrawerThemeData(
          backgroundColor: ngoma.whiteColor,
        ),
        //textTheme: TextThemes.lightTextTheme(context),
        bottomNavigationBarTheme: BottomNavigationBarThemeData(
          backgroundColor: Colors.white,
          selectedItemColor:
              ngoma.contentColorLightTheme.withValues(alpha: 0.7),
          unselectedItemColor:
              ngoma.contentColorLightTheme.withValues(alpha: 0.32),
          selectedIconTheme: IconThemeData(color: ngoma.primaryColor),
          showUnselectedLabels: true,
        ),
        inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: ngoma.whiteColor,
            contentPadding:
                EdgeInsets.symmetric(horizontal: 0, vertical: 20 / 2.2),
            hintStyle: TextStyle(
              color: Color(0xFFB8B5C3),
            ),
            border: defaultOutlineInputBorder,
            enabledBorder: defaultOutlineInputBorder,
            focusedBorder: focusDefaultOutlineInputBorder,
            errorBorder: errorDefaultOutlineInputBorder,
            focusedErrorBorder: focusDefaultOutlineInputBorder,
            prefixIconColor: ngoma.grey100),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: ngoma.primaryColor,
            minimumSize: Size(double.infinity, 40),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(50)),
            ),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
              backgroundColor: Colors.black.withValues(alpha: 0),
              foregroundColor: ngoma.primaryColor,
              minimumSize: Size(double.infinity, 40),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.all(Radius.circular(50)),
              ),
              side: BorderSide(
                  width: 1, color: ngoma.primaryColor.withValues(alpha: 1))),
        ),
        iconButtonTheme: IconButtonThemeData(
            style: IconButton.styleFrom(
                backgroundColor: ngoma.whiteColor,
                hoverColor: ngoma.whiteColor,
                foregroundColor: ngoma.primaryColor)),
        filledButtonTheme: FilledButtonThemeData(
          style: OutlinedButton.styleFrom(
            backgroundColor: ngoma.primaryColor,
            foregroundColor: ngoma.whiteColor,
            minimumSize: Size(double.infinity, 40),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(50)),
            ),
          ),
        ),
        floatingActionButtonTheme: FloatingActionButtonThemeData(
          backgroundColor: ngoma.whiteColor,
          foregroundColor: ngoma.primaryColor,
          hoverElevation: 0,
          focusElevation: 0,
          highlightElevation: 0,
          elevation: 0.15,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(50)),
        ),
        toggleButtonsTheme: ToggleButtonsThemeData(
          selectedColor: Colors.white,
          //tapTargetSize: MaterialTapTargetSize.padded,
          color: Colors.black,
          fillColor: ngoma.primaryColor,
          //renderBorder: false,
          focusColor: ngoma.primaryColor,
          hoverColor: ngoma.primaryColor,
          disabledColor: ngoma.primaryColor,
          splashColor: ngoma.primaryColor,
          highlightColor: ngoma.primaryColor,
        ),
        radioTheme: RadioThemeData(
            fillColor: WidgetStatePropertyAll(ngoma.primaryColor),
            overlayColor: WidgetStatePropertyAll(ngoma.primaryColor)),
        dividerTheme:
            const DividerThemeData(color: ngoma.backColor, thickness: 1.5),
        progressIndicatorTheme: ProgressIndicatorThemeData(
          color: ngoma.whiteColor.withValues(alpha: 1.0),
          linearTrackColor: ngoma.primaryColor.withValues(alpha: 0.2),
          circularTrackColor: ngoma.primaryColor,
        ),
        listTileTheme: ListTileThemeData(
          contentPadding: EdgeInsets.symmetric(vertical: 0, horizontal: 16),
          minVerticalPadding: 0,
          iconColor: ngoma.blackColor,
          dense: false,
          titleTextStyle: Theme.of(context)
              .textTheme
              .bodyMedium!
              .copyWith(fontWeight: FontWeight.w500),
          subtitleTextStyle: Theme.of(context).textTheme.labelMedium!.copyWith(
                color: Theme.of(context)
                    .textTheme
                    .labelLarge!
                    .color!
                    .withValues(alpha: 0.8),
              ),
        ),
        checkboxTheme: CheckboxThemeData(
            fillColor: WidgetStatePropertyAll(ngoma.backColor),
            checkColor: WidgetStatePropertyAll(ngoma.primaryColor)),
        switchTheme: SwitchThemeData(
          thumbIcon: WidgetStateProperty.resolveWith<Icon?>(
            (Set<WidgetState> states) {
              if (states.contains(WidgetState.selected)) {
                return const Icon(Icons.check);
              }
              return const Icon(Icons.close);
            },
          ),
          trackOutlineColor: WidgetStatePropertyAll(ngoma.whiteColor),
          mouseCursor: WidgetStatePropertyAll(SystemMouseCursors.basic),
          trackColor: WidgetStatePropertyAll(ngoma.backColor),
          thumbColor: WidgetStatePropertyAll(ngoma.primaryColor),
          overlayColor: WidgetStatePropertyAll(ngoma.whiteColor),
        ),
        tabBarTheme: TabBarThemeData(
          labelColor: ngoma.primaryColor,
          unselectedLabelColor: ngoma.blackColor.withValues(alpha: 0.5),
          dividerColor: ngoma.whiteColor,
          overlayColor: WidgetStatePropertyAll(
            ngoma.whiteColor,
          ),
          labelStyle: Theme.of(context)
              .textTheme
              .bodyMedium!
              .copyWith(fontWeight: FontWeight.w500),
          indicator: UnderlineTabIndicator(
            borderSide: BorderSide(
                width: 3.0,
                color: ngoma.primaryColor,
                style: BorderStyle.solid),
            borderRadius: BorderRadius.circular(300.w),
            insets: EdgeInsets.symmetric(horizontal: 0.0),
          ),
        ),
        cardTheme: CardThemeData(color: ngoma.whiteColor, elevation: 0),
        chipTheme: ChipThemeData(
            side: BorderSide(color: ngoma.whiteColor),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadiusGeometry.circular(5))));
  }

  // Definition de notre theme sombre
  static ThemeData darkThemeData(BuildContext context) {
    return ThemeData.dark().copyWith(
        primaryColor: ngoma.primaryColor,
        splashColor: ngoma.whiteColor,
        hoverColor: ngoma.whiteColor,
        scaffoldBackgroundColor: ngoma.blackColor,
        appBarTheme: appBarTheme.copyWith(
            backgroundColor: ngoma.darkBackColor, titleSpacing: 0),
        drawerTheme: DrawerThemeData(backgroundColor: ngoma.darkBackColor),
        iconTheme: const IconThemeData(color: ngoma.contentColorDarkTheme),
        //textTheme: TextThemes.darkTextTheme(context),
        colorScheme: const ColorScheme.dark().copyWith(
          primary: ngoma.primaryColor,
          secondary: ngoma.secondaryColor,
          error: ngoma.redColor,
          onSecondary: ngoma.secondDark,
          onInverseSurface: ngoma.grey,
          onPrimary: ngoma.okColor,
        ),
        bottomNavigationBarTheme: BottomNavigationBarThemeData(
          backgroundColor: ngoma.contentColorLightTheme,
          selectedItemColor: Colors.white70,
          unselectedItemColor:
              ngoma.contentColorDarkTheme.withValues(alpha: 0.32),
          selectedIconTheme: IconThemeData(color: ngoma.primaryColor),
          showUnselectedLabels: true,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: ngoma.whiteColor,
          contentPadding:
              EdgeInsets.symmetric(horizontal: 16, vertical: 20 / 2.2),
          hintStyle: TextStyle(
            color: ngoma.grey500,
          ),
          border: darkDefaultOutlineInputBorder,
          enabledBorder: darkDefaultOutlineInputBorder,
          focusedBorder: focusDefaultOutlineInputBorder,
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: ngoma.primaryColor,
            foregroundColor: ngoma.whiteColor,
            minimumSize: Size(double.infinity, 40),
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(12)),
            ),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
              backgroundColor: Colors.black.withValues(alpha: 0),
              overlayColor: ngoma.whiteColor,
              minimumSize: Size(double.infinity, 40),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.all(Radius.circular(50)),
              ),
              side: const BorderSide(
                color: ngoma.secondDark,
                width: 1,
              )),
        ),
        textButtonTheme: TextButtonThemeData(
          style: OutlinedButton.styleFrom(
            overlayColor: ngoma.whiteColor,
            surfaceTintColor: ngoma.whiteColor,
            shadowColor: ngoma.whiteColor,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(50)),
            ),
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: OutlinedButton.styleFrom(
            backgroundColor: ngoma.primaryColor,
            foregroundColor: ngoma.whiteColor,
            overlayColor: ngoma.whiteColor,
            surfaceTintColor: ngoma.whiteColor,
            shadowColor: ngoma.whiteColor,
            minimumSize: Size(double.infinity, 40),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(50)),
            ),
          ),
        ),
        floatingActionButtonTheme: FloatingActionButtonThemeData(
          backgroundColor: ngoma.primaryColor,
          foregroundColor: ngoma.whiteColor,
          hoverColor: ngoma.whiteColor,
          hoverElevation: 0,
          focusElevation: 0,
          highlightElevation: 0,
          elevation: 0.15,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(50)),
        ),
        iconButtonTheme: IconButtonThemeData(
          style: OutlinedButton.styleFrom(
            backgroundColor: ngoma.whiteColor,
            overlayColor: ngoma.whiteColor,
            surfaceTintColor: ngoma.whiteColor,
            foregroundColor: ngoma.primaryColor,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(80)),
            ),
          ),
        ),
        listTileTheme: ListTileThemeData(
          contentPadding: EdgeInsets.symmetric(vertical: 0, horizontal: 16),
          minVerticalPadding: 0,
          iconColor: ngoma.whiteColor,
          dense: false,
          titleTextStyle: Theme.of(context)
              .textTheme
              .bodyMedium!
              .copyWith(fontWeight: FontWeight.w500),
          subtitleTextStyle: Theme.of(context).textTheme.labelMedium!.copyWith(
                color: Theme.of(context)
                    .textTheme
                    .labelLarge!
                    .color!
                    .withValues(alpha: 0.8),
              ),
        ),
        progressIndicatorTheme: ProgressIndicatorThemeData(
          color: ngoma.whiteColor.withValues(alpha: 1.0),
          linearTrackColor: ngoma.primaryColor.withValues(alpha: 0.2),
          circularTrackColor: ngoma.primaryColor,
        ),
        dividerTheme: DividerThemeData(
          color: ngoma.secondDark,
        ),
        checkboxTheme: CheckboxThemeData(
            fillColor: WidgetStatePropertyAll(ngoma.primaryColor),
            checkColor: WidgetStatePropertyAll(ngoma.secondDark)),
        switchTheme: SwitchThemeData(
          thumbIcon: WidgetStateProperty.resolveWith<Icon?>(
            (Set<WidgetState> states) {
              if (states.contains(WidgetState.selected)) {
                return const Icon(Icons.check);
              }
              return const Icon(Icons.close);
            },
          ),
          trackOutlineColor: WidgetStatePropertyAll(ngoma.whiteColor),
          mouseCursor: WidgetStatePropertyAll(SystemMouseCursors.basic),
          trackColor: WidgetStatePropertyAll(ngoma.secondDark),
          thumbColor: WidgetStatePropertyAll(ngoma.primaryColor),
          overlayColor: WidgetStatePropertyAll(ngoma.whiteColor),
        ),
        tabBarTheme: TabBarThemeData(
          labelColor: ngoma.primaryColor,
          unselectedLabelColor: ngoma.whiteColor.withValues(alpha: 0.5),
          dividerColor: ngoma.whiteColor,
          overlayColor: WidgetStatePropertyAll(
            ngoma.whiteColor,
          ),
          labelStyle: Theme.of(context)
              .textTheme
              .bodyMedium!
              .copyWith(fontWeight: FontWeight.w500),
          indicator: UnderlineTabIndicator(
            borderSide: BorderSide(
                width: 3.0,
                color: ngoma.primaryColor,
                style: BorderStyle.solid),
            borderRadius: BorderRadius.circular(300.w),
            insets: EdgeInsets.symmetric(horizontal: 0.0),
          ),
        ),
        cardTheme: CardThemeData(
            color: ngoma.whiteColor,
            shadowColor: ngoma.whiteColor,
            surfaceTintColor: ngoma.whiteColor,
            elevation: 0));
  }

  static const appBarTheme = AppBarTheme(
      centerTitle: false, elevation: 0, surfaceTintColor: ngoma.whiteColor);
}
