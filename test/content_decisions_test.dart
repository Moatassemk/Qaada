import 'package:flutter_test/flutter_test.dart';
import 'package:qaada/data/cards.dart';
import 'package:qaada/data/content/songs_extra.dart';
import 'package:qaada/data/packs.dart';
import 'package:qaada/data/party_content.dart';

/// قرارات معتز على المحتوى الغامض (2026-12-13).
void main() {
  test('unrecognized and non-Tunisian obscure dishes are gone', () {
    final titles = [
      ...basicPack.taboo.map((c) => c.text),
      ...ramadanPack.taboo.map((c) => c.text),
    ];
    for (final banned in const [
      'القرقونة',
      'السامولي',
      'المرقمة',
      'المثلوثة',
      'البربوشة',
      'الوعدة',
      'الشخشوخة',
      'المروزية',
      'الحريرة',
      'الشباكية',
      'السفوف',
      'الزميتة',
      'رفيسة',
    ]) {
      expect(titles, isNot(contains(banned)), reason: banned);
    }
    expect(basicPack.taboo.length, greaterThanOrEqualTo(500));
    expect(ramadanPack.taboo.length, greaterThanOrEqualTo(500));
  });

  test('proverb uses ما يقدّركش form', () {
    final texts =
        proverbsPack.taboo.map((c) => '${c.text} ${c.answer ?? ''}').join(' ');
    expect(texts, contains('ما يقدّركش'));
    expect(texts, isNot(contains('يثمنك')));
  });

  test('impostor pool is Tunisianized and includes known capitals', () {
    for (final word in const [
      'السبيطار',
      'الجبانة',
      'البانكة',
      'الشط',
      'الفرمسي',
      'الوتيل',
      'كابوريا',
      'سفنارية',
      'فقوس',
      'الرياض',
      'الدوحة',
      'عمّان',
      'لشبونة',
      'فيينا',
      'واشنطن',
      'سيول',
    ]) {
      expect(impostorWords, contains(word), reason: word);
    }
    for (final msa in const ['المستشفى', 'المقبرة', 'الشاطئ', 'الصيدلية']) {
      expect(impostorWords, isNot(contains(msa)), reason: msa);
    }
    expect(impostorWords.length, greaterThanOrEqualTo(500));
  });

  test('friends truth/dare may be embarrassing but stays consensual', () {
    expect(truthFriends.any((q) => q.contains('محرج')), isTrue);
    final all = [...truthFriends, ...dareFriends].join(' ');
    expect(all, isNot(contains('اقرا آخر رسالة')));
    expect(all, isNot(contains('كلمة السرّ متاع')));
  });

  test('حماة الحمى is attributed to the Tunisian anthem', () {
    final anthem = songEntries.where((s) => s.title == 'حماة الحمى').toList();
    expect(anthem, hasLength(1));
    expect(anthem.single.performer, 'النشيد الوطني التونسي');
    expect(
      songEntries.any(
        (s) => s.title == 'يا للا وينك' && s.performer == 'لطفي بوشناق',
      ),
      isTrue,
    );
    expect(songEntries.length, greaterThanOrEqualTo(500));
  });
}
