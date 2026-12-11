import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // ──────────────────────────────────────────────────────────────
  // Original palette (kept for backward compat)
  // ──────────────────────────────────────────────────────────────
  static const Color blue = Color(0xFF1F5FA8);
  static const Color deepBlue = Color(0xFF0D2F5C);
  static const Color sand = Color(0xFFFFF4E0);
  static const Color red = Color(0xFFD7263D);
  static const Color green = Color(0xFF1E7A45);
  static const Color gold = Color(0xFFF2B134);
  static const Color ink = Color(0xFF1B2433);

  // ──────────────────────────────────────────────────────────────
  // Semantic aliases (Material 3)
  // ──────────────────────────────────────────────────────────────
  static const Color primary = blue;
  static const Color primaryDeep = deepBlue;
  static const Color primaryContainer = deepBlue;
  static const Color secondary = gold;
  static const Color secondaryContainer = Color(0xFFFFE8B4);
  static const Color tertiary = green;
  static const Color tertiaryContainer = Color(0xFFE8F5ED);
  static const Color surface = sand;
  static const Color surfaceElevated = Color(0xFFFFFFFF);
  static const Color surfaceContainerHighest = Color(0xFFF5E8D0);
  static const Color surfaceContainerHigh = Color(0xFFE8DCC0);
  static const Color surfaceContainer = Color(0xFFDCD0B8);
  static const Color surfaceContainerLow = Color(0xFFEFE4D4);
  static const Color surfaceContainerLowest = Color(0xFFFFFFFF);
  static const Color background = sand;
  static const Color error = red;
  static const Color errorContainer = Color(0xFFFFDAD6);
  static const Color success = green;
  static const Color successContainer = Color(0xFFE8F5ED);
  static const Color outline = Color(0xFF7A6F5E);
  static const Color outlineVariant = Color(0xFFC9BFA3);
  static const Color shadow = Color(0xFF000000);
  static const Color accent = gold;
  static const Color accentDeep = Color(0xFFC98B1F);

  // On-colors (for text/icons on backgrounds)
  static const Color onPrimary = Colors.white;
  static const Color onPrimaryContainer = Colors.white;
  static const Color onSecondary = Color(0xFF1B2433);
  static const Color onSecondaryContainer = Color(0xFF1B2433);
  static const Color onTertiary = Colors.white;
  static const Color onTertiaryContainer = Color(0xFF1B2433);
  static const Color onSurface = ink;
  static const Color onSurfaceVariant = Color(0xFF4A4335);
  static const Color onBackground = ink;
  static const Color onError = Colors.white;
  static const Color onErrorContainer = Color(0xFF410002);
  static const Color onSuccess = Colors.white;
  static const Color onSuccessContainer = Color(0xFF0D2B15);
  static const Color inverseSurface = Color(0xFF1B2433);
  static const Color inverseOnSurface = sand;
  static const Color inversePrimary = Color(0xFFBFD8FF);

  // ──────────────────────────────────────────────────────────────
  // Team colors (darker for white text contrast ≥ 4.5:1)
  // ──────────────────────────────────────────────────────────────
  static const List<Color> teams = [
    Color(0xFF1A4F90), // Blue - darker
    Color(0xFF9B1A2D), // Red - darker
    Color(0xFF176638), // Green - darker
    Color(0xFF804A00), // Gold/Amber - darker
  ];
}

/// Colors for gradients used throughout the app.
class AppGradients {
  AppGradients._();

  static const LinearGradient primary = LinearGradient(
    colors: [AppColors.blue, AppColors.deepBlue],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient surface = LinearGradient(
    colors: [AppColors.sand, AppColors.surfaceContainerLow],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const LinearGradient gold = LinearGradient(
    colors: [AppColors.gold, Color(0xFFE8A020)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient success = LinearGradient(
    colors: [AppColors.green, Color(0xFF156035)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient error = LinearGradient(
    colors: [AppColors.red, Color(0xFFB01E30)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static LinearGradient team(int index) {
    final colors = [
      [Color(0xFF1A4F90), Color(0xFF0D2F5C)],
      [Color(0xFF9B1A2D), Color(0xFF700F1F)],
      [Color(0xFF176638), Color(0xFF0E4525)],
      [Color(0xFF804A00), Color(0xFF5C3500)],
    ];
    final pair = colors[index % colors.length];
    return LinearGradient(
      colors: pair,
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    );
  }

  static const LinearGradient celebration = LinearGradient(
    colors: [Color(0xFFC98B1F), AppColors.gold, Color(0xFFC98B1F)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );
}

/// Shadow tokens for elevation.
class AppShadows {
  AppShadows._();

  static const List<BoxShadow> level0 = [];
  static const List<BoxShadow> level1 = [
    BoxShadow(
      color: Color(0x1A000000),
      blurRadius: 4,
      offset: Offset(0, 1),
    ),
  ];
  static const List<BoxShadow> level2 = [
    BoxShadow(
      color: Color(0x1A000000),
      blurRadius: 8,
      offset: Offset(0, 2),
    ),
    BoxShadow(
      color: Color(0x0F000000),
      blurRadius: 2,
      offset: Offset(0, 1),
    ),
  ];
  static const List<BoxShadow> level3 = [
    BoxShadow(
      color: Color(0x1F000000),
      blurRadius: 16,
      offset: Offset(0, 4),
    ),
    BoxShadow(
      color: Color(0x14000000),
      blurRadius: 4,
      offset: Offset(0, 2),
    ),
  ];
  static const List<BoxShadow> level4 = [
    BoxShadow(
      color: Color(0x26000000),
      blurRadius: 24,
      offset: Offset(0, 8),
    ),
    BoxShadow(
      color: Color(0x1A000000),
      blurRadius: 8,
      offset: Offset(0, 4),
    ),
  ];

  static List<BoxShadow> colored(Color color, {double alpha = 0.3}) {
    return [
      BoxShadow(
        color: color.withValues(alpha: alpha * 0.6),
        blurRadius: 12,
        offset: const Offset(0, 4),
      ),
      BoxShadow(
        color: color.withValues(alpha: alpha * 0.3),
        blurRadius: 4,
        offset: const Offset(0, 2),
      ),
    ];
  }

  // Convenience aliases
  static List<BoxShadow> get card => level2;
  static List<BoxShadow> get glowGold => colored(AppColors.gold, alpha: 0.5);
}

/// Border radius tokens.
class AppRadii {
  AppRadii._();

  static const double none = 0;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
  static const double full = 9999;

  // Semantic aliases
  static const double button = lg;
  static const double card = xl;
  static const double dialog = xxl;
  static const double chip = full;
  static const double pill = full;
  static const double fab = xl;
}

/// لون النص المناسب فوق لون خلفية.
Color onColor(Color background) =>
    background.computeLuminance() > 0.45 ? AppColors.ink : Colors.white;

ThemeData buildAppTheme({bool useDarkMode = false}) {
  final ColorScheme scheme = useDarkMode
      ? _darkColorScheme()
      : _lightColorScheme();

  return ThemeData(
    useMaterial3: true,
    fontFamily: 'Tajawal',
    colorScheme: scheme,
    scaffoldBackgroundColor: scheme.surface,
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      foregroundColor: scheme.onSurface,
      centerTitle: true,
      titleTextStyle: TextStyle(
        fontFamily: 'Lalezar',
        fontSize: 24,
        fontWeight: FontWeight.w400,
        color: scheme.onSurface,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(88, 56),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.button),
        ),
        textStyle: const TextStyle(
          fontFamily: 'Tajawal',
          fontSize: 20,
          fontWeight: FontWeight.w800,
        ),
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(88, 56),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.button),
        ),
        textStyle: const TextStyle(
          fontFamily: 'Tajawal',
          fontSize: 20,
          fontWeight: FontWeight.w800,
        ),
        foregroundColor: scheme.primary,
        side: BorderSide(color: scheme.primary, width: 2),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        textStyle: const TextStyle(
          fontFamily: 'Tajawal',
          fontWeight: FontWeight.w700,
        ),
        foregroundColor: scheme.primary,
      ),
    ),
    cardTheme: CardThemeData(
      color: scheme.surfaceContainerLow,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.card),
        side: BorderSide(color: scheme.outlineVariant, width: 1),
      ),
      shadowColor: AppColors.shadow,
      surfaceTintColor: Colors.transparent,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.dialog),
      ),
      elevation: 0,
    ),
    chipTheme: ChipThemeData(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.chip),
      ),
      side: BorderSide(color: scheme.outlineVariant),
      labelStyle: const TextStyle(fontFamily: 'Tajawal'),
      backgroundColor: scheme.surfaceContainerHigh,
      selectedColor: scheme.primaryContainer,
      secondarySelectedColor: scheme.secondaryContainer,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surfaceContainerHighest,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadii.md),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadii.md),
        borderSide: BorderSide(color: scheme.outlineVariant),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadii.md),
        borderSide: BorderSide(color: scheme.primary, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadii.md),
        borderSide: BorderSide(color: scheme.error),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      hintStyle: TextStyle(
        fontFamily: 'Tajawal',
        color: scheme.onSurfaceVariant.withValues(alpha: 0.6),
      ),
      labelStyle: TextStyle(
        fontFamily: 'Tajawal',
        color: scheme.onSurfaceVariant,
      ),
    ),
    dividerTheme: DividerThemeData(
      color: scheme.outlineVariant,
      thickness: 1,
      space: 1,
    ),
    listTileTheme: ListTileThemeData(
      tileColor: Colors.transparent,
      selectedTileColor: scheme.primaryContainer,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.md),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      titleTextStyle: TextStyle(
        fontFamily: 'Tajawal',
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: scheme.onSurface,
      ),
      subtitleTextStyle: TextStyle(
        fontFamily: 'Tajawal',
        fontSize: 14,
        color: scheme.onSurfaceVariant,
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.dialog)),
      ),
      elevation: 0,
      modalElevation: 0,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      indicatorColor: scheme.primaryContainer,
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return TextStyle(
            fontFamily: 'Tajawal',
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: scheme.onPrimaryContainer,
          );
        }
        return TextStyle(
          fontFamily: 'Tajawal',
          fontSize: 12,
          color: scheme.onSurfaceVariant,
        );
      }),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: scheme.primary,
      foregroundColor: scheme.onPrimary,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.fab),
      ),
      elevation: 4,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: scheme.inverseSurface,
      contentTextStyle: TextStyle(
        fontFamily: 'Tajawal',
        color: scheme.onInverseSurface,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.md),
      ),
      behavior: SnackBarBehavior.floating,
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: scheme.inverseSurface,
        borderRadius: BorderRadius.circular(AppRadii.sm),
      ),
      textStyle: TextStyle(
        fontFamily: 'Tajawal',
        fontSize: 13,
        color: scheme.onInverseSurface,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    ),
  );
}

ColorScheme _lightColorScheme() {
  return ColorScheme(
    brightness: Brightness.light,
    primary: AppColors.primary,
    onPrimary: AppColors.onPrimary,
    primaryContainer: AppColors.primaryContainer,
    onPrimaryContainer: AppColors.onPrimaryContainer,
    secondary: AppColors.secondary,
    onSecondary: AppColors.onSecondary,
    secondaryContainer: AppColors.secondaryContainer,
    onSecondaryContainer: AppColors.onSecondaryContainer,
    tertiary: AppColors.tertiary,
    onTertiary: AppColors.onTertiary,
    tertiaryContainer: AppColors.tertiaryContainer,
    onTertiaryContainer: AppColors.onTertiaryContainer,
    error: AppColors.error,
    onError: AppColors.onError,
    errorContainer: AppColors.errorContainer,
    onErrorContainer: AppColors.onErrorContainer,
    surface: AppColors.surface,
    onSurface: AppColors.onSurface,
    onSurfaceVariant: AppColors.onSurfaceVariant,
    surfaceContainerHighest: AppColors.surfaceContainerHighest,
    surfaceContainerHigh: AppColors.surfaceContainerHigh,
    surfaceContainer: AppColors.surfaceContainer,
    surfaceContainerLow: AppColors.surfaceContainerLow,
    surfaceContainerLowest: AppColors.surfaceContainerLowest,
    outline: AppColors.outline,
    outlineVariant: AppColors.outlineVariant,
    shadow: AppColors.shadow,
    scrim: AppColors.shadow,
    inverseSurface: AppColors.inverseSurface,
    onInverseSurface: AppColors.inverseOnSurface,
    inversePrimary: AppColors.inversePrimary,
  );
}

ColorScheme _darkColorScheme() {
  return ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFFBFD8FF),
    onPrimary: Color(0xFF003366),
    primaryContainer: Color(0xFF0D2F5C),
    onPrimaryContainer: Color(0xFFBFD8FF),
    secondary: Color(0xFFFFE8B4),
    onSecondary: Color(0xFF3D2C00),
    secondaryContainer: Color(0xFF5C4400),
    onSecondaryContainer: Color(0xFFFFE8B4),
    tertiary: Color(0xFFB8E8C8),
    onTertiary: Color(0xFF002E14),
    tertiaryContainer: Color(0xFF0D3D1E),
    onTertiaryContainer: Color(0xFFB8E8C8),
    error: Color(0xFFFFB4AB),
    onError: Color(0xFF690005),
    errorContainer: Color(0xFF93000A),
    onErrorContainer: Color(0xFFFFDAD6),
    surface: Color(0xFF1B2433),
    onSurface: Color(0xFFFFF4E0),
    onSurfaceVariant: Color(0xFFC9BFA3),
    surfaceContainerHighest: Color(0xFF2E3A4D),
    surfaceContainerHigh: Color(0xFF253041),
    surfaceContainer: Color(0xFF1E2838),
    surfaceContainerLow: Color(0xFF182130),
    surfaceContainerLowest: Color(0xFF131B28),
    outline: Color(0xFF8A7F6E),
    outlineVariant: Color(0xFF4A4335),
    shadow: Color(0xFF000000),
    scrim: Color(0xFF000000),
    inverseSurface: Color(0xFFFFF4E0),
    onInverseSurface: Color(0xFF1B2433),
    inversePrimary: Color(0xFF1F5FA8),
  );
}