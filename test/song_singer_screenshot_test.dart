import 'dart:io';
import 'dart:ui' as ui;

import 'package:qaada/flutter_material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qaada/data/packs.dart';
import 'package:qaada/theme.dart';
import 'package:qaada/widgets/card_face.dart';

Future<void> _loadFont(String family, String path) async {
  final bytes = await File(path).readAsBytes();
  final loader = FontLoader(family)
    ..addFont(Future<ByteData>.value(ByteData.sublistView(bytes)));
  await loader.load();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await _loadFont('Cairo', 'assets/fonts/Cairo-Regular.ttf');
    await _loadFont('Cairo', 'assets/fonts/Cairo-SemiBold.ttf');
    await _loadFont('Cairo', 'assets/fonts/Cairo-Bold.ttf');
    await _loadFont('Cairo', 'assets/fonts/Cairo-Black.ttf');
    await _loadFont('Lalezar', 'assets/fonts/Lalezar-Regular.ttf');
    final icons = File(
      '${Platform.environment['HOME']}/workspace/tools/flutter/bin/cache/'
      'artifacts/material_fonts/MaterialIcons-Regular.otf',
    );
    if (icons.existsSync()) {
      await _loadFont('MaterialIcons', icons.path);
    }
  });

  testWidgets('capture song singer proof', (tester) async {
    tester.view.physicalSize = const Size(400, 1080);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    final original = songsPack.taboo.firstWhere((c) => c.text == 'أنت عمري');
    final famous = songsPack.taboo.firstWhere((c) => c.text == 'سيدي منصور');
    final boundaryKey = GlobalKey();

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: buildAppTheme(),
        home: Scaffold(
          body: RepaintBoundary(
            key: boundaryKey,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Expanded(
                        flex: 3,
                        child: CardFace(card: original, pack: songsPack)),
                    const SizedBox(height: 16),
                    Expanded(
                        flex: 3,
                        child: CardFace(card: famous, pack: songsPack)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final boundary = boundaryKey.currentContext!.findRenderObject()!
        as RenderRepaintBoundary;
    await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 2);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      final file = File('build/song_singer/qaada-song-singer.png');
      file.parent.createSync(recursive: true);
      file.writeAsBytesSync(data!.buffer.asUint8List());
      image.dispose();
    });
  });
}
