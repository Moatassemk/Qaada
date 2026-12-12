import 'dart:io';

void main() {
  final file = File('lib/data/cards.dart');
  String content = file.readAsStringSync();
  
  // Find the _basicTaboo list
  int basicTabooStart = content.indexOf('const List<GameCard> _basicTaboo = [');
  if (basicTabooStart == -1) {
    print('Could not find _basicTaboo');
    return;
  }
  
  // Find the end of _basicTaboo (the closing ];
  int bracketCount = 0;
  int i = content.indexOf('[', basicTabooStart);
  int endIdx = -1;
  bool inString = false;
  String stringChar = '';
  
  for (int j = basicTabooStart; j < content.length; j++) {
    final char = content[j];
    
    if (!inString) {
      if (char == "'" || char == '"') {
        inString = true;
        stringChar = char;
      } else if (char == '[') {
        bracketCount++;
      } else if (char == ']') {
        bracketCount--;
        if (bracketCount == 0) {
          endIdx = j;
          break;
        }
      }
    } else {
      if (char == stringChar && (j == 0 || content[j-1] != '\\')) {
        inString = false;
      }
    }
  }
  
  if (endIdx == -1) {
    print('Could not find end of _basicTaboo');
    return;
  }
  
  print('Found _basicTaboo from $basicTabooStart to $endIdx');
  
  // Extract the list content
  String listContent = content.substring(basicTabooStart, endIdx + 1);
  
  // Use regex to find all GameCard.taboo entries
  final regex = RegExp(r"GameCard\.taboo\('([^']+)'\s*,\s*\[([^\]]*)\]\)");
  final matches = regex.allMatches(content.substring(basicTabooStart, endIdx + 1));
  
  Set<String> seenTexts = {};
  int duplicateCount = 0;
  StringBuffer newList = StringBuffer();
  newList.write('const List<GameCard> _basicTaboo = [\n');
  
  for (final match in matches) {
    final word = match.group(1)!;
    final forbiddenStr = match.group(2)!;
    
    if (seenTexts.contains(word)) {
      print('Duplicate word (skipping): $word');
      continue;
    }
    seenTexts.add(word);
    newList.write("  GameCard.taboo('$word', [$forbiddenStr]),\n");
  }
  
  newList.write('];');
  
  // Replace in content
  final before = content.substring(0, content.indexOf('const List<GameCard> _basicTaboo = ['));
  const afterMarker = '/// مواقف للتمثيل من غير كلام.';
  final afterIdx = content.indexOf(afterMarker, basicTabooStart);
  final after = content.substring(afterIdx);
  
  final newFileContent = before + newList.toString() + '\n\n' + after;
  
  File('lib/data/cards.dart').writeAsStringSync(newFileContent);
  print('Done! Unique words: ${seenTexts.length}');
}
