import 'package:flutter/services.dart';

import '../settings_controller.dart';

/// اهتزاز يحترم إعدادات اللاعب.
void playHaptic(Future<void> Function() feedback) {
  if (!SettingsController.instance.hapticsOn) return;
  feedback().catchError((Object _) {});
}

/// نقرات النظام، بلا ملفات صوت. تحترم إعدادات اللاعب.
void playClick() {
  if (!SettingsController.instance.soundOn) return;
  SystemSound.play(SystemSoundType.click).catchError((Object _) {});
}
