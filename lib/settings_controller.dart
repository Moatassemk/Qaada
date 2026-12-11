import 'package:flutter/foundation.dart';

import 'settings.dart';

class SettingsController extends ChangeNotifier {
  SettingsController._();

  static final SettingsController instance = SettingsController._();

  bool soundOn = true;
  bool hapticsOn = true;

  void loadFromAppSettings() {
    soundOn = AppSettings.instance.sound;
    hapticsOn = AppSettings.instance.haptics;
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
