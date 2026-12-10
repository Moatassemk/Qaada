import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  static const Color blue = Color(0xFF1F5FA8);
  static const Color deepBlue = Color(0xFF0D2F5C);
  static const Color sand = Color(0xFFFFF4E0);
  static const Color red = Color(0xFFD7263D);
  static const Color green = Color(0xFF1E7A45);
  static const Color gold = Color(0xFFF2B134);
  static const Color ink = Color(0xFF1B2433);

  /// ألوان الفرق (أقصى حدّ 4 فرق). غامقة باش النص الأبيض يتقرا.
  static const List<Color> teams = [
    Color(0xFF1F5FA8),
    Color(0xFFB32035),
    Color(0xFF1E7A45),
    Color(0xFF9A5B00),
  ];
}

/// لون النص المناسب فوق لون خلفية.
Color onColor(Color background) =>
    background.computeLuminance() > 0.45 ? AppColors.ink : Colors.white;

ThemeData buildAppTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: AppColors.blue).copyWith(
    surface: AppColors.sand,
  );

  return ThemeData(
    useMaterial3: true,
    fontFamily: 'Tajawal',
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.sand,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      foregroundColor: AppColors.ink,
      centerTitle: true,
      titleTextStyle: TextStyle(
        fontFamily: 'Lalezar',
        fontSize: 24,
        fontWeight: FontWeight.w400,
        color: AppColors.ink,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(88, 56),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(
          fontFamily: 'Tajawal',
          fontSize: 20,
          fontWeight: FontWeight.w800,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(88, 56),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(
          fontFamily: 'Tajawal',
          fontSize: 20,
          fontWeight: FontWeight.w800,
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        textStyle: const TextStyle(
          fontFamily: 'Tajawal',
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
  );
}
