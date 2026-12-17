import 'room_input.dart';

/// اللعبة اللي تخصّها الدعوة. `impostor` هي الافتراضية للروابط القديمة.
enum QaadaGame { impostor, loup }

/// روابط دعوة الغرف أونلاين (شكون ما يعرفش؟ / ذيب في الحومة).
///
/// الرابط يحمل كود الغرفة برك: ما فيه حتى token ولا معلومة شخصية.
class QaadaInviteLink {
  const QaadaInviteLink._();

  static bool isValidCode(String? code) =>
      code != null && normalizeRoomCode(code) != null;

  static Uri build(String code, {QaadaGame game = QaadaGame.impostor}) {
    final normalized = normalizeRoomCode(code);
    if (normalized == null) {
      throw FormatException('كود الغرفة لازم يكون 6 أرقام.', code);
    }
    return Uri(
      scheme: 'qaada',
      host: 'join',
      queryParameters: {
        'code': normalized,
        if (game == QaadaGame.loup) 'game': 'loup',
      },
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

  /// اللعبة المطلوبة من الرابط؛ الروابط القديمة بلا `game` = شكون ما يعرفش؟.
  static QaadaGame gameOf(Uri? uri) {
    final game = uri?.queryParameters['game']?.toLowerCase();
    return game == 'loup' ? QaadaGame.loup : QaadaGame.impostor;
  }

  static bool isLoup(Uri? uri) => gameOf(uri) == QaadaGame.loup;

  static bool isQaadaLink(Uri? uri) =>
      uri != null && uri.scheme.toLowerCase() == 'qaada';

  static String shareText(String code, {QaadaGame game = QaadaGame.impostor}) {
    final link = build(code, game: game);
    final normalized = normalizeRoomCode(code)!;
    if (game == QaadaGame.loup) {
      return 'يلا نلعبو «ذيب في الحومة» في قعدة! 🐺\n'
          'ادخل للغرفة من الرابط: $link\n'
          'ولا اكتب الكود يدوياً: $normalized\n'
          'لازم 6 لاعبين على الأقل.';
    }
    return 'يلا نلعبو «شكون ما يعرفش؟» في قعدة! 🎭\n'
        'ادخل للغرفة من الرابط: $link\n'
        'ولا اكتب الكود يدوياً: $normalized';
  }
}
