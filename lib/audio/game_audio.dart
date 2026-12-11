import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import '../settings_controller.dart';

enum GameCue { tick, success, skip, turnEnd, win }

extension on GameCue {
  String get assetName => switch (this) {
        GameCue.tick => 'tick',
        GameCue.success => 'success',
        GameCue.skip => 'skip',
        GameCue.turnEnd => 'turn_end',
        GameCue.win => 'win',
      };
}

class GameAudio {
  final AudioPlayer _player = AudioPlayer();
  bool _disposed = false;

  void play(GameCue cue) {
    if (_disposed || !SettingsController.instance.soundOn) return;
    unawaited(_play(cue));
  }

  Future<void> _play(GameCue cue) async {
    try {
      await _player.play(AssetSource('audio/${cue.assetName}.wav'));
    } on Exception catch (error) {
      debugPrint('Unable to play ${cue.assetName} cue: $error');
    }
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    await _player.dispose();
  }
}
