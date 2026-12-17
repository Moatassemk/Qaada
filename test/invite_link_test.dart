import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qaada/main.dart';
import 'package:qaada/online/invite_card.dart';
import 'package:qaada/online/invite_link.dart';
import 'package:qaada/online/loup_online_screen.dart';
import 'package:qaada/online/online_game_screen.dart';
import 'package:qaada/theme.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _app(Widget home) => MaterialApp(
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: buildAppTheme(),
      home: Scaffold(body: SingleChildScrollView(child: home)),
    );

void main() {
  group('QaadaInviteLink', () {
    test('يبني ويقرا رابط الدعوة', () {
      final uri = QaadaInviteLink.build('1234');
      expect(uri.toString(), 'qaada://join?code=1234');
      expect(QaadaInviteLink.parse(uri), '1234');
      expect(
        QaadaInviteLink.parse(Uri.parse('qaada://join?code=0007')),
        '0007',
      );
    });

    test('يرفض الكودات والروابط الغالطة', () {
      expect(() => QaadaInviteLink.build('123'), throwsFormatException);
      expect(() => QaadaInviteLink.build('abcd'), throwsFormatException);
      expect(QaadaInviteLink.parse(Uri.parse('qaada://join')), isNull);
      expect(
        QaadaInviteLink.parse(Uri.parse('qaada://join?code=12a4')),
        isNull,
      );
      expect(
        QaadaInviteLink.parse(Uri.parse('https://join?code=1234')),
        isNull,
      );
      expect(
        QaadaInviteLink.parse(Uri.parse('qaada://room?code=1234')),
        isNull,
      );
    });

    test('نص المشاركة فيه اللعبة والرابط والكود', () {
      final text = QaadaInviteLink.shareText('4321');
      expect(text, contains('شكون ما يعرفش؟'));
      expect(text, contains('qaada://join?code=4321'));
      expect(text, contains('4321'));
    });

    test('رابط دعوة ذيب فيه game=loup ويقراه', () {
      final uri = QaadaInviteLink.build('123456', game: QaadaGame.loup);
      expect(uri.toString(), 'qaada://join?code=123456&game=loup');
      expect(QaadaInviteLink.parse(uri), '123456');
      expect(QaadaInviteLink.isLoup(uri), isTrue);
      expect(QaadaInviteLink.gameOf(Uri.parse('qaada://join?code=123456')),
          QaadaGame.impostor);
      final text =
          QaadaInviteLink.shareText('123456', game: QaadaGame.loup);
      expect(text, contains('ذيب في الحومة'));
      expect(text, contains('qaada://join?code=123456&game=loup'));
    });
  });

  testWidgets('كارت الدعوة فيه QR ونسخ ومشاركة', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    String? shared;
    String? copied;
    await tester.pumpWidget(
      _app(
        QaadaInviteCard(
          code: '1234',
          onShare: (text) async => shared = text,
          onCopy: (text) async => copied = text,
        ),
      ),
    );
    await tester.pump();
    expect(find.text('ادعو صحابك للغرفة'), findsOneWidget);
    expect(find.text('qaada://join?code=1234'), findsOneWidget);
    expect(find.byType(QrImageView), findsOneWidget);

    await tester.tap(find.text('انسخ الرابط'));
    await tester.pump();
    expect(copied, 'qaada://join?code=1234');

    await tester.tap(find.text('شارك الدعوة'));
    await tester.pump();
    expect(shared, contains('qaada://join?code=1234'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('رابط الدعوة يعمّر كود الدخول', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: buildAppTheme(),
        home: const OnlineGameScreen(initialCode: '9876'),
      ),
    );
    await tester.pump();
    final fields = tester.widgetList<TextField>(find.byType(TextField));
    expect(fields.map((f) => f.controller?.text), contains('9876'));
    expect(find.text('ادخل'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('deep link يفتح شاشة الدخول بالكود', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final links = StreamController<Uri>();
    addTearDown(links.close);
    await tester.pumpWidget(
      QaadaApp(
        initialLink: Future<Uri?>.value(
          Uri.parse('qaada://join?code=1357'),
        ),
        linkStream: links.stream,
        home: const Scaffold(body: Text('البداية')),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    final fields = tester.widgetList<TextField>(find.byType(TextField));
    expect(fields.map((f) => f.controller?.text), contains('1357'));
    expect(find.text('ادخل'), findsOneWidget);
  });

  testWidgets('deep link متاع ذيب يفتح دخول ذيب بالكود', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      QaadaApp(
        initialLink: Future<Uri?>.value(
          Uri.parse('qaada://join?code=135790&game=loup'),
        ),
        linkStream: const Stream<Uri>.empty(),
        home: const Scaffold(body: Text('البداية')),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(LoupOnlineScreen), findsOneWidget);
    final fields = tester.widgetList<TextField>(find.byType(TextField));
    expect(fields.map((f) => f.controller?.text), contains('135790'));
  });

  testWidgets('رابط غالط يوري خطأ ويخلي الإدخال اليدوي', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      QaadaApp(
        initialLink: Future<Uri?>.value(Uri.parse('qaada://join?code=12')),
        linkStream: const Stream<Uri>.empty(),
        home: const Scaffold(body: Text('البداية')),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.textContaining('رابط الدعوة هذا ما يتعرفش'), findsOneWidget);
    expect(find.text('كود الغرفة'), findsOneWidget);
  });
}
