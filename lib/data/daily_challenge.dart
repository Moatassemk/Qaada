import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models.dart';
import 'quiz_content.dart';

/// تحدي يومي: 7 أسئلة تريفيا بنفس الترتيب لكل اللاعبين في نفس النهار.
class DailyChallenge {
  DailyChallenge._();

  static const String _key = 'daily_challenge_v1';
  static const int questionCount = 7;

  static String get todayKey {
    final now = DateTime.now();
    final month = now.month.toString().padLeft(2, '0');
    final day = now.day.toString().padLeft(2, '0');
    return '${now.year}-$month-$day';
  }

  static List<TriviaQuestion> todayQuestions() {
    final key = todayKey;
    final seed = key.codeUnits.fold<int>(17, (hash, code) => hash * 31 + code);
    final random = Random(seed);
    final pool = List<TriviaQuestion>.of(triviaQuestions)..shuffle(random);
    return pool.take(questionCount).toList();
  }

  static Future<int?> bestForToday() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw);
      if (decoded is Map && decoded[todayKey] is num) {
        return (decoded[todayKey] as num).toInt();
      }
    } on Object {
      // بلا تخزين: ما فماش نتيجة محفوظة.
    }
    return null;
  }

  static Future<void> saveScore(int score) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      final decoded = raw == null || raw.isEmpty ? null : jsonDecode(raw);
      final scores = decoded is Map
          ? <String, dynamic>{
              for (final entry in decoded.entries)
                if (entry.key is String) entry.key as String: entry.value,
            }
          : <String, dynamic>{};
      final previous = scores[todayKey] is num ? (scores[todayKey] as num).toInt() : -1;
      if (score > previous) {
        scores[todayKey] = score;
        await prefs.setString(_key, jsonEncode(scores));
      }
    } on Object {
      // النتيجة تبقى في الشاشة حتى بلا تخزين.
    }
  }

  @visibleForTesting
  static String keyFor(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }
}
