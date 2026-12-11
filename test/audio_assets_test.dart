import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const files = [
    'tick.wav',
    'success.wav',
    'skip.wav',
    'turn_end.wav',
    'win.wav',
  ];

  test('each synthesized cue is smaller than 30 KB', () async {
    for (final file in files) {
      final asset = await rootBundle.load('assets/audio/$file');
      expect(asset.lengthInBytes, lessThan(30000), reason: file);
    }
  });
}
