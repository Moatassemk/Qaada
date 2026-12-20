import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qaada/theme.dart';
import 'package:qaada/widgets/qaada_choice_chip.dart';

void main() {
  group('WCAG AA contrast for declared text pairs', () {
    for (final pair in contrastPairs) {
      test(pair.label, () {
        final ratio = contrastRatio(pair.foreground, pair.background);
        expect(
          ratio,
          greaterThanOrEqualTo(pair.minimum),
          reason: '${pair.label}: ${ratio.toStringAsFixed(2)}:1 '
              '< ${pair.minimum.toStringAsFixed(1)}:1',
        );
      });
    }

    test('small text pairs all require 4.5:1', () {
      final small = contrastPairs.where((pair) => !pair.largeText);
      expect(small, isNotEmpty);
      for (final pair in small) {
        expect(pair.minimum, greaterThanOrEqualTo(4.5), reason: pair.label);
      }
    });

    test('outlined button text differs from its background', () {
      final style = buildAppTheme().outlinedButtonTheme.style!;
      final fg = style.foregroundColor!.resolve({});
      final bg = style.backgroundColor!.resolve({});
      expect(fg, isNot(bg));
    });
  });

  testWidgets('choice chip label is readable selected and unselected',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: Scaffold(
          body: Column(
            children: [
              QaadaChoiceChip(
                label: '3',
                selected: false,
                onSelected: (_) {},
              ),
              QaadaChoiceChip(
                label: '4',
                selected: true,
                onSelected: (_) {},
              ),
            ],
          ),
        ),
      ),
    );
    final labels = tester.widgetList<Text>(find.byType(Text)).toList();
    expect(labels[0].style?.color, AppColors.onSurface);
    expect(labels[1].style?.color, AppColors.onPrimary);
  });
}
