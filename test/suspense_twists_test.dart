import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qaada/data/packs.dart';
import 'package:qaada/game_controller.dart';
import 'package:qaada/games/five_things_screen.dart';
import 'package:qaada/games/game_ui.dart';
import 'package:qaada/games/impostor_screen.dart';
import 'package:qaada/games/most_likely_screen.dart';
import 'package:qaada/games/quiz_screen.dart';
import 'package:qaada/games/truth_dare_screen.dart';
import 'package:qaada/models.dart';
import 'package:qaada/online/online_game_screen.dart';
import 'package:qaada/theme.dart';
import 'package:qaada_core/impostor_rules.dart';
import 'package:qaada_core/room_engine.dart';

Widget _app(Widget home) => MaterialApp(
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: buildAppTheme(),
      home: home,
    );

Future<void> _pump(WidgetTester tester, [int frames = 8]) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

RoomEngine _room({int players = 4}) {
  final room = RoomEngine(
    code: '1234',
    hostId: 'p1',
    hostName: 'الأول',
    random: Random(3),
  );
  for (var i = 2; i <= players; i++) {
    room.join('p$i', 'لاعب $i');
  }
  return room;
}

void _toDiscuss(RoomEngine room, DateTime now) {
  room.start('p1', const ['كسكسي'], now);
  for (final seat in room.seats) {
    room.markReady(seat.id, now);
  }
}

void main() {
  final t0 = DateTime(2026, 1, 1, 20);

  test('guess normalization handles Arabic spelling variants', () {
    expect(impostorGuessMatches('  كسكسى ', 'كسكسي'), isTrue);
    expect(impostorGuessMatches('القهوة', 'القهوه'), isTrue);
    expect(impostorGuessMatches('إبريق', 'ابريق'), isTrue);
    expect(impostorGuessMatches('', 'كسكسي'), isFalse);
    expect(impostorGuessMatches('بريك', 'كسكسي'), isFalse);
  });

  test('vote timing modes control discussion exit', () {
    final manual = _room();
    expect(manual.setVoteTiming('p2', VoteTiming.manual), isFalse);
    expect(manual.setVoteTiming('p1', VoteTiming.manual), isTrue);
    _toDiscuss(manual, t0);
    expect(manual.endsAt, isNull);
    expect(manual.skipDiscussion('p1', t0), isTrue);
    expect(manual.phase, RoomPhase.vote);

    final none = _room()..setVoteTiming('p1', VoteTiming.none);
    _toDiscuss(none, t0);
    expect(none.skipDiscussion('p1', t0), isTrue);
    expect(none.phase, RoomPhase.result);
    expect(none.winner, isNull);
  });

  test('tie eliminates nobody and wrong elimination spectates', () {
    final room = _room(players: 5);
    _toDiscuss(room, t0);
    room.skipDiscussion('p1', t0);
    final impostor = room.impostorId!;
    final crew = [
      for (final seat in room.seats)
        if (seat.id != impostor) seat.id,
    ];
    // 2-2 tie between two crew members, impostor votes elsewhere.
    room.vote(crew[0], crew[1], t0);
    room.vote(crew[1], crew[0], t0);
    room.vote(crew[2], crew[1], t0);
    room.vote(crew[3], crew[0], t0);
    room.vote(impostor, crew[2], t0);
    expect(room.phase, RoomPhase.tally);
    expect(room.lastOutcome, 'tie');
    expect(room.seats.every((seat) => !seat.eliminated), isTrue);
    room.tick(room.endsAt!);
    expect(room.phase, RoomPhase.discuss);
    expect(room.round, 2);

    room.skipDiscussion('p1', t0);
    for (final seat in room.seats) {
      room.vote(
        seat.id,
        seat.id == crew[0] ? crew[1] : crew[0],
        t0,
      );
    }
    expect(room.lastOutcome, 'wrongElimination');
    expect(room.seat(crew[0])!.eliminated, isTrue);
    room.tick(room.endsAt!);
    room.skipDiscussion('p1', t0);
    expect(room.vote(crew[0], impostor, t0), isFalse);
    expect(room.vote(crew[1], crew[0], t0), isFalse);
  });

  test('caught impostor can steal win only with correct guess', () {
    final room = _room();
    _toDiscuss(room, t0);
    room.skipDiscussion('p1', t0);
    final impostor = room.impostorId!;
    for (final seat in room.seats) {
      room.vote(
        seat.id,
        seat.id == impostor
            ? room.seats.firstWhere((s) => s.id != impostor).id
            : impostor,
        t0,
      );
    }
    expect(room.phase, RoomPhase.lastChance);
    expect(
        room.snapshotFor(impostor, t0).toString().contains('كسكسي'), isFalse);
    // الغريب يتعيّن عشوائياً، فما نعتمدوش على 'p1': كان طلع هو الغريب
    // الاختبار كان يطيح على سطر التخمين من غير ما يبان فيه عيب في القاعدة.
    final crew = room.seats.firstWhere((s) => s.id != impostor).id;
    expect(room.submitGuess(crew, 'كسكسي'), isFalse);
    expect(room.submitGuess(impostor, 'كسكسى'), isTrue);
    expect(room.winner, 'impostor');
    expect(room.guessCorrect, isTrue);
  });

  test('card engine steal, forehead passes and double guess', () {
    final settings = GameSettings(
      teamNames: const ['أ', 'ب'],
      mode: ChallengeMode.taboo,
      turnSeconds: 60,
      targetScore: 15,
      packs: [foreheadPack],
    );
    final c = GameController(settings);
    c.startTurn();
    c.armDoubleGuess();
    c.markCorrect();
    expect(c.turnCorrect, 2);
    c.markSkipped();
    c.markSkipped();
    c.markSkipped();
    expect(c.passesLeft, 0);
    final skipped = c.turnSkipped;
    c.markSkipped();
    expect(c.turnSkipped, skipped);
    c.markFoul();
    expect(c.turnFouls, 0);
    expect(c.scores[1], 0);
    expect(c.phase, GamePhase.playing);
    c.dispose();
  });

  testWidgets('offline impostor setup, secret vote and last chance',
      (tester) async {
    tester.view.physicalSize = const Size(400, 820);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      _app(
        const ImpostorScreen(
          initialVoteTiming: VoteTiming.manual,
          debugWord: 'كسكسي',
          debugImpostorIndex: 0,
        ),
      ),
    );
    await _pump(tester);
    expect(find.text('التصويت'), findsOneWidget);
    expect(find.text('بعد كل جولة'), findsOneWidget);
    expect(find.text('وقت ما نحبّو'), findsOneWidget);
    expect(find.text('من غير تصويت'), findsOneWidget);

    await tester.tap(find.text('3'));
    await tester.ensureVisible(find.text('ابدا'));
    await _pump(tester, 3);
    await tester.tap(find.text('ابدا'));
    await _pump(tester);
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.text('ورّيني الكلمة'));
      await _pump(tester, 3);
      await tester.tap(
        find.text(i == 2 ? 'خبّي وابدا النقاش' : 'خبّي وعدّي'),
      );
      await _pump(tester, 3);
    }
    expect(find.text('نصوّتو توّة'), findsOneWidget);
    await tester.tap(find.text('نصوّتو توّة'));
    await _pump(tester);
    // Votes: player1 -> player2, player2/3 -> player1 (impostor).
    final votes = ['لاعب 2', 'لاعب 1', 'لاعب 1'];
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.text('أنا لاعب ${i + 1}، نصوّت'));
      await _pump(tester, 3);
      await tester.tap(find.text(votes[i]).last);
      await _pump(tester, 3);
    }
    expect(find.text('انكشف الغريب!'), findsOneWidget);
    await tester.tap(find.text('الفرصة الأخيرة'));
    await _pump(tester);
    await tester.tap(find.text('أنا جاهز للفرصة الأخيرة'));
    await _pump(tester);
    expect(find.text('اكتب الكلمة'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'كسكسى');
    await tester.tap(find.text('هذا تخميني'));
    await _pump(tester);
    expect(find.text('سرق الربح بالتخمين!'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('online tally and last-chance states render', (tester) async {
    tester.view.physicalSize = const Size(400, 820);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    Map<String, dynamic> state(String phase, String role) => {
          't': 'state',
          'code': '1234',
          'phase': phase,
          'host': 'p1',
          'voteTiming': 'manual',
          'round': 1,
          'lastOutcome': 'tie',
          'lastTally': [
            {'id': 'p2', 'name': 'مهدي', 'votes': 2},
          ],
          'you': {
            'id': 'p1',
            'name': 'الأول',
            'token': 'x',
            'online': true,
            'role': role,
            'word': role == 'impostor' ? null : 'كسكسي',
            'ready': true,
            'eliminated': false,
            'voted': true,
          },
          'players': [
            {
              'id': 'p1',
              'name': 'الأول',
              'online': true,
              'ready': true,
              'eliminated': false,
              'voted': true,
              'votes': 0,
            },
            {
              'id': 'p2',
              'name': 'مهدي',
              'online': true,
              'ready': true,
              'eliminated': false,
              'voted': true,
              'votes': 2,
            },
          ],
          'endsAt': DateTime.now()
              .add(const Duration(seconds: 30))
              .millisecondsSinceEpoch,
          'now': DateTime.now().millisecondsSinceEpoch,
        };
    await tester.pumpWidget(
      _app(OnlineGameScreen(
          key: const ValueKey('tally'), previewState: state('tally', 'crew'))),
    );
    await _pump(tester);
    expect(find.text('تعادل! حتى حد ما خرج'), findsOneWidget);

    await tester.pumpWidget(
      _app(OnlineGameScreen(
          key: const ValueKey('last'),
          previewState: state('lastChance', 'impostor'))),
    );
    await _pump(tester);
    expect(find.text('الفرصة الأخيرة'), findsWidgets);
    expect(find.byType(TextField), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('offline impostor without vote reveals with no winner',
      (tester) async {
    tester.view.physicalSize = const Size(400, 820);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      _app(
        const ImpostorScreen(
          initialVoteTiming: VoteTiming.none,
          debugWord: 'كسكسي',
          debugImpostorIndex: 0,
        ),
      ),
    );
    await _pump(tester);
    await tester.tap(find.text('3'));
    await tester.ensureVisible(find.text('ابدا'));
    await _pump(tester, 3);
    await tester.tap(find.text('ابدا'));
    await _pump(tester);
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.text('ورّيني الكلمة'));
      await _pump(tester, 3);
      await tester.tap(
        find.text(i == 2 ? 'خبّي وابدا النقاش' : 'خبّي وعدّي'),
      );
      await _pump(tester, 3);
    }
    await tester.tap(find.text('اكشفو الغريب'));
    await _pump(tester);
    expect(find.text('انكشف الغريب!'), findsOneWidget);
    expect(find.text('الغريب ربح!'), findsNothing);
    expect(find.text('اللمّة ربحت!'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('quiz timer ends the question after 20 seconds', (tester) async {
    tester.view.physicalSize = const Size(400, 820);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      _app(
        const QuizScreen(
          title: 'تريفيا عامة',
          questions: [
            TriviaQuestion(
                'شنوة عاصمة تونس؟', ['تونس', 'سوسة', 'صفاقس', 'نابل'], 0),
            TriviaQuestion(
                'شنوة أطول نهر في العالم؟', ['النيل', 'الأمازون', 'دجلة', 'الفرات'], 1),
          ],
        ),
      ),
    );
    await _pump(tester);
    expect(find.text('20 ثانية'), findsOneWidget);
    await tester.pump(const Duration(seconds: 20));
    await _pump(tester, 2);
    expect(find.text('0 ثانية'), findsOneWidget);
    expect(find.text('السؤال اللي بعدو'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('truth or dare lets the player pick the type', (tester) async {
    tester.view.physicalSize = const Size(400, 820);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(_app(const TruthDareScreen()));
    await _pump(tester);
    expect(find.text('كارت آخر'), findsNothing);
    expect(find.widgetWithText(BigButton, 'حقيقة'), findsOneWidget);
    expect(find.widgetWithText(BigButton, 'تحدّي'), findsOneWidget);
    await tester.tap(find.widgetWithText(BigButton, 'تحدّي'));
    await _pump(tester);
    expect(find.text('تحدّي'), findsNWidgets(2));
    expect(find.text('حقيقة'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('five things has no steal chance when time ends',
      (tester) async {
    tester.view.physicalSize = const Size(400, 820);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(_app(const FiveThingsScreen()));
    await _pump(tester);
    await tester.tap(find.text('ابدا'));
    await _pump(tester);
    await tester.pump(const Duration(seconds: 10));
    await _pump(tester, 4);
    expect(find.textContaining('فرصة السرقة'), findsNothing);
    expect(find.textContaining('سرقات'), findsNothing);
    expect(find.text('فئة جديدة'), findsOneWidget);
    expect(find.text('✓ 0 / 1'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('five things start, score and single challenge', (tester) async {
    tester.view.physicalSize = const Size(400, 820);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(_app(const FiveThingsScreen()));
    await _pump(tester);
    await tester.tap(find.text('ابدا'));
    await tester.pump(const Duration(milliseconds: 60));
    expect(find.text('قالو 5'), findsOneWidget);
    expect(find.text('✓ 0 / 0'), findsOneWidget);
    await _pump(tester);
    await tester.tap(find.text('قالو 5'));
    await _pump(tester);
    expect(find.text('✓ 1 / 1'), findsOneWidget);
    expect(find.textContaining('قالو الخمسة'), findsOneWidget);
    expect(find.text('فئة جديدة'), findsOneWidget);
    expect(find.text('نتحدّاك في إجابة!'), findsOneWidget);
    await tester.tap(find.text('نتحدّاك في إجابة!'));
    await _pump(tester);
    await tester.tap(find.text('صحيحة، كمّل'));
    await _pump(tester);
    expect(find.text('✓ 1 / 1'), findsOneWidget);
    expect(find.text('نتحدّاك في إجابة!'), findsNothing);
    await tester.tap(find.text('فئة جديدة'));
    await _pump(tester);
    expect(find.text('✓ 1 / 1'), findsOneWidget);
    await tester.pump(const Duration(seconds: 10));
    await _pump(tester, 4);
    expect(find.text('✓ 1 / 2'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('quiz wager, lifeline and steal flow', (tester) async {
    tester.view.physicalSize = const Size(400, 820);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      _app(
        const QuizScreen(
          title: 'تريفيا عامة',
          questions: [
            TriviaQuestion(
                'شنوة عاصمة تونس؟', ['تونس', 'سوسة', 'صفاقس', 'نابل'], 0),
          ],
        ),
      ),
    );
    await _pump(tester);
    expect(find.text('نراهن ×2'), findsOneWidget);
    expect(find.text('50/50'), findsOneWidget);
    await tester.tap(find.text('سوسة'));
    await _pump(tester);
    expect(find.textContaining('فرصة السرقة'), findsOneWidget);
    await tester.tap(find.text('تونس'));
    await _pump(tester);
    expect(find.text('شوف النتيجة'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('most likely secret vote tally renders', (tester) async {
    tester.view.physicalSize = const Size(400, 820);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(_app(const MostLikelyScreen()));
    await _pump(tester);
    await tester.tap(find.text('ابدا'));
    await _pump(tester);
    await tester.tap(find.text('لاعب 1').first);
    await _pump(tester);
    for (var i = 1; i <= 4; i++) {
      await tester.tap(find.text('أنا لاعب $i، نصوّت'));
      await _pump(tester, 3);
      await tester.tap(find.text('لاعب 1').first);
      await _pump(tester, 3);
    }
    expect(find.textContaining('الأكثر احتمالاً'), findsWidgets);
    expect(find.textContaining('توقّع صحّ'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
