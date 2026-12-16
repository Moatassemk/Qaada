// يولّد لقطات المتجر 1080×1920 (بتيمة البراند: شريط عنوان بالدارجة
// وفاصل ذهبي وخلفية كحلية) من شاشات التطبيق الحقيقية: الرئيسية، تجهيز
// اللعبة، لعب، باك رمضان، شاشة الدخول للغرف.
//
// التشغيل: flutter test tool/brand/render_store_screens_test.dart
//
// يكتب اللقطات النهائية مباشرة في `docs/store/screens/<name>_1080x1920.png`
// (والنسخ الخام في `build/screens/<name>.png`).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qaada/data/cards.dart';
import 'package:qaada/data/packs.dart';
import 'package:qaada/models.dart';
import 'package:qaada/online/online_game_screen.dart';
import 'package:qaada/screens/game_screen.dart';
import 'package:qaada/screens/home_screen.dart';
import 'package:qaada/screens/setup_screen.dart';
import 'package:qaada/settings.dart';
import 'package:qaada/settings_controller.dart';
import 'package:qaada/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

const Size _logical = Size(360, 640);

Future<void> _loadFont(String family, String path) async {
  final bytes = await File(path).readAsBytes();
  final loader = FontLoader(family)
    ..addFont(Future<ByteData>.value(ByteData.sublistView(bytes)));
  await loader.load();
}

Future<void> _loadMaterialIcons() async {
  final flutterRoot = Platform.environment['FLUTTER_ROOT'];
  final candidates = <String>[
    if (flutterRoot != null)
      '$flutterRoot/bin/cache/artifacts/material_fonts/materialicons-regular.otf',
    '${File(Platform.resolvedExecutable).parent.parent.parent.path}'
        '/material_fonts/materialicons-regular.otf',
  ];
  for (final candidate in candidates) {
    if (File(candidate).existsSync()) {
      await _loadFont('MaterialIcons', candidate);
      return;
    }
  }
}

Widget _app(Widget home, GlobalKey boundaryKey) => RepaintBoundary(
      key: boundaryKey,
      child: MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: buildAppTheme(),
        debugShowCheckedModeBanner: false,
        home: home,
      ),
    );

const Color _navy = Color(0xFF0D2F5C);
const Color _gold = Color(0xFFF2B134);
const Color _sand = Color(0xFFF3E5C9);

Widget _composite(
  ui.Image shot,
  String caption,
  GlobalKey key,
  Size logical,
) {
  final u = logical.width / 360;
  return RepaintBoundary(
    key: key,
    child: Directionality(
      textDirection: TextDirection.rtl,
      child: ColoredBox(
        color: _navy,
        child: Column(
          children: [
            Container(
              height: 86 * u,
              width: double.infinity,
              alignment: Alignment.center,
              padding: EdgeInsets.symmetric(horizontal: 18 * u),
              child: Text(
                caption,
                textAlign: TextAlign.center,
                maxLines: 2,
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontWeight: FontWeight.w900,
                  fontSize: 19 * u,
                  height: 1.2,
                  color: _sand,
                ),
              ),
            ),
            Container(height: 2 * u, color: _gold),
            Expanded(
              child: Center(
                child: RawImage(image: shot, scale: 3, fit: BoxFit.contain),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

Future<ui.Image> _rawShot(WidgetTester tester, GlobalKey key) async {
  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final shot = await tester.runAsync(() => boundary.toImage(pixelRatio: 3));
  return shot!;
}

Future<void> _saveRaw(
  WidgetTester tester,
  ui.Image shot,
  String name,
  String suffix,
) async {
  await tester.runAsync(() async {
    final data = await shot.toByteData(format: ui.ImageByteFormat.png);
    final file = File('build/screens/${name}_$suffix.png');
    file.parent.createSync(recursive: true);
    file.writeAsBytesSync(data!.buffer.asUint8List());
  });
}

Future<void> _saveComposite(
  WidgetTester tester,
  ui.Image shot,
  String name,
  String caption,
  Size logical,
) async {
  tester.view.physicalSize = logical;
  tester.view.devicePixelRatio = 1;
  // نركّبو شريط العنوان فوق اللقطة بتويجت Flutter نفسو (تشكيل عربي صحيح).
  final compositeKey = GlobalKey();
  await tester.pumpWidget(
    _composite(shot, caption, compositeKey, logical),
  );
  await tester.pump(const Duration(milliseconds: 60));
  final compBoundary =
      compositeKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final suffix = logical.width == 428 ? '1284x2778' : '1080x1920';
  final dir =
      logical.width == 428 ? 'docs/store/screens_ios' : 'docs/store/screens';
  await tester.runAsync(() async {
    // 360×640 أو 428×926 منطقي × 3 = 1080×1920 أو 1284×2778 فيزيائي.
    final image = await compBoundary.toImage(pixelRatio: 3);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('$dir/${name}_$suffix.png');
    file.parent.createSync(recursive: true);
    file.writeAsBytesSync(data!.buffer.asUint8List());
    image.dispose();
  });
}

Future<void> _saveBoth(
  WidgetTester tester,
  GlobalKey key,
  String name,
  String caption,
) async {
  // iOS 6.7" = 428×926 logical @3x = 1284×2778.
  const iosLogical = Size(428, 926);

  final playShot = await _rawShot(tester, key);
  await _saveRaw(tester, playShot, name, '1080x1920');

  tester.view.physicalSize = iosLogical;
  tester.view.devicePixelRatio = 1;
  await tester.pump();
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 120));
  }
  final iosShot = await _rawShot(tester, key);
  await _saveRaw(tester, iosShot, name, '1284x2778');

  await _saveComposite(tester, playShot, name, caption, _logical);
  await _saveComposite(tester, iosShot, name, caption, iosLogical);
  playShot.dispose();
  iosShot.dispose();
}

void _size(WidgetTester tester) {
  tester.view.physicalSize = _logical;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<void> _boot(WidgetTester tester, Widget home, GlobalKey key) async {
  _size(tester);
  await tester.pumpWidget(_app(home, key));
  await tester.pump();
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 120));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await _loadFont('Cairo', 'assets/fonts/Cairo-Regular.ttf');
    await _loadFont('Cairo', 'assets/fonts/Cairo-SemiBold.ttf');
    await _loadFont('Cairo', 'assets/fonts/Cairo-Bold.ttf');
    await _loadFont('Cairo', 'assets/fonts/Cairo-Black.ttf');
    await _loadFont('Lalezar', 'assets/fonts/Lalezar-Regular.ttf');
    await _loadMaterialIcons();
    SharedPreferences.setMockInitialValues({});
    await AppSettings.instance.load();
    SettingsController.instance.loadFromAppSettings();
    await SettingsController.instance.setSoundOn(false);
  });

  testWidgets('01 home', (tester) async {
    final key = GlobalKey();
    await _boot(tester, const HomeScreen(), key);
    await _saveBoth(tester, key, '01_home', 'قعدة: 16 لعبة في تليفون واحد');
  });

  testWidgets('02 setup', (tester) async {
    final key = GlobalKey();
    await _boot(tester, const SetupScreen(), key);
    await _saveBoth(tester, key, '02_setup', 'فرق ووقت ونقاط كيما تحب');
  });

  testWidgets('03 playing taboo', (tester) async {
    final key = GlobalKey();
    await _boot(
      tester,
      GameScreen(
        settings: GameSettings(
          teamNames: const ['فريق 1', 'فريق 2'],
          mode: ChallengeMode.taboo,
          turnSeconds: 60,
          targetScore: 1,
          packs: [basicPack],
        ),
      ),
      key,
    );
    await tester.tap(find.text('يلا نبداو!'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(milliseconds: 300));
    await _saveBoth(
      tester,
      key,
      '03_playing',
      'اشرح بلا ما تقول الكلمات الممنوعة',
    );
  });

  testWidgets('04 ramadan pack', (tester) async {
    final key = GlobalKey();
    await _boot(
      tester,
      GameScreen(
        settings: GameSettings(
          teamNames: ['فريق 1', 'فريق 2'],
          mode: ChallengeMode.taboo,
          turnSeconds: 60,
          targetScore: 1,
          packs: [ramadanPack],
        ),
      ),
      key,
    );
    await tester.tap(find.text('يلا نبداو!'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(milliseconds: 300));
    await _saveBoth(tester, key, '04_ramadan', 'باك رمضان: 574 كارت');
  });

  testWidgets('05 online invite', (tester) async {
    final key = GlobalKey();
    await _boot(
      tester,
      const OnlineGameScreen(
        previewState: {
          'phase': 'lobby',
          'code': '482913',
          'host': 'host',
          'you': {'id': 'host', 'name': 'سارة'},
          'players': [
            {'id': 'host', 'name': 'سارة', 'online': true, 'ready': true},
            {'id': 'guest', 'name': 'مهدي', 'online': true, 'ready': false},
            {'id': 'g2', 'name': 'آية', 'online': true, 'ready': true},
          ],
        },
      ),
      key,
    );
    final scrollable =
        tester.state<ScrollableState>(find.byType(Scrollable).first);
    scrollable.position.jumpTo(300);
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await _saveBoth(
      tester,
      key,
      '05_online',
      'العب مع صحابك أونلاين بالكود',
    );
  });
}
