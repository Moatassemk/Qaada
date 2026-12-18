import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// ألعاب المستخدم المفضّلة، محفوظة محلياً على التليفون.
class GameFavorites {
  GameFavorites._();

  static const String _key = 'qaada_favorite_games';
  static final ValueNotifier<Set<String>> notifier =
      ValueNotifier<Set<String>>(<String>{});
  static bool _loaded = false;

  static Future<void> load() async {
    if (_loaded) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      notifier.value = (prefs.getStringList(_key) ?? const <String>[]).toSet();
      _loaded = true;
    } on Object {
      // بلا تخزين (أول تشغيل ولا تست): المفضلة تبقى فارغة، ونعاودو لاحقاً.
    }
  }

  static bool contains(String title) => notifier.value.contains(title);

  static Future<void> toggle(String title) async {
    final next = Set<String>.of(notifier.value);
    if (!next.add(title)) next.remove(title);
    notifier.value = next;
    try {
      final prefs = await SharedPreferences.getInstance();
      // نخزنو آخر حالة (ماشي نسخة قديمة) حتى ما تتغلطش التبديلات السريعة.
      await prefs.setStringList(_key, notifier.value.toList());
    } on Object {
      // نخليو التغيير في الذاكرة حتى كان التخزين ما خدمش.
    }
  }
}
