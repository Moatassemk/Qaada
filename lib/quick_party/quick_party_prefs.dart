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

  static Future<QuickPartyPrefs> load() async {
    final prefs = await SharedPreferences.getInstance();
    // الخطة نفسها تقصّ القيم للحدود المدعومة، فنرجّعو قيمها المظبوطة.
    final plan = buildQuickPartyPlan(
      players: prefs.getInt(_playersKey) ?? defaults.players,
      minutes: prefs.getInt(_minutesKey) ?? defaults.minutes,
    );
    return QuickPartyPrefs(minutes: plan.minutes, players: plan.players);
  }

  static Future<void> save({required int minutes, required int players}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_minutesKey, minutes);
    await prefs.setInt(_playersKey, players);
  }
}
