import 'package:qaada/flutter_material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qaada/design/brand/interactive_qaada_chechia.dart';
import 'package:qaada/design/brand/qaada_logo.dart';
import 'package:qaada/theme.dart';

Widget _app({bool disableAnimations = false, double textScale = 1}) {
  return MaterialApp(
    locale: const Locale('ar'),
    supportedLocales: const [Locale('ar')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: buildAppTheme(),
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        disableAnimations: disableAnimations,
        textScaler: TextScaler.linear(textScale),
      ),
      child: child!,
    ),
    home: const Scaffold(
      backgroundColor: AppColors.primaryDeep,
      body: Center(child: InteractiveQaadaChechia(size: 190)),
    ),
  );
}

void main() {
  testWidgets('tap makes the chechia cheer and speak Tunisian', (
    tester,
  ) async {
    await tester.pumpWidget(_app());
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byType(InteractiveQaadaChechia), findsOneWidget);
    expect(find.byType(QaadaLogoMark), findsOneWidget);
    expect(find.bySemanticsLabel('الشاشية متاع قعدة'), findsOneWidget);

    await tester.tap(find.byType(InteractiveQaadaChechia));
    await tester.pump(const Duration(milliseconds: 380));
    expect(find.text('يلا نلعبو؟'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 500));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('double tap spins and long press triggers shh surprise', (
    tester,
  ) async {
    await tester.pumpWidget(_app());
    await tester.pump(const Duration(milliseconds: 100));

    await tester.tap(find.byType(InteractiveQaadaChechia));
    await tester.pump(const Duration(milliseconds: 60));
    await tester.tap(find.byType(InteractiveQaadaChechia));
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.text('ووه! دورة كاملة!'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 900));

    await tester.longPress(find.byType(InteractiveQaadaChechia));
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.text('ششش… ما تقولهاش!'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 900));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('drag tilts the chechia and it springs back with a phrase', (
    tester,
  ) async {
    await tester.pumpWidget(_app());
    await tester.pump(const Duration(milliseconds: 100));

    await tester.drag(
      find.byType(InteractiveQaadaChechia),
      const Offset(70, 18),
    );
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.text('رجعت لبلاصتي!'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('reduced motion still reacts without travelling animation', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 560);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_app(disableAnimations: true, textScale: 2));
    await tester.pump();
    await tester.tap(find.byType(InteractiveQaadaChechia));
    await tester.pump(const Duration(milliseconds: 380));

    expect(find.text('يلا نلعبو؟'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
