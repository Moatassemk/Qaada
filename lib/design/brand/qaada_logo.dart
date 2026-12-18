import 'dart:math' as math;

import '../../flutter_material.dart';

import '../app_colors.dart';
import '../app_type.dart';
import 'interactive_qaada_chechia.dart';
import 'qaada_wordmark.dart';

/// Visual treatment for [QaadaLogoMark].
enum QaadaLogoVariant {
  /// Full-bleed launcher/store icon: chechia speech bubble on a night-blue
  /// zellige tile. No rounded corners or transparency.
  icon,

  /// Rounded app tile with shadow, used on splash, home and onboarding.
  badge,

  /// Transparent mark (chechia, speech tail, jasmine) for the Android adaptive
  /// foreground layer.
  foreground,

  /// One-colour white silhouette for Android themed/monochrome icons.
  monochrome,
}

/// The Qaada logo mark.
///
/// The red Tunisian chechia doubles as a speech bubble (a «قعدة» is a gathering
/// where people talk and play), with a cream speech tail, a jasmine blossom and
/// a saffron khatam star field on Sidi Bou Said blue. Designed as the app icon
/// first, so it stays crisp from launcher size to splash scale.
class QaadaLogoMark extends StatelessWidget {
  const QaadaLogoMark({
    super.key,
    this.size = 160,
    this.variant = QaadaLogoVariant.badge,
    this.blinkAmount = 0,
    this.eyeOffset = Offset.zero,
    this.tasselSway = 0,
    this.excitement = 0,
    this.shh = false,
    this.showFace = true,
  });

  final double size;
  final QaadaLogoVariant variant;

  /// 0 = eyes open, 1 = eyes fully closed.
  final double blinkAmount;

  /// Pupil offset in the painter's 512-unit coordinate space.
  final Offset eyeOffset;

  /// Tassel rotation in radians around its anchor.
  final double tasselSway;

  /// 0 = calm identity, 1 = full cheer face and sparkles.
  final double excitement;
  final bool shh;
  final bool showFace;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'شعار قعدة',
      image: true,
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(
          painter: QaadaLogoPainter(
            variant: variant,
            blinkAmount: blinkAmount,
            eyeOffset: eyeOffset,
            tasselSway: tasselSway,
            excitement: excitement,
            shh: shh,
            showFace: showFace,
          ),
        ),
      ),
    );
  }
}

/// Paints the Qaada mark. This is the vector source of truth for the splash,
/// the home lockup and every generated launcher/store icon; see
/// `tool/brand/render_logo_test.dart` and `tool/brand/render_app_icons_test.dart`.
class QaadaLogoPainter extends CustomPainter {
  const QaadaLogoPainter({
    this.variant = QaadaLogoVariant.badge,
    this.blinkAmount = 0,
    this.eyeOffset = Offset.zero,
    this.tasselSway = 0,
    this.excitement = 0,
    this.shh = false,
    this.showFace = true,
  });

  final QaadaLogoVariant variant;
  final double blinkAmount;
  final Offset eyeOffset;
  final double tasselSway;
  final double excitement;
  final bool shh;
  final bool showFace;

  static const Color _red = Color(0xFFD3291F);
  static const Color _redDeep = Color(0xFF8F1A12);
  static const Color _redLight = Color(0xFFF04E35);
  static const Color _tileTop = Color(0xFF2366DB);
  static const Color _tileMid = Color(0xFF1645A8);
  static const Color _tileBottom = Color(0xFF071C4A);
  static const Color _cream = Color(0xFFFFF7E6);
  static const Color _creamShade = Color(0xFFEAD7B4);
  static const Color _ink = Color(0xFF0A1A38);
  static const Color _leaf = Color(0xFF2E7D3A);
  static const Color _leafLight = Color(0xFF52A356);
  static const Color _pink = Color(0xFFFF8A7A);

  static const double _tilt = 0.075;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    canvas.save();
    canvas.scale(size.width / 512, size.height / 512);

    switch (variant) {
      case QaadaLogoVariant.monochrome:
        _paintMonochrome(canvas);
      case QaadaLogoVariant.foreground:
        _paintComposition(canvas);
      case QaadaLogoVariant.icon:
        _paintTile(
          canvas,
          const Rect.fromLTWH(0, 0, 512, 512),
          radius: 0,
          border: false,
        );
        _paintComposition(canvas);
      case QaadaLogoVariant.badge:
        _paintBadgeShadow(canvas);
        _paintTile(
          canvas,
          const Rect.fromLTWH(22, 22, 468, 468),
          radius: 112,
          border: true,
        );
        _paintComposition(canvas);
    }

    canvas.restore();
  }

  // ── Background tile ────────────────────────────────────────────────

  void _paintBadgeShadow(Canvas canvas) {
    final rect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(22, 22, 468, 468),
      const Radius.circular(112),
    );
    canvas.drawRRect(
      rect.shift(const Offset(0, 18)),
      Paint()
        ..color = const Color(0xFF04112B).withValues(alpha: 0.42)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 22),
    );
  }

  void _paintTile(
    Canvas canvas,
    Rect rect, {
    required double radius,
    required bool border,
  }) {
    final tile = RRect.fromRectAndRadius(rect, Radius.circular(radius));
    canvas.save();
    if (radius > 0) canvas.clipRRect(tile);

    // Sidi Bou Said blue depth.
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_tileTop, _tileMid, _tileBottom],
          stops: [0, 0.48, 1],
        ).createShader(rect),
    );

    // Soft light pooling from the upper left.
    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.55, -0.65),
          radius: 1.1,
          colors: [
            Colors.white.withValues(alpha: 0.20),
            Colors.white.withValues(alpha: 0),
          ],
        ).createShader(rect),
    );
    // Deep vignette along the lower right.
    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(0.8, 0.85),
          radius: 0.95,
          colors: [
            Colors.black.withValues(alpha: 0),
            Colors.black.withValues(alpha: 0.26),
          ],
        ).createShader(rect),
    );

    _paintZellige(canvas, rect);
    canvas.restore();

    if (border) {
      // A hairline of warm cream catches the tile edge on dark screens.
      canvas.drawRRect(
        tile.deflate(4),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5
          ..color = _cream.withValues(alpha: 0.30),
      );
      canvas.drawRRect(
        tile.deflate(9),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = AppColors.accentGold.withValues(alpha: 0.38),
      );
    }
  }

  /// Quiet zellige star lattice, embossed into the blue like a Sidi Bou Said
  /// door, kept low-contrast so the mascot always wins.
  void _paintZellige(Canvas canvas, Rect rect) {
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..color = Colors.white.withValues(alpha: 0.055);
    final goldLine = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..color = AppColors.accentGold.withValues(alpha: 0.075);
    const spacing = 108.0;
    var row = 0;
    for (var y = 26.0; y < rect.height + 60; y += spacing * 0.62) {
      final offset = row.isEven ? 0.0 : spacing / 2;
      for (var x = -20.0 + offset; x < rect.width + 40; x += spacing) {
        final centre = Offset(x, y);
        // Only decorate the corners and edges, leaving the centre calm.
        final fromCentre = (centre - const Offset(256, 256)).distance / 256;
        if (fromCentre < 0.58) continue;
        final paint = (row + x.round()).isEven ? line : goldLine;
        canvas.drawPath(_khatam(centre, 34, 15), paint);
        canvas.drawPath(_khatam(centre, 16, 7), paint);
      }
      row++;
    }
    // Four cardinal diamonds between the stars.
    final diamond = Paint()..color = Colors.white.withValues(alpha: 0.05);
    for (var y = 26.0; y < rect.height + 60; y += spacing * 0.62) {
      for (var x = 26.0; x < rect.width + 40; x += spacing / 2) {
        final distance = (Offset(x, y) - const Offset(256, 256)).distance / 256;
        if (distance < 0.62) continue;
        canvas.drawPath(_diamond(Offset(x, y), 5, 5), diamond);
      }
    }
  }

  // ── Composition ────────────────────────────────────────────────────

  void _paintComposition(Canvas canvas) {
    _paintSparkles(canvas, behind: true);

    // Speech tail under the chechia.
    final tail = _tailPath();
    canvas.drawPath(
      tail,
      Paint()
        ..color = const Color(0xFF03102B).withValues(alpha: 0.32)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14),
    );
    canvas.drawPath(
      tail,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFFFFF), _cream, Color(0xFFE8D6B6)],
          stops: [0, 0.55, 1],
        ).createShader(const Rect.fromLTWH(130, 390, 220, 80)),
    );
    // A soft inner crease, not a hard band: the tail reads as folded paper.
    canvas.save();
    canvas.clipPath(tail);
    canvas.drawPath(
      Path()
        ..moveTo(170, 424)
        ..cubicTo(204, 444, 254, 436, 310, 414)
        ..cubicTo(276, 448, 204, 462, 158, 446)
        ..close(),
      Paint()
        ..color = const Color(0xFFD9C39C).withValues(alpha: 0.32)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    canvas.restore();

    // Chechia drop shadow.
    canvas.save();
    canvas.translate(256, 262);
    canvas.rotate(_tilt);
    canvas.translate(-256, -262);
    canvas.drawPath(
      _hatPath().shift(const Offset(4, 16)),
      Paint()
        ..color = const Color(0xFF030F28).withValues(alpha: 0.34)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 16),
    );
    canvas.restore();

    // The tail sits on top of the chechia shadow but under the felt, so it
    // looks like part of the same speech-bubble silhouette.

    _paintChechia(canvas);
    _paintTassel(canvas);
    _paintJasmine(canvas, const Offset(376, 336), 0.92);
    _paintSparkles(canvas, behind: false);
  }

  /// A felt chechia dome: low, wide, rounded crown.
  Path _hatPath() => Path()
    ..moveTo(130, 300)
    ..cubicTo(112, 242, 142, 174, 198, 158)
    ..cubicTo(228, 130, 284, 126, 318, 144)
    ..cubicTo(350, 158, 380, 188, 396, 228)
    ..cubicTo(418, 286, 398, 350, 352, 374)
    ..cubicTo(300, 400, 204, 392, 164, 366)
    ..cubicTo(144, 352, 132, 328, 130, 300)
    ..close();

  /// The speech-bubble tail: a detached, tapered comma that curls below the
  /// chechia, lifting up to the right.
  Path _tailPath() => Path()
    ..moveTo(206, 398)
    ..cubicTo(164, 402, 134, 424, 136, 448)
    ..cubicTo(156, 464, 206, 464, 252, 450)
    ..cubicTo(292, 436, 324, 420, 340, 404)
    ..cubicTo(302, 396, 252, 392, 206, 398)
    ..close();

  void _paintChechia(Canvas canvas) {
    canvas.save();
    canvas.translate(256, 262);
    canvas.rotate(_tilt);
    canvas.translate(-256, -262);

    final hat = _hatPath();

    // Red felt body with a soft upper-left light.
    canvas.drawPath(
      hat,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_redLight, _red, _redDeep],
          stops: [0, 0.46, 1],
        ).createShader(const Rect.fromLTWH(114, 132, 286, 258)),
    );

    canvas.save();
    canvas.clipPath(hat);

    // Glossy highlight on the crown.
    canvas.drawOval(
      Rect.fromCenter(
        center: const Offset(232, 196),
        width: 130,
        height: 48,
      ),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.20)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14),
    );
    canvas.drawPath(
      Path()
        ..moveTo(186, 202)
        ..quadraticBezierTo(236, 166, 304, 170),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: 0.34),
    );
    canvas.drawPath(
      Path()
        ..moveTo(362, 212)
        ..quadraticBezierTo(386, 244, 384, 286),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: 0.20),
    );

    // Rolled cuff: a darker band that wraps the bottom edge like a real
    // chechia rim.
    canvas.drawPath(
      Path()
        ..moveTo(130, 292)
        ..cubicTo(146, 344, 190, 370, 236, 378)
        ..cubicTo(302, 390, 358, 378, 394, 334)
        ..lineTo(410, 430)
        ..lineTo(112, 430)
        ..close(),
      Paint()..color = _redDeep.withValues(alpha: 0.95),
    );
    canvas.drawPath(
      Path()
        ..moveTo(138, 310)
        ..cubicTo(152, 350, 192, 372, 236, 381)
        ..cubicTo(300, 392, 356, 380, 388, 340),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: 0.24),
    );

    _paintFace(canvas);
    canvas.restore();
    canvas.restore();
  }

  void _paintFace(Canvas canvas) {
    if (!showFace) return;
    final blink = blinkAmount.clamp(0.0, 1.0);
    final cheer = excitement.clamp(0.0, 1.0);
    final pupil = Offset(
      eyeOffset.dx.clamp(-7.0, 7.0),
      eyeOffset.dy.clamp(-5.0, 5.0),
    );

    // Warm cheeks.
    for (final cheek in const [Offset(168, 294), Offset(340, 296)]) {
      canvas.drawOval(
        Rect.fromCenter(center: cheek, width: 40, height: 24),
        Paint()..color = _pink.withValues(alpha: 0.46),
      );
    }

    for (final eye in const [Offset(210, 252), Offset(298, 256)]) {
      if (cheer > 0.58 && !shh) {
        canvas.drawPath(
          Path()
            ..moveTo(eye.dx - 22, eye.dy + 6)
            ..quadraticBezierTo(eye.dx, eye.dy - 22, eye.dx + 22, eye.dy + 6),
          Paint()
            ..color = _ink
            ..style = PaintingStyle.stroke
            ..strokeWidth = 9
            ..strokeCap = StrokeCap.round,
        );
        continue;
      }
      final eyeHeight = 56 * (1 - blink * 0.86);
      canvas.drawOval(
        Rect.fromCenter(center: eye, width: 50, height: eyeHeight),
        Paint()..color = _cream,
      );
      if (blink < 0.82) {
        canvas.drawCircle(
          eye + const Offset(2, 2) + pupil,
          18,
          Paint()..color = _ink,
        );
        canvas.drawCircle(
          eye + const Offset(8, -6) + pupil,
          6.5,
          Paint()..color = Colors.white,
        );
        canvas.drawCircle(
          eye + const Offset(-6, 9) + pupil,
          3,
          Paint()..color = Colors.white.withValues(alpha: 0.7),
        );
      } else {
        canvas.drawLine(
          Offset(eye.dx - 17, eye.dy),
          Offset(eye.dx + 17, eye.dy),
          Paint()
            ..color = _ink
            ..strokeWidth = 7
            ..strokeCap = StrokeCap.round,
        );
      }
    }

    if (shh) {
      canvas.save();
      canvas.translate(256, 316);
      canvas.rotate(-0.05);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTRB(-16, -44, 16, 34),
          const Radius.circular(17),
        ),
        Paint()..color = _cream,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTRB(-10, -37, -2, -12),
          const Radius.circular(5),
        ),
        Paint()..color = Colors.white.withValues(alpha: 0.6),
      );
      canvas.restore();
      return;
    }

    if (cheer > 0.28) {
      canvas.drawOval(
        Rect.fromCenter(
          center: const Offset(256, 318),
          width: 46 + cheer * 16,
          height: 24 + cheer * 18,
        ),
        Paint()..color = _ink,
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(256, 322 + cheer * 7),
          width: 32,
          height: 13 + cheer * 8,
        ),
        Paint()..color = _redLight,
      );
    } else {
      canvas.drawPath(
        Path()
          ..moveTo(230, 308)
          ..quadraticBezierTo(256, 346, 290, 312),
        Paint()
          ..color = _ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 9
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  void _paintTassel(Canvas canvas) {
    final sway = tasselSway.clamp(-0.28, 0.28);
    canvas.save();
    // Pivot at the crown where the cord leaves the chechia.
    canvas.translate(336, 192);
    canvas.rotate(sway);
    canvas.translate(-336, -192);

    // Soft shadow on the tile.
    canvas.save();
    canvas.translate(5, 8);
    canvas.drawPath(
      Path()
        ..moveTo(336, 192)
        ..cubicTo(382, 186, 412, 214, 404, 256),
      Paint()
        ..color = const Color(0xFF020B1E).withValues(alpha: 0.30)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 16
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTRB(386, 250, 422, 270),
        const Radius.circular(9),
      ).shift(const Offset(4, 12)),
      Paint()
        ..color = const Color(0xFF020B1E).withValues(alpha: 0.30)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );
    final fringeShadow = Path()
      ..moveTo(392, 274)
      ..lineTo(418, 274)
      ..cubicTo(440, 300, 450, 338, 444, 368)
      ..lineTo(370, 366)
      ..cubicTo(380, 326, 386, 294, 392, 274)
      ..close();
    canvas.drawPath(
      fringeShadow.shift(const Offset(4, 12)),
      Paint()
        ..color = const Color(0xFF020B1E).withValues(alpha: 0.26)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );
    canvas.restore();

    // Cord loop: starts on the crown, curls over the right shoulder.
    final cord = Paint()
      ..color = _ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 11
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(
      Path()
        ..moveTo(336, 192)
        ..cubicTo(382, 186, 412, 214, 404, 256),
      cord,
    );
    canvas.drawCircle(const Offset(336, 192), 8, Paint()..color = _ink);

    // Braided saffron collar.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTRB(386, 246, 422, 266),
        const Radius.circular(9),
      ),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFD46A), AppColors.accentGold, Color(0xFFC47C08)],
        ).createShader(const Rect.fromLTWH(386, 246, 36, 20)),
    );
    canvas.drawLine(
      const Offset(394, 251),
      const Offset(414, 251),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.35)
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round,
    );

    // Tassel skirt: a soft teardrop, wide at the base, ending in three rounded
    // lambs.
    final fringe = Path()
      ..moveTo(392, 266)
      ..lineTo(418, 266)
      ..cubicTo(440, 290, 452, 326, 446, 352)
      ..quadraticBezierTo(438, 368, 426, 356)
      ..quadraticBezierTo(418, 374, 406, 358)
      ..quadraticBezierTo(398, 376, 388, 360)
      ..quadraticBezierTo(378, 370, 368, 354)
      ..cubicTo(376, 322, 384, 292, 392, 266)
      ..close();
    // Soft cream rim light along the left edge of the tassel.
    canvas.drawPath(
      fringe,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF28447E), _ink],
        ).createShader(const Rect.fromLTWH(368, 266, 88, 112)),
    );
    // Strand highlights.
    final strand = Paint()
      ..color = Colors.white.withValues(alpha: 0.20)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    for (final x in const [396.0, 407.0, 418.0]) {
      canvas.drawLine(Offset(x, 280), Offset(x + 3, 348), strand);
    }
    canvas.restore();
  }

  void _paintJasmine(Canvas canvas, Offset centre, double scale) {
    canvas.save();
    canvas.translate(centre.dx, centre.dy);
    canvas.scale(scale);

    // Soft contact shadow.
    canvas.drawCircle(
      const Offset(0, 14),
      54,
      Paint()
        ..color = const Color(0xFF03102B).withValues(alpha: 0.30)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 16),
    );

    // Leaves tucked behind the blossom, fanning to the lower right so they
    // never cross the face or the tail. A small front leaf at the very edge
    // completes the bouquet without covering any petal.
    for (final (angle, length, width) in const [
      (0.62, 88.0, 27.0),
      (1.28, 76.0, 24.0),
      (0.1, 52.0, 19.0),
    ]) {
      canvas.save();
      canvas.rotate(angle);
      final leaf = Path()
        ..moveTo(8, 0)
        ..cubicTo(30, -width, 68, -width * 0.9, length, 0)
        ..cubicTo(68, width * 0.9, 30, width, 8, 0)
        ..close();
      canvas.drawPath(
        leaf,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [_leafLight, _leaf, Color(0xFF1D5B2A)],
          ).createShader(Rect.fromLTWH(8, -width, length, width * 2)),
      );
      canvas.drawPath(
        Path()
          ..moveTo(14, 0)
          ..quadraticBezierTo(length * 0.55, -2, length - 12, 0),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.24)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4,
      );
      canvas.restore();
    }

    // Five cream-white petals.
    for (var i = 0; i < 5; i++) {
      canvas.save();
      canvas.rotate(i * math.pi * 2 / 5 - 0.32);
      final petal = Path()
        ..moveTo(0, -6)
        ..cubicTo(22, -24, 36, -54, 8, -68)
        ..cubicTo(-24, -58, -26, -24, 0, -6)
        ..close();
      canvas.drawPath(
        petal,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: i.isEven
                ? const [Color(0xFFFFFFFF), _cream, _creamShade]
                : const [Color(0xFFFFFCF4), Color(0xFFF4E3C2), _creamShade],
          ).createShader(const Rect.fromLTWH(-28, -70, 60, 68)),
      );
      canvas.drawPath(
        Path()
          ..moveTo(2, -14)
          ..quadraticBezierTo(8, -38, 6, -56),
        Paint()
          ..color = AppColors.goldDeep.withValues(alpha: 0.22)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2,
      );
      canvas.restore();
    }

    // Saffron heart ringed with a little gold halo and a cream stamen ring.
    canvas.drawCircle(
      Offset.zero,
      20,
      Paint()..color = AppColors.goldDeep.withValues(alpha: 0.30),
    );
    canvas.drawCircle(
      Offset.zero,
      15,
      Paint()..color = _cream,
    );
    canvas.drawCircle(
      Offset.zero,
      12,
      Paint()..color = AppColors.goldDeep,
    );
    canvas.drawCircle(
      Offset.zero,
      8.5,
      Paint()..color = AppColors.accentGold,
    );
    canvas.drawCircle(
      const Offset(-2.5, -2.5),
      3,
      Paint()..color = Colors.white.withValues(alpha: 0.85),
    );
    canvas.restore();
  }

  void _paintSparkles(Canvas canvas, {required bool behind}) {
    if (behind) {
      final gold = Paint()..color = AppColors.accentGold.withValues(alpha: 0.9);
      final white = Paint()..color = Colors.white.withValues(alpha: 0.75);
      // Two hero sparkles in the open top corners and a few pepper dots.
      canvas.drawPath(_star4(const Offset(420, 136), 18, 5.5), gold);
      canvas.drawPath(_star4(const Offset(432, 392), 14, 4.4), white);
      canvas.drawPath(_star4(const Offset(120, 118), 13, 4.2), white);
      canvas.drawCircle(const Offset(452, 232), 4, white);
      canvas.drawCircle(const Offset(96, 250), 3.5, white);
      canvas.drawCircle(const Offset(324, 52), 3, gold);
    } else {
      final boosted = 0.5 + excitement.clamp(0.0, 1.0) * 0.5;
      final white = Paint()
        ..color = Colors.white.withValues(alpha: 0.82 * boosted);
      final gold = Paint()
        ..color = AppColors.accentGold.withValues(alpha: 0.95 * boosted);
      if (excitement > 0.35) {
        canvas.drawPath(_star4(const Offset(136, 228), 11, 3.6), gold);
        canvas.drawPath(_star4(const Offset(448, 300), 10, 3.4), white);
        canvas.drawCircle(const Offset(208, 94), 3.5, gold);
      }
    }
  }

  // ── Monochrome ─────────────────────────────────────────────────────

  void _paintMonochrome(Canvas canvas) {
    final white = Paint()..color = Colors.white;

    final matrix = Matrix4.identity()
      ..translateByDouble(256, 262, 0, 1)
      ..rotateZ(_tilt)
      ..translateByDouble(-256, -262, 0, 1);
    final tiltedHat = _hatPath().transform(matrix.storage);
    final silhouette = Path.combine(
      PathOperation.union,
      tiltedHat,
      _tailPath(),
    );

    // Tassel silhouette.
    final tassel = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTRB(386, 246, 422, 268),
          const Radius.circular(9),
        ),
      )
      ..addPath(
        Path()
          ..moveTo(392, 260)
          ..lineTo(418, 262)
          ..cubicTo(440, 290, 452, 326, 446, 352)
          ..quadraticBezierTo(438, 368, 426, 356)
          ..quadraticBezierTo(418, 374, 406, 358)
          ..quadraticBezierTo(398, 376, 388, 360)
          ..quadraticBezierTo(378, 370, 368, 354)
          ..cubicTo(376, 322, 384, 292, 392, 260)
          ..close(),
        Offset.zero,
      );
    final full = Path.combine(PathOperation.union, silhouette, tassel);

    // Jasmine silhouette merged into the speech-bubble mark.
    final flower = Path();
    for (var i = 0; i < 5; i++) {
      final angle = i * math.pi * 2 / 5 - 0.32;
      final c = Offset(
        372 + math.cos(angle + math.pi / 2) * 30,
        336 + math.sin(angle + math.pi / 2) * 30,
      );
      flower.addOval(
        Rect.fromCenter(center: c, width: 40, height: 48),
      );
    }
    flower.addOval(Rect.fromCircle(center: const Offset(372, 336), radius: 22));
    final mono = Path.combine(PathOperation.union, full, flower);
    canvas.drawPath(mono, white);
  }

  // ── Helpers ────────────────────────────────────────────────────────

  Path _khatam(Offset centre, double outer, double inner) {
    final path = Path();
    for (var i = 0; i < 16; i++) {
      final radius = i.isEven ? outer : inner;
      final angle = -math.pi / 2 + i * math.pi / 8;
      final point = Offset(
        centre.dx + radius * math.cos(angle),
        centre.dy + radius * math.sin(angle),
      );
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    return path..close();
  }

  Path _star4(Offset centre, double outer, double inner) {
    final path = Path();
    for (var i = 0; i < 8; i++) {
      final radius = i.isEven ? outer : inner;
      final angle = -math.pi / 2 + i * math.pi / 4;
      final point = Offset(
        centre.dx + radius * math.cos(angle),
        centre.dy + radius * math.sin(angle),
      );
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    return path..close();
  }

  Path _diamond(Offset centre, double w, double h) => Path()
    ..moveTo(centre.dx, centre.dy - h)
    ..lineTo(centre.dx + w, centre.dy)
    ..lineTo(centre.dx, centre.dy + h)
    ..lineTo(centre.dx - w, centre.dy)
    ..close();

  @override
  bool shouldRepaint(QaadaLogoPainter oldDelegate) =>
      oldDelegate.variant != variant ||
      oldDelegate.blinkAmount != blinkAmount ||
      oldDelegate.eyeOffset != eyeOffset ||
      oldDelegate.tasselSway != tasselSway ||
      oldDelegate.excitement != excitement ||
      oldDelegate.shh != shh ||
      oldDelegate.showFace != showFace;
}

/// Logo mark + «قعدة» wordmark, optionally with the product tagline.
class QaadaLogoLockup extends StatelessWidget {
  const QaadaLogoLockup({
    super.key,
    this.markSize = 168,
    this.wordmarkHeight = 64,
    this.showTagline = true,
    this.onDark = true,
    this.interactiveChechia = true,
  });

  final double markSize;
  final double wordmarkHeight;
  final bool showTagline;
  final bool onDark;
  final bool interactiveChechia;

  @override
  Widget build(BuildContext context) {
    final foreground = onDark ? AppColors.cardFace : AppColors.primaryDeep;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (interactiveChechia)
          InteractiveQaadaChechia(size: markSize)
        else
          QaadaLogoMark(size: markSize),
        SizedBox(height: markSize * 0.10),
        QaadaWordmark(
          height: wordmarkHeight,
          color: foreground,
          accentColor: AppColors.accentGold,
          outlineColor: onDark ? AppColors.primaryDeep : null,
          outlineWidth: onDark ? 0.030 : null,
          shadowColor: onDark ? AppColors.primary : null,
          shadowOffset: const Offset(0, 5),
        ),
        if (showTagline) ...[
          const SizedBox(height: 8),
          Text(
            'لعبة اللمّة بالدارجة',
            textAlign: TextAlign.center,
            style: AppType.body.copyWith(
              color: foreground.withValues(alpha: 0.94),
              fontWeight: FontWeight.w700,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ],
    );
  }
}

/// Elegant studio credit used on splash, home and onboarding.
class DeveloperCredit extends StatelessWidget {
  const DeveloperCredit({super.key, this.onDark = true, this.compact = false});

  final bool onDark;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final muted = (onDark ? AppColors.cardFace : AppColors.primaryDeep)
        .withValues(alpha: 0.78);
    final line = AppColors.accentGold.withValues(alpha: onDark ? 0.72 : 0.9);
    return Semantics(
      label: 'Developed by ElkouzPROD',
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            _CreditLine(color: line, width: compact ? 22 : 34),
            const SizedBox(width: 8),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: 'Developed by  ',
                        style: TextStyle(
                          fontFamily: AppType.bodyFamily,
                          fontSize: compact ? 11 : 12,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1.15,
                          color: muted,
                        ),
                      ),
                      TextSpan(
                        text: 'ElkouzPROD',
                        style: TextStyle(
                          fontFamily: AppType.bodyFamily,
                          fontSize: compact ? 12 : 13,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.35,
                          color: AppColors.accentGold,
                        ),
                      ),
                    ],
                  ),
                  maxLines: 1,
                  textDirection: TextDirection.ltr,
                ),
              ),
            ),
            const SizedBox(width: 8),
            _CreditLine(color: line, width: compact ? 22 : 34),
          ],
        ),
      ),
    );
  }
}

class _CreditLine extends StatelessWidget {
  const _CreditLine({required this.color, required this.width});

  final Color color;
  final double width;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: width, height: 1, color: color),
        const SizedBox(width: 5),
        Transform.rotate(
          angle: math.pi / 4,
          child: Container(width: 5, height: 5, color: color),
        ),
      ],
    );
  }
}
