import 'package:qaada/flutter_material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qaada/design/motion.dart';
import 'package:qaada/widgets/flip_card.dart';
import 'package:qaada/widgets/timer_ring.dart';
import 'package:qaada/widgets/confetti_burst.dart';
import 'package:qaada/games/game_ui.dart';

void main() {
  testWidgets('FlipCard flips correctly', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FlipCard(
            front: const Text('Front'),
            back: const Text('Back'),
          ),
        ),
      ),
    );

    expect(find.text('Front'), findsOneWidget);
    expect(find.text('Back'), findsNothing);

    final state = tester.state<FlipCardState>(find.byType(FlipCard));
    state.flip();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(state.isFlipped, isTrue);
  });

  testWidgets('TimerRing renders correctly and shows seconds', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: TimerRing(
            secondsLeft: 5,
            totalSeconds: 60,
          ),
        ),
      ),
    );

    expect(find.text('5'), findsOneWidget);
  });

  testWidgets('ConfettiBurst triggers without crashing', (tester) async {
    bool completed = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ConfettiBurst(
            trigger: true,
            onComplete: () => completed = true,
          ),
        ),
      ),
    );

    await tester.pump(AppMotion.confetti);
    await tester.pump(const Duration(milliseconds: 1));
    expect(completed, isTrue);
  });

  testWidgets('PaperCard and BigButton variants render correctly',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              const PaperCard(
                variant: PaperCardVariant.celebration,
                child: Text('Celebration Card'),
              ),
              BigButton(
                label: 'Test Button',
                onPressed: () {},
                variant: BigButtonVariant.gold,
                icon: Icons.star,
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('Celebration Card'), findsOneWidget);
    expect(find.text('Test Button'), findsOneWidget);
  });
}
