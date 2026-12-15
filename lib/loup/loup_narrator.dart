import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show AssetManifest, rootBundle;

import 'loup_engine.dart';

/// مقاطع الراوي مشحونة في الـbundle؟
///
/// `assets/audio/loup/` فيه `README.txt` برك — ما فماش حتى مقطع. قبل، كل
/// نداء كان يحاول يشغّل ملف غايب ويطيّح في `debugPrint`: ما تسمع والو
/// شيء، وفي نفس الوقت 10+ نداءات تتسنّى 20 ثانية كل واحدة في الطابور.
/// توّا نسألو الـmanifest مرة وحدة، وكان المقاطع غايبة ما نحاولوش.
Future<bool> loupNarratorClipsAvailable() async {
  try {
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    return manifest
        .listAssets()
        .any((path) => path.startsWith('assets/audio/loup/') &&
            path.endsWith('.mp3'));
  } on Object {
    return false;
  }
}

/// نصوص راوي «ذيب في الحومة» والمقاطع الصوتية المولّدة ليها.
/// المقاطع في `assets/audio/loup/<id>.mp3` بصوت واحد مسترسل؛ نفس المقطع
/// يتقال للدور الحي والميت، وبالليل ما يتذكر حتى اسم لاعب.
/// كان المقطع ناقص، اللعبة تكمل بالنص على الشاشة من غير ما توقف.
const Map<String, String> loupNarratorLines = {
  'night_start': 'الحومة ترقد. الكل يغمّض عينيه ويحط راسو على ذراعو.',
  'first_night_no_kill':
      'الليلة الأولى بلا قتل. الذياب يتعرفو على بعضهم برك، والحومة ترقد في أمان.',
  'thief_wake':
      'اللي دورو الحرامي يفتح عينيه. هاذم الكارتين الزايدين، بدّل ولا كمّل بدورك.',
  'thief_sleep': 'اللي دورو الحرامي يرقد.',
  'cupid_wake': 'اللي دورو الخطّابة يفتح عينيه ويختار عاشقين.',
  'cupid_sleep': 'اللي دورو الخطّابة يرقد.',
  'lovers_wake': 'العشّاق يفتحو عيونهم ويتعرفو على بعضهم.',
  'lovers_sleep': 'العشّاق يرقدو.',
  'guard_wake': 'اللي دورو الغفير يفتح عينيه ويختار لاعب يحميه.',
  'guard_sleep': 'اللي دورو الغفير يرقد.',
  'wolves_wake': 'الذياب يفتحو عيونهم ويختارو ضحية.',
  'wolves_sleep': 'الذياب يرقدو.',
  'lone_wake': 'اللي دورو الذيب الوحداني يفتح عينيه ويختار، ولا يمرّر.',
  'lone_sleep': 'اللي دورو الذيب الوحداني يرقد.',
  'seer_wake': 'اللي دورو الشوّافة يفتح عينيه ويختار لاعب.',
  'seer_sleep': 'اللي دورو الشوّافة يرقد.',
  'witch_wake':
      'اللي دورها الحكيمة يفتح عينيه ويشوف الشاشة: ينقذ ولا يقتل ولا يمرّر.',
  'witch_sleep': 'اللي دورها الحكيمة يرقد.',
  'night_end': 'الليل عدّى. تفيّقو يا أهل الحومة.',
  'death_none': 'الليلة ما مات حد. الحومة نجت.',
  'death_one': 'الليلة الذياب أكلو واحد من الحومة.',
  'death_two': 'الليلة ماتو زوز من الحومة. الليل كان قاسي.',
  'death_many': 'الليلة ماتو برشا من الحومة. يا لطيف.',
  'hunter_shot': 'الصيّاد مات، أما آخر طلقة متاعو ما تضيعش.',
  'lover_grief': 'واحد من العشّاق مات من الحزن على حبيبو.',
  'discussion': 'وقت النقاش. اتّهمو، دافعو، وراقبو اللي يتخبّى.',
  'voting': 'وقت التصويت. على ثلاثة، كل واحد يشير بصبعو. واحد، اثنين، ثلاثة.',
  'elimination': 'الحومة قرّرت، وواحد بش يخرج منها.',
  'tie_sheep': 'تعادل في الأصوات، والكبش هو اللي يخرج.',
  'tie_revote': 'تعادل في الأصوات. نعاودو التصويت بين المتعادلين.',
  'tie_none': 'تعادل مرة أخرى. ما يخرج حد اليوم.',
  'win_village': 'الحومة ربحت! لقاو آخر ذيب، والليل رجع هادي.',
  'win_wolves': 'الذياب ربحو! الحومة ولّات ليهم.',
  'win_lovers': 'العشّاق ربحو! الحب غلب الذياب والحومة.',
  'win_lone': 'الذيب الوحداني ربح! بقى وحدو في الحومة.',
};

String loupWakeClip(NightStepKind kind) => switch (kind) {
      NightStepKind.thief => 'thief_wake',
      NightStepKind.cupid => 'cupid_wake',
      NightStepKind.loversMeet => 'lovers_wake',
      NightStepKind.guard => 'guard_wake',
      NightStepKind.wolves => 'wolves_wake',
      NightStepKind.loneWolf => 'lone_wake',
      NightStepKind.seer => 'seer_wake',
      NightStepKind.witch => 'witch_wake',
    };

String loupSleepClip(NightStepKind kind) => switch (kind) {
      NightStepKind.thief => 'thief_sleep',
      NightStepKind.cupid => 'cupid_sleep',
      NightStepKind.loversMeet => 'lovers_sleep',
      NightStepKind.guard => 'guard_sleep',
      NightStepKind.wolves => 'wolves_sleep',
      NightStepKind.loneWolf => 'lone_sleep',
      NightStepKind.seer => 'seer_sleep',
      NightStepKind.witch => 'witch_sleep',
    };

String loupWinClip(WinKind win) => switch (win) {
      WinKind.village => 'win_village',
      WinKind.wolves => 'win_wolves',
      WinKind.lovers => 'win_lovers',
      WinKind.loneWolf => 'win_lone',
    };

String loupDeathClip(int deaths) => switch (deaths) {
      0 => 'death_none',
      1 => 'death_one',
      2 => 'death_two',
      _ => 'death_many',
    };

/// مشغّل مقاطع الراوي بقائمة انتظار: مقطع بعد مقطع من غير تداخل.
class LoupNarrator {
  /// يتخلق غير وقت أول مقطع، باش الشاشات اللي ما تسمعش ما تحمّلش المشغّل.
  AudioPlayer? _player;
  Future<void> _queue = Future.value();
  bool _disposed = false;

  /// حالة وجود المقاطع في الـbundle (null = مازال ما سألناش).
  bool? _clipsAvailable;

  /// كم مقطع فشل: بعد أول فشل ما نعاودوش نحاولو في الجلسة هذي.
  int _failures = 0;

  Future<bool> _hasClips() async =>
      _clipsAvailable ??= await loupNarratorClipsAvailable();

  void play(String clipId) {
    if (_disposed || _failures > 0) return;
    if (!loupNarratorLines.containsKey(clipId)) return;
    _queue = _queue.then((_) async {
      if (_disposed || _failures > 0) return;
      if (!await _hasClips()) return;
      try {
        final player = _player ??= AudioPlayer();
        await player.play(AssetSource('audio/loup/$clipId.mp3'));
        await player.onPlayerComplete.first
            .timeout(const Duration(seconds: 20), onTimeout: () {});
      } on Exception catch (error) {
        // مقطع ناقص ولا صوت مسكّر: النص على الشاشة يكفي.
        _failures++;
        debugPrint('Loup narrator clip $clipId unavailable: $error');
      }
    });
  }

  Future<void> dispose() async {
    _disposed = true;
    await _player?.dispose();
    _player = null;
  }
}
