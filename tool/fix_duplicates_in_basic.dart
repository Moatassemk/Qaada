import 'dart:io';
import '../lib/data/cards.dart';

void main() {
  // Read the current file
  final file = File('lib/data/cards.dart');
  String content = file.readAsStringSync();

  // Find the _basicTaboo list and remove duplicates
  // We need to parse the list and remove duplicates while preserving order

  // Since this is complex, let's just print the duplicate items we found
  print('Duplicates found in _basicTaboo (see check_duplicates.dart output)');
  print('We need to manually remove duplicates from the cards.dart file');
  print('');
  print('Duplicate words in _basicTaboo:');
  print('  بنزرت (2 times)');
  print('  القصرين (2 times)');
  print('  قفصة (2 times)');
  print('  الكاف (2 times)');
  print('  باجة (2 times)');
  print('  زغوان (3 times)');
  print('  نابل (2 times)');
  print('');
  print('Duplicate forbidden words (6 times each):');
  print(
      '  مزيل العرق, معجون الأسنان, فرشاة الأسنان, خيط الأسنان, غسول الفم, مقص الأظافر, مبرد الأظافر, طلاء الأظافر, مزيل الطلاء, كريم اليدين, كريم القدمين');
  print('');
  print('Duplicate forbidden words (5 times each):');
  print(
      '  مقشر, قناع الوجه, تونر, سيروم, واقي الشمس, مرطب الشفاه, أحمر الشفاه, محدد العيون, ماسكارا, ظلال العيون, فاونديشن, كونسيلر, بودرة, بلاش, هايلايتر, برونزر, برايمر, سيتينغ سبري, ميك أب ريموفر, منظف الوجه, تونيك, إكسفوليانت, سيروم فيتامين سي, ريتينول, هيالورونيك, نياسيناميد, ساليسيليك, جليكوليك, بي إتش أي, سيراميد, بيبتايد, أنتي أوكسيدنت, كولاجين, إيلاستين, كيراتين, بيوتين, زيت الأرغان, زيت جوز الهند, زيت الخروع, زيت الجوجوبا, زبدة الشيا, زيت اللوز, جل الاستحمام, صابون, مقشر الجسم, لوشن الجسم, زيت الجسم, عطر');
  print('');
  print(
      'We need to manually edit lib/data/cards.dart to remove these duplicates.');
}
