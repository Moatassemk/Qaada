import 'package:flutter/material.dart';

import '../app_colors.dart';

/// Approved raster brand art, stored as normal asset files.
class QaadaBrandAssets {
  QaadaBrandAssets._();

  /// شعار التطبيق: الشاشية الحمراء والياسمينة على الأزرق.
  static const String appLogoAsset = 'assets/brand/app_icon_1024.png';
  static const String mascotAsset = appLogoAsset;
  static const String logoAsset = 'assets/brand/logo.webp';
  static const String sadaAsset = 'assets/brand/sada_digital.webp';

  /// SADA Digital navy, to match the logo's own background.
  static const Color sadaNavy = Color(0xFF0A1F44);
}

/// شعار التطبيق (الشاشية والياسمينة) في إطار مربّع بحواف ناعمة.
class QaadaMascotImage extends StatelessWidget {
  const QaadaMascotImage({super.key, this.width = 200, this.borderRadius});

  final double width;
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius ?? BorderRadius.circular(width * 0.22);
    final borderWidth = (width * 0.018).clamp(1.5, 3.0);
    return Container(
      width: width,
      height: width,
      padding: EdgeInsets.all(borderWidth),
      decoration: BoxDecoration(
        borderRadius: radius,
        color: const Color(0xFF0B3B8C),
        border: Border.all(color: AppColors.accentGold, width: borderWidth),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryDeep.withValues(alpha: 0.32),
            blurRadius: width * 0.14,
            offset: Offset(0, width * 0.05),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Image.asset(
          QaadaBrandAssets.appLogoAsset,
          width: width,
          height: width,
          fit: BoxFit.cover,
          filterQuality: FilterQuality.high,
          isAntiAlias: true,
          gaplessPlayback: true,
        ),
      ),
    );
  }
}

/// SADA Digital mark shown only on the splash screen, as a square badge
/// like the original logo (navy square, rounded corners, soft gold edge).
class QaadaLogoImage extends StatelessWidget {
  const QaadaLogoImage({super.key, this.width = 260});

  final double width;

  @override
  Widget build(BuildContext context) {
    final w = width;
    final radius = BorderRadius.circular(w * 0.14);
    final borderWidth = (w * 0.014).clamp(2.0, 4.0);
    return Container(
      width: w,
      height: w,
      padding: EdgeInsets.all(borderWidth),
      decoration: BoxDecoration(
        color: QaadaBrandAssets.sadaNavy,
        borderRadius: radius,
        border: Border.all(color: AppColors.accentGold, width: borderWidth),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryDeep.withValues(alpha: 0.35),
            blurRadius: w * 0.14,
            offset: Offset(0, w * 0.05),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Image.asset(
          QaadaBrandAssets.sadaAsset,
          width: w,
          height: w,
          fit: BoxFit.cover,
          filterQuality: FilterQuality.high,
          isAntiAlias: true,
          gaplessPlayback: true,
        ),
      ),
    );
  }
}
