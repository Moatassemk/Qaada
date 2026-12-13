import 'package:flutter/widgets.dart';

import '../app_colors.dart';

/// The wordmark «قعدة» set in Lalezar.
///
/// Two customisations:
///  * the joins are thickened by a hairline stroke of the same colour, so the
///    word holds together at 28 px;
///  * one accent: the two dots of the final ة are drawn in gold as diamonds.
///
/// Optional outline and offset shadow give the lockup used on the dark home
/// screen. All optical constants come from a 300 px render of the same string
/// in the same font, measured pixel by pixel.
class QaadaWordmark extends StatelessWidget {
  const QaadaWordmark({
    super.key,
    this.height = 48,
    this.color = AppColors.onSurface,
    this.accentColor = AppColors.accentGold,
    this.outlineColor,
    this.outlineWidth,
    this.shadowColor,
    this.shadowOffset = const Offset(0, 5),
  });

  /// Visual height of the wordmark (ink, not line box) in logical pixels.
  final double height;

  final Color color;
  final Color accentColor;
  final Color? outlineColor;

  /// Outline thickness as a fraction of [height]. Defaults to 4.2 %.
  final double? outlineWidth;
  final Color? shadowColor;
  final Offset shadowOffset;

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'قعدة',
        image: true,
        child: CustomPaint(
          size: Size(height * QaadaWordmarkPainter.aspect, height),
          painter: QaadaWordmarkPainter(
            height: height,
            color: color,
            accentColor: accentColor,
            outlineColor: outlineColor,
            outlineWidth: outlineWidth,
            shadowColor: shadowColor,
            shadowOffset: shadowOffset,
          ),
        ),
      );
}

class QaadaWordmarkPainter extends CustomPainter {
  const QaadaWordmarkPainter({
    required this.height,
    required this.color,
    required this.accentColor,
    this.outlineColor,
    this.outlineWidth,
    this.shadowColor,
    this.shadowOffset = const Offset(0, 5),
  });

  final double height;
  final Color color;
  final Color accentColor;
  final Color? outlineColor;
  final double? outlineWidth;
  final Color? shadowColor;
  final Offset shadowOffset;

  // Measured at fontSize 300: ink 487 x 196, line box 489.9 x 300,
  // ink origin at (-5.05, -7) from the line box origin.
  static const double _inkHeight = 0.6533;
  static const double _inkWidth = 1.6233;

  /// Ink width divided by ink height.
  static const double aspect = _inkWidth / _inkHeight;
  static const double _inkLeft = -0.01683;
  static const double _inkTop = -0.02333;

  // The two dots of ة, as fractions of the line box.
  static const double _dotY = 0.0600;
  static const double _dotX1 = 0.0372;
  static const double _dotX2 = 0.1321;
  static const double _dotW = 0.0980;
  static const double _dotH = 0.1733;

  @override
  void paint(Canvas canvas, Size size) {
    final fontSize = height / _inkHeight;
    final fill = _layout(fontSize);
    final stroke = _layout(
      fontSize,
      foreground: Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = fontSize * 0.008
        ..strokeJoin = StrokeJoin.round
        ..color = color,
    );
    final outline = outlineColor == null
        ? null
        : _layout(
            fontSize,
            foreground: Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = height * (outlineWidth ?? 0.042) * 2
              ..strokeJoin = StrokeJoin.round
              ..color = outlineColor!,
          );
    final shadow =
        shadowColor == null ? null : _layout(fontSize, color: shadowColor!);

    final inkW = _inkWidth * fontSize;
    final inkH = _inkHeight * fontSize;
    final dx = (size.width - inkW) / 2 - _inkLeft * fontSize;
    final dy = (size.height - inkH) / 2 - _inkTop * fontSize;

    canvas.save();
    canvas.translate(dx, dy);

    if (shadow != null) {
      canvas.save();
      canvas.translate(shadowOffset.dx, shadowOffset.dy);
      shadow.paint(canvas, Offset.zero);
      canvas.restore();
    }
    outline?.paint(canvas, Offset.zero);
    stroke.paint(canvas, Offset.zero);
    fill.paint(canvas, Offset.zero);

    final accent = Paint()..color = accentColor;
    final w = fill.width * _dotW;
    final h = fill.height * _dotH;
    final y = fill.height * _dotY;
    for (final fx in [_dotX1, _dotX2]) {
      final centre = Offset(fill.width * fx, y);
      canvas.drawPath(
        Path()
          ..moveTo(centre.dx, centre.dy - h / 2)
          ..lineTo(centre.dx + w / 2, centre.dy)
          ..lineTo(centre.dx, centre.dy + h / 2)
          ..lineTo(centre.dx - w / 2, centre.dy)
          ..close(),
        accent,
      );
    }
    canvas.restore();

    fill.dispose();
    stroke.dispose();
    outline?.dispose();
    shadow?.dispose();
  }

  TextPainter _layout(double fontSize, {Paint? foreground, Color? color}) {
    return TextPainter(
      text: TextSpan(
        text: 'قعدة',
        style: TextStyle(
          fontFamily: 'Lalezar',
          fontSize: fontSize,
          height: 1,
          color: foreground == null ? (color ?? this.color) : null,
          foreground: foreground,
        ),
      ),
      textDirection: TextDirection.rtl,
    )..layout();
  }

  @override
  bool shouldRepaint(QaadaWordmarkPainter old) =>
      old.height != height ||
      old.color != color ||
      old.accentColor != accentColor ||
      old.outlineColor != outlineColor ||
      old.outlineWidth != outlineWidth ||
      old.shadowColor != shadowColor ||
      old.shadowOffset != shadowOffset;
}
