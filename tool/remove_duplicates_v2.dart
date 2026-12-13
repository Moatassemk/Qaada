import 'dart:io';

void main() {
  final file = File('lib/data/cards.dart');
  String content = file.readAsStringSync();

  // Find the _basicTaboo list content
  int basicTabooStart = content.indexOf('const List<GameCard> _basicTaboo = [');
  if (basicTabooStart == -1) {
    print('Could not find _basicTaboo');
    return;
  }

  // Find the end of _basicTaboo (the closing ];
  int bracketCount = 0;
  int i = content.indexOf('[', basicTabooStart);
  int endIdx = -1;

  for (int i = content.indexOf('[', basicTabooStart); i < content.length; i++) {
    if (content[i] == '[') {
      // Check if it's a list start, not inside a string
      // Simple check: if previous char is not quote
      if (i > 0 && content[i - 1] != "'" && content[i - 1] != '"') {
        bracketCount++;
      }
    } else if (content[i] == ']') {
      if (i > 0 && content[i - 1] != "'" && content[i - 1] != '"') {
        bracketCount--;
        if (bracketCount == 0) {
          endIdx = i;
          break;
        }
      }
    }
  }

  if (endIdx == -1) {
    print('Could not find end of _basicTaboo');
    return;
  }

  String listContent =
      content.substring(content.indexOf('[', basicTabooStart) + 1, endIdx);

  // Parse each GameCard.taboo entry
  final entries = <String>[];
  final lines = content.substring(basicTabooStart, endIdx + 1).split('\n');

  // Better approach: split by "GameCard.taboo("
  final parts =
      content.substring(basicTabooStart, endIdx + 1).split('GameCard.taboo(');

  Set<String> seenWords = {};
  StringBuffer newContent = StringBuffer();
  newContent.write('const List<GameCard> _basicTaboo = [\n');

  // Process each entry
  int dupCount = 0;
  Set<String> seenTexts = {};

  // Parse the original content more carefully
  // Use regex to find all GameCard.taboo entries
  final regex = RegExp(r"GameCard\.taboo\('([^']+)'\s*,\s*\[([^\]]*)\]\)");
  final matches =
      regex.allMatches(content.substring(basicTabooStart, endIdx + 1));

  for (final match in matches) {
    final word = match.group(1)!;
    final forbiddenStr = match.group(2)!;
    if (seenTexts.contains(word)) {
      print('Duplicate word (skipping): $word');
      continue;
    }
    seenTexts.add(word);
    newContent.write("  GameCard.taboo('$word', [$forbiddenStr]),\n");
  }

  newContent.write('];');

  // Replace in content
  final before = content.substring(0, basicTabooStart);
  const afterMarker = '/// مواقف للتمثيل من غير كلام.';
  final afterIdx = content.indexOf(afterMarker, endIdx);
  final after = content.substring(afterIdx);

  final newFileContent = before +
      newContent.toString() +
      '\n\n' +
      afterMarker +
      '\n' +
      content.substring(afterIdx + afterMarker.length);

  File('lib/data/cards.dart').writeAsStringSync(newFileContent);
  print('Done! Removed duplicates. Unique words: ${seenTexts.length}');
}
