import 'package:shared_preferences/shared_preferences.dart';

/// الكروت اللي شافوها اللاعبين، باش ما نعاودوهاش في قعدة أخرى.
class CardHistory {
  CardHistory._();

  static const _key = 'seen_cards_v1';
  static final Set<String> seen = {};
  static SharedPreferences? _prefs;

  static Future<void> load() async {
    try {
      _prefs = await SharedPreferences.getInstance();
      seen.addAll(_prefs?.getStringList(_key) ?? const []);
    } on Object {
      // بلا تخزين ولا قيمة خاسرة من نسخة قديمة: اللعبة تخدم عادي،
      // أما الكروت تنجّم تعاود. نمسحو الخاسر باش ما يعاودش كل مرة.
      _prefs?.remove(_key).ignore();
    }
  }

  static void mark(String id) {
    if (!seen.add(id)) return;
    _persist();
  }

  /// كي تخلص الكروت الجديدة، نرجّعو الباك هذا للبداية.
  static void forget(Iterable<String> ids) {
    seen.removeAll(ids);
    _persist();
  }

  static Future<void> clear() async {
    seen.clear();
    try {
      await _prefs?.remove(_key);
    } on Object {
      // المسح في الذاكرة صار؛ فشل التخزين ما يوقفش الإعدادات.
    }
  }

  static void _persist() {
    // ما نستنّوش: الكتابة في الخلفية وما توقفش اللعبة،
    // وفشلها ما يولّيش خطأ غير معالَج.
    _prefs?.setStringList(_key, seen.toList()).ignore();
  }
}
