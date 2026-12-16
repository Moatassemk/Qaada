import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'card_report.dart' show qaadaAppVersion;

/// سجل أخطاء محلّي بسيط: يشدّ آخر الأخطاء (Flutter + async + platform)
/// في ذاكرة التليفون برك، باش اللاعب ينجّم يشاركهم كي يطلب مساعدة.
///
/// ما فماش SDK خارجي ولا إرسال تلقائي: نفس فلسفة التطبيق (بلا تتبّع).
/// كان حبيت Crashlytics ولا Sentry من بعد، `record` هو نقطة الوصل.
class CrashEntry {
  const CrashEntry({
    required this.at,
    required this.context,
    required this.message,
    required this.stack,
  });

  final DateTime at;
  final String context;
  final String message;
  final String stack;

  Map<String, Object?> toJson() => {
        'at': at.toUtc().toIso8601String(),
        'context': context,
        'message': message,
        'stack': stack,
      };

  static CrashEntry? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final at = DateTime.tryParse('${raw['at'] ?? ''}');
    if (at == null) return null;
    return CrashEntry(
      at: at,
      context: '${raw['context'] ?? ''}',
      message: '${raw['message'] ?? ''}',
      stack: '${raw['stack'] ?? ''}',
    );
  }
}

class CrashLog {
  CrashLog._();

  static const String _prefsKey = 'qaada_crash_log_v1';
  static const int maxEntries = 10;
  static const int _maxMessageChars = 800;
  static const int _maxStackChars = 3000;

  static final List<CrashEntry> _entries = [];
  static SharedPreferences? _prefs;
  static bool _installed = false;

  static List<CrashEntry> get entries => List.unmodifiable(_entries);
  static int get count => _entries.length;

  /// للاختبارات: يرجع الحالة الأولية بلا ما يمسّ معالجات Flutter.
  @visibleForTesting
  static void resetForTests() {
    _entries.clear();
    _prefs = null;
    _installed = false;
  }

  /// يقرا السجل من التخزين (آخر جلسات).
  static Future<void> load() async {
    try {
      _prefs = await SharedPreferences.getInstance();
      final raw = _prefs?.getString(_prefsKey);
      if (raw == null || raw.isEmpty) return;
      final decoded = jsonDecode(raw);
      if (decoded is! List) return;
      _entries
        ..clear()
        ..addAll(decoded.map(CrashEntry.fromJson).whereType<CrashEntry>());
      if (_entries.length > maxEntries) {
        _entries.removeRange(0, _entries.length - maxEntries);
      }
    } on Object {
      // سجل فاسد ما يمنعش فتح التطبيق.
    }
  }

  /// يسجّل خطأ. ما يرميش أبداً — كان فشل التسجيل ما يزيدش يكسّر.
  static Future<void> record(
    Object error,
    StackTrace? stack, {
    String context = '',
  }) async {
    try {
      final entry = CrashEntry(
        at: DateTime.now(),
        context: context,
        message: _clip('$error', _maxMessageChars),
        stack: _clip('${stack ?? ''}', _maxStackChars),
      );
      _entries.add(entry);
      if (_entries.length > maxEntries) {
        _entries.removeRange(0, _entries.length - maxEntries);
      }
      final prefs = _prefs ??= await SharedPreferences.getInstance();
      await prefs.setString(
        _prefsKey,
        jsonEncode(_entries.map((entry) => entry.toJson()).toList()),
      );
    } on Object {
      // بلا تسجيل: ما نكسّروش معالجة الخطأ الأصلية.
    }
  }

  static Future<void> clear() async {
    _entries.clear();
    try {
      final prefs = _prefs ??= await SharedPreferences.getInstance();
      await prefs.remove(_prefsKey);
    } on Object {
      // بلا تخزين: الذاكرة تمسحت برك.
    }
  }

  /// يثبّت المعالجات العامة: Flutter، platform (async/isolate)، وzone.
  /// ما يتنادى كان من `main` — الاختبارات ما تحبّش تلوّث المعالجات.
  static void install() {
    if (_installed) return;
    _installed = true;
    final previous = FlutterError.onError;
    FlutterError.onError = (details) {
      unawaited(
        record(
          details.exception,
          details.stack,
          context: 'flutter',
        ),
      );
      previous?.call(details);
    };
    PlatformDispatcher.instance.onError = (error, stack) {
      unawaited(record(error, stack, context: 'platform'));
      return true;
    };
  }

  /// نصّ كامل للمشاركة/النسخ (بلا أي بيانات شخصية).
  static String exportText() {
    if (_entries.isEmpty) return 'سجل الأخطاء فارغ.';
    final buffer = StringBuffer()
      ..writeln('سجل أخطاء قعدة — $qaadaAppVersion')
      ..writeln('عدد الأخطاء: ${_entries.length}')
      ..writeln();
    for (final entry in _entries.reversed) {
      buffer
        ..writeln('--- ${entry.at.toUtc().toIso8601String()} '
            '(${entry.context}) ---')
        ..writeln(entry.message);
      if (entry.stack.isNotEmpty) {
        buffer
          ..writeln(entry.stack)
          ..writeln();
      }
    }
    return buffer.toString();
  }

  static String _clip(String value, int max) =>
      value.length <= max ? value : '${value.substring(0, max)}…';
}
