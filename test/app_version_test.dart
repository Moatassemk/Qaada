import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:qaada/reporting/card_report.dart' show qaadaAppVersion;

void main() {
  test('نسخة التطبيق في الكود تطابق pubspec', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final match =
        RegExp(r'^version:\s*(\S+)', multiLine: true).firstMatch(pubspec);
    expect(match, isNotNull, reason: 'pubspec.yaml لازم فيه version:');
    expect(
      qaadaAppVersion,
      match!.group(1),
      reason: 'بدّلت النسخة في pubspec؟ بدّلها في qaadaAppVersion زادة',
    );
  });
}
