import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models.dart';
import '../theme.dart';
import 'fun_motion.dart';

double computeCardWordFontSize({
  required String text,
  required double maxWidth,
  required double maxHeight,
  double textScaleFactor = 1,
  int maxLines = 2,
}) {
  for (var fontSize = 64.0; fontSize >= 28; fontSize -= 1) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: AppType.cardWord.copyWith(fontSize: fontSize),
      ),
      textDirection: TextDirection.rtl,
      textScaler: TextScaler.linear(textScaleFactor),
      maxLines: maxLines,
    )..layout(maxWidth: maxWidth);
    if (!painter.didExceedMaxLines && painter.height <= maxHeight) {
      return fontSize;
    }
  }
  return 28;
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
    final theme = packThemes[pack?.id] ?? defaultPackTheme;
    final packName = pack?.name ?? 'الأساسي';
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final maxLines = isTaboo ? 2 : 4;

    final performerLabel = card.performerLabel;
    final semanticLabel = isTaboo
        ? '${card.text}'
            '${performerLabel == null ? '' : '. $performerLabel'}'
            '${card.forbidden.isEmpty ? '' : '. ممنوع تقول: ${card.forbidden.join('، ')}'}'
        : card.text;

    return Semantics(
      container: true,
      label: semanticLabel,
      child: ExcludeSemantics(
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.35,
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            decoration: BoxDecoration(
              color: AppColors.cardFace,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: (isTaboo ? AppColors.primary : AppColors.accentGold)
                    .withValues(alpha: 0.35),
              ),
              boxShadow: AppElevation.level2,
            ),
            child: LayoutBuilder(builder: (context, box) {
              final tight = box.maxHeight < 430;
              return Column(
                children: [
                  _CategoryPill(
                    label: _categoryLabel(card, isTaboo),
                    isTaboo: isTaboo,
                  ),
                  const SizedBox(height: 6),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final fontSize = computeCardWordFontSize(
                          text: card.text,
                          maxWidth: constraints.maxWidth,
                          maxHeight: constraints.maxHeight,
                          textScaleFactor: textScale,
                          maxLines: maxLines,
                        );
                        return Center(
                          child: Text(
                            card.text,
                            textAlign: TextAlign.center,
                            textDirection: TextDirection.rtl,
                            softWrap: true,
                            maxLines: maxLines,
                            overflow: TextOverflow.clip,
                            style: (isTaboo
                                    ? AppType.cardWordTaboo
                                    : AppType.cardWord)
                                .copyWith(
                              fontSize: fontSize,
                              height: 1.2,
                              color: AppColors.primaryDeep,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  if (performerLabel != null) ...[
                    const SizedBox(height: 2),
                    QaadaEntrance(
                      child: _PerformerChip(label: performerLabel),
                    ),
                    const SizedBox(height: 2),
                  ],
                  if (!tight) const SizedBox(height: 2),
                  if (isTaboo && card.forbidden.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      'ممنوع تقول:',
                      textAlign: TextAlign.center,
                      style: AppType.bodyStrong.copyWith(
                        color: AppColors.dangerDeep,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 4),
                    for (final word in card.forbidden)
                      _ForbiddenWordRow(word: word, compact: tight),
                  ],
                  if (showAnswer && card.answer != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      card.answer!,
                      textAlign: TextAlign.center,
                      style: AppType.bodyStrong.copyWith(
                        color: AppColors.successDeep,
                      ),
                    ),
                  ],
                  if (!tight) const SizedBox(height: 6),
                  if (!tight) _PackTag(name: packName, color: theme.badgeColor),
                ],
              );
            }),
          ),
        ),
      ),
    );
  }

  String _categoryLabel(GameCard card, bool isTaboo) {
    final instruction = card.instruction;
    if (instruction != null && instruction.length <= 22) return instruction;
    if (pack?.id == 'forehead') return 'على جبينك';
    return isTaboo ? 'اشرح الكلمة' : 'مثّل بلا كلام';
  }
}

/// شارة اسم المغنّي في كروت «دندن الأغنية»: تلميح للي يدندن برك،
/// خاطر الكارت في يدّو والفريق ما يشوفوش.
class _PerformerChip extends StatelessWidget {
  const _PerformerChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 280),
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpace.md,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: AppColors.accentGold.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(
          color: AppColors.accentGold.withValues(alpha: 0.55),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.mic_rounded,
            size: 16,
            color: AppColors.primaryDeep,
          ),
          const SizedBox(width: 6),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                textDirection: TextDirection.rtl,
                style: AppType.label.copyWith(
                  color: AppColors.primaryDeep,
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryPill extends StatelessWidget {
  const _CategoryPill({required this.label, required this.isTaboo});

  final String label;
  final bool isTaboo;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 240),
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpace.md,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: isTaboo ? AppColors.primary : AppColors.accentGold,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          label,
          maxLines: 1,
          style: AppType.label.copyWith(
            color: isTaboo ? AppColors.onPrimary : AppColors.onAccentGold,
            fontWeight: FontWeight.w700,
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}

class _ForbiddenWordRow extends StatelessWidget {
  const _ForbiddenWordRow({required this.word, this.compact = false});

  final String word;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: compact ? 27 : 32,
      margin: const EdgeInsets.only(bottom: 3),
      padding: const EdgeInsetsDirectional.symmetric(horizontal: AppSpace.sm),
      decoration: BoxDecoration(
        color: AppColors.errorContainer,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          const SizedBox(
            width: 22,
            height: 22,
            child: CustomPaint(painter: _StrikeMarkPainter()),
          ),
          const SizedBox(width: AppSpace.sm),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                word,
                maxLines: 1,
                style: AppType.title.copyWith(
                  color: AppColors.dangerDeep,
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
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
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    final circle = size.shortestSide * 0.37;
    final center = Offset(size.width / 2, size.height / 2);
    canvas.drawCircle(center, circle, paint);
    canvas.drawLine(
      Offset(center.dx - circle * 0.7, center.dy + circle * 0.7),
      Offset(center.dx + circle * 0.7, center.dy - circle * 0.7),
      paint,
    );
  }

  @override
  bool shouldRepaint(_StrikeMarkPainter oldDelegate) => false;
}

class _PackTag extends StatelessWidget {
  const _PackTag({required this.name, required this.color});

  final String name;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppType.label.copyWith(
            color: AppColors.onSurfaceMuted,
            fontSize: 12.5,
          ),
        ),
        const SizedBox(width: 5),
        CustomPaint(
          size: const Size.square(12),
          painter: _StarPainter(color),
        ),
      ],
    );
  }
}

class _StarPainter extends CustomPainter {
  const _StarPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = size.center(Offset.zero);
    final outer = size.shortestSide / 2;
    final inner = outer * 0.42;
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
    canvas.drawPath(path..close(), Paint()..color = color);
  }

  @override
  bool shouldRepaint(_StarPainter oldDelegate) => oldDelegate.color != color;
}
