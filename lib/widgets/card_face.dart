import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models.dart';
import '../theme.dart';
import 'zellij_pattern.dart';

double computeCardWordFontSize({
  required String text,
  required double maxWidth,
  required double maxHeight,
  double textScaleFactor = 1,
}) {
  for (var fontSize = 64.0; fontSize >= 32; fontSize -= 1) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: AppType.cardWord.copyWith(fontSize: fontSize),
      ),
      textDirection: TextDirection.rtl,
      textScaler: TextScaler.linear(textScaleFactor),
      maxLines: 2,
    )..layout(maxWidth: maxWidth);
    if (!painter.didExceedMaxLines && painter.height <= maxHeight) {
      return fontSize;
    }
  }
  return 32;
}

class CardFace extends StatelessWidget {
  const CardFace({
    super.key,
    required this.card,
    this.pack,
    this.showAnswer = false,
  });

  final GameCard card;
  final CardPack? pack;
  final bool showAnswer;

  @override
  Widget build(BuildContext context) {
    final isTaboo = card.kind == CardKind.taboo;
    final accent = isTaboo ? AppColors.cardTaboo : AppColors.accentGold;
    final theme = packThemes[pack?.id] ?? defaultPackTheme;
    final packName = pack?.name ?? 'الأساسي';
    final textScale = MediaQuery.textScalerOf(context).scale(1);

    final semanticLabel = isTaboo
        ? '${card.text}. ممنوع تقول: ${card.forbidden.join('، ')}'
        : card.text;

    return Semantics(
      container: true,
      label: semanticLabel,
      child: ExcludeSemantics(
        child: Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: AppColors.cardFace,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: accent, width: 4),
            boxShadow: [
              BoxShadow(
                color: AppColors.primaryDeep.withValues(alpha: 0.15),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
              BoxShadow(
                color: AppColors.primaryDeep.withValues(alpha: 0.10),
                blurRadius: 28,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Stack(
              children: [
                Positioned.fill(
                  child: ZellijPattern(
                    primaryColor: theme.patternPrimary,
                    secondaryColor: theme.patternSecondary,
                    opacity: 0.05,
                    tileSize: 64,
                    lineWidth: 0.9,
                  ),
                ),
                if (!isTaboo)
                  Positioned.fill(
                    child: Center(
                      child: Text(
                        'مثّل',
                        style: AppType.cardBodyCharades.copyWith(
                          color: AppColors.accentGold.withValues(alpha: 0.07),
                        ),
                      ),
                    ),
                  ),
                PositionedDirectional(
                  start: 10,
                  bottom: 8,
                  child: _CornerOrnament(color: accent),
                ),
                PositionedDirectional(
                  end: 10,
                  bottom: 8,
                  child: Transform.flip(
                    flipX: true,
                    child: _CornerOrnament(color: accent),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.all(textScale > 1.5 ? AppSpace.sm : AppSpace.md),
                  child: Column(
                    children: [
                      _CardHeader(
                        label: card.instruction ??
                            (isTaboo ? 'اشرح الكلمة' : 'مثّل بلا كلام'),
                        packName: packName,
                        packColor: theme.badgeColor,
                        isCharades: !isTaboo,
                      ),
                      const SizedBox(height: 8),
                      Expanded(
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final fontSize = computeCardWordFontSize(
                              text: card.text,
                              maxWidth: constraints.maxWidth,
                              maxHeight: constraints.maxHeight,
                              textScaleFactor: textScale,
                            );
                            return Center(
                              child: Text(
                                card.text,
                                textAlign: TextAlign.center,
                                textDirection: TextDirection.rtl,
                                softWrap: true,
                                maxLines: 2,
                                overflow: TextOverflow.clip,
                                style: (isTaboo
                                        ? AppType.cardWordTaboo
                                        : AppType.cardWord)
                                    .copyWith(
                                  fontSize: fontSize,
                                  height: 1.2,
                                  color: AppColors.onSurface,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      if (isTaboo && card.forbidden.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          'ممنوع تقول:',
                          textAlign: TextAlign.center,
                          style: AppType.bodyStrong.copyWith(
                            color: AppColors.danger,
                          ),
                        ),
                        const SizedBox(height: 4),
                        for (final word in card.forbidden)
                          _ForbiddenWordRow(word: word),
                      ],
                      if (showAnswer && card.answer != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          card.answer!,
                          textAlign: TextAlign.center,
                          style: AppType.bodyStrong.copyWith(
                            color: AppColors.success,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CardHeader extends StatelessWidget {
  const _CardHeader({
    required this.label,
    required this.packName,
    required this.packColor,
    required this.isCharades,
  });

  final String label;
  final String packName;
  final Color packColor;
  final bool isCharades;

  @override
  Widget build(BuildContext context) {
    final ribbonColor = isCharades ? AppColors.accentGold : AppColors.cardTaboo;
    final ribbonTextColor =
        isCharades ? AppColors.onAccentGold : AppColors.onCardTaboo;

    return SizedBox(
      height: 48,
      child: Row(
        children: [
          Expanded(
            child: ClipPath(
              clipper: isCharades ? _ScallopedRibbonClipper() : null,
              child: Container(
                height: 48,
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                color: ribbonColor,
                alignment: Alignment.center,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    textAlign: TextAlign.center,
                    style: AppType.bodyStrong.copyWith(
                      color: ribbonTextColor,
                      fontSize: 18,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    packName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                    style: AppType.label.copyWith(
                      color: AppColors.onSurface,
                      fontSize: 14,
                    ),
                  ),
                ),
                const SizedBox(width: 5),
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: packColor,
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ForbiddenWordRow extends StatelessWidget {
  const _ForbiddenWordRow({required this.word});

  final String word;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 40,
      margin: const EdgeInsets.only(bottom: 3),
      padding: const EdgeInsetsDirectional.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: AppColors.danger.withValues(alpha: 0.055),
        border: Border.all(color: AppColors.danger.withValues(alpha: 0.22)),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          const SizedBox(
            width: 24,
            height: 24,
            child: CustomPaint(painter: _StrikeMarkPainter()),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                word,
                maxLines: 1,
                style: AppType.title.copyWith(
                  color: AppColors.onSurface,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StrikeMarkPainter extends CustomPainter {
  const _StrikeMarkPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.danger
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2;
    final circle = size.shortestSide * 0.36;
    final center = Offset(size.width / 2, size.height / 2);
    canvas.drawCircle(center, circle, paint);
    canvas.drawLine(
      Offset(center.dx - circle * 0.72, center.dy + circle * 0.72),
      Offset(center.dx + circle * 0.72, center.dy - circle * 0.72),
      paint..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_StrikeMarkPainter oldDelegate) => false;
}

class _CornerOrnament extends StatelessWidget {
  const _CornerOrnament({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 18,
      height: 18,
      child: CustomPaint(
        painter: _ZelligeStarPainter(color.withValues(alpha: 0.55)),
      ),
    );
  }
}

class _ZelligeStarPainter extends CustomPainter {
  const _ZelligeStarPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final path = Path();
    for (var point = 0; point < 16; point++) {
      final radius = point.isEven ? size.width * 0.48 : size.width * 0.22;
      final angle = -math.pi / 2 + point * math.pi / 8;
      final offset = Offset(
        center.dx + math.cos(angle) * radius,
        center.dy + math.sin(angle) * radius,
      );
      if (point == 0) {
        path.moveTo(offset.dx, offset.dy);
      } else {
        path.lineTo(offset.dx, offset.dy);
      }
    }
    path.close();
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3,
    );
    canvas.drawCircle(center, 1, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_ZelligeStarPainter oldDelegate) =>
      oldDelegate.color != color;
}

class _ScallopedRibbonClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    const scallopWidth = 12.0;
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0);
    for (var x = size.width; x > 0; x -= scallopWidth) {
      final nextX = math.max(0.0, x - scallopWidth);
      path.quadraticBezierTo(
        (x + nextX) / 2,
        size.height - 4,
        nextX,
        size.height,
      );
    }
    return path
      ..lineTo(0, 0)
      ..close();
  }

  @override
  bool shouldReclip(_ScallopedRibbonClipper oldClipper) => false;
}
