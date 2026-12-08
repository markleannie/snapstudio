import 'package:flutter/material.dart';

abstract final class StudioColors {
  static const cream = Color(0xFFFFF8F1);
  static const canvas = Color(0xFFFFF8F1);
  static const blush = Color(0xFFF6C6D5);
  static const pink = Color(0xFFF3A8BF);
  static const rose = Color(0xFFE995AD);
  static const lavender = Color(0xFFDCCFF5);
  static const lilac = Color(0xFFDCCFF5);
  static const peach = Color(0xFFFFDCCB);
  static const mint = Color(0xFFD6E9DA);
  static const butter = Color(0xFFF9E7AE);
  static const cocoa = Color(0xFF6B5556);
  static const ink = Color(0xFF453B41);
  static const muted = Color(0xFF9B858E);
  static const softMuted = Color(0xFFB9A9AF);
  static const line = Color(0xFFEFE2DC);
  static const white = Color(0xFFFFFFFF);
}

abstract final class StudioTheme {
  static ThemeData get light => ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: StudioColors.canvas,
    colorScheme: ColorScheme.fromSeed(
      seedColor: StudioColors.pink,
      primary: StudioColors.pink,
      onPrimary: StudioColors.ink,
      secondary: StudioColors.lilac,
      surface: StudioColors.canvas,
      onSurface: StudioColors.ink,
    ),
    fontFamily: 'Nunito',
    textTheme: const TextTheme(
      headlineLarge: TextStyle(
        fontFamily: 'Baloo 2',
        color: StudioColors.ink,
        fontSize: 36,
        height: 1.03,
        fontWeight: FontWeight.w700,
        letterSpacing: -.7,
      ),
      headlineMedium: TextStyle(
        fontFamily: 'Baloo 2',
        color: StudioColors.ink,
        fontSize: 27,
        height: 1.08,
        fontWeight: FontWeight.w700,
        letterSpacing: -.35,
      ),
      titleLarge: TextStyle(
        color: StudioColors.ink,
        fontSize: 20,
        fontWeight: FontWeight.w800,
      ),
      titleMedium: TextStyle(
        color: StudioColors.ink,
        fontSize: 16,
        fontWeight: FontWeight.w800,
      ),
      bodyLarge: TextStyle(color: StudioColors.ink, fontSize: 15, height: 1.45),
      bodyMedium: TextStyle(
        color: StudioColors.muted,
        fontSize: 13,
        height: 1.4,
      ),
      labelLarge: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w800,
        letterSpacing: .1,
      ),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: StudioColors.canvas,
      foregroundColor: StudioColors.ink,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontFamily: 'Nunito',
        color: StudioColors.ink,
        fontSize: 19,
        fontWeight: FontWeight.w800,
      ),
    ),
    dividerColor: StudioColors.line,
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: StudioColors.cocoa,
        textStyle: const TextStyle(fontWeight: FontWeight.w800),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: StudioColors.white,
      hintStyle: const TextStyle(color: StudioColors.softMuted),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: StudioColors.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: StudioColors.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: StudioColors.rose, width: 1.5),
      ),
    ),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: StudioColors.cocoa,
      contentTextStyle: TextStyle(color: StudioColors.white),
    ),
  );
}
