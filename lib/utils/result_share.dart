import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../design/app_colors.dart';

String resultShareText({
  required String game,
  required List<String> teams,
  required List<int> scores,
  String? winner,
  String? extra,
}) {
  final buffer = StringBuffer('قعدة — نتيجة «$game»\n');
  for (var i = 0; i < teams.length && i < scores.length; i++) {
    buffer.writeln('${teams[i]}: ${scores[i]} نقطة');
  }
  if (winner != null && winner.isNotEmpty) {
    buffer.writeln('الرابح: $winner');
  }
  if (extra != null && extra.isNotEmpty) {
    buffer.writeln(extra);
  }
  buffer.write('العب قعدة مع صحابك!');
  return buffer.toString();
}

/// يرسم صورة نتيجة الجولة (PNG) ويشاركها مع النص. يرجع false كان فشلت المشاركة.
Future<bool> shareResultImage({
  required BuildContext? context,
  required String game,
  required List<String> teams,
  required List<int> scores,
  String? winner,
  String? extra,
}) async {
  final text = resultShareText(
    game: game,
    teams: teams,
    scores: scores,
    winner: winner,
    extra: extra,
  );
  try {
    final bytes = await _renderResultPng(
      game: game,
      teams: teams,
      scores: scores,
      winner: winner,
      extra: extra,
    );
    final file = File(
      '${Directory.systemTemp.path}${Platform.pathSeparator}'
      'qaada_result_${DateTime.now().millisecondsSinceEpoch}.png',
    );
    await file.writeAsBytes(bytes, flush: true);
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'image/png')],
        text: text,
        subject: 'نتيجة قعدة — $game',
      ),
    );
    return true;
  } on Object {
    try {
      await Clipboard.setData(ClipboardData(text: text));
    } on Object {
      // ما نقدروش ننسخو حتى؛ النص يبقى معروض في الشاشة.
    }
    if (context != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ما تفتحتش المشاركة، تنسخت النتيجة')),
      );
    }
    return false;
  }
}

Future<Uint8List> _renderResultPng({
  required String game,
  required List<String> teams,
  required List<int> scores,
  String? winner,
  String? extra,
}) async {
  const width = 1080.0;
  const height = 1350.0;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final size = const Size(width, height);

  // خلفية ليلية بلمسة ذهبية.
  final bgPaint = Paint()
    ..shader = const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0xFF0B2A6F), Color(0xFF08204F)],
    ).createShader(Offset.zero & size);
  canvas.drawRect(Offset.zero & size, bgPaint);
  canvas.drawCircle(
    const Offset(width - 80, 60),
    220,
    Paint()..color = AppColors.accentGold.withValues(alpha: 0.16),
  );
  canvas.drawCircle(
    const Offset(60, height - 80),
    200,
    Paint()..color = AppColors.primary.withValues(alpha: 0.35),
  );

  // بطاقة كريمية.
  final cardRect = RRect.fromRectAndRadius(
    const Rect.fromLTWH(70, 150, width - 140, height - 300),
    const Radius.circular(56),
  );
  canvas.drawRRect(
    cardRect.shift(const Offset(0, 16)),
    Paint()..color = const Color(0x55000000),
  );
  canvas.drawRRect(cardRect, Paint()..color = AppColors.surfaceRaised);
  canvas.drawRRect(
    cardRect,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..color = AppColors.accentGold,
  );

  Future<void> drawText(
    String text,
    double y, {
    required double fontSize,
    required Color color,
    FontWeight weight = FontWeight.w700,
    double maxWidth = width - 200,
  }) async {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: 'Cairo',
          fontSize: fontSize,
          fontWeight: weight,
          color: color,
          height: 1.3,
        ),
      ),
      textAlign: TextAlign.center,
      textDirection: TextDirection.rtl,
      maxLines: 2,
      ellipsis: '…',
    )..layout(maxWidth: maxWidth);
    painter.paint(canvas, Offset((width - painter.width) / 2, y));
  }

  await drawText('قعدة', 200, fontSize: 58, color: AppColors.accentGold, weight: FontWeight.w900);
  await drawText('نتيجة الجولة', 285, fontSize: 34, color: AppColors.onSurfaceMuted);
  await drawText(game, 350, fontSize: 68, color: AppColors.primaryDeep, weight: FontWeight.w900);

  var y = 500.0;
  final count = teams.length < scores.length ? teams.length : scores.length;
  for (var i = 0; i < count && i < 4; i++) {
    final isWinner = winner != null && teams[i] == winner;
    final rowRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(120, y, width - 240, 120),
      const Radius.circular(28),
    );
    canvas.drawRRect(
      rowRect,
      Paint()
        ..color = isWinner
            ? AppColors.accentGold.withValues(alpha: 0.22)
            : AppColors.surface,
    );
    final namePainter = TextPainter(
      text: TextSpan(
        text: teams[i],
        style: TextStyle(
          fontFamily: 'Cairo',
          fontSize: 40,
          fontWeight: FontWeight.w900,
          color: AppColors.primaryDeep,
        ),
      ),
      textDirection: TextDirection.rtl,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: width - 440);
    namePainter.paint(canvas, Offset(width - 170 - namePainter.width, y + 34));

    final scorePainter = TextPainter(
      text: TextSpan(
        text: '${scores[i]}',
        style: TextStyle(
          fontFamily: 'Cairo',
          fontSize: 48,
          fontWeight: FontWeight.w900,
          color: AppColors.primary,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    scorePainter.paint(canvas, Offset(160, y + 28));
    y += 145;
  }

  if (winner != null && winner.isNotEmpty) {
    await drawText('🏆 $winner', y + 15, fontSize: 48, color: AppColors.primaryDeep, weight: FontWeight.w900);
    y += 100;
  }
  if (extra != null && extra.isNotEmpty) {
    await drawText(extra, y, fontSize: 32, color: AppColors.onSurfaceMuted);
  }
  await drawText('قعدة — اللمّة التونسية', height - 110, fontSize: 30, color: AppColors.accentGold);

  final picture = recorder.endRecording();
  final image = await picture.toImage(width.toInt(), height.toInt());
  final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  if (byteData == null) throw StateError('PNG encoding failed');
  return byteData.buffer.asUint8List();
}
