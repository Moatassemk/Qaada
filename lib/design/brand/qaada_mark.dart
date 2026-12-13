import 'package:flutter/widgets.dart';

import 'qaada_logo.dart';

/// Backwards-compatible entry point for brand render tooling.
///
/// The professional Qaada identity now lives in [QaadaLogoPainter]: red
/// chechia, Tunisian arch, fanned game cards and saffron khatam geometry.
void paintQaadaMark(
  Canvas canvas,
  double size, {
  double diameter = 0.92,
  Color? starColor,
  Color? cardBack,
  Color? cardFront,
  bool cutCards = false,
}) {
  final variant = cutCards
      ? QaadaLogoVariant.monochrome
      : QaadaLogoVariant.icon;
  canvas.save();
  final inset = size * (1 - diameter) / 2;
  canvas.translate(inset, inset);
  QaadaLogoPainter(variant: variant)
      .paint(canvas, Size(size * diameter, size * diameter));
  canvas.restore();
}
