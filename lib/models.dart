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

/// كارت واحد: كلمة فيها كلمات ممنوعة، ولا موقف للتمثيل.
class GameCard {
  const GameCard.taboo(
    this.text,
    this.forbidden, {
    this.instruction,
    this.answer,
  }) : kind = CardKind.taboo;

  const GameCard.charades(this.text, {this.instruction, this.answer})
      : kind = CardKind.charades,
        forbidden = const [];

  final CardKind kind;
  final String text;
  final List<String> forbidden;

  /// تعليمة خاصة بالكارت (كيما «كمّل المثل» ولا «خمّن اللي على جبينك»).
  final String? instruction;

  /// الجواب اللي يتكشف بالزر (كيما معنى كلمة).
  final String? answer;
}

/// باك كلمات: مجموعة كروت "ما تقولهاش" + مواقف للتمثيل.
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

/// إعدادات اللعبة اللي تتختار في شاشة التجهيز.
class GameSettings {
  const GameSettings({
    required this.teamNames,
    required this.mode,
    required this.turnSeconds,
    required this.targetScore,
    required this.packs,
  });

  final List<String> teamNames;
  final ChallengeMode mode;
  final int turnSeconds;
  final int targetScore;
  final List<CardPack> packs;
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
