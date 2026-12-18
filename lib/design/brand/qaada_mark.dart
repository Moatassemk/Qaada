import 'package:flutter/widgets.dart';

import 'qaada_logo.dart';

/// Backwards-compatible entry point for brand render tooling.
///
/// The Qaada identity lives in [QaadaLogoPainter]: a red chechia that doubles
/// as a speech bubble, a jasmine blossom and saffron khatam stars on a Sidi
/// Bou Said blue tile.
void paintQaadaMark(
  Canvas canvas,
  double size, {
  double diameter = 0.92,
  Color? starColor,
  Color? cardBack,
  Color? cardFront,
  bool cutCards = false,
}) {
  final variant =
      cutCards ? QaadaLogoVariant.monochrome : QaadaLogoVariant.icon;
  canvas.save();
  final inset = size * (1 - diameter) / 2;
  canvas.translate(inset, inset);
  QaadaLogoPainter(variant: variant)
      .paint(canvas, Size(size * diameter, size * diameter));
  canvas.restore();
}
