import 'package:flutter_test/flutter_test.dart';
import 'package:qaada/data/cards.dart';
import 'package:qaada/data/packs.dart';
import 'package:qaada/models.dart';

String _normalise(String value) => value
    .replaceAll('أ', 'ا')
    .replaceAll('إ', 'ا')
    .replaceAll('آ', 'ا')
    .replaceAll('ة', 'ه')
    .replaceAll('ى', 'ي')
    .replaceAll('ّ', '')
    .trim();

List<GameCard> _cardsOf(CardPack pack) => [...pack.taboo, ...pack.charades];

void main() {
  final packs = allPacks;

  test('كل باك غني بالكروت', () {
    expect(basicPack.taboo.length, greaterThanOrEqualTo(500));
    expect(basicPack.charades.length, greaterThanOrEqualTo(500));
    expect(ramadanPack.taboo.length, greaterThanOrEqualTo(70));
    expect(ramadanPack.charades.length, greaterThanOrEqualTo(70));
    expect(foreheadPack.taboo.length, greaterThanOrEqualTo(150));
    expect(dialectPack.taboo.length, greaterThanOrEqualTo(150));
    expect(describePack.taboo.length, greaterThanOrEqualTo(100));
    expect(songsPack.taboo.length, greaterThanOrEqualTo(45));
    expect(proverbsPack.taboo.length, greaterThanOrEqualTo(40));
  });

  test('ما فماش كارت متكرّر في نفس الباك', () {
    for (final pack in packs) {
      final seen = <String>{};
      for (final card in _cardsOf(pack)) {
        final id = '${card.kind.name}|${card.text}';
        expect(
          seen.add(id),
          isTrue,
          reason: '${pack.name}: كارت متكرّر ${card.text}',
        );
      }
    }
  });

  test('الكتابة موحّدة: عربي برك، بلا لاتيني وبلا حركات زايدة', () {
    for (final pack in packs) {
      for (final card in _cardsOf(pack)) {
        for (final value in [card.text, ...card.forbidden]) {
          expect(value, value.trim(), reason: '${pack.name}: فراغ زايد');
          expect(
            value.contains('  '),
            isFalse,
            reason: '${pack.name}: زوز فراغات في $value',
          );
          expect(
            RegExp(r'[A-Za-z]').hasMatch(value),
            isFalse,
            reason: '${pack.name}: حروف لاتينية في $value',
          );
          expect(
            value.contains('\u0640'),
            isFalse,
            reason: '${pack.name}: تطويل في $value',
          );
          expect(
            RegExp(r'[\u064B-\u0650\u0652-\u065F]').hasMatch(value),
            isFalse,
            reason: '${pack.name}: حركات زايدة في $value',
          );
        }
      }
    }
  });

  test('«ما تقولهاش»: 3 ممنوعات وما يعاودوش الجواب', () {
    for (final pack in packs) {
      for (final card in pack.taboo) {
        if (card.forbidden.isEmpty) continue;
        expect(
          card.forbidden.length,
          inInclusiveRange(2, 3),
          reason: '${pack.name}: ${card.text}',
        );
        final answer = _normalise(card.text);
        for (final word in card.forbidden) {
          expect(word, isNotEmpty, reason: card.text);
          final forbidden = _normalise(word);
          expect(
            forbidden.contains(answer),
            isFalse,
            reason: '${pack.name}: الممنوع فيه الجواب ${card.text} / $word',
          );
          expect(
            answer.contains(forbidden),
            isFalse,
            reason: '${pack.name}: الممنوع داخل الجواب ${card.text} / $word',
          );
        }
      }
    }
  });

  test('التمثيل: جملة قصيرة بلا نقطة في الآخر', () {
    for (final pack in packs) {
      for (final card in pack.charades) {
        expect(
          card.text.length,
          inInclusiveRange(5, 60),
          reason: '${pack.name}: ${card.text}',
        );
        expect(card.text.endsWith('.'), isFalse, reason: card.text);
      }
    }
  });
}
