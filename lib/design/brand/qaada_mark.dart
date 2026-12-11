import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../app_colors.dart';

/// The Qaada mark: an 8-point khatam star with two cards in the centre.
///
/// This is the vector source for the app icon. All geometry is defined in a
/// 512x512 box and scaled, so one function serves the 24 px launcher icon and
/// the 1024 px store icon.
///
/// The star is built as two overlapping squares: its inner vertices sit at
/// 0.763 of the tip radius, which is what makes it a khatam and not a
/// starburst.
///
/// Draws the mark into a square of [size] logical pixels.
void paintQaadaMark(
  Canvas canvas,
  double size, {
  double diameter = 0.61,
  Color starColor = AppColors.primaryDeep,
  Color cardBack = AppColors.surfaceSunken,
  Color cardFront = AppColors.surfaceRaised,
  bool cutCards = false,
}) {
  const centre = Offset(256, 256);
  final r = 256 * diameter;

  canvas.save();
  canvas.scale(size / 512);

  final star = _starPath(centre, r, r * 0.763);
  final back = _cardPath(centre, r, dx: -r * 0.096, angle: -0.20);
  final front = _cardPath(centre, r, dx: r * 0.096, angle: 0.20);

  if (cutCards) {
    final cut = Path.combine(
      PathOperation.difference,
      star,
      Path.combine(PathOperation.union, back, front),
    );
    canvas.drawPath(cut, Paint()..color = starColor);
  } else {
    canvas.drawPath(star, Paint()..color = starColor);
    canvas.drawPath(back, Paint()..color = cardBack);
    canvas.drawPath(front, Paint()..color = cardFront);
    canvas.drawPath(
      front,
      Paint()
        ..color = starColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.045,
    );
  }

  canvas.restore();
}

Path _starPath(Offset centre, double rOuter, double rInner) {
  final path = Path();
  for (var i = 0; i < 16; i++) {
    final radius = i.isEven ? rOuter : rInner;
    final angle = -math.pi / 2 + i * math.pi / 8;
    final x = centre.dx + radius * math.cos(angle);
    final y = centre.dy + radius * math.sin(angle);
    if (i == 0) {
      path.moveTo(x, y);
    } else {
      path.lineTo(x, y);
    }
  }
  path.close();
  return path;
}

/// A rounded rectangle, rotated about its own centre and moved to [centre].
///
/// Built from explicit points because `Path.transform` is a no-op in the
/// Flutter build this project uses.
Path _cardPath(
  Offset centre,
  double r, {
  required double dx,
  required double angle,
}) {
  final hw = r * 0.487 / 2;
  final hh = r * 0.679 / 2;
  final rad = r * 0.0705;
  final c = Offset(centre.dx + dx, centre.dy);
  final cos = math.cos(angle);
  final sin = math.sin(angle);

  Offset at(double x, double y) =>
      Offset(c.dx + x * cos - y * sin, c.dy + x * sin + y * cos);

  void line(Path p, double x, double y) {
    final o = at(x, y);
    p.lineTo(o.dx, o.dy);
  }

  void quad(Path p, double cx, double cy, double x, double y) {
    final control = at(cx, cy);
    final end = at(x, y);
    p.quadraticBezierTo(control.dx, control.dy, end.dx, end.dy);
  }

  final start = at(-hw + rad, -hh);
  final path = Path()..moveTo(start.dx, start.dy);
  line(path, hw - rad, -hh);
  quad(path, hw, -hh, hw, -hh + rad);
  line(path, hw, hh - rad);
  quad(path, hw, hh, hw - rad, hh);
  line(path, -hw + rad, hh);
  quad(path, -hw, hh, -hw, hh - rad);
  line(path, -hw, -hh + rad);
  quad(path, -hw, -hh, -hw + rad, -hh);
  path.close();
  return path;
}
