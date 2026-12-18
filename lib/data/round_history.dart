import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// جولة مسجّلة: اللعبة، الفرق، النقاط، والرابح.
class RoundEntry {
  const RoundEntry({
    required this.game,
    required this.date,
    required this.teams,
    required this.scores,
    this.winner,
    this.detail = '',
  });

  final String game;
  final DateTime date;
  final List<String> teams;
  final List<int> scores;
  final String? winner;
  final String detail;

  Map<String, dynamic> toJson() => {
        'game': game,
        'date': date.toIso8601String(),
        'teams': teams,
        'scores': scores,
        'winner': winner,
        'detail': detail,
      };

  factory RoundEntry.fromJson(Object? raw) {
    if (raw is! Map) {
      return RoundEntry(
        game: '',
        date: DateTime.fromMillisecondsSinceEpoch(0),
        teams: const [],
        scores: const [],
      );
    }
    return RoundEntry(
      game: raw['game'] is String ? raw['game'] as String : '',
      date: raw['date'] is String
          ? DateTime.tryParse(raw['date'] as String) ??
              DateTime.fromMillisecondsSinceEpoch(0)
          : DateTime.fromMillisecondsSinceEpoch(0),
      teams: [
        if (raw['teams'] is List)
          for (final item in raw['teams'] as List)
            if (item is String) item,
      ],
      scores: [
        if (raw['scores'] is List)
          for (final item in raw['scores'] as List)
            if (item is num) item.toInt(),
      ],
      winner: raw['winner'] is String ? raw['winner'] as String : null,
      detail: raw['detail'] is String ? raw['detail'] as String : '',
    );
  }
}

/// سجل آخر 30 جولة، محفوظ على التليفون.
class RoundHistory {
  RoundHistory._();

  static const String _key = 'round_history_v1';
  static const int _maxEntries = 30;
  static final ValueNotifier<List<RoundEntry>> notifier =
      ValueNotifier<List<RoundEntry>>([]);
  static bool _loaded = false;

  static Future<void> load() async {
    if (_loaded) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          notifier.value = [
            for (final item in decoded) RoundEntry.fromJson(item),
          ];
        }
      }
      _loaded = true;
    } on Object {
      // بلا تخزين: السجل يخدم في الذاكرة برك.
    }
  }

  static Future<void> add(RoundEntry entry) async {
    notifier.value = [entry, ...notifier.value].take(_maxEntries).toList();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _key,
        jsonEncode([for (final item in notifier.value) item.toJson()]),
      );
    } on Object {
      // نخليو السجل في الذاكرة حتى كان التخزين ما خدمش.
    }
  }

  static Future<void> clear() async {
    notifier.value = [];
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_key);
    } on Object {
      // المسح في الذاكرة صار.
    }
  }

  @visibleForTesting
  static void resetForTest() {
    notifier.value = [];
    _loaded = false;
  }
}
