import 'dart:typed_data';
import 'dart:ui' as ui;

import '../flutter_material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../data/cards.dart';
import '../models.dart';
import '../theme.dart';

/// وضع بلا تليفون: بطاقات A4 قابلة للطباعة (PDF) فيها كروت
/// «ما تقولهاش» ولا «مثّل» مع قصّها ومناولتها. كل صفحة 3×3 بطاقات.
class PrintableCard {
  const PrintableCard({
    required this.title,
    required this.kindLabel,
    this.forbidden = const [],
  });

  final String title;
  final String kindLabel;
  final List<String> forbidden;

  factory PrintableCard.fromGameCard(GameCard card) {
    return PrintableCard(
      title: card.text,
      kindLabel: card.kind == CardKind.taboo ? 'ما تقولهاش' : 'مثّل',
      forbidden: card.forbidden,
    );
  }
}

/// يبني قائمة كروت مختارة من الباكات المتاحة.
List<PrintableCard> selectPrintableCards({
  required List<CardPack> packs,
  int kind = 0, // 0 = خلط، 1 = taboo، 2 = charades
  int count = 27,
  int offset = 0,
}) {
  final pool = <GameCard>[];
  for (final pack in packs) {
    switch (kind) {
      case 1:
        pool.addAll(pack.taboo);
      case 2:
        pool.addAll(pack.charades);
      default:
        // خلط متوازن بين النوعين.
        final maxLength = pack.taboo.length > pack.charades.length
            ? pack.taboo.length
            : pack.charades.length;
        for (var i = 0; i < maxLength; i++) {
          if (i < pack.taboo.length) pool.add(pack.taboo[i]);
          if (i < pack.charades.length) pool.add(pack.charades[i]);
        }
    }
  }
  if (pool.isEmpty) return const [];
  final cards = <PrintableCard>[];
  for (var i = 0; i < count; i++) {
    final card = pool[(offset + i) % pool.length];
    cards.add(PrintableCard.fromGameCard(card));
  }
  return cards;
}

/// يرسم صفحة A4 واحدة (794×1123) فيها 3×3 بطاقات ويحوّلها PNG.
Future<Uint8List> renderPrintablePagePng(
  List<PrintableCard> cards, {
  int pageIndex = 0,
  int totalPages = 1,
}) async {
  const width = 794.0;
  const height = 1123.0;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final rect = const Rect.fromLTWH(0, 0, width, height);
  canvas.drawRect(rect, Paint()..color = const Color(0xFFFFFFFF));

  const marginX = 28.0;
  const marginY = 40.0;
  const columns = 3;
  const rows = 3;
  const gap = 12.0;

  final headerHeight = 34.0;
  final cellWidth = (width - marginX * 2 - gap * (columns - 1)) / columns;
  final cellHeight =
      (height - marginY * 2 - headerHeight - gap * (rows - 1)) / rows;

  _paintHeader(canvas, pageIndex, totalPages);

  for (var i = 0; i < rows * columns; i++) {
    final col = i % columns;
    final row = i ~/ columns;
    final left = marginX + col * (cellWidth + gap);
    // في RTL نبدأ من اليمين.
    final rtlLeft = width - left - cellWidth;
    final top = marginY + headerHeight + row * (cellHeight + gap);
    final cardRect = Rect.fromLTWH(rtlLeft, top, cellWidth, cellHeight);
    _paintCard(
      canvas,
      cardRect,
      i < cards.length ? cards[i] : null,
      pageIndex,
      i,
    );
  }

  final picture = recorder.endRecording();
  final image = await picture.toImage(width.toInt(), height.toInt());
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  picture.dispose();
  if (data == null) throw StateError('تعذّر تحويل الصفحة إلى صورة');
  return data.buffer.asUint8List();
}

void _paintHeader(Canvas canvas, int pageIndex, int totalPages) {
  final painter = TextPainter(
    text: TextSpan(
      text: 'قعدة • بطاقات للطبع • صفحة ${pageIndex + 1} / $totalPages',
      style: const TextStyle(
        fontFamily: 'Cairo',
        fontSize: 16,
        fontWeight: FontWeight.w800,
        color: AppColors.primaryDeep,
      ),
    ),
    textDirection: TextDirection.rtl,
  )..layout();
  painter.paint(canvas, const Offset(28, 12));

  // خط قصّ أفقي.
  final paint = Paint()
    ..color = const Color(0xFF9AA3AE)
    ..strokeWidth = 1;
  _dashedLine(canvas, const Offset(0, 34), const Offset(794, 34), paint);
}

void _paintCard(
  Canvas canvas,
  Rect rect,
  PrintableCard? card,
  int pageIndex,
  int index,
) {
  final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(10));
  if (card == null) {
    // بطاقة فارغة للكتابة باليد.
    canvas.drawRRect(rrect, Paint()..color = const Color(0xFFF6F7F9));
    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..color = const Color(0xFFB8C0CC)
        ..strokeWidth = 1,
    );
    final painter = TextPainter(
      text: const TextSpan(
        text: 'فارغة — اكتب كلمة ولا موقف بيدك',
        style: TextStyle(
          fontFamily: 'Cairo',
          fontSize: 12,
          color: Color(0xFF7A8594),
        ),
      ),
      textDirection: TextDirection.rtl,
    )..layout(maxWidth: rect.width - 16);
    painter.paint(
      canvas,
      Offset(
        rect.center.dx - painter.width / 2,
        rect.center.dy - painter.height / 2,
      ),
    );
    return;
  }

  final isTaboo = card.kindLabel == 'ما تقولهاش';
  final accent = isTaboo ? AppColors.primary : AppColors.accentGold;
  canvas.drawRRect(rrect, Paint()..color = const Color(0xFFFFFBF2));
  canvas.drawRRect(
    rrect,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = accent,
  );

  // شريط العنوان.
  canvas.drawRect(
    Rect.fromLTWH(rect.left, rect.top, rect.width, 30),
    Paint()..color = accent.withValues(alpha: 0.16),
  );
  final kindPainter = TextPainter(
    text: TextSpan(
      text: '${card.kindLabel} • ${index + 1}',
      style: TextStyle(
        fontFamily: 'Cairo',
        fontSize: 12,
        fontWeight: FontWeight.w800,
        color: accent == AppColors.accentGold
            ? const Color(0xFF8A5A00)
            : AppColors.primaryDeep,
      ),
    ),
    textDirection: TextDirection.rtl,
  )..layout(maxWidth: rect.width - 16);
  kindPainter.paint(
      canvas, Offset(rect.right - kindPainter.width - 8, rect.top + 7));

  // نص الكارت.
  final bodyPainter = TextPainter(
    text: TextSpan(
      text: card.title,
      style: const TextStyle(
        fontFamily: 'Cairo',
        fontSize: 15,
        fontWeight: FontWeight.w900,
        color: Color(0xFF13221A),
        height: 1.3,
      ),
    ),
    textDirection: TextDirection.rtl,
    textAlign: TextAlign.center,
    maxLines: 4,
    ellipsis: '…',
  )..layout(maxWidth: rect.width - 16);
  final bodyTop = rect.top + 30 + ((rect.height - 30) * 0.24);
  bodyPainter.paint(
    canvas,
    Offset(rect.center.dx - bodyPainter.width / 2, bodyTop),
  );

  if (card.forbidden.isNotEmpty) {
    final forbiddenPainter = TextPainter(
      text: TextSpan(
        text: 'ممنوع: ${card.forbidden.join(' · ')}',
        style: const TextStyle(
          fontFamily: 'Cairo',
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: Color(0xFF8C2B2B),
          height: 1.35,
        ),
      ),
      textDirection: TextDirection.rtl,
      textAlign: TextAlign.center,
      maxLines: 3,
      ellipsis: '…',
    )..layout(maxWidth: rect.width - 16);
    forbiddenPainter.paint(
      canvas,
      Offset(
        rect.center.dx - forbiddenPainter.width / 2,
        rect.bottom - forbiddenPainter.height - 8,
      ),
    );
  }

  // علامات القصّ (زوايا صغيرة).
  final corner = Paint()
    ..color = const Color(0xFFB8C0CC)
    ..strokeWidth = 1;
  _dashedLine(
    canvas,
    Offset(rect.left - 5, rect.top),
    Offset(rect.left - 2, rect.top),
    corner,
  );
  _dashedLine(
    canvas,
    Offset(rect.left, rect.top - 5),
    Offset(rect.left, rect.top - 2),
    corner,
  );
}

void _dashedLine(Canvas canvas, Offset a, Offset b, Paint paint) {
  canvas.drawLine(a, b, paint);
}

/// يبني ملف PDF (A4) بالبطاقات، مع صورة كل صفحة مرسومة بـ Flutter Canvas.
/// [renderPage] قابل للاستبدال في الاختبارات.
Future<Uint8List> buildPrintableCardsPdf(
  List<PrintableCard> cards, {
  String title = 'بطاقات قعدة',
  Future<Uint8List> Function(
          List<PrintableCard> page, int pageIndex, int totalPages)?
      renderPage,
}) async {
  final perPage = 9;
  final pages = <List<PrintableCard>>[];
  for (var i = 0; i < cards.length; i += perPage) {
    pages.add(cards.sublist(i, (i + perPage).clamp(0, cards.length)));
  }
  if (pages.isEmpty) pages.add(const []);

  final render = renderPage ??
      (List<PrintableCard> page, int index, int total) =>
          renderPrintablePagePng(page, pageIndex: index, totalPages: total);
  final doc = pw.Document(
    title: title,
    author: 'قعدة',
    creator: 'Qaada',
  );
  for (var i = 0; i < pages.length; i++) {
    final png = await render(pages[i], i, pages.length);
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: pw.EdgeInsets.zero,
        build: (context) => pw.FullPage(
          ignoreMargins: true,
          child: pw.Image(
            pw.MemoryImage(png),
            fit: pw.BoxFit.fill,
          ),
        ),
      ),
    );
  }
  return doc.save();
}

/// الحزم الافتراضية لوضع «بلا تليفون» (الأساسي + رمضان).
List<CardPack> get printableDefaultPacks => [basicPack, ramadanPack];
