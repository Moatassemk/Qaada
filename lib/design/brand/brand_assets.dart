import 'package:flutter/material.dart';

import '../app_colors.dart';

/// Approved raster brand art, stored as normal asset files.
class QaadaBrandAssets {
  QaadaBrandAssets._();

  static const String mascotAsset = 'assets/brand/mascot.webp';
  static const String logoAsset = 'assets/brand/logo.webp';
}

/// The boy in the red chechia peeking from the blue Tunisian arch,
/// exactly as in the approved logo.
class QaadaMascotImage extends StatelessWidget {
  const QaadaMascotImage({super.key, this.width = 200, this.borderRadius});

  final double width;
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius ??
        BorderRadius.vertical(
          top: Radius.circular(width * 0.46),
          bottom: Radius.circular(width * 0.10),
        );
    final borderWidth = (width * 0.018).clamp(2.0, 4.0);
    return Container(
      width: width,
      height: width * 0.8125,
      padding: EdgeInsets.all(borderWidth),
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: const LinearGradient(
          colors: [AppColors.jasmine, AppColors.surface],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        border: Border.all(color: AppColors.accentGold, width: borderWidth),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryDeep.withValues(alpha: 0.30),
            blurRadius: width * 0.14,
            offset: Offset(0, width * 0.05),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Image.asset(
          QaadaBrandAssets.mascotAsset,
          width: width,
          height: width * 0.8125,
          fit: BoxFit.cover,
          filterQuality: FilterQuality.high,
          isAntiAlias: true,
          gaplessPlayback: true,
        ),
      ),
    );
  }
}

/// Full approved emblem: circular zellige-ring badge with «قعدة».
class QaadaLogoImage extends StatelessWidget {
  const QaadaLogoImage({super.key, this.width = 260});

  final double width;

  @override
  Widget build(BuildContext context) {
    // Square disc with transparent corners: blends into cream/patterned
    // surfaces, no pasted square edges.
    return Image.asset(
      QaadaBrandAssets.logoAsset,
      width: width,
      height: width,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
      isAntiAlias: true,
      gaplessPlayback: true,
    );
  }
}
