import 'dart:math' as math;
import 'dart:ui';

/// Icon concept painters. All coordinates are in a 512x512 design space.
/// Content stays inside a circle of radius 169 around the centre, which is
/// the adaptive-icon safe zone (66% of 512).

const Color kDeepBlue = Color(0xFF0D2F5C);
const Color kGold = Color(0xFFF2B134);
const Color kInk = Color(0xFF1B2433);
const Color kRed = Color(0xFFC51F38);
const Color kSand = Color(0xFFFFF4E0);
const Color kCard = Color(0xFFFFFCF5);

Paint _fill(Color color) => Paint()..color = color;

void _bg(Canvas c, Color color) {
  c.drawRect(const Rect.fromLTWH(0, 0, 512, 512), _fill(color));
}

/// A. The letter ق as a speech bubble, its two dots as eyes.
void paintConceptA(Canvas c) {
  _bg(c, kDeepBlue);

  // Speech tail, merged with the ring below.
  final tail = Path()
    ..moveTo(152, 306)
    ..lineTo(146, 374)
    ..lineTo(220, 360)
    ..close();
  c.drawPath(tail, _fill(kGold));

  // The bowl of ق: a thick ring.
  c.drawCircle(
    const Offset(256, 280),
    84,
    Paint()
      ..color = kGold
      ..style = PaintingStyle.stroke
      ..strokeWidth = 48,
  );

  // The two dots of ق, drawn as eyes.
  c.drawCircle(const Offset(214, 126), 22, _fill(kGold));
  c.drawCircle(const Offset(298, 126), 22, _fill(kGold));
  c.drawCircle(const Offset(214, 126), 8.5, _fill(kInk));
  c.drawCircle(const Offset(298, 126), 8.5, _fill(kInk));
}

/// B. A tea glass from the side, its steam forming a speech bubble.
void paintConceptB(Canvas c) {
  _bg(c, kRed);

  final glass = Path()
    ..moveTo(170, 240)
    ..lineTo(342, 240)
    ..lineTo(318, 396)
    ..quadraticBezierTo(314, 412, 294, 412)
    ..lineTo(218, 412)
    ..quadraticBezierTo(198, 412, 194, 396)
    ..close();

  c.drawPath(glass, _fill(kSand));

  // Tea inside the glass.
  c.save();
  c.clipPath(glass);
  c.drawRect(const Rect.fromLTRB(0, 322, 512, 512), _fill(kGold));
  c.restore();

  // Steam, drawn as a speech bubble.
  final bubble = Path()
    ..addRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTRB(188, 96, 324, 190),
        const Radius.circular(46),
      ),
    );
  final bubbleTail = Path()
    ..moveTo(238, 176)
    ..lineTo(214, 234)
    ..lineTo(280, 186)
    ..close();
  c.drawPath(
    Path.combine(PathOperation.union, bubble, bubbleTail),
    _fill(kCard),
  );
}

/// C. An 8-point zellige star whose centre is a pair of cards.
void paintConceptC(Canvas c) {
  _bg(c, kGold);

  const centre = Offset(256, 256);
  const rOuter = 156.0;
  // A khatam star is two squares: the inner vertices sit at 0.765 of the tip.
  const rInner = 119.0;
  final star = Path();
  for (var i = 0; i < 16; i++) {
    final r = i.isEven ? rOuter : rInner;
    final a = -math.pi / 2 + i * math.pi / 8;
    final p = Offset(
      centre.dx + r * math.cos(a),
      centre.dy + r * math.sin(a),
    );
    if (i == 0) {
      star.moveTo(p.dx, p.dy);
    } else {
      star.lineTo(p.dx, p.dy);
    }
  }
  star.close();
  c.drawPath(star, _fill(kDeepBlue));

  // Two cards in the middle.
  c.save();
  c.translate(centre.dx - 15, centre.dy);
  c.rotate(-0.20);
  c.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: 76, height: 106),
      const Radius.circular(11),
    ),
    _fill(kSand),
  );
  c.restore();

  c.save();
  c.translate(centre.dx + 15, centre.dy);
  c.rotate(0.20);
  c.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: 76, height: 106),
      const Radius.circular(11),
    ),
    Paint()
      ..color = kCard
      ..style = PaintingStyle.fill,
  );
  c.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: 76, height: 106),
      const Radius.circular(11),
    ),
    Paint()
      ..color = kDeepBlue
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7,
  );
  c.restore();
}
