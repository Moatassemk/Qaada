import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// نتيجة لعبة واحدة محفوظة محلياً.
class GameRecord {
  const GameRecord({
    this.best = 0,
    this.last = 0,
    this.played = 0,
    this.wins = 0,
  });

  final int best;
  final int last;
  final int played;
  final int wins;

  GameRecord copyWith({int? best, int? last, int? played, int? wins}) =>
      GameRecord(
        best: best ?? this.best,
        last: last ?? this.last,
        played: played ?? this.played,
        wins: wins ?? this.wins,
      );

  Map<String, dynamic> toJson() => {
        'best': best,
        'last': last,
        'played': played,
        'wins': wins,
      };

  factory GameRecord.fromJson(Object? raw) {
    if (raw is! Map) return const GameRecord();
    int read(String key) => raw[key] is num ? (raw[key] as num).toInt() : 0;
    return GameRecord(
      best: read('best'),
      last: read('last'),
      played: read('played'),
      wins: read('wins'),
    );
  }
}

/// إحصائيات اللاعب لكل لعبة: أفضل نتيجة، آخر نتيجة، عدد اللعب، وعدد المرات اللي ربح.
class GameStats {
  GameStats._();

  static const String _key = 'game_stats_v1';
  static final ValueNotifier<Map<String, GameRecord>> notifier =
      ValueNotifier<Map<String, GameRecord>>({});
  static bool _loaded = false;

  static Future<void> load() async {
    if (_loaded) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          notifier.value = {
            for (final entry in decoded.entries)
              if (entry.key is String)
                entry.key as String: GameRecord.fromJson(entry.value),
          };
        }
      }
      _loaded = true;
    } on Object {
      // بلا تخزين: الإحصائيات تخدم في الذاكرة برك.
    }
  }

  static int bestFor(String title) => notifier.value[title]?.best ?? 0;
  static int lastFor(String title) => notifier.value[title]?.last ?? 0;
  static int playedFor(String title) => notifier.value[title]?.played ?? 0;
  static int winsFor(String title) => notifier.value[title]?.wins ?? 0;
  static bool hasPlayed(String title) =>
      (notifier.value[title]?.played ?? 0) > 0;

  static int get totalPlayed =>
      notifier.value.values.fold(0, (sum, record) => sum + record.played);
  static int get totalWins =>
      notifier.value.values.fold(0, (sum, record) => sum + record.wins);
  static int get uniqueGames => notifier.value.values
      .where((record) => record.played > 0)
      .length;

  static Future<void> recordPlayed(String title) async {
    final current = notifier.value[title] ?? const GameRecord();
    await _save(title, current.copyWith(played: current.played + 1));
  }

  static Future<void> recordResult(
    String title,
    int score, {
    bool won = false,
  }) async {
    final current = notifier.value[title] ?? const GameRecord();
    await _save(
      title,
      current.copyWith(
        best: score > current.best ? score : current.best,
        last: score,
        played: current.played + 1,
        wins: current.wins + (won ? 1 : 0),
      ),
    );
  }

  static Future<void> _save(String title, GameRecord record) async {
    notifier.value = {...notifier.value, title: record};
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _key,
        jsonEncode({
          for (final entry in notifier.value.entries)
            entry.key: entry.value.toJson(),
        }),
      );
    } on Object {
      // نخليو التحديث في الذاكرة حتى كان التخزين ما خدمش.
    }
  }

  /// للاختبارات: تفريغ الإحصائيات.
  @visibleForTesting
  static void resetForTest() {
    notifier.value = {};
    _loaded = false;
  }
}
