import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_tokens.dart';
import 'app_type.dart';

/// One light theme. Every component reads its colours from [AppColors].
ThemeData buildAppTheme() {
  const ColorScheme scheme = ColorScheme(
    brightness: Brightness.light,
    primary: AppColors.primary,
    onPrimary: AppColors.onPrimary,
    primaryContainer: AppColors.primaryDeep,
    onPrimaryContainer: AppColors.onPrimaryDeep,
    secondary: AppColors.accentGold,
    onSecondary: AppColors.onAccentGold,
    secondaryContainer: AppColors.secondaryContainer,
    onSecondaryContainer: AppColors.onSecondaryContainer,
    tertiary: AppColors.success,
    onTertiary: AppColors.onSuccess,
    tertiaryContainer: AppColors.successContainer,
    onTertiaryContainer: AppColors.onSuccessContainer,
    error: AppColors.danger,
    onError: AppColors.onDanger,
    errorContainer: AppColors.errorContainer,
    onErrorContainer: AppColors.onErrorContainer,
    surface: AppColors.surface,
    onSurface: AppColors.onSurface,
    onSurfaceVariant: AppColors.onSurfaceMuted,
    surfaceContainerHighest: AppColors.surfaceContainerHighest,
    surfaceContainerHigh: AppColors.surfaceContainerHigh,
    surfaceContainer: AppColors.surfaceContainer,
    surfaceContainerLow: AppColors.surfaceContainerLow,
    surfaceContainerLowest: AppColors.surfaceContainerLowest,
    outline: AppColors.outlineStrong,
    outlineVariant: AppColors.outline,
    shadow: AppColors.shadow,
    scrim: AppColors.scrim,
    inverseSurface: AppColors.inverseSurface,
    onInverseSurface: AppColors.onInverseSurface,
    inversePrimary: AppColors.inversePrimary,
  );

  final TextTheme textTheme = const TextTheme(
    displayLarge: AppType.display,
    displayMedium: AppType.display,
    displaySmall: AppType.headline,
    headlineLarge: AppType.headline,
    headlineMedium: AppType.headline,
    headlineSmall: AppType.sectionTitle,
    titleLarge: AppType.title,
    titleMedium: AppType.title,
    titleSmall: AppType.bodyStrong,
    bodyLarge: AppType.body,
    bodyMedium: AppType.body,
    bodySmall: AppType.bodySmall,
    labelLarge: AppType.label,
    labelMedium: AppType.label,
    labelSmall: AppType.label,
  ).apply(
    bodyColor: AppColors.onSurface,
    displayColor: AppColors.onSurface,
  );

  const buttonShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(16)),
  );

  return ThemeData(
    useMaterial3: true,
    fontFamily: AppType.bodyFamily,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.surface,
    textTheme: textTheme,
    iconTheme: const IconThemeData(color: AppColors.onSurface),
    appBarTheme: AppBarTheme(
      backgroundColor: AppColors.primaryDeep,
      surfaceTintColor: AppColors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      foregroundColor: AppColors.jasmine,
      centerTitle: true,
      titleSpacing: AppSpace.md,
      titleTextStyle: AppType.appBar.copyWith(color: AppColors.jasmine),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(88, 52),
        shape: buttonShape,
        textStyle: AppType.button,
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
        elevation: 0,
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: AppSpace.lg,
          vertical: AppSpace.sm,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(88, 50),
        shape: buttonShape,
        textStyle: AppType.button,
        foregroundColor: AppColors.primary,
        backgroundColor: AppColors.surfaceRaised,
        side: BorderSide(
          color: AppColors.primary.withValues(alpha: 0.25),
          width: 1.2,
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        textStyle: AppType.label.copyWith(fontWeight: FontWeight.w700),
        foregroundColor: AppColors.primary,
      ),
    ),
    cardTheme: CardThemeData(
      color: AppColors.surfaceRaised,
      elevation: 0,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(20)),
        side: BorderSide(color: AppColors.outline, width: 1),
      ),
      shadowColor: AppColors.shadow,
      surfaceTintColor: AppColors.transparent,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.surfaceRaised,
      surfaceTintColor: AppColors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(22)),
      ),
      elevation: 12,
      shadowColor: AppColors.shadow.withValues(alpha: 0.3),
      titleTextStyle: AppType.title.copyWith(
        color: AppColors.onSurface,
        fontWeight: FontWeight.w800,
        fontSize: 20,
      ),
      contentTextStyle: AppType.body.copyWith(color: AppColors.onSurfaceMuted),
    ),
    chipTheme: ChipThemeData(
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
      ),
      side: const BorderSide(color: AppColors.outline),
      labelStyle: AppType.label.copyWith(color: AppColors.onSurface),
      backgroundColor: AppColors.surfaceRaised,
      selectedColor: AppColors.primary,
      secondarySelectedColor: AppColors.primary,
      checkmarkColor: AppColors.onPrimary,
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpace.sm,
        vertical: 6,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: const Color(0xFFFFFFFF),
      border: const OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(14)),
        borderSide: BorderSide(color: AppColors.outline),
      ),
      enabledBorder: const OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(14)),
        borderSide: BorderSide(color: AppColors.outline),
      ),
      focusedBorder: const OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(14)),
        borderSide: BorderSide(color: AppColors.primary, width: 1.6),
      ),
      errorBorder: const OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(14)),
        borderSide: BorderSide(color: AppColors.danger, width: 1.4),
      ),
      contentPadding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpace.lg,
        vertical: 14,
      ),
      hintStyle: AppType.body.copyWith(color: AppColors.onSurfaceMuted),
      labelStyle: AppType.body.copyWith(color: AppColors.onSurfaceMuted),
      errorStyle: AppType.label.copyWith(color: AppColors.dangerDeep),
    ),
    dividerTheme: const DividerThemeData(
      color: AppColors.outline,
      thickness: AppStroke.hairline,
      space: AppStroke.hairline,
    ),
    listTileTheme: ListTileThemeData(
      tileColor: AppColors.transparent,
      selectedTileColor: AppColors.surfaceSunken,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(14)),
      ),
      contentPadding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpace.lg,
        vertical: AppSpace.xs,
      ),
      titleTextStyle: AppType.body.copyWith(
        color: AppColors.onSurface,
        fontWeight: FontWeight.w700,
      ),
      subtitleTextStyle: AppType.label.copyWith(
        color: AppColors.onSurfaceMuted,
        fontWeight: FontWeight.w400,
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.surfaceRaised,
      surfaceTintColor: AppColors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      elevation: 0,
      modalElevation: 0,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppColors.surfaceRaised,
      surfaceTintColor: AppColors.transparent,
      elevation: 6,
      indicatorColor: AppColors.primaryContainer,
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return AppType.label.copyWith(color: AppColors.onPrimaryContainer);
        }
        return AppType.label.copyWith(color: AppColors.onSurfaceMuted);
      }),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: AppColors.primary,
      foregroundColor: AppColors.onPrimary,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(16)),
      ),
      elevation: 3,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: AppColors.primaryDeep,
      contentTextStyle: AppType.label.copyWith(color: AppColors.onPrimary),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(14)),
      ),
      behavior: SnackBarBehavior.floating,
    ),
    tooltipTheme: TooltipThemeData(
      decoration: const BoxDecoration(
        color: AppColors.primaryDeep,
        borderRadius: BorderRadius.all(Radius.circular(10)),
      ),
      textStyle: AppType.label.copyWith(color: AppColors.onPrimary),
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpace.md,
        vertical: AppSpace.sm,
      ),
    ),
  );
}
