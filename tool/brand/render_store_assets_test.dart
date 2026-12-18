// يولّد أصول المتجر الناقصة من نفس مصادر البراند المتجهة:
//   docs/store/assets/feature_graphic_1024x500.png
//   docs/store/assets/icon_512.png
//
// التشغيل: flutter test tool/brand/render_store_assets_test.dart
//
// ملاحظة: هذا موش جزء من `flutter test` العادي (اللي يقرا `test/` برك).
// Flutter يكتب PNG بـRGBA. Google Play يطلب feature graphic 24-bit PNG
// بلا alpha، فبعد التوليد شغّل:
//   python -c "from PIL import Image; p='docs/store/assets/feature_graphic_1024x500.png'; Image.open(p).convert('RGB').save(p, optimize=True)"
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qaada/design/app_colors.dart';
import 'package:qaada/design/brand/qaada_wordmark.dart';

/// يولّد أصول المتجر الناقصة:
///   docs/store/assets/feature_graphic_1024x500.png  (wordmark متجه)
///   docs/store/assets/icon_512.png                  (إعادة عين الـ master الرستر)
///
/// التشغيل: flutter test tool/brand/render_store_assets_test.dart
Future<Uint8List> _resample(String src, int size) async {
  final data = await File(src).readAsBytes();
  final codec = await ui.instantiateImageCodec(data);
  final image = (await codec.getNextFrame()).image;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(
    recorder,
    Rect.fromLTWH(0, 0, size.toDouble(), size.toDouble()),
  );
  canvas.drawImageRect(
    image,
    Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
    Rect.fromLTWH(0, 0, size.toDouble(), size.toDouble()),
    Paint()..filterQuality = ui.FilterQuality.high,
  );
  final out = await recorder.endRecording().toImage(size, size);
  final png = await out.toByteData(format: ui.ImageByteFormat.png);
  out.dispose();
  return png!.buffer.asUint8List();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await _loadFont('Lalezar', 'assets/fonts/Lalezar-Regular.ttf');
    await _loadFont('Cairo', 'assets/fonts/Cairo-Bold.ttf');
  });

  test('renders store feature graphic and 512 icon', () async {
    Directory('docs/store/assets').createSync(recursive: true);

    // 512×512 أيقونة Play: إعادة عين من master الرستر المعتمد (02 APP ICON).
    File('docs/store/assets/icon_512.png')
        .writeAsBytesSync(await _resample('assets/brand/app_icon_1024.png', 512));

    // 1024×500 feature graphic: خلفية أزرق عميق، wordmark، tagline.
    await _write(
      'docs/store/assets/feature_graphic_1024x500.png',
      1024,
      500,
      _paintFeatureGraphic,
    );
  });
}

Future<void> _loadFont(String family, String path) async {
  final bytes = await File(path).readAsBytes();
  final loader = FontLoader(family)
    ..addFont(Future<ByteData>.value(ByteData.sublistView(bytes)));
  await loader.load();
}

Future<void> _write(
  String path,
  int width,
  int height,
  void Function(Canvas canvas) paint,
) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  paint(canvas);
  final picture = recorder.endRecording();
  final image = await picture.toImage(width, height);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  File(path).writeAsBytesSync(data!.buffer.asUint8List());
  image.dispose();
  picture.dispose();
}

void _paintFeatureGraphic(Canvas canvas) {
  const width = 1024.0;
  const height = 500.0;

  // خلفية متدرّجة: أزرق عميق → أغمق.
  final background = Paint()
    ..shader = const LinearGradient(
      begin: Alignment.topRight,
      end: Alignment.bottomLeft,
      colors: [Color(0xFF123A70), AppColors.primaryDeep, Color(0xFF071C3A)],
    ).createShader(const Rect.fromLTWH(0, 0, width, height));
  canvas.drawRect(const Rect.fromLTWH(0, 0, width, height), background);

  // إطار ذهبي رقيق.
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      const Rect.fromLTWH(18, 18, width - 36, height - 36),
      const Radius.circular(26),
    ),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = AppColors.accentGold.withValues(alpha: 0.85),
  );

  // wordmark «قعدة».
  const wordHeight = 250.0;
  const wordWidth = wordHeight * QaadaWordmarkPainter.aspect;
  canvas.save();
  canvas.translate((width - wordWidth) / 2, 74);
  QaadaWordmarkPainter(
    height: wordHeight,
    color: AppColors.surface,
    accentColor: AppColors.accentGold,
    outlineColor: const Color(0xFF071C3A),
    outlineWidth: 0.036,
    shadowColor: const Color(0x66000000),
    shadowOffset: const Offset(0, 8),
  ).paint(canvas, Size(wordWidth, wordHeight));
  canvas.restore();

  // tagline بسطر واحد.
  final tagline = TextPainter(
    text: const TextSpan(
      text: 'لعبة اللمّة بالدارجة',
      style: TextStyle(
        fontFamily: 'Cairo',
        fontSize: 46,
        color: AppColors.surface,
        height: 1.1,
      ),
    ),
    textDirection: TextDirection.rtl,
  )..layout(maxWidth: width - 120);
  tagline.paint(
    canvas,
    Offset((width - tagline.width) / 2, 368),
  );

  // خط ذهبي فاصل فوق الـtagline.
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: const Offset(width / 2, 342),
        width: 140,
        height: 5,
      ),
      const Radius.circular(3),
    ),
    Paint()..color = AppColors.accentGold,
  );
}
