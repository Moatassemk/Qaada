import 'dart:io';

import 'package:share_plus/share_plus.dart';

import '../models.dart';

/// يبني صفحة HTML قابلة للطباعة من باكات مختارة (بطاقات «ما تقولهاش» + تمثيل).
String buildPrintableCardsHtml(
  List<CardPack> packs, {
  DateTime? date,
  int maxPerPack = 30,
}) {
  final buffer = StringBuffer()
    ..writeln('<!doctype html>')
    ..writeln('<html lang="ar" dir="rtl"><head><meta charset="utf-8">')
    ..writeln('<meta name="viewport" content="width=device-width, initial-scale=1">')
    ..writeln('<title>قعدة — بطاقات للطباعة</title>')
    ..writeln('<style>')
    ..writeln('*{box-sizing:border-box}body{margin:0;font-family:"Cairo","Tahoma",sans-serif;background:#f5eddc;color:#0b2a6f;padding:24px}')
    ..writeln('h1{text-align:center;margin:0 0 6px;font-size:30px}p.sub{text-align:center;margin:0 0 20px;color:#6b5a44}')
    ..writeln('.grid{display:grid;grid-template-columns:repeat(2,1fr);gap:12px}')
    ..writeln('.card{break-inside:avoid;border:2px dashed #c97e06;border-radius:14px;background:#fffaf0;padding:14px;min-height:150px;display:flex;flex-direction:column;justify-content:center;text-align:center}')
    ..writeln('.word{font-size:24px;font-weight:900;margin-bottom:6px}')
    ..writeln('.forbidden{font-size:13px;color:#c0341d;line-height:1.6}')
    ..writeln('.tag{font-size:11px;color:#6b5a44;margin-bottom:6px}')
    ..writeln('.charades{font-size:18px;font-weight:700;line-height:1.5}')
    ..writeln('@media print{body{background:#fff;padding:0}.card{border-color:#999}.grid{gap:8mm}}')
    ..writeln('</style></head><body>')
    ..writeln('<h1>قعدة — بطاقات للطباعة</h1>');
  final label = date == null
      ? ''
      : '${date.year}/${date.month.toString().padLeft(2, '0')}/${date.day.toString().padLeft(2, '0')}';
  buffer.writeln('<p class="sub">اقصص البطاقات والعبو بلا تليفون $label</p>');
  for (final pack in packs) {
    buffer.writeln('<h2>${_html(pack.name)}</h2><div class="grid">');
    final taboo = pack.taboo.take(maxPerPack);
    for (final card in taboo) {
      final tag = card.instruction ??
          (card.forbidden.isNotEmpty ? 'ما تقولهاش' : pack.name);
      buffer.writeln('<div class="card"><div class="tag">${_html(tag)}</div>');
      buffer.writeln('<div class="word">${_html(card.text)}</div>');
      if (card.forbidden.isNotEmpty) {
        buffer.writeln(
          '<div class="forbidden">ممنوع: ${_html(card.forbidden.join('، '))}</div>',
        );
      }
      if (card.answer != null) {
        buffer.writeln(
          '<div class="forbidden">الجواب: ${_html(card.answer!)}</div>',
        );
      }
      buffer.writeln('</div>');
    }
    final charades = pack.charades.take(maxPerPack);
    for (final card in charades) {
      buffer.writeln('<div class="card"><div class="tag">مثّل</div>');
      buffer.writeln('<div class="charades">${_html(card.text)}</div></div>');
    }
    buffer.writeln('</div>');
  }
  buffer.writeln('</body></html>');
  return buffer.toString();
}

String _html(String text) => text
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;');

/// يكتب HTML في ملف مؤقت ويشاركه باش المستخدم يطبعو ولا يحوّلو PDF.
Future<bool> sharePrintableCards(
  List<CardPack> packs, {
  DateTime? date,
}) async {
  try {
    final html = buildPrintableCardsHtml(packs, date: date);
    final file = File(
      '${Directory.systemTemp.path}${Platform.pathSeparator}'
      'qaada_cards_${DateTime.now().millisecondsSinceEpoch}.html',
    );
    await file.writeAsString(html, flush: true);
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'text/html')],
        subject: 'قعدة — بطاقات للطباعة',
        text: 'بطاقات قعدة للطباعة: افتح الملف واطبعو ولا حوّلو PDF.',
      ),
    );
    return true;
  } on Object {
    return false;
  }
}
