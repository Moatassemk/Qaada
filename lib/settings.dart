import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// إعدادات التطبيق: الصوت، الاهتزاز، والشرح الأوّلي.
class AppSettings extends ChangeNotifier {
  AppSettings._();

  static final AppSettings instance = AppSettings._();

  static const _hapticsKey = 'haptics_on';
  static const _soundKey = 'sound_on';
  static const _onboardedKey = 'onboarded_v1';

  SharedPreferences? _prefs;

  bool haptics = true;
  bool sound = true;
  bool onboarded = false;

  /// Never throws: corrupt/legacy values (wrong type from an old schema)
  /// fall back to defaults per key and are cleared, so a bad preference
  /// can never crash-loop the app before runApp.
  Future<void> load() async {
    try {
      _prefs = await SharedPreferences.getInstance();
    } on Object {
      _prefs = null;
      return;
    }
    haptics = _readBool(_hapticsKey, true);
    sound = _readBool(_soundKey, true);
    onboarded = _readBool(_onboardedKey, false);
  }

  bool _readBool(String key, bool fallback) {
    try {
      return _prefs?.getBool(key) ?? fallback;
    } on Object {
      // Wrong stored type: drop the corrupt value, keep the default.
      _prefs?.remove(key).ignore();
      return fallback;
    }
  }

  Future<void> setHaptics(bool value) async {
    haptics = value;
    notifyListeners();
    await _saveBool(_hapticsKey, value);
  }

  Future<void> setSound(bool value) async {
    sound = value;
    notifyListeners();
    await _saveBool(_soundKey, value);
  }

  /// Best-effort persistence: a storage failure must not break the toggle
  /// the user just tapped; the in-memory value already applied.
  Future<void> _saveBool(String key, bool value) async {
    try {
      _prefs ??= await SharedPreferences.getInstance();
      await _prefs?.setBool(key, value);
    } on Object {
      // يبقى الاختيار يخدم في الجلسة هذي حتى بلا تخزين.
    }
  }

  Future<void> markOnboarded() async {
    onboarded = true;
    notifyListeners();
    await _saveBool(_onboardedKey, true);
  }

  Future<void> resetOnboarding() async {
    onboarded = false;
    notifyListeners();
    await _saveBool(_onboardedKey, false);
  }
}
