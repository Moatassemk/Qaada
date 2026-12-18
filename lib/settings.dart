import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// إعدادات التطبيق: الصوت، الاهتزاز، والشرح الأوّلي.
class AppSettings extends ChangeNotifier {
  AppSettings._();

  static final AppSettings instance = AppSettings._();

  static const _hapticsKey = 'haptics_on';
  static const _soundKey = 'sound_on';
  static const _onboardedKey = 'onboarded_v1';
  static const _turnSecondsKey = 'game_turn_seconds';
  static const _teamCountKey = 'game_team_count';
  static const _targetScoreKey = 'game_target_score';

  /// الخيارات المسموحة لإعدادات اللعب الافتراضية.
  static const List<int> turnSecondsOptions = [45, 60, 90];
  static const List<int> teamCountOptions = [2, 3, 4];
  static const List<int> targetScoreOptions = [10, 15, 20];

  SharedPreferences? _prefs;

  bool haptics = true;
  bool sound = true;
  bool onboarded = false;
  int defaultTurnSeconds = 60;
  int defaultTeamCount = 2;
  int defaultTargetScore = 15;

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
    defaultTurnSeconds = _readChoice(
      _turnSecondsKey,
      turnSecondsOptions,
      60,
    );
    defaultTeamCount = _readChoice(_teamCountKey, teamCountOptions, 2);
    defaultTargetScore = _readChoice(_targetScoreKey, targetScoreOptions, 15);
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

  int _readChoice(String key, List<int> allowed, int fallback) {
    try {
      final value = _prefs?.getInt(key);
      if (value != null && allowed.contains(value)) return value;
      if (value != null) _prefs?.remove(key).ignore();
      return fallback;
    } on Object {
      // Wrong stored type (e.g. a string from an old schema): drop and reset.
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
    if (!turnSecondsOptions.contains(value) || defaultTurnSeconds == value) {
      return;
    }
    defaultTurnSeconds = value;
    notifyListeners();
    await _saveInt(_turnSecondsKey, value);
  }

  Future<void> setDefaultTeamCount(int value) async {
    if (!teamCountOptions.contains(value) || defaultTeamCount == value) return;
    defaultTeamCount = value;
    notifyListeners();
    await _saveInt(_teamCountKey, value);
  }

  Future<void> setDefaultTargetScore(int value) async {
    if (!targetScoreOptions.contains(value) || defaultTargetScore == value) {
      return;
    }
    defaultTargetScore = value;
    notifyListeners();
    await _saveInt(_targetScoreKey, value);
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

  Future<void> _saveInt(String key, int value) async {
    try {
      _prefs ??= await SharedPreferences.getInstance();
      await _prefs?.setInt(key, value);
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
