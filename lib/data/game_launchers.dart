import 'package:flutter/material.dart';

import '../games/card_deck_screen.dart';
import '../games/connections_screen.dart';
import '../games/five_things_screen.dart';
import '../games/impostor_screen.dart';
import '../games/most_likely_screen.dart';
import '../games/quiz_screen.dart';
import '../games/reflex_screen.dart';
import '../games/truth_dare_screen.dart';
import '../games/word_bomb_screen.dart';
import '../games/wordle_screen.dart';
import '../loup/loup_screen.dart';
import '../models.dart';
import '../screens/setup_screen.dart';
import 'cards.dart';
import 'packs.dart';
import 'party_content.dart';
import 'quiz_content.dart';

/// يبني شاشة اللعبة من عنوانها، باش صفحة القواعد تنجم تبدا اللعبة مباشرة.
Widget? buildGameByTitle(String title) {
  switch (title) {
    case 'ما تقولهاش':
      return SetupScreen(
        initialPackIds: [basicPack.id],
        initialMode: ChallengeMode.taboo,
        title: title,
      );
    case 'مثّل':
      return SetupScreen(
        initialPackIds: [basicPack.id],
        initialMode: ChallengeMode.charades,
        title: title,
      );
    case 'على جبينك':
      return SetupScreen(
        initialPackIds: [foreheadPack.id],
        initialMode: ChallengeMode.taboo,
        title: title,
      );
    case 'كمّل المثل':
      return SetupScreen(
        initialPackIds: [proverbsPack.id],
        initialMode: ChallengeMode.taboo,
        title: title,
      );
    case 'دندن الأغنية':
      return SetupScreen(
        initialPackIds: [songsPack.id],
        initialMode: ChallengeMode.taboo,
        title: title,
      );
    case 'شكون ما يعرفش؟':
      return const ImpostorScreen();
    case 'ذيب في الحومة':
      return const LoupGarouScreen();
    case 'حقيقة ولا تحدّي':
      return const TruthDareScreen();
    case 'ما تضحكش':
      return CardDeckScreen(
        title: title,
        instruction: 'نفّذ الكارت وحاول ما تضحكش حتى يخلص الوقت.',
        items: laughLines,
        seconds: 30,
        judgesVote: true,
      );
    case 'شكون الأكثر احتمالاً؟':
      return const MostLikelyScreen();
    case 'خمسة حوايج':
      return const FiveThingsScreen();
    case 'بومبة الكلمة':
      return const WordBombScreen();
    case 'تريفيا عامة':
      return QuizScreen(title: title, questions: triviaQuestions);
    case 'جمّع الكلمات':
      return const ConnectionsScreen();
    case 'كلمة اليوم':
      return const WordleScreen();
    case 'ردّ الفعل':
      return const ReflexScreen();
  }
  return null;
}
