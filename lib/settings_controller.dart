import 'package:flutter/foundation.dart';

import 'settings.dart';

class SettingsController extends ChangeNotifier {
  SettingsController._();

  static final SettingsController instance = SettingsController._();

  bool soundOn = true;
  bool hapticsOn = true;
  int turnSeconds = 60;
  int teamCount = 2;

  void loadFromAppSettings() {
    soundOn = AppSettings.instance.sound;
    hapticsOn = AppSettings.instance.haptics;
    turnSeconds = AppSettings.instance.defaultTurnSeconds;
    teamCount = AppSettings.instance.defaultTeamCount;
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

  Future<void> setTurnSeconds(int value) async {
    final next = value.clamp(30, 600);
    if (turnSeconds == next) return;
    await AppSettings.instance.setDefaultTurnSeconds(next);
    turnSeconds = next;
    notifyListeners();
  }

  Future<void> setTeamCount(int value) async {
    final next = value.clamp(2, 4);
    if (teamCount == next) return;
    await AppSettings.instance.setDefaultTeamCount(next);
    teamCount = next;
    notifyListeners();
  }
}
