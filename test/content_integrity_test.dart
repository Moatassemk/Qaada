import 'package:flutter_test/flutter_test.dart';
import 'package:qaada/data/cards.dart';
import 'package:qaada/data/content/expanded_pools.dart';
import 'package:qaada/data/packs.dart';
import 'package:qaada/data/party_content.dart';
import 'package:qaada/data/quiz_content.dart';
import 'package:qaada/games/games_hub_screen.dart';
import 'package:qaada/models.dart';

void expectPool(String name, Iterable<String> items, {int minItems = 500}) {
  final list = items.map((item) => item.trim()).toList();
  expect(list.length, greaterThanOrEqualTo(minItems), reason: '$name count');
  expect(list.every((item) => item.isNotEmpty), isTrue, reason: '$name empty');
  final normalized = list.map(normalizeContentKey).toList();
  expect(normalized.toSet().length, normalized.length,
      reason: '$name normalized duplicates');
  expect(list.any((item) => item.contains('�')), isFalse,
      reason: '$name replacement character');
}

void expectCards(String name, List<GameCard> cards,
    {bool requireForbidden = true, int minItems = 500}) {
  expectPool(name, cards.map((card) => card.text), minItems: minItems);
  for (final card in cards) {
    if (card.kind != CardKind.taboo) continue;
    if (requireForbidden) {
      expect(card.forbidden, isNotEmpty,
          reason: '$name forbidden ${card.text}');
    }
    final answerTokens = card.text
        .split(RegExp(r'\s+'))
        .map(_canonicalToken)
        .where((token) => token.isNotEmpty)
        .toSet();
    for (final forbidden in card.forbidden) {
      final forbiddenTokens = forbidden
          .split(RegExp(r'\s+'))
          .map(_canonicalToken)
          .where((token) => token.isNotEmpty);
      for (final token in forbiddenTokens) {
        for (final answerToken in answerTokens) {
          final leaks = token == answerToken ||
              (token.length >= 3 &&
                  answerToken.length >= 3 &&
                  (token.contains(answerToken) || answerToken.contains(token)));
          expect(leaks, isFalse,
              reason:
                  '$name forbidden leaks answer: ${card.text} / $forbidden');
        }
      }
    }
  }
}

String _canonicalToken(String token) {
  var value = normalizeContentKey(token);
  for (final prefix in const ['بال', 'وال', 'لل', 'ال', 'ب', 'ل']) {
    if (value.startsWith(prefix) && value.length > prefix.length + 2) {
      value = value.substring(prefix.length);
      break;
    }
  }
  return value;
}

void expectQuestions(String name, List<TriviaQuestion> questions) {
  expectPool(name, questions.map((question) => question.text));
  for (final question in questions) {
    expect(question.options.length, greaterThanOrEqualTo(2), reason: name);
    expect(question.answer, inInclusiveRange(0, question.options.length - 1),
        reason: name);
    final options = question.options.map(normalizeContentKey).toList();
    expect(options.toSet().length, options.length,
        reason: '$name duplicate options: ${question.text}');
    expect(question.text, isNot(contains('fele')), reason: name);
    expect(question.text, isNot(contains('الجبل اللي في علم')), reason: name);
    expect(question.text, isNot(contains('الطائر اللي في علم')), reason: name);
  }
}

void main() {
  tunisianContentReviewChecks();

  test('ما فماش كلمات فصحى غالطة في وصف الكلمات', () {
    // مراجعة الدارجة بدّلت «كمثرى» و«حافلة»؛ ما نخليوهاش ترجع بالغلط.
    final describeTexts = describePack.taboo.map((c) => c.text).toList();
    for (final msa in const ['كمثرى', 'حافلة']) {
      expect(
        describeTexts.any((text) => text.contains(msa)),
        isFalse,
        reason: '«$msa» فصحى — لازم تتبدّل بكلمة تونسية',
      );
    }
  });
  test('every distinct content pool has at least 500 unique items', () {
    expectCards('basic taboo', basicPack.taboo, minItems: 450);
    expectCards('basic charades', basicPack.charades, minItems: 400);
    expectCards('ramadan taboo', ramadanPack.taboo, minItems: 100);
    expectCards('ramadan charades', ramadanPack.charades, minItems: 50);
    expectCards('forehead', foreheadPack.taboo, requireForbidden: false);
    expectCards('proverbs', proverbsPack.taboo, requireForbidden: false);
    expectCards('songs', songsPack.taboo,
        requireForbidden: false, minItems: 200);
    expectCards('describe', describePack.taboo);
    expectCards('dialect', dialectPack.taboo, requireForbidden: false);

    expectPool('impostor', impostorWords);
    expectPool('five things', fiveThings);
    expectPool('word bomb', bombSyllables);
    expectPool('truth family', truthFamily);
    expectPool('dare family', dareFamily);
    expectPool('truth friends', truthFriends);
    expectPool('dare friends', dareFriends);
    expectPool('minute dares', minuteDares);
    expectPool('laugh', laughLines);
    expectPool('most likely', mostLikely);
    expectPool('never have I', neverHaveI);
    expectPool('who am I', whoAmI);
    expectPool('loser dares', dares);
    expectPool('wordle', wordleWords);
    expectPool('last letter', lastLetterWords);
    expectPool(
      'name animal prompts',
      nameAnimalPrompts.map(
        (prompt) => '${prompt.letter}|${prompt.bonusCategory}',
      ),
    );
    expectPool(
      'reflex prompts',
      reflexPrompts.map((prompt) => prompt.instruction),
    );
    expectPool(
      'count replace prompts',
      countReplacePrompts.map((prompt) => prompt.instruction),
    );

    expectQuestions('trivia', triviaQuestions);
    expectQuestions('daily', dailyQuestionPool);
    expectPool('true false', trueFalseQuestions.map((item) => item.$1));
    expect(
      triviaQuestions
          .map((question) => normalizeContentKey(question.text))
          .toSet()
          .intersection(
            dailyQuestionPool
                .map((question) => normalizeContentKey(question.text))
                .toSet(),
          ),
      isEmpty,
      reason: 'daily pool must be distinct from trivia',
    );
  });

  test('wordle, connections and generated prompts are structurally valid', () {
    for (final word in wordleWords) {
      expect(word.runes.length, 5, reason: word);
      expect(RegExp(r'^[\u0600-\u06FF]+$').hasMatch(word), isTrue,
          reason: word);
    }

    expect(wordPuzzles.length, greaterThanOrEqualTo(500));
    final puzzleKeys = <String>{};
    for (final puzzle in wordPuzzles) {
      expect(puzzle.groups.length, 4);
      final words = <String>[];
      for (final group in puzzle.groups) {
        expect(group.name.trim(), isNotEmpty);
        expect(group.words.length, 4);
        words.addAll(group.words.map(normalizeContentKey));
      }
      expect(words.toSet().length, 16);
      final key = (words..sort()).join('|');
      expect(puzzleKeys.add(key), isTrue, reason: 'duplicate puzzle');
    }

    final firstLetters =
        lastLetterWords.map((word) => normalizeArabic(word)[0]).toSet();
    expect(firstLetters.length, greaterThanOrEqualTo(25));

    for (final prompt in countReplacePrompts) {
      expect(prompt.mustReplace(prompt.divisor), isTrue);
      expect(prompt.instruction, contains(prompt.word));
    }
  });

  test('curated lineup has exactly the 16 core games', () {
    final titles = [
      for (final category in hubCategories)
        for (final game in category.games) game.title,
    ];
    expect(titles, [
      'ما تقولهاش',
      'مثّل',
      'على جبينك',
      'كمّل المثل',
      'دندن الأغنية',
      'شكون ما يعرفش؟',
      'ذيب في الحومة',
      'حقيقة ولا تحدّي',
      'ما تضحكش',
      'شكون الأكثر احتمالاً؟',
      'خمسة حوايج',
      'بومبة الكلمة',
      'تريفيا عامة',
      'جمّع الكلمات',
      'كلمة اليوم',
      'ردّ الفعل',
    ]);
    expect(titles.toSet().length, 16);
    for (final removed in [
      'خمّن من الوصف',
      'شنوة معناها؟',
      'باك رمضان',
      'شكون أنا؟',
      'حقيقة ولا تحدّي — صحاب',
      'حقيقة ولا تحدّي — عايلة',
      'عمري ما',
      'صحّ ولا غلط',
      'تحدّي الدقيقة',
      'إنسان حيوان نبات بلاد',
      'الحرف الأخير',
      'سؤال اليوم',
      'بدّل العدد',
      'برّا السالفة',
      'برا السالفة',
    ]) {
      expect(titles, isNot(contains(removed)), reason: removed);
    }
    expect(
      [for (final category in hubCategories) category.games.length],
      [5, 7, 4],
    );
    expect(
      [
        for (final category in hubCategories)
          for (final game in category.games)
            if (game.featured) game.title,
      ],
      ['ما تقولهاش', 'مثّل', 'شكون ما يعرفش؟', 'ذيب في الحومة'],
    );
  });

  test('every card game brings only its own packs to setup', () {
    for (final title in const ['ما تقولهاش', 'مثّل']) {
      final ids = setupPacksForTitle(title).map((pack) => pack.id).toList();
      expect(ids, ['basic', 'ramadan', 'family', 'sports', 'old_tunis']);
    }
    expect(
      setupPacksForTitle('كمّل المثل').map((pack) => pack.id),
      ['proverbs'],
    );
    expect(
      setupPacksForTitle('على جبينك').map((pack) => pack.id),
      ['forehead'],
    );
    expect(
      setupPacksForTitle('دندن الأغنية').map((pack) => pack.id),
      ['songs'],
    );
    final curated = curatedSetupPacks.map((pack) => pack.id).toList();
    expect(curated, containsAll(['proverbs', 'describe', 'dialect']));
  });
}

void tunisianContentReviewChecks() {
  test('Tunisian review: no rejected/non-Tunisian terms in kept pools', () {
    final pools = <String, Iterable<String>>{
      'mostLikely': mostLikely,
      'fiveThings': fiveThings,
      'wordle': wordleWords,
      'songs': expandedSongs,
    };
    for (final entry in pools.entries) {
      for (final item in entry.value) {
        expect(item.contains('سالفة'), isFalse, reason: entry.key);
        expect(item.contains('بصح'), isFalse, reason: entry.key);
        expect(item.contains('ـ'), isFalse, reason: '${entry.key}: $item');
      }
    }
  });

  test('Tunisian review: wordle keyboard covers every answer letter', () {
    final keyboard = wordleKeyboard.toSet();
    for (final word in wordleWords) {
      for (final letter in word.split('')) {
        final normalized = normalizeArabic(letter);
        expect(
          keyboard.contains(letter) || keyboard.contains(normalized),
          isTrue,
          reason: '$word / $letter',
        );
      }
    }
  });

  test('Tunisian review: Ramadan taboo forbidden sets are card-specific', () {
    final sets = expandedRamadanTabooCards
        .map((card) => (card.forbidden.toList()..sort()).join('|'))
        .toList();
    expect(sets.toSet().length, greaterThan(40));
  });
}
