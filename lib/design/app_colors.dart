import 'package:flutter/material.dart';

/// Colour roles for the whole app.
///
/// Names come from the Tunisian palette: Sidi Bou Said blue, city-night navy,
/// wall-lime cream, harissa red, saffron gold and olive green.
/// Screen code must use these roles, never a raw hex value. Text/background
/// pairs are checked in test/contrast_test.dart.
class AppColors {
  AppColors._();

  // ── Surface and content ─────────────────────────────────────────
  static const Color surface = Color(0xFFFAF5E9); // جير الحيطان
  static const Color surfaceRaised = Color(0xFFFFFCF6); // cards, sheets
  static const Color surfaceSunken = Color(0xFFF1E7D6); // wells, tracks
  static const Color onSurface = Color(0xFF16233A); // ink
  static const Color onSurfaceMuted = Color(0xFF5A6675);
  static const Color outline = Color(0xFFE5DAC7);
  static const Color outlineStrong = Color(0xFFB9A98D);

  // ── Brand ───────────────────────────────────────────────────────
  static const Color primary = Color(0xFF1450C8); // سيدي بوسعيد
  static const Color jasmine = Color(0xFFFFFBF2); // ياسمين
  static const Color jasmineLeaf = Color(0xFF3E7C3A); // ورقة مشموم
  static const Color harissaBright = Color(0xFFE0331F); // هريسة
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color primaryDeep = Color(0xFF0C2461); // ليل المدينة
  static const Color onPrimaryDeep = Color(0xFFFFFFFF);
  static const Color accentGold = Color(0xFFF2A81D); // زعفران
  static const Color goldDeep = Color(0xFFC97E06);
  static const Color onAccentGold = Color(0xFF16233A);
  static const Color danger = Color(0xFFC0341D); // حريسة
  static const Color dangerDeep = Color(0xFF8F2311);
  static const Color onDanger = Color(0xFFFFFFFF);
  static const Color success = Color(0xFF1F6F43); // زيتون
  static const Color successDeep = Color(0xFF145230);
  static const Color onSuccess = Color(0xFFFFFFFF);

  // ── Cards by kind ───────────────────────────────────────────────
  static const Color cardTaboo = primary;
  static const Color onCardTaboo = onPrimary;
  static const Color cardCharades = accentGold;
  static const Color onCardCharades = onAccentGold;
  static const Color cardFace = surfaceRaised;

  // ── Overlays ────────────────────────────────────────────────────
  static const Color scrim = Color(0x990C2461);
  static const Color shadow = primaryDeep;
  static const Color transparent = Colors.transparent;

  // ── Teams: colour + shape (shape lives in AppTeams) ─────────────
  static const Color team1 = primary; // blue
  static const Color team2 = Color(0xFFC0341D); // harissa red
  static const Color team3 = Color(0xFF1F6F43); // olive
  static const Color team4 = Color(0xFF8A5A00); // bronze
  static const List<Color> teams = [team1, team2, team3, team4];
  static const Color onTeam = Color(0xFFFFFFFF);

  // ── Legacy aliases (other screens use these names) ──────────────
  static const Color blue = primary;
  static const Color deepBlue = primaryDeep;
  static const Color sand = surface;
  static const Color red = danger;
  static const Color green = success;
  static const Color gold = accentGold;
  static const Color ink = onSurface;
  static const Color primaryContainer = primaryDeep;
  static const Color onPrimaryContainer = onPrimaryDeep;
  static const Color secondary = accentGold;
  static const Color onSecondary = onAccentGold;
  static const Color secondaryContainer = Color(0xFFFBE8BE);
  static const Color onSecondaryContainer = onSurface;
  static const Color tertiary = success;
  static const Color onTertiary = onSuccess;
  static const Color tertiaryContainer = Color(0xFFE6F0E8);
  static const Color onTertiaryContainer = Color(0xFF0C2B16);
  static const Color surfaceElevated = surfaceRaised;
  static const Color surfaceContainerLowest = surfaceRaised;
  static const Color surfaceContainerLow = surfaceSunken;
  static const Color surfaceContainer = Color(0xFFEFE4D1);
  static const Color surfaceContainerHigh = Color(0xFFE7D9C2);
  static const Color surfaceContainerHighest = Color(0xFFF6EFE2);
  static const Color background = surface;
  static const Color error = danger;
  static const Color errorContainer = Color(0xFFF9E3DF);
  static const Color onErrorContainer = Color(0xFF4A0A12);
  static const Color successContainer = Color(0xFFE6F0E8);
  static const Color onSuccessContainer = Color(0xFF0C2B16);
  static const Color outlineVariant = outline;
  static const Color accent = accentGold;
  static const Color accentDeep = Color(0xFFB57B10);
  static const Color onSurfaceVariant = onSurfaceMuted;
  static const Color inverseSurface = primaryDeep;
  static const Color inverseOnSurface = surface;
  static const Color onInverseSurface = surface;
  static const Color inversePrimary = Color(0xFFBFD8FF);

  // ── Star pattern ──────────────────────────────────────────────────
  static const Color zelligeSecondary = Color(0xFF2C5DB8);
  static const Color patternLight = Color(0xFFE9DFCB);
}

/// Text/icon colour that stays readable on [background].
Color onColor(Color background) => background.computeLuminance() > 0.45
    ? AppColors.onSurface
    : AppColors.onPrimary;

/// Brand gradients. Each one is built from colour roles, not ad-hoc hex.
class AppGradients {
  AppGradients._();

  static const LinearGradient primary = LinearGradient(
    colors: [Color(0xFF123473), AppColors.primaryDeep],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  /// Royal blue CTA gradient: bright at the top, deep at the bottom.
  static const LinearGradient royal = LinearGradient(
    colors: [Color(0xFF2E6BF0), AppColors.primary, AppColors.primaryDeep],
    begin: AlignmentDirectional.topStart,
    end: AlignmentDirectional.bottomEnd,
  );

  static const LinearGradient surface = LinearGradient(
    colors: [AppColors.surface, Color(0xFFF5EDDE)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const LinearGradient gold = LinearGradient(
    colors: [AppColors.accentGold, Color(0xFFE5950F)],
    begin: AlignmentDirectional.topStart,
    end: AlignmentDirectional.bottomEnd,
  );

  static const LinearGradient success = LinearGradient(
    colors: [AppColors.success, AppColors.successDeep],
    begin: AlignmentDirectional.topStart,
    end: AlignmentDirectional.bottomEnd,
  );

  static const LinearGradient error = LinearGradient(
    colors: [AppColors.danger, AppColors.dangerDeep],
    begin: AlignmentDirectional.topStart,
    end: AlignmentDirectional.bottomEnd,
  );

  static const LinearGradient night = LinearGradient(
    colors: [Color(0xFF071233), Color(0xFF0C2461), Color(0xFF123473)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const LinearGradient harissa = LinearGradient(
    colors: [AppColors.harissaBright, AppColors.dangerDeep],
    begin: AlignmentDirectional.topStart,
    end: AlignmentDirectional.bottomEnd,
  );

  static LinearGradient team(int index) {
    const deep = [
      Color(0xFF0C2461),
      Color(0xFF8F2311),
      Color(0xFF145230),
      Color(0xFF5F3D00),
    ];
    final base = AppColors.teams[index % AppColors.teams.length];
    return LinearGradient(
      colors: [base, deep[index % deep.length]],
      begin: AlignmentDirectional.topStart,
      end: AlignmentDirectional.bottomEnd,
    );
  }
}
