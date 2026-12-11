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

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    haptics = _prefs!.getBool(_hapticsKey) ?? true;
    sound = _prefs!.getBool(_soundKey) ?? true;
    onboarded = _prefs!.getBool(_onboardedKey) ?? false;
  }

  Future<void> setHaptics(bool value) async {
    final prefs = _prefs;
    if (prefs == null) {
      throw StateError('AppSettings.load must complete before saving settings');
    }
    if (!await prefs.setBool(_hapticsKey, value)) {
      throw Exception('SharedPreferences did not save haptics setting');
    }
    haptics = value;
    notifyListeners();
  }

  Future<void> setSound(bool value) async {
    final prefs = _prefs;
    if (prefs == null) {
      throw StateError('AppSettings.load must complete before saving settings');
    }
    if (!await prefs.setBool(_soundKey, value)) {
      throw Exception('SharedPreferences did not save sound setting');
    }
    sound = value;
    notifyListeners();
  }

  Future<void> markOnboarded() async {
    onboarded = true;
    notifyListeners();
    await _prefs?.setBool(_onboardedKey, true);
  }

  Future<void> resetOnboarding() async {
    onboarded = false;
    notifyListeners();
    await _prefs?.setBool(_onboardedKey, false);
  }
}
