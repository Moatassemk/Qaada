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
    // SADA تظهر في شاشة البداية برك.
    expect(find.textContaining('SADA DIGITAL'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 2500));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.textContaining('SADA'), findsNothing);
    expect(find.textContaining('قعدة'), findsWidgets);
    expect(find.text('ابدا اللعب'), findsOneWidget);
  });
}
