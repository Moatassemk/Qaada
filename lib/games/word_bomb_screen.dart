import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/game_stats.dart';
import '../data/party_content.dart';
import '../theme.dart';
import 'game_ui.dart';
import '../utils/feedback.dart';
import '../widgets/fun_motion.dart';
import '../reporting/card_report.dart';
import '../widgets/report_card_button.dart';

final Random _random = Random();

/// بومبة الكلمة: مقطع، والتليفون يدور، والقنبلة تتفجّر في وقت عشوائي.
class WordBombScreen extends StatefulWidget {
  const WordBombScreen({super.key});

  @override
  State<WordBombScreen> createState() => _WordBombScreenState();
}

class _WordBombScreenState extends State<WordBombScreen> {
  int _players = 4;
  bool _started = false;
  bool _exploded = false;
  String _syllable = '';
  int _current = 0;
  int _round = 1;
  int _passSerial = 0;
  int _explosionSerial = 0;
  Timer? _timer;
  DateTime? _deadline;
  Duration _remaining = Duration.zero;
  bool _challenge = false;
  bool _challengeUsed = false;

  String _name(int index) => 'لاعب ${index + 1}';

  void _start() {
    _timer?.cancel();
    setState(() {
      _started = true;
      _exploded = false;
      _current = 0;
      _syllable = bombSyllables[_random.nextInt(bombSyllables.length)];
    });
    final fuse = Duration(seconds: 20 + _random.nextInt(41));
    _challenge = false;
    _challengeUsed = false;
    _deadline = DateTime.now().add(fuse);
    _timer = Timer(fuse, _explode);
  }

  void _explode() {
    if (!mounted) return;
    setState(() {
      _exploded = true;
      _explosionSerial++;
    });
    playHaptic(HapticFeedback.heavyImpact);
    for (var i = 0; i < 3; i++) {
      Future<void>.delayed(
        Duration(milliseconds: 180 * i),
        () => playClick(),
      );
    }
    unawaited(GameStats.recordResult('بومبة الكلمة', _round, won: false));
  }

  void _openChallenge() {
    if (_exploded || _challenge || _challengeUsed) return;
    _challengeUsed = true;
    _timer?.cancel();
    final deadline = _deadline;
    _remaining = deadline == null
        ? const Duration(seconds: 5)
        : deadline.difference(DateTime.now());
    if (_remaining.isNegative) _remaining = Duration.zero;
    setState(() => _challenge = true);
  }

  void _resolveChallenge(bool valid) {
    setState(() => _challenge = false);
    if (!valid) {
      _explode();
      return;
    }
    _deadline = DateTime.now().add(_remaining);
    _timer = Timer(_remaining, _explode);
    _pass();
  }

  /// يوقّف فتيل القنبلة وقت ورقة البلاغ محلولة، من غير ما يتحسب تحدّي.
  void _pauseBomb() {
    if (_exploded || _challenge) return;
    _timer?.cancel();
    final deadline = _deadline;
    _remaining = deadline == null
        ? const Duration(seconds: 5)
        : deadline.difference(DateTime.now());
    if (_remaining.isNegative) _remaining = Duration.zero;
  }

  void _resumeBomb() {
    if (_exploded || _challenge || !_started) return;
    _deadline = DateTime.now().add(_remaining);
    _timer?.cancel();
    _timer = Timer(_remaining, _explode);
  }

  void _pass() {
    if (_exploded) return;
    playHaptic(HapticFeedback.lightImpact);
    setState(() {
      _passSerial++;
      _current = (_current + 1) % _players;
    });
  }

  void _newRound() {
    _round++;
    _start();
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
        title: 'بومبة الكلمة',
        companionMood: QaadaChechiaCompanionMood.worried,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Spacer(),
            const QaadaChechiaCompanion(
              size: 112,
              mood: QaadaChechiaCompanionMood.worried,
              phrases: ['القنبلة مخبّية…', 'قول وعدّي بسرعة!'],
              showPhrase: true,
            ),
            const QaadaPulse(
              maxScale: 1.12,
              child: Icon(Icons.bolt_rounded, size: 56, color: AppColors.red),
            ),
            const SizedBox(height: 14),
            const Text(
              'بومبة الكلمة',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.w900,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 10),
            const GameHint(
              'يطلع مقطع. التليفون يدور، وكل لاعب يقول كلمة فيها المقطع قبل ما يعدّي. '
              'القنبلة تتفجّر في وقت عشوائي، واللي في يدو يخسر.',
            ),
            const SizedBox(height: 20),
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
                    child: QaadaChoiceChip(
                      label: '$n',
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
              color: AppColors.red,
              icon: Icons.local_fire_department_rounded,
            ),
          ],
        ),
      );
    }

    if (_exploded) {
      return GamePage(
        title: 'بومبة الكلمة',
        companionMood: QaadaChechiaCompanionMood.worried,
        child: QaadaShake(
          trigger: _explosionSerial,
          distance: 13,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),
              const QaadaChechiaCompanion(
                size: 104,
                mood: QaadaChechiaCompanionMood.worried,
                phrase: 'بوووم! شكون كان عندو؟',
                phrases: ['يا لطيف!', 'دور آخر؟'],
                showPhrase: true,
              ),
              const QaadaEntrance(
                beginScale: 0.72,
                offset: Offset(0, 20),
                child: Text(
                  'بوووم!',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 72,
                    fontWeight: FontWeight.w900,
                    color: AppColors.red,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                '${_name(_current)} خسر الدور',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'المقطع كان «$_syllable»',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 18, color: AppColors.ink),
              ),
              const Spacer(),
              BigButton(
                label: 'دور جديد',
                onPressed: _newRound,
                icon: Icons.refresh_rounded,
              ),
            ],
          ),
        ),
      );
    }

    return GamePage(
      title: 'بومبة الكلمة',
      companionMood: QaadaChechiaCompanionMood.worried,
      actions: [
        ReportCardButton(
          target: CardReportTarget.public(
            gameId: 'word_bomb',
            gameTitle: 'بومبة الكلمة',
            cardText: _syllable,
            context: 'مقطع',
          ),
          onSheetOpen: _pauseBomb,
          onSheetClose: _resumeBomb,
        ),
        Padding(
          padding: const EdgeInsetsDirectional.only(end: 16),
          child: Center(
            child: Text(
              'دور $_round',
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.surfaceRaised,
              ),
            ),
          ),
        ),
      ],
      child: Column(
        children: [
          const GameHint('قول كلمة فيها المقطع بسرعة، وعدّي التليفون.'),
          const Spacer(),
          QaadaShimmer(
            child: PaperCard(
              borderColor: AppColors.red,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'المقطع',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.onSurfaceMuted,
                    ),
                  ),
                  const SizedBox(height: 8),
                  QaadaPhaseSwitcher(
                    duration: AppMotion.phase,
                    slide: const Offset(0, 16),
                    child: Text(
                      _syllable,
                      key: ValueKey<String>(_syllable),
                      style: const TextStyle(
                        fontSize: 88,
                        fontWeight: FontWeight.w900,
                        color: AppColors.red,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'القنبلة مخبّية… ما تعرفش وقتاش تتفجّر',
                    style: TextStyle(
                      fontSize: 14,
                      color: AppColors.onSurfaceMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Spacer(),
          QaadaTurnBanner(
            text: 'التليفون عند ${_name(_current)}',
            icon: Icons.phone_android_rounded,
            color: AppColors.red,
          ),
          const SizedBox(height: 8),
          Text(
            'التليفون عند',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16, color: AppColors.ink),
          ),
          QaadaPhaseSwitcher(
            duration: AppMotion.phase,
            slide: const Offset(0, 12),
            child: Text(
              _name(_current),
              key: ValueKey<int>(_passSerial),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.w900,
                color: AppColors.blue,
              ),
            ),
          ),
          const SizedBox(height: 16),
          BigButton(
            label: 'قلت كلمة — عدّي',
            onPressed: _pass,
            icon: directionalForwardIcon(Directionality.of(context)),
            iconTextDirection: TextDirection.ltr,
          ),
          const SizedBox(height: 10),
          if (_challenge) ...[
            const QaadaTurnBanner(
              text: 'نتحدّاك! الكلمة صحيحة؟ الجماعة تقرّر',
              icon: Icons.gavel_rounded,
              color: AppColors.danger,
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: BigButton(
                    label: 'غلط، انفجرت',
                    color: AppColors.red,
                    onPressed: () => _resolveChallenge(false),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: BigButton(
                    label: 'صحيحة، عدّي',
                    color: AppColors.green,
                    onPressed: () => _resolveChallenge(true),
                  ),
                ),
              ],
            ),
          ] else
            TextButton.icon(
              onPressed: _challengeUsed ? null : _openChallenge,
              icon: const Icon(Icons.gavel_rounded),
              label: Text(_challengeUsed
                  ? 'وفى التحدّي متاع الدور هذا'
                  : 'نتحدّاك في الكلمة!'),
            ),
        ],
      ),
    );
  }
}
