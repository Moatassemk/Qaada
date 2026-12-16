import 'package:flutter_test/flutter_test.dart';
import 'package:qaada/games/games_hub_screen.dart';

void main() {
  test('الهب يعرض 16 لعبة بالضبط (ما تتزايدش بالساهل)', () {
    final total = hubCategories
        .fold<int>(0, (sum, category) => sum + category.games.length);
    expect(
      total,
      16,
      reason: 'التشكيلة المنتقاة 16 لعبة — كان بدّلت العدد، حدّث '
          'docs/game_lineup.md وdocs/store/listing.md',
    );
  });
}
