import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:qaada/flutter_material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qaada/games/card_deck_screen.dart';
import 'package:qaada/reporting/card_report.dart';
import 'package:qaada/theme.dart';
import 'package:qaada/widgets/card_reports_settings_section.dart';
import 'package:qaada/widgets/report_card_button.dart';
import 'package:shared_preferences/shared_preferences.dart';

CardReport _report({
  String gameId = 'quiz',
  String text = 'شكون أسّس قرطاج؟',
  CardReportReason reason = CardReportReason.wrongAnswer,
  String note = '',
}) =>
    CardReport.fromTarget(
      CardReportTarget.public(
        gameId: gameId,
        gameTitle: 'تريفيا عامة',
        cardText: text,
      ),
      reason: reason,
      note: note,
      now: DateTime.utc(2026, 12, 13, 21),
    );

Future<void> _loadFont(String family, String path) async {
  final file = File(path);
  if (!file.existsSync()) return;
  final bytes = await file.readAsBytes();
  final loader = FontLoader(family)
    ..addFont(Future<ByteData>.value(ByteData.sublistView(bytes)));
  await loader.load();
}

Widget _app(Widget home) => MaterialApp(
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: buildAppTheme(),
      debugShowCheckedModeBanner: false,
      home: home,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await _loadFont('Cairo', 'assets/fonts/Cairo-Regular.ttf');
    await _loadFont('Cairo', 'assets/fonts/Cairo-SemiBold.ttf');
    await _loadFont('Cairo', 'assets/fonts/Cairo-Bold.ttf');
    await _loadFont('Cairo', 'assets/fonts/Cairo-Black.ttf');
    await _loadFont('Lalezar', 'assets/fonts/Lalezar-Regular.ttf');
    final flutterRoot = Platform.environment['FLUTTER_ROOT'];
    if (flutterRoot != null) {
      await _loadFont(
        'MaterialIcons',
        '$flutterRoot/bin/cache/artifacts/material_fonts/'
            'MaterialIcons-Regular.otf',
      );
    }
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    CardReportStore.resetForTest();
  });

  group('CardReportStore', () {
    test('stores, persists and reloads reports', () async {
      expect(await CardReportStore.add(_report(note: 'الإجابة غالطة')), isTrue);
      expect(CardReportStore.count, 1);

      CardReportStore.resetForTest();
      await CardReportStore.load();
      expect(CardReportStore.count, 1);
      final loaded = CardReportStore.reports.single;
      expect(loaded.gameId, 'quiz');
      expect(loaded.cardText, 'شكون أسّس قرطاج؟');
      expect(loaded.reason, CardReportReason.wrongAnswer);
      expect(loaded.note, 'الإجابة غالطة');
      expect(loaded.appVersion, qaadaAppVersion);
      expect(loaded.createdAt, DateTime.utc(2026, 12, 13, 21));
    });

    test('dedupes same card and reason, keeps other reasons', () async {
      expect(await CardReportStore.add(_report()), isTrue);
      expect(await CardReportStore.add(_report(note: 'مرة أخرى')), isFalse);
      expect(CardReportStore.count, 1);
      expect(
        await CardReportStore.add(
          _report(reason: CardReportReason.unclear),
        ),
        isTrue,
      );
      expect(
        await CardReportStore.add(_report(text: 'سؤال آخر؟')),
        isTrue,
      );
      expect(CardReportStore.count, 3);
    });

    test('clear removes everything', () async {
      await CardReportStore.add(_report());
      await CardReportStore.clear();
      expect(CardReportStore.count, 0);
      CardReportStore.resetForTest();
      await CardReportStore.load();
      expect(CardReportStore.count, 0);
    });

    test('corrupt storage does not crash', () async {
      SharedPreferences.setMockInitialValues({
        CardReportStore.storageKey: 'not json {{{',
      });
      CardReportStore.resetForTest();
      await CardReportStore.load();
      expect(CardReportStore.count, 0);
      expect(await CardReportStore.add(_report()), isTrue);
    });
  });

  group('secret redaction', () {
    test('secret target stores id only, never the word', () async {
      const secretWord = 'كلمة سرّية ما تتقالش';
      final target = CardReportTarget.secret(
        gameId: 'forehead',
        gameTitle: 'على جبينك',
        cardText: secretWord,
      );
      expect(target.cardText, isNull);
      expect(target.previewText, isNull);
      expect(target.secret, isTrue);
      expect(target.cardId, cardReportId('forehead', secretWord));
      expect(target.cardId, isNot(contains(secretWord)));

      await CardReportStore.add(
        CardReport.fromTarget(target, reason: CardReportReason.unplayable),
      );
      expect(CardReportStore.exportJson(), isNot(contains(secretWord)));
      expect(CardReportStore.exportText(), isNot(contains(secretWord)));
      expect(CardReportStore.exportText(), contains('سرّي، محجوب'));
    });

    test('same secret card dedupes by id', () async {
      CardReport make() => CardReport.fromTarget(
            CardReportTarget.secret(
              gameId: 'forehead',
              gameTitle: 'على جبينك',
              cardText: 'بحر',
            ),
            reason: CardReportReason.wrongWord,
          );
      expect(await CardReportStore.add(make()), isTrue);
      expect(await CardReportStore.add(make()), isFalse);
    });

    test('quiz preview hides the stored answer', () {
      final target = CardReportTarget.public(
        gameId: 'quiz',
        gameTitle: 'تريفيا عامة',
        cardText: 'السؤال: س؟\nالإجابة المسجّلة: عليسة',
        previewText: 'س؟',
      );
      expect(target.previewText, isNot(contains('عليسة')));
      expect(target.cardText, contains('عليسة'));
    });
  });

  group('export', () {
    test('JSON bundle has metadata and reports', () async {
      await CardReportStore.add(_report(note: 'راجع الإجابة'));
      final decoded = jsonDecode(
        CardReportStore.exportJson(now: DateTime.utc(2026, 12, 14)),
      ) as Map<String, Object?>;
      expect(decoded['app'], 'qaada');
      expect(decoded['kind'], 'card_reports');
      expect(decoded['appVersion'], qaadaAppVersion);
      expect(decoded['count'], 1);
      final reports = decoded['reports']! as List<Object?>;
      final first = reports.single! as Map<String, Object?>;
      expect(first['reason'], 'wrong_answer');
      expect(first['reasonLabel'], 'إجابة غالطة');
      expect(first['note'], 'راجع الإجابة');
      expect(first['createdAt'], '2026-12-13T21:00:00.000Z');
    });

    test('text export is readable Tunisian', () async {
      await CardReportStore.add(_report());
      final text = CardReportStore.exportText();
      expect(text, contains('بلاغات كروت قعدة (1)'));
      expect(text, contains('تريفيا عامة'));
      expect(text, contains('إجابة غالطة'));
    });
  });

  testWidgets('report button opens sheet and saves a report', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      _app(
        const CardDeckScreen(
          title: 'ما تضحكش',
          instruction: 'نفّذ الكارت وحاول ما تضحكش.',
          items: ['قول جملة غريبة بصوت مذيع أخبار'],
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));

    final button = find.byType(ReportCardButton);
    expect(button, findsOneWidget);
    await tester.tap(button);
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(find.text('الكارت هذا فيه مشكلة'), findsOneWidget);
    for (final label in [
      'كلمة غالطة',
      'ما تتفهمش',
      'ما تتلعبش',
      'إجابة غالطة',
      'أخرى'
    ]) {
      expect(find.text(label), findsOneWidget);
    }
    // بلا سبب، زر التسجيل ما يخدمش.
    final submit = tester.widget<FilledButton>(
      find.ancestor(
        of: find.text('سجّل البلاغ'),
        matching: find.byType(FilledButton),
      ),
    );
    expect(submit.onPressed, isNull);

    await tester.tap(find.text('ما تتلعبش'));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.enterText(find.byType(TextField), 'صعيبة برشا');
    tester.testTextInput.hide();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.ensureVisible(find.text('سجّل البلاغ'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('سجّل البلاغ'));
    await tester.pump(const Duration(milliseconds: 600));

    expect(CardReportStore.count, 1);
    final report = CardReportStore.reports.single;
    expect(report.gameTitle, 'ما تضحكش');
    expect(report.reason, CardReportReason.unplayable);
    expect(report.note, 'صعيبة برشا');
    expect(find.textContaining('وصل البلاغ'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('secret sheet never shows the secret word', (tester) async {
    await tester.pumpWidget(
      _app(
        Scaffold(
          body: Center(
            child: ReportCardButton(
              target: CardReportTarget.secret(
                gameId: 'forehead',
                gameTitle: 'على جبينك',
                cardText: 'كلمة ما لازمش تظهر',
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byType(ReportCardButton));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.textContaining('كلمة ما لازمش تظهر'), findsNothing);
    expect(find.textContaining('الكلمة سرّية'), findsOneWidget);
  });

  testWidgets('settings section shows count, exports and clears',
      (tester) async {
    await CardReportStore.add(_report());
    String? shared;
    await tester.pumpWidget(
      _app(
        Scaffold(
          body: SingleChildScrollView(
            child: CardReportsSettingsSection(
              onShare: (text) async => shared = text,
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('بلاغات الكروت'), findsOneWidget);
    expect(find.text('عندك 1 بلاغ'), findsOneWidget);

    await tester.tap(find.text('شارك البلاغات'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(shared, contains('بلاغات كروت قعدة (1)'));

    await tester.tap(find.text('فسّخ البلاغات الكل'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('إيه، فسّخ'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(CardReportStore.count, 0);
    expect(find.text('ما فمّا حتى بلاغ'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('capture report sheet proof', (tester) async {
    final output = Platform.environment['QAADA_REPORT_SHOT'];
    if (output == null || output.isEmpty) {
      markTestSkipped('QAADA_REPORT_SHOT not set');
      return;
    }
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final boundaryKey = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: boundaryKey,
        child: _app(
          const CardDeckScreen(
            title: 'ما تضحكش',
            instruction: 'نفّذ الكارت وحاول ما تضحكش حتى يخلص الوقت.',
            items: ['قول «أنا ملك القعدة» بصوت مذيع أخبار من غير ما تضحك'],
            seconds: 30,
            judgesVote: true,
          ),
        ),
      ),
    );
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.tap(find.byType(ReportCardButton));
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.tap(find.text('ما تتلعبش'));
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('الكارت هذا فيه مشكلة'), findsOneWidget);
    final boundary = boundaryKey.currentContext!.findRenderObject()!
        as RenderRepaintBoundary;
    await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 2);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      final file = File(output);
      file.parent.createSync(recursive: true);
      file.writeAsBytesSync(data!.buffer.asUint8List());
    });
  });
}
