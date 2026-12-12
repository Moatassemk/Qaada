import 'dart:io';

void main() {
  final file = File('lib/data/cards.dart');
  String content = file.readAsStringSync();
  
  // Find the _basicTaboo list and remove duplicates
  // The duplicates are from line 418 to 488 (the second copy of cosmetics/household items)
  // We need to remove lines 418-488 (the second copy)
  
  // Split into lines
  final lines = content.split('\n');
  
  // Find the start and end of the duplicate section
  int startIdx = -1;
  int endIdx = -1;
  bool inBasicTaboo = false;
  int openBrackets = 0;
  bool seenFirstCosmetics = false;
  
  for (int i = 0; i < lines.length; i++) {
    final line = lines[i];
    if (line.contains('_basicTaboo')) {
      inBasicTaboo = true;
    }
    if (inBasicTaboo) {
      if (line.contains('[')) openBrackets++;
      if (line.contains(']')) openBrackets--;
      
      // Detect the first cosmetics section (after "السرير" entries)
      if (line.contains("GameCard.taboo('السرير'")) {
        seenFirstCosmetics = true;
      }
      
      // The duplicate section starts with "GameCard.taboo('مزيل العرق'"
      if (seenFirstCosmetics && line.contains("GameCard.taboo('مزيل العرق'")) {
        if (startIdx == -1) startIdx = i;
      }
      
      // The duplicate section ends before the closing of _basicTaboo
      if (startIdx != -1 && line.trim() == '];' && openBrackets == 1) {
        endIdx = i;
        break;
      }
    }
  }
  
  print('startIdx: $startIdx, endIdx: $endIdx');
  
  if (startIdx != -1 && endIdx != -1) {
    // Remove the duplicate section
    final newLines = [...lines.sublist(0, startIdx), ...lines.sublist(endIdx + 1)];
    final newContent = newLines.join('\n');
    File('lib/data/cards.dart').writeAsStringSync(newContent);
    print('Removed duplicate lines $startIdx to $endIdx');
  } else {
    print('Could not find duplicate section');
  }
}
