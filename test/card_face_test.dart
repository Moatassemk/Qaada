import 'dart:io';
import 'dart:ui' as ui;

import 'package:qaada/flutter_material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qaada/data/cards.dart';
import 'package:qaada/models.dart';
import 'package:qaada/theme.dart';
import 'package:qaada/widgets/card_face.dart';

Future<void> _loadFont(String family, String path) async {
  final bytes = await File(path).readAsBytes();
  final loader = FontLoader(family)
    ..addFont(Future<ByteData>.value(ByteData.sublistView(bytes)));
  await loader.load();
}

Future<void> _loadFonts() async {
  await _loadFont('Cairo', 'assets/fonts/Cairo-Regular.ttf');
  await _loadFont('Cairo', 'assets/fonts/Cairo-SemiBold.ttf');
  await _loadFont('Cairo', 'assets/fonts/Cairo-Bold.ttf');
  await _loadFont('Cairo', 'assets/fonts/Cairo-Black.ttf');
  await _loadFont('Lalezar', 'assets/fonts/Lalezar-Regular.ttf');
}

Widget _app(Widget child, {double textScale = 1}) {
  return MaterialApp(
    locale: const Locale('ar'),
    supportedLocales: const [Locale('ar')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: buildAppTheme(),
    builder: (context, content) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        textScaler: TextScaler.linear(textScale),
      ),
      child: content!,
    ),
    home: Scaffold(
      body: SafeArea(
        child: SizedBox.expand(child: child),
      ),
    ),
  );
}

GameCard _longestTextCard(List<GameCard> cards) {
  return cards.reduce(
    (first, next) => first.text.length >= next.text.length ? first : next,
  );
}

String _longestForbiddenWord(List<GameCard> cards) {
  return cards
      .expand((card) => card.forbidden)
      .reduce((first, next) => first.length >= next.length ? first : next);
}

Future<void> _capture(
  WidgetTester tester,
  GlobalKey boundaryKey,
  String name,
) async {
  final boundary =
      boundaryKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 1);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('build/card_faces/$name.png');
    file.parent.createSync(recursive: true);
    file.writeAsBytesSync(data!.buffer.asUint8List());
    image.dispose();
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(_loadFonts);

  final tabooCards = allPacks.expand((pack) => pack.taboo).toList();
  final charadesCards = allPacks.expand((pack) => pack.charades).toList();
  final longestWordCard = _longestTextCard(tabooCards);
  final longestForbiddenWord = _longestForbiddenWord(tabooCards);
  final longestForbiddenCard = tabooCards.firstWhere(
    (card) => card.forbidden.contains(longestForbiddenWord),
  );
  final longestCharadesCard = _longestTextCard(charadesCards);

  test('the fitted word font never falls below 32sp at scale 1', () {
    final fontSize = computeCardWordFontSize(
      text: longestWordCard.text,
      maxWidth: 280,
      maxHeight: 180,
    );
    expect(fontSize, greaterThanOrEqualTo(32));
  });

  test('the card word has at least 7:1 contrast on its surface', () {
    expect(
      contrastRatio(AppColors.onSurface, AppColors.cardFace),
      greaterThanOrEqualTo(7),
    );
  });

  for (final scale in [1.0, 1.5, 2.0]) {
    final stressCards = <(String, GameCard, CardPack)>[
      (
        'longest-word',
        longestWordCard,
        allPacks.firstWhere((pack) => pack.taboo.contains(longestWordCard)),
      ),
      (
        'longest-forbidden',
        longestForbiddenCard,
        allPacks
            .firstWhere((pack) => pack.taboo.contains(longestForbiddenCard)),
      ),
      (
        'longest-charades',
        longestCharadesCard,
        allPacks
            .firstWhere((pack) => pack.charades.contains(longestCharadesCard)),
      ),
    ];

    for (final (label, card, pack) in stressCards) {
      testWidgets('$label fits at 360x640 with text scale $scale', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          _app(CardFace(card: card, pack: pack), textScale: scale),
        );

        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      });
    }
  }

  testWidgets('captures card faces at both requested screen sizes', (
    tester,
  ) async {
    final cases = <(String, GameCard, CardPack)>[
      ('taboo', basicPack.taboo.first, basicPack),
      ('charades', basicPack.charades.first, basicPack),
      ('ramadan', ramadanPack.taboo.first, ramadanPack),
    ];
    for (final size in [const Size(360, 640), const Size(412, 915)]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      for (final (label, card, pack) in cases) {
        final boundaryKey = GlobalKey();
        await tester.pumpWidget(
          RepaintBoundary(
            key: boundaryKey,
            child: MaterialApp(
              locale: const Locale('ar'),
              supportedLocales: const [Locale('ar')],
              localizationsDelegates: GlobalMaterialLocalizations.delegates,
              theme: buildAppTheme(),
              home: Scaffold(
                backgroundColor: AppColors.surface,
                body: SafeArea(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final width = constraints.maxWidth - 32;
                      final height = (width / 0.75)
                          .clamp(0, constraints.maxHeight - 32)
                          .toDouble();
                      return Center(
                        child: SizedBox(
                          width: width,
                          height: height,
                          child: CardFace(card: card, pack: pack),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        expect(tester.takeException(), isNull);
        await _capture(
          tester,
          boundaryKey,
          '${label}_${size.width.toInt()}x${size.height.toInt()}',
        );
      }
    }
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const SizedBox());
  });
}
