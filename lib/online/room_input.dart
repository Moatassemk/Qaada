/// تنظيف ما يدخّلو اللاعبين في الخانات المشتركة (اسم الغرفة، الكود، اسم اللاعب).
///
/// اللعبة بالدارجة، والدارجة تتكتب بالأرقام العربية-الهندية (٤٥٦٧) ولا
/// بالخلط (٢٠٢٤). بلا هذا التنظيف، شكون يكتب كود بالحروف العربية يشوف
/// «اكتب كود الغرفة (4 أرقام)» وهو صحيح — حاجة تسبّب إحباط بلا داعي.
library;

/// يحوّل الأرقام العربية-الهندية والفارسية لـ0-9.
String normalizeDigits(String input) {
  final buffer = StringBuffer();
  for (final rune in input.runes) {
    if (rune >= 0x0660 && rune <= 0x0669) {
      buffer.writeCharCode(0x30 + (rune - 0x0660));
    } else if (rune >= 0x06F0 && rune <= 0x06F9) {
      buffer.writeCharCode(0x30 + (rune - 0x06F0));
    } else {
      buffer.writeCharCode(rune);
    }
  }
  return buffer.toString();
}

/// كود غرفة نظيف: أرقام لاتينية، بلا فراغات ولا شرطات. يعيد null كان
/// ما كانش 4 أرقام (شكل الكود الحالي).
String? normalizeRoomCode(String input) {
  final digits = normalizeDigits(input)
      .replaceAll(RegExp(r'[\s\u200e\u200f\-_.,]'), '')
      .trim();
  return RegExp(r'^\d{4}$').hasMatch(digits) ? digits : null;
}

/// اسم لاعب نظيف: بلا مسافات زائدة وبلا محارف تحكّم.
String normalizeRoomName(String input) {
  return input
      .replaceAll(RegExp(r'[\u0000-\u001f\u007f]'), '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}
