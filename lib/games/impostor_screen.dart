import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/party_content.dart';
import '../theme.dart';
import 'game_ui.dart';
import '../utils/feedback.dart';
import '../widgets/confetti_burst.dart';
import '../widgets/fun_motion.dart';

final Random _random = Random();

/// برّا السالفة: الكل ياخذ نفس الكلمة، وواحد برك ياخذ «برّا السالفة».
class ImpostorScreen extends StatefulWidget {
  const ImpostorScreen({super.key});

  @override
  State<ImpostorScreen> createState() => _ImpostorScreenState();
}

class _ImpostorScreenState extends State<ImpostorScreen> {
  int _players = 4;
  bool _started = false;
  bool _discuss = false;
  bool _result = false;
  bool _revealed = false;
  int _current = 0;
  int _impostor = 0;
  String _word = '';
  int _left = 60;
  Timer? _timer;
  int _revealSerial = 0;

  String _name(int index) => 'لاعب ${index + 1}';

  void _start() {
    setState(() {
      _started = true;
      _discuss = false;
      _result = false;
      _revealed = false;
      _current = 0;
      _impostor = _random.nextInt(_players);
      _word = impostorWords[_random.nextInt(impostorWords.length)];
    });
  }

  void _reveal() {
    setState(() {
      _revealed = true;
      _revealSerial++;
    });
    playHaptic(HapticFeedback.mediumImpact);
  }

  void _nextPlayer() {
    if (_current + 1 >= _players) {
      _startDiscussion();
      return;
    }
    setState(() {
      _current++;
      _revealed = false;
    });
  }

  void _startDiscussion() {
    setState(() {
      _discuss = true;
      _revealed = false;
      _left = 60;
    });
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_left <= 1) {
        timer.cancel();
        setState(() => _left = 0);
        playHaptic(HapticFeedback.heavyImpact);
      } else {
        setState(() => _left--);
      }
    });
  }

  void _showResult() {
    _timer?.cancel();
    setState(() {
      _discuss = false;
      _result = true;
    });
  }

  void _again() {
    _timer?.cancel();
    setState(() {
      _discuss = false;
      _result = false;
      _started = false;
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_started) {
      return GamePage(
        title: 'برّا السالفة',
        companionMood: QaadaChechiaCompanionMood.shh,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Spacer(),
            const QaadaChechiaCompanion(
              size: 112,
              mood: QaadaChechiaCompanionMood.shh,
              phrases: ['ششش… الغريب بيناتنا!', 'ما تقولهاش!'],
              showPhrase: true,
            ),
            const QaadaPulse(
              maxScale: 1.1,
              child: Icon(Icons.visibility_off_rounded,
                  size: AppIconSize.xl, color: AppColors.accentGold),
            ),
            const SizedBox(height: AppSpace.md),
            const Text(
              'برّا السالفة',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 34,
                fontWeight: FontWeight.w900,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 12),
            const GameHint(
              'كل اللاعبين ياخذو نفس الكلمة، إلّا واحد ياخذ «برّا السالفة». '
              'عدّيو التليفون، كل واحد يشوف كلمتو بسرّية، وبعدها ناقشو وحاولو تلقاو الغريب.',
            ),
            const SizedBox(height: 24),
            const Text(
              'قدّاش لاعب؟',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              children: [
                for (var n = 3; n <= 8; n++)
                  QaadaSelectionPop(
                    selected: _players == n,
                    child: ChoiceChip(
                      label: Text('$n'),
                      selected: _players == n,
                      onSelected: (_) => setState(() => _players = n),
                    ),
                  ),
              ],
            ),
            const Spacer(),
            BigButton(
              label: 'ابدا',
              onPressed: _start,
              icon: Icons.play_arrow_rounded,
            ),
          ],
        ),
      );
    }

    if (_result) {
      return GamePage(
        title: 'برّا السالفة',
        companionMood: QaadaChechiaCompanionMood.celebrate,
        child: Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Spacer(),
                const QaadaChechiaCompanion(
                  size: 104,
                  mood: QaadaChechiaCompanionMood.celebrate,
                  phrases: ['انكشف الغريب!', 'برافو!'],
                  showPhrase: true,
                ),
                const Text(
                  'الكلمة كانت',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _word,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 40,
                    fontWeight: FontWeight.w900,
                    color: AppColors.blue,
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'برّا السالفة كان ${_name(_impostor)}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    color: AppColors.red,
                  ),
                ),
                const Spacer(),
                BigButton(
                  label: 'دور جديد',
                  onPressed: _start,
                  icon: Icons.refresh_rounded,
                ),
                const SizedBox(height: 10),
                QaadaPressable(
                  haptic: true,
                  child: OutlinedButton(
                    onPressed: _again,
                    child: const Text('بدّل عدد اللاعبين'),
                  ),
                ),
              ],
            ),
            const Positioned.fill(
              child: IgnorePointer(
                child: ConfettiBurst(trigger: true, particleCount: 40),
              ),
            ),
          ],
        ),
      );
    }

    if (_discuss) {
      return GamePage(
        title: 'برّا السالفة',
        companionMood: _left <= 10
            ? QaadaChechiaCompanionMood.worried
            : QaadaChechiaCompanionMood.thinking,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Spacer(),
            const QaadaPulse(
              maxScale: 1.08,
              child: Icon(Icons.forum_rounded, size: 64, color: AppColors.blue),
            ),
            const SizedBox(height: 12),
            const Text(
              'ناقشو وسمّعو!',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.w900,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 8),
            const GameHint(
              'كل واحد يوصف الكلمة بجملة قصيرة. الغريب يحاول يخبّي روحو.',
            ),
            const SizedBox(height: 24),
            QaadaPulse(
              active: _left <= 10,
              maxScale: 1.07,
              child: QaadaPhaseSwitcher(
                duration: AppMotion.fast,
                slide: const Offset(0, 8),
                child: Text(
                  '$_left',
                  key: ValueKey<int>(_left),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 64,
                    fontWeight: FontWeight.w900,
                    color: _left <= 10 ? AppColors.red : AppColors.blue,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            QaadaAnimatedProgress(
              value: _left / 60,
              urgent: _left <= 10,
              color: _left <= 10 ? AppColors.red : AppColors.blue,
            ),
            const Spacer(),
            BigButton(
              label: 'اكشفو الغريب',
              onPressed: _showResult,
              color: AppColors.red,
            ),
          ],
        ),
      );
    }

    return GamePage(
      title: 'برّا السالفة',
      companionMood: _revealed
          ? QaadaChechiaCompanionMood.cheer
          : QaadaChechiaCompanionMood.shh,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Spacer(),
          Text(
            'عدّي التليفون لـ',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 6),
          QaadaTurnBanner(
            text: 'عدّي التليفون لـ ${_name(_current)}',
            icon: Icons.phone_android_rounded,
            color: AppColors.blue,
          ),
          const SizedBox(height: 8),
          QaadaPhaseSwitcher(
            duration: AppMotion.phase,
            slide: const Offset(0, 12),
            child: Text(
              _name(_current),
              key: ValueKey<int>(_current),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 40,
                fontWeight: FontWeight.w900,
                color: AppColors.blue,
              ),
            ),
          ),
          const SizedBox(height: 24),
          Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              QaadaPhaseSwitcher(
                duration: AppMotion.cardSwap,
                slide: const Offset(0, 20),
                child: PaperCard(
                  key: ValueKey<bool>(_revealed),
                  animateEntrance: false,
                  borderColor: _revealed ? AppColors.gold : AppColors.blue,
                  child: SizedBox(
                    height: 220,
                    child: Center(
                      child: _revealed
                          ? Text(
                              _current == _impostor ? 'برّا السالفة!' : _word,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: _current == _impostor ? 36 : 40,
                                fontWeight: FontWeight.w900,
                                color: _current == _impostor
                                    ? AppColors.red
                                    : AppColors.ink,
                              ),
                            )
                          : const Text(
                              'ما تخليش حدّ يشوف\nاضغط وقت تكون وحدك',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                                height: 1.4,
                                color: AppColors.onSurfaceMuted,
                              ),
                            ),
                    ),
                  ),
                ),
              ),
              Positioned(
                top: -30,
                child: QaadaSparkleBurst(trigger: _revealSerial),
              ),
            ],
          ),
          const Spacer(),
          if (!_revealed)
            BigButton(
              label: 'ورّيني الكلمة',
              onPressed: _reveal,
              icon: Icons.visibility_rounded,
            )
          else
            BigButton(
              label:
                  _current + 1 >= _players ? 'خبّي وابدا النقاش' : 'خبّي وعدّي',
              onPressed: _nextPlayer,
              color: AppColors.green,
              icon: Icons.check_rounded,
            ),
          const SizedBox(height: 8),
          QaadaAnimatedProgress(
            value: (_current + 1) / _players,
            color: AppColors.blue,
          ),
          const SizedBox(height: 6),
          Text(
            '${_current + 1} / $_players',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              color: AppColors.onSurfaceMuted,
            ),
          ),
        ],
      ),
    );
  }
}
