import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// إعدادات التطبيق: الصوت، الاهتزاز، والشرح الأوّلي.
class AppSettings extends ChangeNotifier {
  AppSettings._();

  static final AppSettings instance = AppSettings._();

  static const _hapticsKey = 'haptics_on';
  static const _soundKey = 'sound_on';
  static const _onboardedKey = 'onboarded_v1';
  static const _turnSecondsKey = 'default_turn_seconds_v1';
  static const _teamCountKey = 'default_team_count_v1';

  SharedPreferences? _prefs;

  bool haptics = true;
  bool sound = true;
  bool onboarded = false;
  int defaultTurnSeconds = 60;
  int defaultTeamCount = 2;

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
    defaultTurnSeconds = _readInt(_turnSecondsKey, 60, 30, 600);
    defaultTeamCount = _readInt(_teamCountKey, 2, 2, 4);
  }

  int _readInt(String key, int fallback, int min, int max) {
    try {
      final value = _prefs?.getInt(key);
      if (value == null) return fallback;
      return value.clamp(min, max);
    } on Object {
      // Wrong stored type: drop the corrupt value, keep the default.
      _prefs?.remove(key).ignore();
      return fallback;
    }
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

  Future<void> setDefaultTurnSeconds(int value) async {
    defaultTurnSeconds = value.clamp(30, 600);
    notifyListeners();
    await _saveInt(_turnSecondsKey, defaultTurnSeconds);
  }

  Future<void> setDefaultTeamCount(int value) async {
    defaultTeamCount = value.clamp(2, 4);
    notifyListeners();
    await _saveInt(_teamCountKey, defaultTeamCount);
  }

  Future<void> _saveInt(String key, int value) async {
    try {
      _prefs ??= await SharedPreferences.getInstance();
      await _prefs?.setInt(key, value);
    } on Object {
      // يبقى الاختيار يخدم في الجلسة هذي حتى بلا تخزين.
    }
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
