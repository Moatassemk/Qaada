import 'dart:math';

import '../models.dart';
import 'quiz_content.dart';

/// أسئلة تحدي اليوم: نفس الأسئلة لكل اللاعبين في نفس التاريخ.
/// الاختيار يتعمل ببذرة (seed) ثابتة من التاريخ، موش عشوائي كل مرة.
List<TriviaQuestion> dailyChallengeQuestions(
  DateTime date, {
  int count = 5,
}) {
  final pool = dailyQuestions();
  if (pool.isEmpty || count <= 0) return const [];
  final seed = date.year * 10000 + date.month * 100 + date.day;
  final random = Random(seed);
  final indices = List<int>.generate(pool.length, (index) => index)
    ..shuffle(random);
  final picked = indices.take(min(count, pool.length)).toList(growable: false);
  return [for (final index in picked) pool[index]];
}

/// عدد أسئلة التحدي اليومي.
const int dailyChallengeQuestionCount = 5;
