import '../lib/data/cards.dart';

void main() {
  for (final pack in allPacks) {
    final allCards = [...pack.taboo, ...pack.charades];
    final texts = allCards.map((c) => c.text).toList();
    final uniqueTexts = texts.toSet();
    if (texts.length != uniqueTexts.length) {
      print(
          '${pack.name}: ${texts.length} cards, ${uniqueTexts.length} unique');
      // Find duplicates
      final counts = <String, int>{};
      for (final text in texts) {
        counts[text] = (counts[text] ?? 0) + 1;
      }
      counts.forEach((text, count) {
        if (count > 1) {
          print('  DUPLICATE: "$text" appears $count times');
        }
      });
    }
  }
}
