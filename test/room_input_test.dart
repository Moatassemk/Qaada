import 'package:flutter_test/flutter_test.dart';
import 'package:qaada/online/invite_link.dart';
import 'package:qaada/online/room_input.dart';

void main() {
  group('normalizeDigits', () {
    test('الأرقام العربية-الهندية تولّي لاتينية', () {
      expect(normalizeDigits('١٢٣٤'), '1234');
      expect(normalizeDigits('٧٥٩٠'), '7590');
    });

    test('الفارسية تتحوّل زادة', () {
      expect(normalizeDigits('۱۲۳۴'), '1234');
    });

    test('اللاتينية والنصّ يبقاو كيف ما هو', () {
      expect(normalizeDigits('abc 42'), 'abc 42');
    });
  });

  group('normalizeRoomCode', () {
    test('يقبل كود 6 أرقام (الشكل الجديد)', () {
      expect(normalizeRoomCode('482913'), '482913');
    });

    test('يقبل كود 4 أرقام (غرف قديمة)', () {
      expect(normalizeRoomCode('4821'), '4821');
    });

    test('يقبل الأرقام العربية-الهندية — اللاعبين يكتبوها بالعربي', () {
      expect(normalizeRoomCode('٤٨٢١'), '4821');
      expect(normalizeRoomCode('٤٨٢٩١٣'), '482913');
    });

    test('ينحّي الفراغات والشرطات والمحارف الاخفية', () {
      expect(normalizeRoomCode('  48-21 '), '4821');
      expect(normalizeRoomCode('٤ ٨ ٢ ١'), '4821');
      expect(normalizeRoomCode('\u200e4821\u200f'), '4821');
      expect(normalizeRoomCode('482-913'), '482913');
    });

    test('يرفض الطول الغالط والحروف', () {
      expect(normalizeRoomCode('123'), isNull);
      expect(normalizeRoomCode('12345'), isNull);
      expect(normalizeRoomCode('1234567'), isNull);
      expect(normalizeRoomCode('abcd'), isNull);
      expect(normalizeRoomCode(''), isNull);
    });
  });

  group('normalizeRoomName', () {
    test('ينحّي المسافات الزايدة', () {
      expect(normalizeRoomName('  أحمد   بن علي  '), 'أحمد بن علي');
    });

    test('ينحّي محارف التحكّم', () {
      expect(normalizeRoomName('أح\u0000مد'), 'أحمد');
      expect(normalizeRoomName('أح\tمد'), 'أحمد');
    });

    test('فارغ يبقى فارغ', () {
      expect(normalizeRoomName('   '), '');
    });
  });

  group('QaadaInviteLink مع الأرقام العربية', () {
    test('رابط فيه كود عربي-هندي يترجم للكود اللاتيني', () {
      final uri = Uri.parse('qaada://join?code=٤٨٢١');
      expect(QaadaInviteLink.parse(uri), '4821');
    });

    test('رابط بكود 6 أرقام عادي يخدم', () {
      final uri = QaadaInviteLink.build('482913');
      expect(QaadaInviteLink.parse(uri), '482913');
    });

    test('رابط بكود 4 أرقام مازال يخدم (غرف قديمة)', () {
      final uri = QaadaInviteLink.build('4821');
      expect(QaadaInviteLink.parse(uri), '4821');
    });

    test('كود غالط يبقى مرفوض', () {
      expect(QaadaInviteLink.parse(Uri.parse('qaada://join?code=12')),
          isNull);
      expect(QaadaInviteLink.parse(Uri.parse('qaada://join?code=1234567')),
          isNull);
    });
  });
}
