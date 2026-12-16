import 'package:flutter_test/flutter_test.dart';
import 'package:qaada/reporting/crash_log.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    CrashLog.resetForTests();
  });

  test('يسجّل خطأ ويصدّرو بلا بيانات حسّاسة', () async {
    await CrashLog.load();
    await CrashLog.record(
      StateError('something broke'),
      StackTrace.current,
      context: 'flutter',
    );
    expect(CrashLog.count, 1);
    final text = CrashLog.exportText();
    expect(text, contains('something broke'));
    expect(text, contains('flutter'));
    expect(text, contains('سجل أخطاء قعدة'));
  });

  test('يحتفظ بآخر 10 أخطاء برك', () async {
    await CrashLog.load();
    for (var i = 0; i < 13; i++) {
      await CrashLog.record('error $i', null, context: 'test');
    }
    expect(CrashLog.count, CrashLog.maxEntries);
    final text = CrashLog.exportText();
    expect(text, contains('error 12'));
    expect(text, isNot(contains('error 0')));
  });

  test('يقصّ الرسالة والـstack الطوال', () async {
    await CrashLog.load();
    await CrashLog.record(
      'x' * 5000,
      StackTrace.fromString('y' * 5000),
      context: 'test',
    );
    expect(CrashLog.entries.single.message.length, lessThanOrEqualTo(801));
    expect(CrashLog.entries.single.stack.length, lessThanOrEqualTo(3001));
  });

  test('المسح يفرّغ السجل', () async {
    await CrashLog.load();
    await CrashLog.record('boom', null, context: 'test');
    await CrashLog.clear();
    expect(CrashLog.count, 0);
    expect(CrashLog.exportText(), 'سجل الأخطاء فارغ.');
  });
}
