import 'package:qaada/flutter_material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qaada/games/games_hub_screen.dart';
import 'package:qaada/games/quiz_screen.dart';
import 'package:qaada/models.dart';
import 'package:qaada/online/online_game_screen.dart';
import 'package:qaada/screens/setup_screen.dart';
import 'package:qaada/theme.dart';
import 'package:qaada/widgets/confetti_burst.dart';
import 'package:qaada/widgets/fun_motion.dart';

Widget _app(Widget home, {bool disableAnimations = false}) {
  return MaterialApp(
    locale: const Locale('ar'),
    supportedLocales: const [Locale('ar')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: buildAppTheme(),
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        disableAnimations: disableAnimations,
      ),
      child: child!,
    ),
    home: home,
  );
}

Future<void> _pumpFrames(WidgetTester tester, [int frames = 8]) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('pressable keeps child tap and scales while pressed',
      (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      _app(
        Scaffold(
          body: Center(
            child: QaadaPressable(
              child: FilledButton(
                onPressed: () => taps++,
                child: const Text('العب'),
              ),
            ),
          ),
        ),
      ),
    );

    final gesture = await tester.startGesture(
      tester.getCenter(find.text('العب')),
    );
    await tester.pump(const Duration(milliseconds: 140));
    final scale = tester.widget<AnimatedScale>(
      find.descendant(
        of: find.byType(QaadaPressable),
        matching: find.byType(AnimatedScale),
      ),
    );
    expect(scale.scale, lessThan(1));

    await gesture.up();
    await tester.pump(const Duration(milliseconds: 140));
    expect(taps, 1);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('entrance, phase, shake, pulse and sparkle replay safely',
      (tester) async {
    Widget build(int serial) => _app(
          Scaffold(
            body: Column(
              children: [
                QaadaEntrance(index: 20, child: const Text('دخول')),
                QaadaPhaseSwitcher(
                  child: Text('مرحلة $serial', key: ValueKey<int>(serial)),
                ),
                QaadaShake(trigger: serial, child: const Text('اهتزاز')),
                const QaadaPulse(child: Icon(Icons.timer_rounded)),
                QaadaSparkleBurst(trigger: serial),
              ],
            ),
          ),
        );

    await tester.pumpWidget(build(0));
    await _pumpFrames(tester);
    await tester.pumpWidget(build(1));
    await _pumpFrames(tester);

    expect(find.text('دخول'), findsOneWidget);
    expect(find.text('مرحلة 1'), findsOneWidget);
    expect(find.text('اهتزاز'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('count-up semantics expose only the final value', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      _app(
        const Scaffold(
          body: Center(
            child: QaadaCountUp(
              value: 12,
              fromZero: true,
              semanticLabel: 'النقاط 12',
              style: TextStyle(fontSize: 32),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.bySemanticsLabel('النقاط 12'), findsOneWidget);
    await _pumpFrames(tester);
    expect(find.text('12'), findsOneWidget);
    handle.dispose();
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('companion tap phrase, countdown, banner, streak and state card',
      (tester) async {
    await tester.pumpWidget(
      _app(
        const Scaffold(
          body: SingleChildScrollView(
            child: Column(
              children: [
                QaadaChechiaCompanion(
                  size: 84,
                  mood: QaadaChechiaCompanionMood.cheer,
                  phrases: ['يلا نلعبو؟'],
                  showPhrase: true,
                ),
                QaadaCountdownPhase(value: 3),
                QaadaTurnBanner(
                  text: 'دور الفريق 1',
                  icon: Icons.groups_rounded,
                ),
                QaadaStreakBadge(streak: 4),
                QaadaStateCard(
                  title: 'تسنّى شوية…',
                  message: 'اللمّة تتجمّع',
                  loading: true,
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await _pumpFrames(tester, 4);
    await tester.tap(find.byType(QaadaChechiaCompanion).first);
    await tester.pump(const Duration(milliseconds: 160));

    expect(find.text('يلا نلعبو؟'), findsWidgets);
    expect(find.text('3'), findsOneWidget);
    expect(find.text('دور الفريق 1'), findsOneWidget);
    expect(find.textContaining('4'), findsWidgets);
    expect(find.text('تسنّى شوية…'), findsOneWidget);
    expect(find.byType(QaadaLoadingDots), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('reduced motion renders the same state without loops',
      (tester) async {
    await tester.pumpWidget(
      _app(
        const Scaffold(
          body: Column(
            children: [
              QaadaEntrance(child: Text('ثابت')),
              QaadaPulse(child: Icon(Icons.favorite_rounded)),
              QaadaChechiaCompanion(
                mood: QaadaChechiaCompanionMood.shh,
                phrases: ['ششش…'],
                showPhrase: true,
              ),
              QaadaLoadingDots(),
              SizedBox(
                width: 160,
                height: 80,
                child: ConfettiBurst(
                  trigger: true,
                  burstId: 1,
                  particleCount: 4,
                ),
              ),
            ],
          ),
        ),
        disableAnimations: true,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('ثابت'), findsOneWidget);
    expect(find.byType(ConfettiBurst), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('confetti replays when burstId changes', (tester) async {
    Widget build(int burstId) => _app(
          Scaffold(
            body: Stack(
              children: [
                ConfettiBurst(
                  trigger: true,
                  burstId: burstId,
                  particleCount: 6,
                ),
              ],
            ),
          ),
        );
    await tester.pumpWidget(build(1));
    await _pumpFrames(tester, 4);
    await tester.pumpWidget(build(2));
    await _pumpFrames(tester, 4);
    expect(find.byType(ConfettiBurst), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Qaada dialog and bottom sheet open and dismiss', (tester) async {
    await tester.pumpWidget(
      _app(
        Scaffold(
          body: Builder(
            builder: (context) => Column(
              children: [
                FilledButton(
                  onPressed: () => showQaadaDialog<void>(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: const Text('متأكد؟'),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.of(context).pop(),
                          child: const Text('سكّر'),
                        ),
                      ],
                    ),
                  ),
                  child: const Text('افتح الحوار'),
                ),
                FilledButton(
                  onPressed: () => showQaadaBottomSheet<void>(
                    context: context,
                    builder: (context) => const SizedBox(
                      height: 180,
                      child: Center(child: Text('ورقة سفلية')),
                    ),
                  ),
                  child: const Text('افتح الورقة'),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('افتح الحوار'));
    await _pumpFrames(tester, 4);
    expect(find.text('متأكد؟'), findsOneWidget);
    await tester.tap(find.text('سكّر'));
    await _pumpFrames(tester, 4);
    expect(find.text('متأكد؟'), findsNothing);

    await tester.tap(find.text('افتح الورقة'));
    await _pumpFrames(tester, 4);
    expect(find.text('ورقة سفلية'), findsOneWidget);
    await tester.tapAt(const Offset(20, 20));
    await _pumpFrames(tester, 4);
    expect(find.text('ورقة سفلية'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('hub renders companion, categories and pressable tiles',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_app(const GamesHubScreen()));
    await _pumpFrames(tester, 10);

    expect(find.text('شنوة نلعبو؟'), findsWidgets);
    expect(find.byType(QaadaChechiaCompanion), findsWidgets);
    expect(find.byType(QaadaPressable), findsWidgets);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('setup last-pack validation shakes and explains itself',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_app(const SetupScreen()));
    await _pumpFrames(tester, 10);
    final basicPack = find.text('الأساسي');
    await tester.scrollUntilVisible(
      basicPack,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await _pumpFrames(tester, 4);
    await tester.tap(basicPack);
    await _pumpFrames(tester, 6);

    expect(find.text('لازم تخلّي باك واحد على الأقل.'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('quiz wrong answer feedback and results confetti render',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      _app(
        const QuizScreen(
          title: 'تريفيا',
          questions: [
            TriviaQuestion(
              'شنوة عاصمة تونس؟',
              ['تونس', 'صفاقس', 'سوسة', 'قابس'],
              0,
            ),
          ],
        ),
      ),
    );
    await _pumpFrames(tester, 8);
    await tester.tap(find.text('صفاقس'));
    await _pumpFrames(tester, 6);
    expect(find.byType(QaadaShake), findsWidgets);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('ما نسرقش'));
    await _pumpFrames(tester, 4);
    await tester.tap(find.text('شوف النتيجة'));
    await _pumpFrames(tester, 10);
    expect(find.byType(ConfettiBurst), findsWidgets);
    expect(find.byType(QaadaChechiaCompanion), findsWidgets);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('online lobby preview shows waiting companion and players',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      _app(
        const OnlineGameScreen(
          previewState: {
            'phase': 'lobby',
            'code': '1234',
            'host': 'host',
            'you': {'id': 'guest', 'name': 'مهدي'},
            'players': [
              {
                'id': 'host',
                'name': 'سارة',
                'online': true,
                'ready': true,
              },
              {
                'id': 'guest',
                'name': 'مهدي',
                'online': true,
                'ready': false,
              },
            ],
          },
        ),
      ),
    );
    await _pumpFrames(tester, 10);

    expect(find.text('1234'), findsOneWidget);
    expect(find.textContaining('اللاعبين'), findsOneWidget);
    expect(find.byType(QaadaStateCard), findsOneWidget);
    expect(find.byType(QaadaChechiaCompanion), findsWidgets);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
