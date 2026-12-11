import 'dart:math' as math;

import 'package:flutter/painting.dart';

import 'app_colors.dart';

/// One text/background pair that must meet WCAG AA.
class ContrastPair {
  const ContrastPair({
    required this.label,
    required this.foreground,
    required this.background,
    this.minimum = 4.5,
    this.largeText = false,
  });

  final String label;
  final Color foreground;
  final Color background;
  final double minimum;
  final bool largeText;
}

/// Every text colour used by the app. The test checks each row below.
final List<ContrastPair> contrastPairs = [
  ContrastPair(
    label: 'onSurface / surface',
    foreground: AppColors.onSurface,
    background: AppColors.surface,
  ),
  ContrastPair(
    label: 'onSurfaceMuted / surface',
    foreground: AppColors.onSurfaceMuted,
    background: AppColors.surface,
  ),
  ContrastPair(
    label: 'onSurface / surfaceRaised',
    foreground: AppColors.onSurface,
    background: AppColors.surfaceRaised,
  ),
  ContrastPair(
    label: 'onSurfaceMuted / surfaceRaised',
    foreground: AppColors.onSurfaceMuted,
    background: AppColors.surfaceRaised,
  ),
  ContrastPair(
    label: 'onSurface / surfaceSunken',
    foreground: AppColors.onSurface,
    background: AppColors.surfaceSunken,
  ),
  ContrastPair(
    label: 'primary / surface',
    foreground: AppColors.primary,
    background: AppColors.surface,
  ),
  ContrastPair(
    label: 'primaryDeep / surface',
    foreground: AppColors.primaryDeep,
    background: AppColors.surface,
  ),
  ContrastPair(
    label: 'danger / surface',
    foreground: AppColors.danger,
    background: AppColors.surface,
  ),
  ContrastPair(
    label: 'success / surface',
    foreground: AppColors.success,
    background: AppColors.surface,
  ),
  ContrastPair(
    label: 'onPrimary / primary',
    foreground: AppColors.onPrimary,
    background: AppColors.primary,
  ),
  ContrastPair(
    label: 'onPrimaryDeep / primaryDeep',
    foreground: AppColors.onPrimaryDeep,
    background: AppColors.primaryDeep,
  ),
  ContrastPair(
    label: 'onAccentGold / accentGold',
    foreground: AppColors.onAccentGold,
    background: AppColors.accentGold,
  ),
  ContrastPair(
    label: 'onDanger / danger',
    foreground: AppColors.onDanger,
    background: AppColors.danger,
  ),
  ContrastPair(
    label: 'onSuccess / success',
    foreground: AppColors.onSuccess,
    background: AppColors.success,
  ),
  ContrastPair(
    label: 'onCardTaboo / cardTaboo',
    foreground: AppColors.onCardTaboo,
    background: AppColors.cardTaboo,
  ),
  ContrastPair(
    label: 'onCardCharades / cardCharades',
    foreground: AppColors.onCardCharades,
    background: AppColors.cardCharades,
  ),
  ContrastPair(
    label: 'onTeam / team 1',
    foreground: AppColors.onTeam,
    background: AppColors.team1,
  ),
  ContrastPair(
    label: 'onTeam / team 2',
    foreground: AppColors.onTeam,
    background: AppColors.team2,
  ),
  ContrastPair(
    label: 'onTeam / team 3',
    foreground: AppColors.onTeam,
    background: AppColors.team3,
  ),
  ContrastPair(
    label: 'onTeam / team 4',
    foreground: AppColors.onTeam,
    background: AppColors.team4,
  ),
  for (final (name, color) in <(String, Color)>[
    ('team 1', AppColors.team1),
    ('team 2', AppColors.team2),
    ('team 3', AppColors.team3),
    ('team 4', AppColors.team4),
  ]) ...[
    ContrastPair(
      label: '$name text / white',
      foreground: color,
      background: Color(0xFFFFFFFF),
    ),
    ContrastPair(
      label: 'white text / $name',
      foreground: Color(0xFFFFFFFF),
      background: color,
    ),
    ContrastPair(
      label: '$name text / surface',
      foreground: color,
      background: AppColors.surface,
    ),
    ContrastPair(
      label: '$name text / surfaceRaised',
      foreground: color,
      background: AppColors.surfaceRaised,
    ),
  ],
  for (final (label, color) in <(String, Color)>[
    ('onSurface', AppColors.onSurface),
    ('onSurfaceMuted', AppColors.onSurfaceMuted),
    ('primaryDeep', AppColors.primaryDeep),
  ])
    for (final (surfaceName, surfaceColor) in <(String, Color)>[
      ('white', Color(0xFFFFFFFF)),
      ('surfaceSunken', AppColors.surfaceSunken),
      ('surfaceContainer', Color(0xFFE8D8BA)),
      ('surfaceContainerHigh', Color(0xFFDDCBAE)),
      ('surfaceContainerHighest', Color(0xFFF5E8D0)),
      ('secondaryContainer', Color(0xFFFFE8B4)),
      ('tertiaryContainer', Color(0xFFE7F3EA)),
      ('errorContainer', Color(0xFFFFE3E6)),
      ('successContainer', Color(0xFFE7F3EA)),
    ])
      ContrastPair(
        label: '$label / $surfaceName',
        foreground: color,
        background: surfaceColor,
      ),
  for (final (label, color) in <(String, Color)>[
    ('primary', AppColors.primary),
    ('danger', AppColors.danger),
    ('success', AppColors.success),
  ])
    for (final (surfaceName, surfaceColor) in <(String, Color)>[
      ('white', Color(0xFFFFFFFF)),
      ('surface', AppColors.surface),
      ('surfaceRaised', AppColors.surfaceRaised),
    ])
      ContrastPair(
        label: '$label / $surfaceName',
        foreground: color,
        background: surfaceColor,
      ),
];

double _linearChannel(double value) {
  if (value <= 0.04045) return value / 12.92;
  return math.pow((value + 0.055) / 1.055, 2.4).toDouble();
}

double relativeLuminance(Color color) =>
    0.2126 * _linearChannel(color.r) +
    0.7152 * _linearChannel(color.g) +
    0.0722 * _linearChannel(color.b);

/// WCAG 2.x contrast ratio, from 1:1 to 21:1.
double contrastRatio(Color a, Color b) {
  final la = relativeLuminance(a);
  final lb = relativeLuminance(b);
  final lighter = math.max(la, lb);
  final darker = math.min(la, lb);
  return (lighter + 0.05) / (darker + 0.05);
}
