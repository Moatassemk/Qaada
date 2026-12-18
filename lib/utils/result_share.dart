import 'dart:ui' as ui;

import '../flutter_material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../data/game_results.dart';
import '../theme.dart';

/// بيانات كارت النتيجة اللي يتبعث كصورة (واتساب/أي تطبيق).
class ResultShareData {
  const ResultShareData({
    required this.gameTitle,
    required this.headline,
    required this.playedAt,
    this.winnerName,
    this.scores = const [],
    this.detail,
  });

  factory ResultShareData.fromRound(GameRoundRecord record) {
    final pairs = <(String, int)>[
      for (var i = 0; i < record.teams.length && i < record.scores.length; i++)
        (record.teams[i], record.scores[i]),
    ];
    return ResultShareData(
      gameTitle: record.gameTitle,
      headline: record.gameId == dailyChallengeGameId
          ? 'نتيجة تحدي اليوم'
          : record.winnerName != null
              ? 'مبروك للفريق'
              : 'نتيجة الجولة',
      winnerName: record.winnerName,
      scores: pairs,
      detail: record.detail ?? record.summary,
      playedAt: record.playedAt,
    );
  }

  final String gameTitle;
  final String headline;
  final DateTime playedAt;
  final String? winnerName;
  final List<(String, int)> scores;
  final String? detail;

  String get dateLabel {
    final month = playedAt.month.toString().padLeft(2, '0');
    final day = playedAt.day.toString().padLeft(2, '0');
    return '${playedAt.year}/$month/$day';
  }

  String get shareText {
    final buffer = StringBuffer()
      ..writeln('قعدة — $gameTitle')
      ..writeln(headline);
    if (winnerName != null && winnerName!.isNotEmpty) {
      buffer.writeln(winnerName);
    }
    if (scores.isNotEmpty) {
      buffer.writeln(
        scores.map((pair) => '${pair.$1}: ${pair.$2}').join(' · '),
      );
    } else if (detail != null && detail!.isNotEmpty) {
      buffer.writeln(detail);
    }
    buffer.write('العب قعدة مع صحابك 🎉');
    return buffer.toString();
  }
}

/// للاختبارات: بديل على مشاركة النظام.
Future<void> Function(ResultShareData data, Uint8List png, String text)?
    debugResultSharer;

/// يرسم كارت النتيجة 1080×1080 ويرجّع PNG.
Future<Uint8List> renderResultCardPng(ResultShareData data) async {
  const size = 1080.0;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final rect = const Rect.fromLTWH(0, 0, size, size);

  // خلفية متدرّجة + دوائر زينة.
  canvas.drawRect(
    rect,
    Paint()
      ..shader = ui.Gradient.linear(
        Offset.zero,
        const Offset(size, size),
        const [AppColors.primaryDeep, AppColors.primary, Color(0xFF1F6F43)],
        const [0.0, 0.58, 1.0],
      ),
  );
  canvas.drawCircle(
    const Offset(940, 120),
    220,
    Paint()..color = AppColors.accentGold.withValues(alpha: 0.18),
  );
  canvas.drawCircle(
    const Offset(90, 960),
    190,
    Paint()..color = Colors.white.withValues(alpha: 0.07),
  );

  // الكارت الكريمي في الوسط.
  final cardRect = RRect.fromRectAndRadius(
    const Rect.fromLTWH(64, 74, 952, 932),
    const Radius.circular(56),
  );
  canvas.drawRRect(
    cardRect.shift(const Offset(0, 14)),
    Paint()..color = Colors.black.withValues(alpha: 0.18),
  );
  canvas.drawRRect(cardRect, Paint()..color = const Color(0xFFFFF8EA));
  canvas.drawRRect(
    cardRect,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..color = AppColors.accentGold,
  );

  // شعار «قعدة» أعلى الكارت.
  _paintPill(
    canvas,
    text: 'قعدة',
    center: const Offset(540, 146),
    background: AppColors.primary,
    foreground: AppColors.onPrimary,
    fontSize: 34,
    horizontalPadding: 34,
    verticalPadding: 10,
  );

  var y = 212.0;
  y += _paintText(
    canvas,
    data.gameTitle,
    y: y,
    maxWidth: 800,
    style: const TextStyle(
      fontFamily: 'Cairo',
      fontSize: 46,
      fontWeight: FontWeight.w900,
      color: AppColors.primaryDeep,
      height: 1.25,
    ),
  );
  y += 14;
  y += _paintText(
    canvas,
    data.headline,
    y: y,
    maxWidth: 800,
    style: const TextStyle(
      fontFamily: 'Cairo',
      fontSize: 30,
      fontWeight: FontWeight.w700,
      color: AppColors.onSurfaceMuted,
      height: 1.3,
    ),
  );

  if (data.winnerName != null && data.winnerName!.isNotEmpty) {
    y += 8;
    y += _paintText(
      canvas,
      data.winnerName!,
      y: y,
      maxWidth: 820,
      style: const TextStyle(
        fontFamily: 'Cairo',
        fontSize: 62,
        fontWeight: FontWeight.w900,
        color: AppColors.primary,
        height: 1.25,
      ),
    );
  }

  if (data.scores.isNotEmpty) {
    y += 34;
    for (var i = 0; i < data.scores.length; i++) {
      final pair = data.scores[i];
      final rowRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(150, y, 780, 92),
        const Radius.circular(26),
      );
      final color = i == 0 ? AppColors.primary : AppTeams.color(i);
      canvas.drawRRect(
        rowRect,
        Paint()..color = color.withValues(alpha: 0.12),
      );
      canvas.drawRRect(
        rowRect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = color.withValues(alpha: 0.55),
      );
      _paintTextLeft(
        canvas,
        pair.$1,
        left: 190,
        centerY: y + 46,
        maxWidth: 500,
        style: const TextStyle(
          fontFamily: 'Cairo',
          fontSize: 34,
          fontWeight: FontWeight.w800,
          color: AppColors.onSurface,
        ),
      );
      _paintText(
        canvas,
        '${pair.$2}',
        y: y + 12,
        maxWidth: 160,
        alignRightAt: 890,
        style: TextStyle(
          fontFamily: 'Cairo',
          fontSize: 46,
          fontWeight: FontWeight.w900,
          color: color,
        ),
      );
      y += 108;
    }
  } else if (data.detail != null && data.detail!.isNotEmpty) {
    y += 44;
    _paintPill(
      canvas,
      text: data.detail!,
      center: Offset(540, y + 54),
      background: AppColors.accentGold.withValues(alpha: 0.22),
      foreground: AppColors.primaryDeep,
      fontSize: 58,
      horizontalPadding: 46,
      verticalPadding: 18,
    );
    y += 130;
  }

  // النتيجة النصية القصيرة (كان ما فماش scores) تحت.
  if (data.scores.isNotEmpty &&
      data.detail != null &&
      data.detail!.isNotEmpty) {
    y += 8;
    y += _paintText(
      canvas,
      data.detail!,
      y: y,
      maxWidth: 760,
      style: const TextStyle(
        fontFamily: 'Cairo',
        fontSize: 28,
        fontWeight: FontWeight.w700,
        color: AppColors.onSurfaceMuted,
        height: 1.3,
      ),
    );
  }

  _paintText(
    canvas,
    '${data.dateLabel}  •  لعبة اللمّة بالدارجة',
    y: 916,
    maxWidth: 800,
    style: const TextStyle(
      fontFamily: 'Cairo',
      fontSize: 26,
      fontWeight: FontWeight.w700,
      color: AppColors.onSurfaceMuted,
    ),
  );

  final picture = recorder.endRecording();
  final image = await picture.toImage(1080, 1080);
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  picture.dispose();
  if (bytes == null) {
    throw StateError('Could not encode result image');
  }
  return bytes.buffer.asUint8List();
}

void _paintPill(
  Canvas canvas, {
  required String text,
  required Offset center,
  required Color background,
  required Color foreground,
  required double fontSize,
  required double horizontalPadding,
  required double verticalPadding,
}) {
  final painter = TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        fontFamily: 'Cairo',
        fontSize: fontSize,
        fontWeight: FontWeight.w900,
        color: foreground,
      ),
    ),
    textDirection: TextDirection.rtl,
    textAlign: TextAlign.center,
  )..layout();
  final rect = RRect.fromRectAndRadius(
    Rect.fromCenter(
      center: center,
      width: painter.width + horizontalPadding * 2,
      height: painter.height + verticalPadding * 2,
    ),
    const Radius.circular(999),
  );
  canvas.drawRRect(rect, Paint()..color = background);
  painter.paint(
    canvas,
    Offset(center.dx - painter.width / 2, center.dy - painter.height / 2),
  );
}

double _paintText(
  Canvas canvas,
  String text, {
  required double y,
  required double maxWidth,
  required TextStyle style,
  double? alignRightAt,
}) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.rtl,
    textAlign: alignRightAt == null ? TextAlign.center : TextAlign.right,
    maxLines: 3,
    ellipsis: '…',
  )..layout(maxWidth: maxWidth);
  final left = alignRightAt == null
      ? 540 - painter.width / 2
      : alignRightAt - painter.width;
  painter.paint(canvas, Offset(left, y));
  return painter.height;
}

void _paintTextLeft(
  Canvas canvas,
  String text, {
  required double left,
  required double centerY,
  required double maxWidth,
  required TextStyle style,
}) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.rtl,
    textAlign: TextAlign.right,
    maxLines: 1,
    ellipsis: '…',
  )..layout(maxWidth: maxWidth);
  painter.paint(canvas, Offset(left, centerY - painter.height / 2));
}

/// يشارك كارت النتيجة كصورة PNG + نص. في الاختبارات نستعملوا [debugResultSharer].
Future<void> shareResultCard(ResultShareData data) async {
  final png = await renderResultCardPng(data);
  final text = data.shareText;
  final debug = debugResultSharer;
  if (debug != null) {
    await debug(data, png, text);
    return;
  }
  await SharePlus.instance.share(
    ShareParams(
      text: text,
      subject: 'نتيجة قعدة — ${data.gameTitle}',
      files: [
        XFile.fromData(
          png,
          mimeType: 'image/png',
          name: 'qaada_natija.png',
        ),
      ],
    ),
  );
}

/// يشارك مع تنبيه لطيف؛ كان المشاركة ما تفتحش، ينسخ النص على الأقل.
Future<void> shareResultWithFeedback(
  BuildContext context,
  ResultShareData data,
) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  try {
    await shareResultCard(data);
  } on Object {
    try {
      await Clipboard.setData(ClipboardData(text: data.shareText));
      messenger?.showSnackBar(
        const SnackBar(content: Text('ما تفتحتش المشاركة؛ نسخنا النتيجة.')),
      );
    } on Object {
      messenger?.showSnackBar(
        const SnackBar(content: Text('ما نجّمش نشارك النتيجة توّا.')),
      );
    }
  }
}
