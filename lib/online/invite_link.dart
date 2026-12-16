import 'room_input.dart';

/// روابط دعوة غرف «شكون ما يعرفش؟» أونلاين.
///
/// الرابط يحمل كود الغرفة برك: ما فيه حتى token ولا معلومة شخصية.
class QaadaInviteLink {
  const QaadaInviteLink._();

  static final RegExp _codePattern = RegExp(r'^\d{4}$');

  static bool isValidCode(String? code) =>
      code != null && _codePattern.hasMatch(code.trim());

  static Uri build(String code) {
    final normalized = code.trim();
    if (!isValidCode(normalized)) {
      throw FormatException('كود الغرفة لازم يكون 4 أرقام.', code);
    }
    return Uri(
      scheme: 'qaada',
      host: 'join',
      queryParameters: {'code': normalized},
    );
  }

  /// يرجّع الكود كان الرابط دعوة قعدة صحيحة، وإلا `null`.
  static String? parse(Uri? uri) {
    if (uri == null) return null;
    if (uri.scheme.toLowerCase() != 'qaada') return null;
    if (uri.host.toLowerCase() != 'join') return null;
    if (uri.path.isNotEmpty && uri.path != '/') return null;
    final code = normalizeRoomCode(uri.queryParameters['code'] ?? '');
    return code;
  }

  static bool isQaadaLink(Uri? uri) =>
      uri != null && uri.scheme.toLowerCase() == 'qaada';

  static String shareText(String code) {
    final link = build(code);
    return 'يلا نلعبو «شكون ما يعرفش؟» في قعدة! 🎭\n'
        'ادخل للغرفة من الرابط: $link\n'
        'ولا اكتب الكود يدوياً: ${code.trim()}';
  }
}
