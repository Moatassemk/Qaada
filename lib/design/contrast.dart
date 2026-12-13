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
  // Ink and muted ink on the three surfaces.
  for (final (name, surface) in <(String, Color)>[
    ('surface', AppColors.surface),
    ('surfaceRaised', AppColors.surfaceRaised),
    ('surfaceSunken', AppColors.surfaceSunken),
  ]) ...[
    ContrastPair(
      label: 'onSurface / $name',
      foreground: AppColors.onSurface,
      background: surface,
    ),
    ContrastPair(
      label: 'onSurfaceMuted / $name',
      foreground: AppColors.onSurfaceMuted,
      background: surface,
    ),
  ],

  // Brand ink on cream.
  for (final (label, color) in <(String, Color)>[
    ('primary', AppColors.primary),
    ('primaryDeep', AppColors.primaryDeep),
    ('danger', AppColors.danger),
    ('dangerDeep', AppColors.dangerDeep),
    ('success', AppColors.success),
  ])
    for (final (surfaceName, surface) in <(String, Color)>[
      ('surface', AppColors.surface),
      ('surfaceRaised', AppColors.surfaceRaised),
    ])
      ContrastPair(
        label: '$label / $surfaceName',
        foreground: color,
        background: surface,
      ),

  // Forbidden words on the pale pink row.
  ContrastPair(
    label: 'dangerDeep / danger row',
    foreground: AppColors.dangerDeep,
    background: Color(0xFFF9E3DF),
  ),
  ContrastPair(
    label: 'onErrorContainer / errorContainer',
    foreground: AppColors.onErrorContainer,
    background: AppColors.errorContainer,
  ),

  // Solid fills with white text.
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
    label: 'onAccentGold / accentGold',
    foreground: AppColors.onAccentGold,
    background: AppColors.accentGold,
  ),

  // Light ink on the dark home ground.
  ContrastPair(
    label: 'onPrimary / primaryDeep',
    foreground: AppColors.onPrimary,
    background: AppColors.primaryDeep,
  ),
  ContrastPair(
    label: 'accentGold / primaryDeep',
    foreground: AppColors.accentGold,
    background: AppColors.primaryDeep,
  ),

  // Team fills and team text on cream.
  for (final (name, color) in <(String, Color)>[
    ('team 1', AppColors.team1),
    ('team 2', AppColors.team2),
    ('team 3', AppColors.team3),
    ('team 4', AppColors.team4),
  ]) ...[
    ContrastPair(
      label: 'onTeam / $name',
      foreground: AppColors.onTeam,
      background: color,
    ),
    ContrastPair(
      label: '$name text / white',
      foreground: color,
      background: const Color(0xFFFFFFFF),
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
