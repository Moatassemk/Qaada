import 'package:qaada/flutter_material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qaada/online/online_game_screen.dart';
import 'package:qaada/online/room_client.dart';
import 'package:qaada/theme.dart';

Widget app(double scale) => MaterialApp(
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: buildAppTheme(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(scale),
        ),
        child: child!,
      ),
      home: const OnlineGameScreen(),
    );

void main() {
  testWidgets('شاشة أونلاين تتعرض بلا أخطاء', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    for (final scale in [1.0, 1.5]) {
      await tester.pumpWidget(app(scale));
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.text('اعمل غرفة'), findsOneWidget);
      expect(find.text('ادخل'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    }
  });

  test('serverUrl يصلّح العناوين', () {
    expect(serverUrl('127.0.0.1:8080'), 'ws://127.0.0.1:8080');
    expect(serverUrl('http://1.2.3.4:9000'), 'ws://1.2.3.4:9000');
    expect(serverUrl('wss://game.example.com'), 'wss://game.example.com');
    expect(() => serverUrl(''), throwsFormatException);
  });
}
