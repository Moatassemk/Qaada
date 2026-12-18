import 'package:qaada/flutter_material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qaada/data/content/expanded_pools.dart';
import 'package:qaada/data/content/songs_extra.dart';
import 'package:qaada/data/packs.dart';
import 'package:qaada/models.dart';
import 'package:qaada/theme.dart';
import 'package:qaada/widgets/card_face.dart';

Widget _app(Widget child) {
  return MaterialApp(
    locale: const Locale('ar'),
    supportedLocales: const [Locale('ar')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: buildAppTheme(),
    home: Scaffold(body: SafeArea(child: SizedBox.expand(child: child))),
  );
}

void main() {
  group('song singer data', () {
    test('every song has a non-empty performer', () {
      expect(songEntries.length, greaterThanOrEqualTo(500));
      for (final song in songEntries) {
        expect(song.title.trim(), isNotEmpty);
        expect(song.performer.trim(), isNotEmpty, reason: song.title);
      }
    });

    test('song titles stay unique after Arabic normalization', () {
      final keys = songEntries.map((s) => normalizeContentKey(s.title));
      expect(keys.toSet().length, songEntries.length);
    });

    test('songs pack cards carry the performer through', () {
      expect(songsPack.taboo.length, songEntries.length);
      for (final card in songsPack.taboo) {
        expect(card.performer, isNotNull, reason: card.text);
        expect(card.performer!.trim(), isNotEmpty, reason: card.text);
        expect(card.performerLabel, contains(card.performer!));
      }
    });

    test('famous-version songs are labelled as such', () {
      final famous = songEntries.where((s) => s.famousVersion).toList();
      expect(famous, isNotEmpty);
      for (final song in famous) {
        expect(song.performerLabel, startsWith('أشهر نسخة بصوت: '));
      }
      final originals = songEntries.where((s) => !s.famousVersion);
      for (final song in originals) {
        expect(song.performerLabel, startsWith('بصوت: '));
      }
    });

    test('non-song cards have no performer label', () {
      const card = GameCard.taboo('قطوس', ['حيوان']);
      expect(card.performer, isNull);
      expect(card.performerLabel, isNull);
    });
  });

  group('song singer UI', () {
    testWidgets('hummer card shows title and singer hint', (tester) async {
      final card = songsPack.taboo.firstWhere((c) => c.text == 'سيدي منصور');
      await tester.pumpWidget(
        _app(CardFace(card: card, pack: songsPack)),
      );
      await tester.pumpAndSettle();

      expect(find.text('سيدي منصور'), findsOneWidget);
      expect(find.text('أشهر نسخة بصوت: صابر الرباعي'), findsOneWidget);
      expect(find.byIcon(Icons.mic_rounded), findsOneWidget);
      // Semantics announce the singer to the hummer holding the phone.
      expect(
        find.bySemanticsLabel(RegExp('أشهر نسخة بصوت: صابر الرباعي')),
        findsOneWidget,
      );
    });

    testWidgets('original performer uses the plain label', (tester) async {
      final card = songsPack.taboo.firstWhere((c) => c.text == 'أنت عمري');
      await tester.pumpWidget(
        _app(CardFace(card: card, pack: songsPack)),
      );
      await tester.pumpAndSettle();

      expect(find.text('بصوت: أم كلثوم'), findsOneWidget);
    });

    testWidgets('singer chip does not overflow a short card', (tester) async {
      final card = songsPack.taboo.firstWhere((c) => c.text == 'سيدي منصور');
      await tester.pumpWidget(
        _app(
          Center(
            child: SizedBox(
              width: 340,
              height: 360,
              child: CardFace(card: card, pack: songsPack),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('أشهر نسخة بصوت: صابر الرباعي'), findsOneWidget);
    });

    testWidgets('cards without a performer show no singer chip',
        (tester) async {
      const card = GameCard.taboo('قطوس', ['حيوان', 'مواء']);
      await tester.pumpWidget(_app(const CardFace(card: card)));
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.mic_rounded), findsNothing);
      expect(find.textContaining('بصوت'), findsNothing);
    });
  });
}
