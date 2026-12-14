import 'package:shared_preferences/shared_preferences.dart';

import 'quick_party_plan.dart';

/// آخر اختيار في «قعدة سريعة»: المدة وعدد اللاعبين، باش القعدة
/// الجاية تبدا من نفس البلاصة بضغطة واحدة.
class QuickPartyPrefs {
  const QuickPartyPrefs({required this.minutes, required this.players});

  static const _minutesKey = 'quick_party_minutes';
  static const _playersKey = 'quick_party_players';

  static const QuickPartyPrefs defaults = QuickPartyPrefs(
    minutes: 20,
    players: 4,
  );

  final int minutes;
  final int players;

  /// Never throws: a corrupt/legacy value falls back per key, so the
  /// screen's fire-and-forget load can't become an unhandled async error.
  static Future<QuickPartyPrefs> load() async {
    SharedPreferences? prefs;
    try {
      prefs = await SharedPreferences.getInstance();
    } on Object {
      return defaults;
    }
    int read(String key, int fallback) {
      try {
        return prefs?.getInt(key) ?? fallback;
      } on Object {
        prefs?.remove(key).ignore();
        return fallback;
      }
    }

    // الخطة نفسها تقصّ القيم للحدود المدعومة، فنرجّعو قيمها المظبوطة.
    final plan = buildQuickPartyPlan(
      players: read(_playersKey, defaults.players),
      minutes: read(_minutesKey, defaults.minutes),
    );
    return QuickPartyPrefs(minutes: plan.minutes, players: plan.players);
  }

  static Future<void> save({required int minutes, required int players}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_minutesKey, minutes);
      await prefs.setInt(_playersKey, players);
    } on Object {
      // الحفظ أحسن جهد: ما يوقفش بداية القعدة.
    }
  }
}
