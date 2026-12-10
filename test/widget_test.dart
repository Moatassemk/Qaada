import 'package:flutter_test/flutter_test.dart';
import 'package:qaada/main.dart';
import 'package:qaada/settings.dart';

void main() {
  testWidgets('الشاشة الرئيسية تتعرض وفيها زر بدء اللعب', (WidgetTester tester) async {
    // نتجاوزو الشرح الأوّلي في الاختبار.
    AppSettings.instance.onboarded = true;

    await tester.pumpWidget(const QaadaApp());
    await tester.pumpAndSettle();

    expect(find.text('قعدة'), findsOneWidget);
    expect(find.text('ابدا اللعب'), findsOneWidget);
  });
}
