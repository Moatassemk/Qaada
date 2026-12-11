import 'package:flutter/material.dart';

/// Colour roles for the whole app.
///
/// Screen code must use these roles, never a raw hex value. Text/background
/// pairs are checked in test/contrast_test.dart.
class AppColors {
  AppColors._();

  // ── Surface and content ─────────────────────────────────────────
  static const Color surface = Color(0xFFFFF4E0); // warm sand
  static const Color surfaceRaised = Color(0xFFFFFCF5); // cards, sheets
  static const Color surfaceSunken = Color(0xFFF3E5C9); // wells, pressed
  static const Color onSurface = Color(0xFF1B2433); // ink
  static const Color onSurfaceMuted = Color(0xFF5B5346);
  static const Color outline = Color(0xFFC8B99E);
  static const Color outlineStrong = Color(0xFF9C8A69);

  // ── Brand ───────────────────────────────────────────────────────
  static const Color primary = Color(0xFF1F5FA8); // Mediterranean blue
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color primaryDeep = Color(0xFF0D2F5C);
  static const Color onPrimaryDeep = Color(0xFFFFFFFF);
  static const Color accentGold = Color(0xFFF2B134); // sun gold
  static const Color goldDeep = Color(0xFFE09A1E);
  static const Color onAccentGold = Color(0xFF1B2433);
  static const Color danger = Color(0xFFC51F38); // harissa red
  static const Color dangerDeep = Color(0xFF941327);
  static const Color onDanger = Color(0xFFFFFFFF);
  static const Color success = Color(0xFF1E7A45); // olive green
  static const Color successDeep = Color(0xFF146032);
  static const Color onSuccess = Color(0xFFFFFFFF);

  // ── Cards by kind ───────────────────────────────────────────────
  static const Color cardTaboo = primaryDeep;
  static const Color onCardTaboo = onPrimaryDeep;
  static const Color cardCharades = danger;
  static const Color onCardCharades = onDanger;
  static const Color cardFace = surfaceRaised;

  // ── Overlays ────────────────────────────────────────────────────
  static const Color scrim = Color(0x990D2F5C);
  static const Color shadow = primaryDeep;
  static const Color transparent = Colors.transparent;

  // ── Teams: colour + shape (shape lives in AppTeams) ─────────────
  static const Color team1 = Color(0xFF1A4F90); // navy
  static const Color team2 = Color(0xFF9B1A2D); // red
  static const Color team3 = Color(0xFF176638); // olive green
  static const Color team4 = Color(0xFF804A00); // bronze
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
  static const Color secondaryContainer = Color(0xFFFFE8B4);
  static const Color onSecondaryContainer = onSurface;
  static const Color tertiary = success;
  static const Color onTertiary = onSuccess;
  static const Color tertiaryContainer = Color(0xFFE7F3EA);
  static const Color onTertiaryContainer = Color(0xFF0C2B16);
  static const Color surfaceElevated = surfaceRaised;
  static const Color surfaceContainerLowest = surfaceRaised;
  static const Color surfaceContainerLow = surfaceSunken;
  static const Color surfaceContainer = Color(0xFFE8D8BA);
  static const Color surfaceContainerHigh = Color(0xFFDDCBAE);
  static const Color surfaceContainerHighest = Color(0xFFF5E8D0);
  static const Color background = surface;
  static const Color error = danger;
  static const Color errorContainer = Color(0xFFFFE3E6);
  static const Color onErrorContainer = Color(0xFF4A0A12);
  static const Color successContainer = Color(0xFFE7F3EA);
  static const Color onSuccessContainer = Color(0xFF0C2B16);
  static const Color outlineVariant = outline;
  static const Color accent = accentGold;
  static const Color accentDeep = Color(0xFFB57B10);
  static const Color onSurfaceVariant = onSurfaceMuted;
  static const Color inverseSurface = primaryDeep;
  static const Color inverseOnSurface = surface;
  static const Color onInverseSurface = surface;
  static const Color inversePrimary = Color(0xFFBFD8FF);

  // ── Zellige pattern ───────────────────────────────────────────────
  static const Color zelligeSecondary = Color(0xFF78B6F0); // light blue for pattern
}

/// Text/icon colour that stays readable on [background].
Color onColor(Color background) => background.computeLuminance() > 0.45
    ? AppColors.onSurface
    : AppColors.onPrimary;

/// Brand gradients. Each one is built from colour roles, not ad-hoc hex.
class AppGradients {
  AppGradients._();

  static const LinearGradient primary = LinearGradient(
    colors: [AppColors.primary, AppColors.primaryDeep],
    begin: AlignmentDirectional.topStart,
    end: AlignmentDirectional.bottomEnd,
  );

  static const LinearGradient surface = LinearGradient(
    colors: [AppColors.surface, AppColors.surfaceSunken],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const LinearGradient gold = LinearGradient(
    colors: [AppColors.accentGold, AppColors.goldDeep],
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

  static LinearGradient team(int index) {
    const deep = [
      Color(0xFF0D2F5C),
      Color(0xFF700F1F),
      Color(0xFF0E4525),
      Color(0xFF5C3500),
    ];
    final base = AppColors.teams[index % AppColors.teams.length];
    return LinearGradient(
      colors: [base, deep[index % deep.length]],
      begin: AlignmentDirectional.topStart,
      end: AlignmentDirectional.bottomEnd,
    );
  }
}
