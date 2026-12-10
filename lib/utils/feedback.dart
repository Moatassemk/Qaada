import 'package:flutter/services.dart';

import '../settings.dart';

/// اهتزاز يحترم إعدادات اللاعب.
void playHaptic(Future<void> Function() feedback) {
  if (!AppSettings.instance.haptics) return;
  feedback().catchError((Object _) {});
}

/// نقرات النظام، بلا ملفات صوت. تحترم إعدادات اللاعب.
void playClick() {
  if (!AppSettings.instance.sound) return;
  SystemSound.play(SystemSoundType.click).catchError((Object _) {});
}
