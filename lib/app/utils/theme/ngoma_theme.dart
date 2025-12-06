import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class ngoma {
  static const whiteColor = Color(0xFFFFFFFF);
  static const transparentColor = Colors.transparent;
  static const backColor = Color(0xFFF6F6F6);
  static const secondaryCallingColor = Color(0x0ff06060);
  static const redColor = Color(0xFFFF0000);

  static const contentColorLightTheme = Color(0xFF1D1D35);
  static const contentColorDarkTheme = Color(0xFFF5FCF9);

  static const grey100 = Color(0xFFD3D3D3);
  static const titleTextColor = Color(0xFF30384D);
  static const rextColor = Color(0xFF4D5875);

  static const blackColor = Color(0xFF000000);
  static const darkBackColor = Color(0xFF0D1117);
  static const secondDark = Color(0xFF151B23);
  static const okColor = Color(0xFF00FF55);

  static const Color grey = Color(0xff70787D);
  static const Color grey500 = Colors.grey;

  static Color degradedPrimary = Color.lerp(Color.fromARGB(255, 143, 76, 156),
      Color.fromARGB(255, 240, 82, 20), 0.5)!;

  static Color primaryColor = Color.lerp(
    degradedPrimary,
    Colors.orange.withValues(alpha: 0.8),
    0.5,
  )!;

  LinearGradient primaryDegraded = LinearGradient(
    colors: [
      ngoma.primaryColor,
      Colors.orange.withValues(alpha: 0.8),
    ],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFFAB13DA),
      Color(0xFFEF475E),
    ],
  );

  static const Color secondaryColor = Color.fromARGB(235, 219, 230, 65);
  static const Color tertiaryColor = Color.fromARGB(255, 143, 143, 143);
  static const Color darkColor = Color.fromARGB(255, 22, 22, 24);

  static const MaterialColor primaryMaterialColor =
      MaterialColor(0xFF9581FF, <int, Color>{
    50: Color(0xFFEFECFF),
    100: Color(0xFFD7D0FF),
    200: Color(0xFFBDB0FF),
    300: Color(0xFFA390FF),
    400: Color(0xFF8F79FF),
    500: Color(0xFF7B61FF),
    600: Color(0xFF7359FF),
    700: Color(0xFF684FFF),
    800: Color(0xFF5E45FF),
    900: Color(0xFF6C56DD),
  });

  String primaryFontFamily = 'Poppins';
  String secondaryFontFamily = 'Roboto';
  static TextStyle get title1 => const TextStyle(
        fontFamily: 'NatoSansKhmer',
        color: Color(0xFF303030),
        fontWeight: FontWeight.w600,
        fontSize: 24,
      );
  static TextStyle get title2 => const TextStyle(
        fontFamily: 'NatoSansKhmer',
        color: Color(0xFF303030),
        fontWeight: FontWeight.w500,
        fontSize: 22,
      );
  static TextStyle get title3 => const TextStyle(
        fontFamily: 'NatoSansKhmer',
        color: Color(0xFF303030),
        fontWeight: FontWeight.w500,
        fontSize: 20,
      );
  static TextStyle get subtitle1 => const TextStyle(
        fontFamily: 'NatoSansKhmer',
        color: Color(0xFF757575),
        fontWeight: FontWeight.w500,
        fontSize: 18,
      );
  static TextStyle get subtitle2 => const TextStyle(
        fontFamily: 'NatoSansKhmer',
        color: Color(0xFF616161),
        fontWeight: FontWeight.normal,
        fontSize: 16,
      );
  static TextStyle get bodyText1 => const TextStyle(
        fontFamily: 'NatoSansKhmer',
        color: Color(0xFF303030),
        fontWeight: FontWeight.normal,
        fontSize: 14,
      );
  static TextStyle get bodyText2 => const TextStyle(
        fontFamily: 'NatoSansKhmer',
        color: Color(0xFF424242),
        fontWeight: FontWeight.normal,
        fontSize: 14,
      );
}

extension TextStyleHelper on TextStyle {
  TextStyle override({
    String? fontFamily,
    Color? color,
    double? fontSize,
    FontWeight? fontWeight,
    FontStyle? fontStyle,
    bool useGoogleFonts = true,
    double? lineHeight,
  }) =>
      useGoogleFonts
          ? GoogleFonts.getFont(
              fontFamily!,
              color: color ?? this.color,
              fontSize: fontSize ?? this.fontSize,
              fontWeight: fontWeight ?? this.fontWeight,
              fontStyle: fontStyle ?? this.fontStyle,
              height: lineHeight,
            )
          : copyWith(
              fontFamily: fontFamily,
              color: color,
              fontSize: fontSize,
              fontWeight: fontWeight,
              fontStyle: fontStyle,
              height: lineHeight,
            );
}

OutlineInputBorder defaultOutlineInputBorder = OutlineInputBorder(
    borderSide: BorderSide(
      color: ngoma.backColor,
      width: 1
    ),
    borderRadius: BorderRadius.all(Radius.circular(20 * 0.25)),
  );
  OutlineInputBorder darkDefaultOutlineInputBorder = OutlineInputBorder(
    borderSide: BorderSide(
      color: ngoma.backColor.withValues(alpha: 0.1),
      width: 1
    ),
    borderRadius: BorderRadius.all(Radius.circular(20 * 0.25)),
  );
  OutlineInputBorder focusDefaultOutlineInputBorder = OutlineInputBorder(
    borderSide: BorderSide(
      color: ngoma.primaryColor,
      width: 1
    ),
    borderRadius: BorderRadius.all(Radius.circular(20 * 0.25)),
  );

  OutlineInputBorder errorDefaultOutlineInputBorder = OutlineInputBorder(
    borderSide: BorderSide(
      color: ngoma.redColor,
      width: 1
    ),
    borderRadius: BorderRadius.all(Radius.circular(20 * 0.25)),
  );

  const OutlineInputBorder kDefaultMessageBorder = OutlineInputBorder(
    borderSide: BorderSide.none,
    borderRadius: BorderRadius.all(Radius.circular(20 * 20)),
  );

