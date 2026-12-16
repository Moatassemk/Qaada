import 'room_input.dart';

/// روابط دعوة غرف «شكون ما يعرفش؟» أونلاين.
///
/// الرابط يحمل كود الغرفة برك: ما فيه حتى token ولا معلومة شخصية.
class QaadaInviteLink {
  const QaadaInviteLink._();

  static bool isValidCode(String? code) =>
      code != null && normalizeRoomCode(code) != null;

  static Uri build(String code) {
    final normalized = normalizeRoomCode(code);
    if (normalized == null) {
      throw FormatException('كود الغرفة لازم يكون 6 أرقام.', code);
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
    return normalizeRoomCode(uri.queryParameters['code'] ?? '');
  }

  static bool isQaadaLink(Uri? uri) =>
      uri != null && uri.scheme.toLowerCase() == 'qaada';

  static String shareText(String code) {
    final link = build(code);
    final normalized = normalizeRoomCode(code)!;
    return 'يلا نلعبو «شكون ما يعرفش؟» في قعدة! 🎭\n'
        'ادخل للغرفة من الرابط: $link\n'
        'ولا اكتب الكود يدوياً: $normalized';
  }
}
