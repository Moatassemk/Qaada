import 'flutter_material.dart';

/// نوع الكارت اللي يتعرض في الدور.
enum CardKind { taboo, charades }

/// نوع التحدّي اللي يختارو اللاعبين قبل ما تبدا اللعبة.
enum ChallengeMode {
  taboo('ما تقولهاش!'),
  charades('مثّل'),
  mixed('خليط');

  const ChallengeMode(this.label);

  final String label;
}

/// فلتر فئات الألعاب في GamesHub
enum GameCategoryFilter {
  all('الكل', Icons.apps_rounded, Color(0xFF1B4DB1)),
  taboo('ما تقولهاش', Icons.record_voice_over_rounded, Color(0xFF1B4DB1)),
  party('جماعي', Icons.celebration_rounded, Color(0xFFC97E06)),
  trivia('تريفيا', Icons.quiz_rounded, Color(0xFF1F6F43)),
  solo('وحدك', Icons.person_rounded, Color(0xFF0C2461)),
  multiplayer('متعدد', Icons.groups_rounded, Color(0xFFC0341D));

  const GameCategoryFilter(this.label, this.icon, this.color);

  final String label;
  final IconData icon;
  final Color color;
}

/// كارت واحد: كلمة فيها كلمات ممنوعة، ولا موقف للتمثيل.
class GameCard {
  const GameCard.taboo(
    this.text,
    this.forbidden, {
    this.instruction,
    this.answer,
    this.performer,
    this.performerIsFamousVersion = false,
  }) : kind = CardKind.taboo;

  const GameCard.charades(this.text, {this.instruction, this.answer})
      : kind = CardKind.charades,
        forbidden = const [],
        performer = null,
        performerIsFamousVersion = false;

  final CardKind kind;
  final String text;
  final List<String> forbidden;

  /// تعليمة خاصة بالكارت (كيما «كمّل المثل» ولا «خمّن اللي على جبينك»).
  final String? instruction;

  /// الجواب اللي يتكشف بالزر (كيما معنى كلمة).
  final String? answer;

  /// مغنّي/مؤدّي الأغنية في كروت «دندن الأغنية»: تلميح للي يدندن
  /// باش يتفكّر اللحن، ويقدر يقولو للفريق كان تعسّرت عليه.
  final String? performer;

  /// true كان [performer] صاحب أشهر نسخة، موش بالضرورة الأصلية.
  final bool performerIsFamousVersion;

  /// التسمية اللي تتعرض مع اسم المؤدّي، ولا null كان ما فماش مؤدّي.
  String? get performerLabel {
    final name = performer;
    if (name == null || name.isEmpty) return null;
    return performerIsFamousVersion ? 'أشهر نسخة بصوت: $name' : 'بصوت: $name';
  }
}

/// باک كلمات: مجموعة كروت "ما تقولهاش" + مواقف للتمثيل.
class CardPack {
  const CardPack({
    required this.id,
    required this.name,
    required this.taboo,
    required this.charades,
    this.instruction,
  });

  final String id;
  final String name;
  final List<GameCard> taboo;
  final List<GameCard> charades;

  /// تعليمة الباك، تتعرّض في شاشة الاستعداد كان الباك وحدو.
  final String? instruction;
}

/// مصنف اللعبة في GamesHub (للتنظيم والتصفية)
enum GameCategoryType {
  taboo('ما تقولهاش'),
  party('جماعي'),
  trivia('تريفيا'),
  solo('وحدك'),
  multiplayer('متعدد');

  const GameCategoryType(this.label);
  final String label;
}

/// بيانات لعبة للعرض في GamesHub
class GameEntry {
  const GameEntry({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accentColor,
    this.onTap,
    this.comingSoon = false,
    this.filter,
    this.category,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color accentColor;
  final VoidCallback? onTap;
  final bool comingSoon;
  final GameCategoryFilter? filter;
  final GameCategory? category;
}

/// فئة ألعاب للتصفية والعرض في GamesHub
class GameCategory {
  const GameCategory({
    required this.title,
    required this.note,
    required this.color,
    required this.colorLight,
    required this.gradient,
    required this.icon,
    required this.filter,
    required this.games,
  });

  final String title;
  final String note;
  final Color color;
  final Color colorLight;
  final Gradient gradient;
  final IconData icon;
  final GameCategoryFilter filter;
  final List<GameEntry> games;
}

/// إعدادات اللعبة اللي تتختار في شاشة التجهيز.
class GameSettings {
  const GameSettings({
    required this.teamNames,
    required this.mode,
    required this.turnSeconds,
    required this.targetScore,
    required this.packs,
    this.gameId,
    this.gameTitle,
  });

  final List<String> teamNames;
  final ChallengeMode mode;
  final int turnSeconds;
  final int targetScore;
  final List<CardPack> packs;

  /// معرّف اللعبة في الهب (للنتائج والقواعد)؛ اختياري للاختبارات.
  final String? gameId;

  /// اسم اللعبة المعروض في السجل والمشاركة.
  final String? gameTitle;
}

/// سؤال تريفيا: نص + اختيارات + رقم الجواب الصحيح.
class TriviaQuestion {
  const TriviaQuestion(this.text, this.options, this.answer);

  final String text;
  final List<String> options;
  final int answer;
}

/// مجموعة كلمات في لعبة «جمّع الكلمات».
class WordGroup {
  const WordGroup(this.name, this.words);

  final String name;
  final List<String> words;
}

/// لغز «جمّع الكلمات»: 4 مجموعات × 4 كلمات.
class WordPuzzle {
  const WordPuzzle(this.groups);

  final List<WordGroup> groups;
}
