import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// معرّف تحدي اليوم في السجل والإحصائيات.
const String dailyChallengeGameId = 'daily_challenge';
const String dailyChallengeGameTitle = 'تحدّي اليوم';

/// نتيجة جولة كاملة: اللعبة، الفرق، النقاط، والفائز.
///
/// تتخزّن في SharedPreferences مع أفضل نتيجة لكل لعبة، باش تظهر في الهب
/// وتخدم حتى بلا إنترنت. السجل محدود بآخر [GameResults.maxHistory] جولة.
class GameRoundRecord {
  const GameRoundRecord({
    required this.id,
    required this.gameId,
    required this.gameTitle,
    required this.summary,
    required this.score,
    required this.won,
    required this.playedAt,
    this.teams = const [],
    this.scores = const [],
    this.winnerName,
    this.detail,
  });

  final String id;
  final String gameId;
  final String gameTitle;

  /// جملة قصيرة للعرض في الهب والسجل، مثال: «الفريق 1 ربح · 15–12».
  final String summary;

  /// النقاط اللي تتحسب فيها أفضل نتيجة (أعلى نقاط فريق، ولا نقاط اللاعب).
  final int score;

  /// هل الجولة عندها فائز؟ (تستعمل للإنجازات، بلا تحدي اليوم).
  final bool won;

  final DateTime playedAt;
  final List<String> teams;
  final List<int> scores;
  final String? winnerName;

  /// تفصيل إضافي، مثال: «3/6» في كلمة اليوم ولا «4/5» في تحدي اليوم.
  final String? detail;

  Map<String, dynamic> toJson() => {
        'id': id,
        'gameId': gameId,
        'gameTitle': gameTitle,
        'summary': summary,
        'score': score,
        'won': won,
        'playedAt': playedAt.toIso8601String(),
        if (teams.isNotEmpty) 'teams': teams,
        if (scores.isNotEmpty) 'scores': scores,
        if (winnerName != null) 'winnerName': winnerName,
        if (detail != null) 'detail': detail,
      };

  /// يرجع null كان السجل خربان/ناقص بدل ما يطيّح التطبيق.
  static GameRoundRecord? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final id = raw['id'];
    final gameId = raw['gameId'];
    final gameTitle = raw['gameTitle'];
    final summary = raw['summary'];
    final score = raw['score'];
    final playedAt = DateTime.tryParse('${raw['playedAt']}');
    if (id is! String ||
        gameId is! String ||
        gameTitle is! String ||
        summary is! String ||
        score is! num ||
        playedAt == null) {
      return null;
    }
    final rawTeams = raw['teams'];
    final rawScores = raw['scores'];
    final teams = <String>[
      if (rawTeams is List)
        for (final team in rawTeams)
          if (team is String) team,
    ];
    final scores = <int>[
      if (rawScores is List)
        for (final value in rawScores)
          if (value is num) value.toInt(),
    ];
    final winner = raw['winnerName'];
    final detail = raw['detail'];
    return GameRoundRecord(
      id: id,
      gameId: gameId,
      gameTitle: gameTitle,
      summary: summary,
      score: score.toInt(),
      won: raw['won'] == true,
      playedAt: playedAt,
      teams: teams,
      scores: scores,
      winnerName: winner is String ? winner : null,
      detail: detail is String ? detail : null,
    );
  }
}

/// مخزن نتائج الجولات: آخر النتائج، أفضل نتيجة لكل لعبة، وتحديات اليوم.
class GameResults extends ChangeNotifier {
  GameResults._();

  static final GameResults instance = GameResults._();

  static const String storageKey = 'qaada_game_results_v1';
  static const int maxHistory = 100;

  SharedPreferences? _prefs;
  bool _loaded = false;

  /// الأحدث أولاً.
  final List<GameRoundRecord> _history = [];
  final Map<String, int> _bestScores = {};
  final Map<String, int> _dailyScores = {};

  List<GameRoundRecord> get history => List.unmodifiable(_history);
  Map<String, int> get bestScores => Map.unmodifiable(_bestScores);
  Map<String, int> get dailyScores => Map.unmodifiable(_dailyScores);
  bool get isLoaded => _loaded;

  /// dateKey -> النتيجة من 5.
  int dailyScoreForDateKey(String dateKey) => _dailyScores[dateKey] ?? -1;

  static String dateKey(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }

  static String todayKey([DateTime? now]) => dateKey(now ?? DateTime.now());

  Future<void> load({bool force = false}) async {
    if (_loaded && !force) return;
    _history.clear();
    _bestScores.clear();
    _dailyScores.clear();
    try {
      _prefs = await SharedPreferences.getInstance();
      final raw = _prefs?.getString(storageKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          final rawHistory = decoded['history'];
          if (rawHistory is List) {
            for (final item in rawHistory) {
              final record = GameRoundRecord.fromJson(item);
              if (record != null && _history.length < maxHistory) {
                _history.add(record);
              }
            }
          }
          final rawBest = decoded['best'];
          if (rawBest is Map) {
            rawBest.forEach((key, value) {
              if (key is String && value is num && value >= 0) {
                _bestScores[key] = value.toInt();
              }
            });
          }
          final rawDaily = decoded['daily'];
          if (rawDaily is Map) {
            rawDaily.forEach((key, value) {
              if (key is String &&
                  RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(key) &&
                  value is num &&
                  value >= 0 &&
                  value <= 5) {
                _dailyScores[key] = value.toInt();
              }
            });
          }
        }
      }
    } on Object {
      // تخزين خربان/نوع غالط: نبداو نظيفين بلا ما نطيّحو التطبيق.
      _history.clear();
      _bestScores.clear();
      _dailyScores.clear();
      try {
        await _prefs?.remove(storageKey);
      } on Object {
        // حتى كان المسح فشل، التطبيق يكمّل عادي.
      }
    }
    _loaded = true;
    notifyListeners();
  }

  /// يسجّل جولة كاملة ويرجع unlocked الجديدة (كان فمّا).
  Future<List<String>> record({
    required String gameId,
    required String gameTitle,
    required String summary,
    required int score,
    required bool won,
    List<String> teams = const [],
    List<int> scores = const [],
    String? winnerName,
    String? detail,
    DateTime? playedAt,
  }) async {
    if (!_loaded) await load();
    final before = unlockedAchievementIds;
    final now = playedAt ?? DateTime.now();
    final record = GameRoundRecord(
      id: '${now.microsecondsSinceEpoch}-${_history.length}',
      gameId: gameId,
      gameTitle: gameTitle,
      summary: summary,
      score: score < 0 ? 0 : score,
      won: won,
      playedAt: now,
      teams: List.unmodifiable(teams),
      scores: List.unmodifiable(scores),
      winnerName: winnerName,
      detail: detail,
    );
    _history.insert(0, record);
    if (_history.length > maxHistory) {
      _history.removeRange(maxHistory, _history.length);
    }
    final safeScore = record.score;
    final previousBest = _bestScores[gameId] ?? -1;
    if (safeScore > previousBest) _bestScores[gameId] = safeScore;
    await _persist();
    notifyListeners();
    return [
      for (final id in unlockedAchievementIds)
        if (!before.contains(id)) id,
    ];
  }

  /// يسجّل نتيجة تحدي اليوم (مرة وحدة في النهار؛ الاستدعاء الثاني يستبدل).
  Future<List<String>> recordDaily({
    required String dateKey,
    required int score,
    int total = 5,
    DateTime? playedAt,
  }) async {
    if (!_loaded) await load();
    final before = unlockedAchievementIds;
    final safeScore = score.clamp(0, total);
    _dailyScores[dateKey] = safeScore;
    _history.removeWhere(
      (record) =>
          record.gameId == dailyChallengeGameId &&
          dailyDateKeyOf(record) == dateKey,
    );
    final now = playedAt ?? DateTime.tryParse(dateKey) ?? DateTime.now();
    _history.insert(
      0,
      GameRoundRecord(
        id: 'daily-$dateKey',
        gameId: dailyChallengeGameId,
        gameTitle: dailyChallengeGameTitle,
        summary: 'نتيجة اليوم: $safeScore/$total',
        score: safeScore,
        won: false,
        playedAt: now,
        detail: '$safeScore/$total',
      ),
    );
    if (_history.length > maxHistory) {
      _history.removeRange(maxHistory, _history.length);
    }
    if (safeScore > (_bestScores[dailyChallengeGameId] ?? -1)) {
      _bestScores[dailyChallengeGameId] = safeScore;
    }
    await _persist();
    notifyListeners();
    return [
      for (final id in unlockedAchievementIds)
        if (!before.contains(id)) id,
    ];
  }

  static String? dailyDateKeyOf(GameRoundRecord record) {
    if (record.gameId != dailyChallengeGameId) return null;
    if (record.id.startsWith('daily-')) {
      return record.id.substring('daily-'.length);
    }
    return dateKey(record.playedAt);
  }

  int? bestScoreFor(String gameId) => _bestScores[gameId];

  GameRoundRecord? latestFor(String gameId) {
    for (final record in _history) {
      if (record.gameId == gameId) return record;
    }
    return null;
  }

  /// آخر [count] جولات، الأحدث أولاً.
  List<GameRoundRecord> recent([int count = 3]) =>
      _history.take(count).toList(growable: false);

  /// سلسلة أيام تحدي اليوم: تتحسب من اليوم (ولا من أمس كان اليوم مازال).
  int dailyStreak({DateTime? now}) {
    var day = DateTime((now ?? DateTime.now()).year,
        (now ?? DateTime.now()).month, (now ?? DateTime.now()).day);
    if (!_dailyScores.containsKey(dateKey(day)) &&
        _dailyScores
            .containsKey(dateKey(day.subtract(const Duration(days: 1))))) {
      day = day.subtract(const Duration(days: 1));
    }
    var streak = 0;
    while (_dailyScores.containsKey(dateKey(day))) {
      streak++;
      day = day.subtract(const Duration(days: 1));
    }
    return streak;
  }

  /// عدد الجولات المكملة (بلا تحدي اليوم).
  int get completedRounds =>
      _history.where((record) => record.gameId != dailyChallengeGameId).length;

  int get totalWins => _history
      .where((record) => record.gameId != dailyChallengeGameId && record.won)
      .length;

  int get distinctGamesPlayed => _history
      .map((record) => record.gameId)
      .where((id) => id != dailyChallengeGameId)
      .toSet()
      .length;

  /// معرّفات الإنجازات المتحصّل عليها توّا.
  Set<String> get unlockedAchievementIds => {
        for (final achievement in achievementDefinitions)
          if (achievement.progress(this) >= achievement.target) achievement.id,
      };

  Future<void> clearAll() async {
    _history.clear();
    _bestScores.clear();
    _dailyScores.clear();
    _prefs?.remove(storageKey);
    await _persist();
    notifyListeners();
  }

  Future<void> _persist() async {
    try {
      _prefs ??= await SharedPreferences.getInstance();
      await _prefs?.setString(
        storageKey,
        jsonEncode({
          'history': [for (final record in _history) record.toJson()],
          'best': _bestScores,
          'daily': _dailyScores,
        }),
      );
    } on Object {
      // الحفظ اختياري: النتيجة تبقى في الذاكرة حتى كان التخزين فشل.
    }
  }
}

/// إنجاز/شارة: هدف كمّي وعنوان بالدارجة.
class AchievementDefinition {
  const AchievementDefinition({
    required this.id,
    required this.title,
    required this.description,
    required this.target,
    required this.iconName,
    required this.progress,
  });

  final String id;
  final String title;
  final String description;
  final int target;
  final String iconName;
  final int Function(GameResults results) progress;

  bool earnedBy(GameResults results) => progress(results) >= target;
}

/// قائمة الإنجازات: بسيطة، قابلة للحساب من السجل المحلي.
final List<AchievementDefinition> achievementDefinitions = [
  AchievementDefinition(
    id: 'first_round',
    title: 'أول قعدة',
    description: 'كمّل أول جولة كاملة.',
    target: 1,
    iconName: 'star',
    progress: (r) => r.completedRounds,
  ),
  AchievementDefinition(
    id: 'ten_rounds',
    title: 'عشرة على عشرة',
    description: 'كمّل 10 جولات كاملة.',
    target: 10,
    iconName: 'groups',
    progress: (r) => r.completedRounds,
  ),
  AchievementDefinition(
    id: 'five_wins',
    title: 'خمسة فوزات',
    description: 'اربح 5 جولات مع فريقك.',
    target: 5,
    iconName: 'trophy',
    progress: (r) => r.totalWins,
  ),
  AchievementDefinition(
    id: 'ten_wins',
    title: 'بطل القعدة',
    description: 'اربح 10 جولات.',
    target: 10,
    iconName: 'crown',
    progress: (r) => r.totalWins,
  ),
  AchievementDefinition(
    id: 'explorer',
    title: 'مستكشف الألعاب',
    description: 'العب 5 ألعاب مختلفة من الهب.',
    target: 5,
    iconName: 'explore',
    progress: (r) => r.distinctGamesPlayed,
  ),
  AchievementDefinition(
    id: 'daily_three',
    title: 'تحدّي 3 أيام',
    description: 'حلّ تحدي اليوم 3 أيام ورا بعضهم.',
    target: 3,
    iconName: 'calendar',
    progress: (r) => r.dailyStreak(),
  ),
  AchievementDefinition(
    id: 'daily_perfect',
    title: 'علامة كاملة',
    description: 'جيب 5/5 في تحدي اليوم.',
    target: 1,
    iconName: 'bolt',
    progress: (r) => r.dailyScores.values.where((score) => score == 5).length,
  ),
];
