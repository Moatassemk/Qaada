import 'package:flutter_test/flutter_test.dart';
import 'package:qaada/main.dart';
import 'package:qaada/settings.dart';
import 'package:qaada/data/card_history.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('الشاشة الرئيسية تتعرض وفيها زر بدء اللعب', (
    WidgetTester tester,
  ) async {
    // نتجاوزو الشرح الأوّلي في الاختبار.
    SharedPreferences.setMockInitialValues({});
    AppSettings.instance.onboarded = true;

    // Mock the async initialization
    await AppSettings.instance.load();
    await CardHistory.load();
    AppSettings.instance.onboarded = true;

    await tester.pumpWidget(const QaadaApp());
    await tester.pump();
    expect(find.textContaining('ElkouzPROD'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1600));
    await tester.pump(const Duration(milliseconds: 500));

    // الشعار مرسوم بـ CustomPaint، نتحققو من السطر اللي تحته.
    expect(find.text('لعبة اللمّة بالدارجة'), findsOneWidget);
    expect(find.text('ابدا اللعب'), findsOneWidget);
  });
}
