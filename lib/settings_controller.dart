import 'package:flutter/foundation.dart';

import 'settings.dart';

class SettingsController extends ChangeNotifier {
  SettingsController._();

  static final SettingsController instance = SettingsController._();

  bool soundOn = true;
  bool hapticsOn = true;
  int turnSeconds = 60;
  int teamCount = 2;
  int targetScore = 15;

  void loadFromAppSettings() {
    soundOn = AppSettings.instance.sound;
    hapticsOn = AppSettings.instance.haptics;
    turnSeconds = AppSettings.instance.defaultTurnSeconds;
    teamCount = AppSettings.instance.defaultTeamCount;
    targetScore = AppSettings.instance.defaultTargetScore;
  }

  Future<void> setTurnSeconds(int value) async {
    if (turnSeconds == value) return;
    await AppSettings.instance.setDefaultTurnSeconds(value);
    turnSeconds = value;
    notifyListeners();
  }

  Future<void> setTeamCount(int value) async {
    if (teamCount == value) return;
    await AppSettings.instance.setDefaultTeamCount(value);
    teamCount = value;
    notifyListeners();
  }

  Future<void> setTargetScore(int value) async {
    if (targetScore == value) return;
    await AppSettings.instance.setDefaultTargetScore(value);
    targetScore = value;
    notifyListeners();
  }

  Future<void> setSoundOn(bool value) async {
    if (soundOn == value) return;
    await AppSettings.instance.setSound(value);
    soundOn = value;
    notifyListeners();
  }

  Future<void> setHapticsOn(bool value) async {
    if (hapticsOn == value) return;
    await AppSettings.instance.setHaptics(value);
    hapticsOn = value;
    notifyListeners();
  }
}
