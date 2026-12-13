import '../lib/data/cards.dart';

void main() {
  // Read the current file
  final content = File('lib/data/cards.dart').readAsStringSync();

  // Parse the basic taboo list
  // We need to remove duplicates while preserving order

  // This is complex to do via string manipulation, so let's just verify the counts
  print('Total basic taboo: ${_basicTaboo.length}');
  print('Unique basic taboo: ${_basicTaboo.map((c) => c.text).toSet().length}');
  print('Total ramadan taboo: ${_ramadanTaboo.length}');
  print(
      'Unique ramadan taboo: ${_ramadanTaboo.map((c) => c.text).toSet().length}');
  print('Total basic charades: ${_basicCharades.length}');
  print(
      'Unique basic charades: ${_basicCharades.map((c) => c.text).toSet().length}');
  print('Total ramadan charades: ${_ramadanCharades.length}');
  print(
      'Unique ramadan charades: ${_ramadanCharades.map((c) => c.text).toSet().length}');

  // Check forbidden words duplicates
  int dupForbidden = 0;
  for (final card in _basicTaboo) {
    final forbidden = card.forbidden;
    final uniqueForbidden = forbidden.toSet();
    if (forbidden.length != uniqueForbidden.length) {
      dupForbidden++;
      print('DUPLICATE FORBIDDEN in ${card.text}: $forbidden');
    }
  }
  print('Cards with duplicate forbidden: $dupForbidden');
}
