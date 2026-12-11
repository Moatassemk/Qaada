import 'package:flutter/material.dart';

import 'app_colors.dart';

class PackTheme {
  const PackTheme({
    required this.patternPrimary,
    required this.patternSecondary,
    required this.badgeColor,
  });

  final Color patternPrimary;
  final Color patternSecondary;
  final Color badgeColor;
}

const Map<String, PackTheme> packThemes = {
  'basic': PackTheme(
    patternPrimary: AppColors.primaryDeep,
    patternSecondary: AppColors.onPrimary,
    badgeColor: AppColors.primary,
  ),
  'ramadan': PackTheme(
    patternPrimary: AppColors.primaryDeep,
    patternSecondary: AppColors.accentGold,
    badgeColor: AppColors.accentGold,
  ),
};

const PackTheme defaultPackTheme = PackTheme(
  patternPrimary: AppColors.primaryDeep,
  patternSecondary: AppColors.onPrimary,
  badgeColor: AppColors.primary,
);
