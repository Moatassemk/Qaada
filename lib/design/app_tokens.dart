import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'motion.dart';

/// Spacing scale: 4, 8, 12, 16, 24, 32.
class AppSpace {
  AppSpace._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;

  static const EdgeInsetsDirectional page =
      EdgeInsetsDirectional.fromSTEB(xl, sm, xl, lg);

  /// Compact padding for the dense side games.
  static const EdgeInsetsDirectional densePage =
      EdgeInsetsDirectional.fromSTEB(lg, sm, lg, lg);
  static const EdgeInsets card = EdgeInsets.all(lg);
  static const EdgeInsetsDirectional screen =
      EdgeInsetsDirectional.symmetric(horizontal: xl);
}

/// Corner radii: 12, 20, 28.
class AppRadius {
  AppRadius._();

  static const double sm = 12;
  static const double md = 20;
  static const double lg = 28;
  static const double pill = 999;
}

/// Stroke widths for borders and dividers.
class AppStroke {
  AppStroke._();

  static const double hairline = 1;
  static const double md = 2;
  static const double card = 4;
}

/// Standard icon sizes.
class AppIconSize {
  AppIconSize._();

  static const double sm = 18;
  static const double md = 24;
  static const double lg = 40;
  static const double xl = 64;
  static const double xxl = 72;
}

/// Three soft, layered elevation levels.
class AppElevation {
  AppElevation._();

  static const List<BoxShadow> level0 = [];

  static const List<BoxShadow> level1 = [
    BoxShadow(color: Color(0x1A0D2F5C), blurRadius: 2, offset: Offset(0, 1)),
    BoxShadow(color: Color(0x0F0D2F5C), blurRadius: 8, offset: Offset(0, 2)),
  ];

  static const List<BoxShadow> level2 = [
    BoxShadow(color: Color(0x240D2F5C), blurRadius: 8, offset: Offset(0, 3)),
    BoxShadow(color: Color(0x140D2F5C), blurRadius: 24, offset: Offset(0, 6)),
  ];

  static const List<BoxShadow> level3 = [
    BoxShadow(color: Color(0x2E0D2F5C), blurRadius: 12, offset: Offset(0, 5)),
    BoxShadow(color: Color(0x1A0D2F5C), blurRadius: 36, offset: Offset(0, 12)),
  ];
}

/// Motion tokens for later tasks.
class AppDurations {
  AppDurations._();

  static const Duration short = AppMotion.short;
  static const Duration medium = AppMotion.medium240;
  static const Duration long = AppMotion.long;
}

class AppCurves {
  AppCurves._();

  static const Curve standard = AppMotion.cardSwapCurve;
  static const Curve emphasized = AppMotion.expressive;
  static const Curve exit = AppMotion.accelerate;
}

/// Backward-compatible names used by screens outside this task.
class AppShadows {
  AppShadows._();

  static const List<BoxShadow> level0 = [];
  static const List<BoxShadow> level1 = AppElevation.level1;
  static const List<BoxShadow> level2 = AppElevation.level2;
  static const List<BoxShadow> level3 = AppElevation.level3;
  static const List<BoxShadow> level4 = AppElevation.level3;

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

  static List<BoxShadow> get card => level2;
  static List<BoxShadow> get glowGold => colored(AppColors.gold, alpha: 0.5);
}

/// Legacy radius names. New code uses [AppRadius].
class AppRadii {
  AppRadii._();

  static const double none = 0;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 12;
  static const double lg = 20;
  static const double xl = 28;
  static const double xxl = 28;
  static const double full = 9999;

  static const double button = md;
  static const double card = xl;
  static const double dialog = xxl;
  static const double chip = full;
  static const double pill = full;
  static const double fab = button;
}
