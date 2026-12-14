/// «قعدة سريعة»: منطق اختيار تسلسل المحطات.
///
/// طبقة تنسيق برك: ما تبدّل حتى قاعدة من قواعد الألعاب. كل محطة هي
/// لعبة موجودة أصلاً في التطبيق، مرتّبة في قوس جوّ: تسخين خفيف،
/// قلب القعدة، ذروة، وختام بالتشويق (شكون ما يعرفش؟) وقت اللي
/// عدد اللاعبين يسمح.
library;

/// الألعاب اللي تنجّم تكون محطة في القعدة السريعة.
enum QuickPartyGame {
  mostLikely,
  fiveThings,
  taboo,
  charades,
  impostor,
  wordBomb,
  dontLaugh,
}

/// مرحلة المحطة في قوس القعدة.
enum QuickPartyPhase { warmup, main, peak, finale }

/// وصف محطة واحدة: اللعبة، دورها في القوس، ووقتها التقريبي.
class QuickPartyStation {
  const QuickPartyStation({
    required this.game,
    required this.phase,
    required this.estimatedMinutes,
    this.isEncore = false,
  });

  final QuickPartyGame game;
  final QuickPartyPhase phase;

  /// وقت تقريبي للمحطة، للعرض برك — اللعبة نفسها تحكم في وقتها.
  final int estimatedMinutes;

  /// المحطة تعاود لعبة تلعبت قبل في نفس القعدة (كروت جديدة كل مرة).
  final bool isEncore;

  String get phaseLabel => switch (phase) {
        QuickPartyPhase.warmup => 'تسخين',
        QuickPartyPhase.main => 'قلب القعدة',
        QuickPartyPhase.peak => 'ذروة الجوّ',
        QuickPartyPhase.finale => 'الختام',
      };
}

/// خطة قعدة سريعة كاملة: لاعبين، مدة مختارة، ومحطات مرتّبة.
class QuickPartyPlan {
  const QuickPartyPlan({
    required this.players,
    required this.minutes,
    required this.stations,
  });

  final int players;

  /// المدة اللي اختارها المستخدم: 10 ولا 20 ولا 30 دقيقة.
  final int minutes;

  final List<QuickPartyStation> stations;

  int get estimatedMinutes =>
      stations.fold(0, (sum, station) => sum + station.estimatedMinutes);
}

/// أقل عدد لاعبين لكل لعبة، حسب شاشات الألعاب نفسها:
/// شكون ما يعرفش؟ وشكون الأكثر احتمالاً؟ يحتاجو 3+، ألعاب الفرق
/// (ما تقولهاش/مثّل) تحتاج فريقين أي 4+، والباقي يخدم من 2.
int quickPartyMinPlayers(QuickPartyGame game) => switch (game) {
      QuickPartyGame.mostLikely => 3,
      QuickPartyGame.impostor => 3,
      QuickPartyGame.taboo => 4,
      QuickPartyGame.charades => 4,
      QuickPartyGame.fiveThings => 2,
      QuickPartyGame.wordBomb => 2,
      QuickPartyGame.dontLaugh => 2,
    };

const Map<QuickPartyGame, int> _estimatedMinutes = {
  QuickPartyGame.mostLikely: 3,
  QuickPartyGame.fiveThings: 3,
  QuickPartyGame.taboo: 4,
  QuickPartyGame.charades: 4,
  QuickPartyGame.impostor: 5,
  QuickPartyGame.wordBomb: 3,
  QuickPartyGame.dontLaugh: 2,
};

/// المدد المتاحة في الواجهة.
const List<int> quickPartyDurations = [10, 20, 30];

/// عدد اللاعبين المتاح في الواجهة (شكون ما يعرفش؟ يقبل حتى 8).
const int quickPartyMinPlayersChoice = 2;
const int quickPartyMaxPlayersChoice = 8;

/// تسلسلات منتقاة يدوياً حسب حجم المجموعة والمدة.
///
/// - ثنائي (2): ألعاب السرعة والضحك برك، مع إعادات بكروت جديدة.
/// - صغيرة (3): تصويت، سرعة، وتشويق الشكون ما يعرفش؟.
/// - مجموعة (4–5): ألعاب الفرق تدخل، والختام بالتشويق.
/// - كبيرة (6–8): التمثيل يقدّم (طاقة المجموعة الكبيرة)، والختام تشويق.
const Map<int, Map<int, List<(QuickPartyGame, QuickPartyPhase)>>> _sequences = {
  // ثنائي
  2: {
    10: [
      (QuickPartyGame.fiveThings, QuickPartyPhase.warmup),
      (QuickPartyGame.wordBomb, QuickPartyPhase.peak),
      (QuickPartyGame.dontLaugh, QuickPartyPhase.finale),
    ],
    20: [
      (QuickPartyGame.fiveThings, QuickPartyPhase.warmup),
      (QuickPartyGame.dontLaugh, QuickPartyPhase.main),
      (QuickPartyGame.wordBomb, QuickPartyPhase.peak),
      (QuickPartyGame.fiveThings, QuickPartyPhase.peak),
      (QuickPartyGame.wordBomb, QuickPartyPhase.finale),
    ],
    30: [
      (QuickPartyGame.fiveThings, QuickPartyPhase.warmup),
      (QuickPartyGame.wordBomb, QuickPartyPhase.main),
      (QuickPartyGame.dontLaugh, QuickPartyPhase.main),
      (QuickPartyGame.fiveThings, QuickPartyPhase.peak),
      (QuickPartyGame.wordBomb, QuickPartyPhase.peak),
      (QuickPartyGame.dontLaugh, QuickPartyPhase.finale),
    ],
  },
  // مجموعة صغيرة: 3
  3: {
    10: [
      (QuickPartyGame.mostLikely, QuickPartyPhase.warmup),
      (QuickPartyGame.impostor, QuickPartyPhase.main),
      (QuickPartyGame.wordBomb, QuickPartyPhase.finale),
    ],
    20: [
      (QuickPartyGame.mostLikely, QuickPartyPhase.warmup),
      (QuickPartyGame.fiveThings, QuickPartyPhase.main),
      (QuickPartyGame.impostor, QuickPartyPhase.main),
      (QuickPartyGame.wordBomb, QuickPartyPhase.peak),
      (QuickPartyGame.dontLaugh, QuickPartyPhase.finale),
    ],
    30: [
      (QuickPartyGame.mostLikely, QuickPartyPhase.warmup),
      (QuickPartyGame.fiveThings, QuickPartyPhase.main),
      (QuickPartyGame.impostor, QuickPartyPhase.main),
      (QuickPartyGame.wordBomb, QuickPartyPhase.peak),
      (QuickPartyGame.dontLaugh, QuickPartyPhase.peak),
      (QuickPartyGame.impostor, QuickPartyPhase.finale),
    ],
  },
  // مجموعة: 4–5
  4: {
    10: [
      (QuickPartyGame.mostLikely, QuickPartyPhase.warmup),
      (QuickPartyGame.taboo, QuickPartyPhase.main),
      (QuickPartyGame.impostor, QuickPartyPhase.finale),
    ],
    20: [
      (QuickPartyGame.mostLikely, QuickPartyPhase.warmup),
      (QuickPartyGame.taboo, QuickPartyPhase.main),
      (QuickPartyGame.charades, QuickPartyPhase.peak),
      (QuickPartyGame.wordBomb, QuickPartyPhase.peak),
      (QuickPartyGame.impostor, QuickPartyPhase.finale),
    ],
    30: [
      (QuickPartyGame.mostLikely, QuickPartyPhase.warmup),
      (QuickPartyGame.taboo, QuickPartyPhase.main),
      (QuickPartyGame.fiveThings, QuickPartyPhase.main),
      (QuickPartyGame.charades, QuickPartyPhase.peak),
      (QuickPartyGame.wordBomb, QuickPartyPhase.peak),
      (QuickPartyGame.impostor, QuickPartyPhase.finale),
    ],
  },
  // مجموعة كبيرة: 6–8
  6: {
    10: [
      (QuickPartyGame.mostLikely, QuickPartyPhase.warmup),
      (QuickPartyGame.charades, QuickPartyPhase.peak),
      (QuickPartyGame.impostor, QuickPartyPhase.finale),
    ],
    20: [
      (QuickPartyGame.mostLikely, QuickPartyPhase.warmup),
      (QuickPartyGame.charades, QuickPartyPhase.main),
      (QuickPartyGame.taboo, QuickPartyPhase.main),
      (QuickPartyGame.wordBomb, QuickPartyPhase.peak),
      (QuickPartyGame.impostor, QuickPartyPhase.finale),
    ],
    30: [
      (QuickPartyGame.mostLikely, QuickPartyPhase.warmup),
      (QuickPartyGame.charades, QuickPartyPhase.main),
      (QuickPartyGame.fiveThings, QuickPartyPhase.main),
      (QuickPartyGame.taboo, QuickPartyPhase.peak),
      (QuickPartyGame.wordBomb, QuickPartyPhase.peak),
      (QuickPartyGame.impostor, QuickPartyPhase.finale),
    ],
  },
};

int _tierFor(int players) {
  if (players <= 2) return 2;
  if (players == 3) return 3;
  if (players <= 5) return 4;
  return 6;
}

/// يبني خطة قعدة سريعة لعدد لاعبين ومدة معيّنة.
///
/// القيم تتقصّ للحدود المدعومة: اللاعبين 2–8، والمدة لأقرب
/// اختيار من 10/20/30، باش الواجهة والتفضيلات المحفوظة ما يكسروش
/// الخطة حتى لو جات قيم قديمة ولا غريبة.
QuickPartyPlan buildQuickPartyPlan({
  required int players,
  required int minutes,
}) {
  final clampedPlayers = players.clamp(
    quickPartyMinPlayersChoice,
    quickPartyMaxPlayersChoice,
  );
  final snappedMinutes = quickPartyDurations.reduce(
    (best, option) =>
        (option - minutes).abs() < (best - minutes).abs() ? option : best,
  );
  final sequence = _sequences[_tierFor(clampedPlayers)]![snappedMinutes]!;
  final seen = <QuickPartyGame>{};
  final stations = <QuickPartyStation>[
    for (final (game, phase) in sequence)
      QuickPartyStation(
        game: game,
        phase: phase,
        estimatedMinutes: _estimatedMinutes[game]!,
        isEncore: !seen.add(game),
      ),
  ];
  return QuickPartyPlan(
    players: clampedPlayers,
    minutes: snappedMinutes,
    stations: stations,
  );
}
