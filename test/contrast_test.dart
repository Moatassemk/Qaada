import 'package:flutter_test/flutter_test.dart';
import 'package:qaada/design/contrast.dart';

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
  });
}
