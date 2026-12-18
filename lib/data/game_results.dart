import 'dart:math' as math;

import 'game_stats.dart';
import 'round_history.dart';

/// يسجّل نتيجة لعبة كاملة: الإحصائيات (آخر/أفضل نتيجة) + سجل الجولات.
Future<void> recordGameResult({
  required String game,
  required List<String> teams,
  required List<int> scores,
  String? winner,
  String detail = '',
  int? score,
  bool? won,
}) async {
  final computedScore =
      score ?? (scores.isEmpty ? 0 : scores.reduce(math.max));
  final computedWon = won ?? (winner != null && winner.isNotEmpty);
  await GameStats.recordResult(game, computedScore, won: computedWon);
  await RoundHistory.add(
    RoundEntry(
      game: game,
      date: DateTime.now(),
      teams: List<String>.of(teams),
      scores: List<int>.of(scores),
      winner: winner,
      detail: detail,
    ),
  );
}
