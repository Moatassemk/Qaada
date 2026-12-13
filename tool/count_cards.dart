import '../lib/data/cards.dart';

void main() {
  int total = 0;
  for (final pack in allPacks) {
    int count = pack.taboo.length + pack.charades.length;
    print(
        '${pack.name}: taboo=${pack.taboo.length}, charades=${pack.charades.length}, total=$count');
    total += count;
  }
  print('Total: $total');
}
