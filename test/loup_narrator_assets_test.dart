import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:qaada/loup/loup_narrator.dart';

// ملاحظة: `AssetManifest` في flutter_test ما يشوفش assets/audio/loup
// (الـmanifest في الـtest يخصّ assets الأساسية برك)، فنختبرو الملفات
// مباشرة. الـmanifest يتحقّق منو `flutter build`/`flutter run`.

void main() {
  test('كل سطر راوي عندو مقطع mp3 في assets/audio/loup', () {
    final dir = Directory('assets/audio/loup');
    final files = dir
        .listSync()
        .whereType<File>()
        .where((file) => file.path.endsWith('.mp3'))
        .map((file) => file.uri.pathSegments.last.replaceAll('.mp3', ''))
        .toSet();
    final keys = loupNarratorLines.keys.toSet();
    expect(
      keys.difference(files),
      isEmpty,
      reason: 'مقاطع ناقصة للأسطر',
    );
    expect(
      files.difference(keys),
      isEmpty,
      reason: 'مقاطع بلا سطر في loupNarratorLines',
    );
  });

  test('كل مقطع صالح: رأس MP3 صحيح وحجم معقول', () {
    final dir = Directory('assets/audio/loup');
    final clips = dir
        .listSync()
        .whereType<File>()
        .where((file) => file.path.endsWith('.mp3'))
        .toList();
    expect(clips, isNotEmpty);
    for (final clip in clips) {
      final bytes = clip.readAsBytesSync();
      expect(bytes.length, greaterThan(4000), reason: clip.path);
      expect(bytes.length, lessThan(200000), reason: clip.path);
      final head = String.fromCharCodes(bytes.take(3));
      final id3 = head == 'ID3';
      final sync = bytes[0] == 0xFF && (bytes[1] & 0xE0) == 0xE0;
      expect(
        id3 || sync,
        isTrue,
        reason: '${clip.path} ما يبدأش برأس MP3',
      );
    }
  });
}
