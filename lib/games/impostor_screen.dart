import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qaada_core/impostor_rules.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/game_results.dart';
import '../data/party_content.dart';
import '../theme.dart';
import 'game_ui.dart';
import '../utils/feedback.dart';
import '../widgets/confetti_burst.dart';
import '../widgets/fun_motion.dart';
import '../widgets/share_result_button.dart';
import '../reporting/card_report.dart';
import '../widgets/report_card_button.dart';

final Random _random = Random();

enum _Phase {
  setup,
  reveal,
  discuss,
  voteHandoff,
  voteBallot,
  tally,
  lastChanceHandoff,
  lastChance,
  result,
}

/// شكون ما يعرفش؟: الكل ياخذ نفس الكلمة، وواحد برك ما يعرفهاش.
class ImpostorScreen extends StatefulWidget {
  const ImpostorScreen({
    super.key,
    this.initialVoteTiming,
    this.debugWord,
    this.debugImpostorIndex,
  });

  final VoteTiming? initialVoteTiming;

  /// للاختبارات وصور الإثبات برك.
  final String? debugWord;
  final int? debugImpostorIndex;

  @override
  State<ImpostorScreen> createState() => _ImpostorScreenState();
}

class _ImpostorScreenState extends State<ImpostorScreen> {
  static const _timingKey = 'impostor_vote_timing';

  int _players = 4;
  VoteTiming _timing = VoteTiming.afterEachRound;
  _Phase _phase = _Phase.setup;
  bool _revealed = false;
  int _current = 0;
  int _impostor = 0;
  String _word = '';
  int _left = 60;
  int _round = 1;
  Timer? _timer;
  int _revealSerial = 0;

  final Set<int> _eliminated = {};
  final Map<int, int> _votes = {};
  List<int> _voters = [];
  int _voterIndex = 0;
  Map<int, int> _lastTally = {};
  String? _lastOutcome;
  int? _lastEliminated;
  final List<String> _history = [];
  String? _winner;
  bool _resultRecorded = false;
  String _guess = '';
  bool? _guessCorrect;
  final _guessController = TextEditingController();

  bool get _impostorWon => _winner == 'impostor';

  void _recordResult() {
    if (_resultRecorded || _winner == null) return;
    _resultRecorded = true;
    final winner = _impostorWon ? 'الغريب' : 'اللمّة';
    unawaited(
      recordGameResult(
        game: 'شكون ما يعرفش؟',
        teams: const ['اللمّة', 'الغريب'],
        scores: [_impostorWon ? 0 : 1, _impostorWon ? 1 : 0],
        winner: winner,
        score: _round,
        detail: 'خلصت في الجولة $_round',
      ),
    );
  }

  String _name(int index) => 'لاعب ${index + 1}';
  List<int> get _alive => [
        for (var i = 0; i < _players; i++)
          if (!_eliminated.contains(i)) i,
      ];

  @override
  void initState() {
    super.initState();
    if (widget.initialVoteTiming != null) {
      _timing = widget.initialVoteTiming!;
    } else {
      _loadTiming();
    }
  }

  Future<void> _loadTiming() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!mounted) return;
      setState(
          () => _timing = VoteTiming.fromWire(prefs.getString(_timingKey)));
    } on Object {
      // بلا تخزين: الافتراضي يخدم.
    }
  }

  Future<void> _setTiming(VoteTiming timing) async {
    setState(() => _timing = timing);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_timingKey, timing.wireName);
    } on Object {
      // اختيار الجولة يبقى يخدم حتى بلا تخزين.
    }
  }

  void _start() {
    _timer?.cancel();
    setState(() {
      _phase = _Phase.reveal;
      _revealed = false;
      _current = 0;
      _round = 1;
      _impostor = widget.debugImpostorIndex ?? _random.nextInt(_players);
      _word = widget.debugWord ??
          impostorWords[_random.nextInt(impostorWords.length)];
      _eliminated.clear();
      _votes.clear();
      _lastTally = {};
      _lastOutcome = null;
      _lastEliminated = null;
      _history.clear();
      _winner = null;
      _resultRecorded = false;
      _guess = '';
      _guessCorrect = null;
      _guessController.clear();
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
    _timer?.cancel();
    setState(() {
      _phase = _Phase.discuss;
      _revealed = false;
      _left = 60;
    });
    if (_timing == VoteTiming.manual) return;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      if (_left <= 1) {
        timer.cancel();
        setState(() => _left = 0);
        playHaptic(HapticFeedback.heavyImpact);
        if (_timing == VoteTiming.none) {
          _finishWithoutVote();
        } else {
          _beginVote();
        }
      } else {
        setState(() => _left--);
      }
    });
  }

  void _beginVote() {
    _timer?.cancel();
    setState(() {
      _phase = _Phase.voteHandoff;
      _votes.clear();
      _voters = _alive;
      _voterIndex = 0;
    });
  }

  void _castVote(int target) {
    final voter = _voters[_voterIndex];
    if (target == voter || _eliminated.contains(target)) return;
    playHaptic(HapticFeedback.selectionClick);
    _votes[voter] = target;
    if (_voterIndex + 1 >= _voters.length) {
      _resolveVote();
    } else {
      setState(() {
        _voterIndex++;
        _phase = _Phase.voteHandoff;
      });
    }
  }

  void _resolveVote() {
    final resolution = resolveVotes<int>(_votes.values);
    setState(() {
      _lastTally = resolution.tally;
      _lastEliminated = null;
      if (resolution.tied || resolution.top == null) {
        _lastOutcome = 'tie';
        _history.add('جولة $_round: تعادل، حتى حد ما خرج');
        _phase = _Phase.tally;
        return;
      }
      final top = resolution.top!;
      if (top == _impostor) {
        _lastOutcome = 'caught';
        _history.add('جولة $_round: انكشف ${_name(top)}');
        _phase = _Phase.tally;
        return;
      }
      _eliminated.add(top);
      _lastEliminated = top;
      _lastOutcome = 'wrongElimination';
      _history.add('جولة $_round: خرج ${_name(top)} وكان يعرف الكلمة');
      if (_alive.length <= 2) {
        _winner = 'impostor';
        _phase = _Phase.result;
      } else {
        _phase = _Phase.tally;
      }
    });
    _recordResult();
    playHaptic(HapticFeedback.heavyImpact);
  }

  void _continueAfterTally() {
    if (_lastOutcome == 'caught') {
      setState(() => _phase = _Phase.lastChanceHandoff);
      return;
    }
    _round++;
    _startDiscussion();
  }

  void _beginLastChance() {
    setState(() {
      _phase = _Phase.lastChance;
      _left = 45;
      _guessController.clear();
    });
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      if (_left <= 1) {
        timer.cancel();
        _submitGuess('');
      } else {
        setState(() => _left--);
      }
    });
  }

  void _submitGuess(String value) {
    if (_phase != _Phase.lastChance) return;
    _timer?.cancel();
    setState(() {
      _guess = value.trim();
      _guessCorrect = impostorGuessMatches(_guess, _word);
      _winner = _guessCorrect! ? 'impostor' : 'crew';
      _phase = _Phase.result;
    });
    _recordResult();
  }

  void _finishWithoutVote() {
    _timer?.cancel();
    setState(() {
      _winner = null;
      _lastOutcome = 'noVote';
      _phase = _Phase.result;
    });
  }

  void _again() {
    _timer?.cancel();
    setState(() => _phase = _Phase.setup);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _guessController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return switch (_phase) {
      _Phase.setup => _setup(),
      _Phase.reveal => _revealPhase(),
      _Phase.discuss => _discuss(),
      _Phase.voteHandoff => _voteHandoff(),
      _Phase.voteBallot => _voteBallot(),
      _Phase.tally => _tally(),
      _Phase.lastChanceHandoff => _lastChanceHandoff(),
      _Phase.lastChance => _lastChance(),
      _Phase.result => _result(),
    };
  }

  Widget _setup() {
    return GamePage(
      title: 'شكون ما يعرفش؟',
      companionMood: QaadaChechiaCompanionMood.shh,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const QaadaChechiaCompanion(
              size: 72,
              mood: QaadaChechiaCompanionMood.shh,
              phrases: ['ششش… الغريب بيناتنا!', 'ركّزوا!'],
              showPhrase: true,
            ),
            const Text(
              'شكون ما يعرفش؟',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 34,
                fontWeight: FontWeight.w900,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 8),
            const GameHint(
              'كل اللاعبين ياخذو نفس الكلمة، إلّا واحد ما يعرفهاش. '
              'عدّيو التليفون، كل واحد يشوف كلمتو بسرّية، وبعدها ناقشو وحاولو تلقاو الغريب.',
            ),
            const SizedBox(height: 12),
            const Text(
              'قدّاش لاعب؟',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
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
            const SizedBox(height: 14),
            const Text(
              'التصويت',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 8),
            for (final timing in VoteTiming.values)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: QaadaSelectionPop(
                  selected: _timing == timing,
                  child: PaperCard(
                    onTap: () => _setTiming(timing),
                    borderColor:
                        _timing == timing ? AppColors.blue : AppColors.outline,
                    child: Row(
                      children: [
                        Icon(
                          _timing == timing
                              ? Icons.radio_button_checked_rounded
                              : Icons.radio_button_unchecked_rounded,
                          color: AppColors.blue,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                timing.label,
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              Text(
                                switch (timing) {
                                  VoteTiming.afterEachRound =>
                                    'بعد كل جولة نقاش نصوّتو بسرّية.',
                                  VoteTiming.manual =>
                                    'زرّ «نصوّتو توّة» يظهر وقت النقاش.',
                                  VoteTiming.none =>
                                    'نقاش وبعدها الكشف، بلا إقصاء.',
                                },
                                style: const TextStyle(
                                  color: AppColors.onSurfaceMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 12),
            BigButton(
              label: 'ابدا',
              onPressed: _start,
              icon: Icons.play_arrow_rounded,
            ),
          ],
        ),
      ),
    );
  }

  Widget _revealPhase() {
    return GamePage(
      title: 'شكون ما يعرفش؟',
      companionMood: _revealed
          ? QaadaChechiaCompanionMood.cheer
          : QaadaChechiaCompanionMood.shh,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Spacer(),
          QaadaTurnBanner(
            text: 'عدّي التليفون لـ ${_name(_current)}',
            icon: Icons.phone_android_rounded,
            color: AppColors.blue,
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
                              _current == _impostor ? 'إنت ما تعرفش!' : _word,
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
          Text(
            '${_current + 1} / $_players',
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.onSurfaceMuted),
          ),
        ],
      ),
    );
  }

  Widget _discuss() {
    final manual = _timing == VoteTiming.manual;
    return GamePage(
      title: 'شكون ما يعرفش؟',
      companionMood: !manual && _left <= 10
          ? QaadaChechiaCompanionMood.worried
          : QaadaChechiaCompanionMood.thinking,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Spacer(),
          const QaadaChechiaCompanion(
            size: 84,
            mood: QaadaChechiaCompanionMood.thinking,
            phrases: ['شكون الغريب؟', 'اسمع مليح!', 'صوّتو بسرّية!'],
            showPhrase: true,
          ),
          Text(
            'ناقشو واسمعو بعضكم! — جولة $_round',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 8),
          const GameHint(
            'كل واحد يوصف الكلمة بجملة قصيرة. الغريب يحاول يخبّي روحو.',
          ),
          if (_eliminated.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              'برّا اللعبة: ${_eliminated.map(_name).join('، ')}',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.onSurfaceMuted,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
          const SizedBox(height: 20),
          if (manual)
            const Text(
              'خوذو وقتكم… وقت تحسّو رواحكم جاهزين، صوّتو.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            )
          else ...[
            QaadaPulse(
              active: _left <= 10,
              maxScale: 1.07,
              child: Text(
                '$_left',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 64,
                  fontWeight: FontWeight.w900,
                  color: _left <= 10 ? AppColors.red : AppColors.blue,
                ),
              ),
            ),
            QaadaAnimatedProgress(
              value: _left / 60,
              urgent: _left <= 10,
              color: _left <= 10 ? AppColors.red : AppColors.blue,
            ),
          ],
          const Spacer(),
          BigButton(
            label: _timing == VoteTiming.none ? 'اكشفو الغريب' : 'نصوّتو توّة',
            onPressed:
                _timing == VoteTiming.none ? _finishWithoutVote : _beginVote,
            color: AppColors.red,
            icon: Icons.how_to_vote_rounded,
          ),
        ],
      ),
    );
  }

  Widget _voteHandoff() {
    final voter = _voters[_voterIndex];
    return GamePage(
      title: 'التصويت السرّي',
      companionMood: QaadaChechiaCompanionMood.shh,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Spacer(),
          const QaadaChechiaCompanion(
            size: 96,
            mood: QaadaChechiaCompanionMood.shh,
            phrases: ['ششش… صوتك سرّي!', 'ما تورّي حدّ!'],
            showPhrase: true,
          ),
          QaadaTurnBanner(
            text: 'عدّي التليفون لـ ${_name(voter)}',
            icon: Icons.how_to_vote_rounded,
            color: AppColors.red,
          ),
          const SizedBox(height: 16),
          const GameHint('صوّت وحدك، وما تخليش حدّ يشوف اختيارك.'),
          const Spacer(),
          BigButton(
            label: 'أنا ${_name(voter)}، نصوّت',
            onPressed: () => setState(() => _phase = _Phase.voteBallot),
            icon: Icons.lock_rounded,
          ),
          const SizedBox(height: 8),
          Text(
            '${_voterIndex + 1} / ${_voters.length}',
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.onSurfaceMuted),
          ),
        ],
      ),
    );
  }

  Widget _voteBallot() {
    final voter = _voters[_voterIndex];
    return GamePage(
      title: 'شكون ما يعرفش؟',
      companionMood: QaadaChechiaCompanionMood.thinking,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const QaadaChechiaCompanion(
              size: 76,
              mood: QaadaChechiaCompanionMood.thinking,
              phrases: ['شكون تشكّ فيه؟', 'ركّز مليح!'],
              showPhrase: true,
            ),
            Text(
              '${_name(voter)}، شكون ما يعرفش؟',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 16),
            for (final target in _alive)
              if (target != voter)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: PaperCard(
                    onTap: () => _castVote(target),
                    child: Row(
                      children: [
                        const Icon(Icons.person_rounded, color: AppColors.red),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _name(target),
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        const Icon(Icons.how_to_vote_rounded),
                      ],
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }

  Widget _tally() {
    final sorted = _lastTally.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final message = switch (_lastOutcome) {
      'tie' => 'تعادل! حتى حد ما خرج',
      'caught' => 'انكشف الغريب!',
      'wrongElimination' => '${_name(_lastEliminated!)} خرج… وكان يعرف الكلمة!',
      _ => 'نتيجة التصويت',
    };
    return GamePage(
      title: 'نتيجة التصويت',
      companionMood: _lastOutcome == 'caught'
          ? QaadaChechiaCompanionMood.celebrate
          : QaadaChechiaCompanionMood.thinking,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            QaadaChechiaCompanion(
              size: 92,
              mood: _lastOutcome == 'caught'
                  ? QaadaChechiaCompanionMood.celebrate
                  : QaadaChechiaCompanionMood.thinking,
              phrases: const ['نفرزو الأصوات…', 'التشويق!'],
              showPhrase: true,
            ),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 18),
            for (final (index, entry) in sorted.indexed)
              QaadaEntrance(
                index: index,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: PaperCard(
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            _name(entry.key),
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        QaadaCountUp(
                          value: entry.value,
                          fromZero: true,
                          semanticLabel:
                              '${_name(entry.key)} عندو ${entry.value} أصوات',
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w900,
                            color: AppColors.red,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 12),
            BigButton(
              label:
                  _lastOutcome == 'caught' ? 'الفرصة الأخيرة' : 'كمّلو النقاش',
              onPressed: _continueAfterTally,
              color: AppColors.red,
              icon: directionalForwardIcon(Directionality.of(context)),
              iconTextDirection: TextDirection.ltr,
              iconPosition: IconPosition.end,
            ),
          ],
        ),
      ),
    );
  }

  Widget _lastChanceHandoff() {
    return GamePage(
      title: 'الفرصة الأخيرة',
      companionMood: QaadaChechiaCompanionMood.shh,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Spacer(),
          const QaadaChechiaCompanion(
            size: 96,
            mood: QaadaChechiaCompanionMood.shh,
            phrases: ['فرصة وحدة برك!', 'ركّز…'],
            showPhrase: true,
          ),
          QaadaTurnBanner(
            text: 'عدّي التليفون لـ ${_name(_impostor)}',
            icon: Icons.phone_android_rounded,
            color: AppColors.red,
          ),
          const SizedBox(height: 16),
          const GameHint(
            'انكشفت! أما كان تخمّن الكلمة السرّية صحّ، تسرق الربح.',
          ),
          const Spacer(),
          BigButton(
            label: 'أنا جاهز للفرصة الأخيرة',
            onPressed: _beginLastChance,
            color: AppColors.red,
            icon: Icons.timer_rounded,
          ),
        ],
      ),
    );
  }

  Widget _lastChance() {
    return GamePage(
      title: 'الفرصة الأخيرة',
      companionMood: _left <= 10
          ? QaadaChechiaCompanionMood.worried
          : QaadaChechiaCompanionMood.thinking,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            QaadaChechiaCompanion(
              size: 88,
              mood: _left <= 10
                  ? QaadaChechiaCompanionMood.worried
                  : QaadaChechiaCompanionMood.thinking,
              phrases: const ['شنوة الحاجة؟', 'خمّن مليح!'],
              showPhrase: true,
            ),
            const Text(
              'اكتب الكلمة',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 30, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 8),
            QaadaPulse(
              active: _left <= 10,
              maxScale: 1.1,
              child: Text(
                '$_left',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 48,
                  fontWeight: FontWeight.w900,
                  color: _left <= 10 ? AppColors.red : AppColors.blue,
                ),
              ),
            ),
            QaadaAnimatedProgress(
              value: _left / 45,
              urgent: _left <= 10,
              color: _left <= 10 ? AppColors.red : AppColors.blue,
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _guessController,
              autofocus: true,
              textAlign: TextAlign.center,
              textInputAction: TextInputAction.done,
              onSubmitted: _submitGuess,
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900),
              decoration: const InputDecoration(
                hintText: 'اسم الكلمة السرّية…',
                border: OutlineInputBorder(),
                filled: true,
                fillColor: AppColors.surfaceRaised,
              ),
            ),
            const SizedBox(height: 16),
            BigButton(
              label: 'هذا تخميني',
              onPressed: () => _submitGuess(_guessController.text),
              color: AppColors.red,
              icon: Icons.check_rounded,
            ),
          ],
        ),
      ),
    );
  }

  Widget _result() {
    final impostorWon = _winner == 'impostor';
    final noWinner = _winner == null;
    final headline = _guessCorrect == true
        ? 'سرق الربح بالتخمين!'
        : noWinner
            ? 'انكشف الغريب!'
            : impostorWon
                ? 'الغريب ربح!'
                : 'اللمّة ربحت!';
    return GamePage(
      title: 'شكون ما يعرفش؟',
      companionMood: QaadaChechiaCompanionMood.celebrate,
      // البلاغ بعد الكشف برك: قبلها الكلمة سرّية وما تظهرش.
      actions: [
        ReportCardButton(
          target: CardReportTarget.public(
            gameId: 'impostor',
            gameTitle: 'شكون ما يعرفش؟',
            cardText: _word,
            context: 'بعد الكشف',
          ),
        ),
      ],
      child: Stack(
        children: [
          SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const QaadaChechiaCompanion(
                  size: 96,
                  mood: QaadaChechiaCompanionMood.celebrate,
                  phrases: ['وفات القعدة!', 'برافو للكل!'],
                  showPhrase: true,
                ),
                Text(
                  headline,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w900,
                    color: noWinner
                        ? AppColors.blue
                        : impostorWon
                            ? AppColors.red
                            : AppColors.green,
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'الكلمة كانت',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
                Text(
                  _word,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 40,
                    fontWeight: FontWeight.w900,
                    color: AppColors.blue,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'اللي ما كانش يعرف هو ${_name(_impostor)}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    color: AppColors.red,
                  ),
                ),
                if (_guessCorrect != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    'تخمينو كان: ${_guess.isEmpty ? '—' : _guess}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
                if (_history.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  for (final line in _history)
                    Text(
                      line,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.onSurfaceMuted,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                ],
                const SizedBox(height: 18),
                ShareResultButton(
                  game: 'شكون ما يعرفش؟',
                  teams: const ['اللمّة', 'الغريب'],
                  scores: noWinner
                      ? const [0, 0]
                      : [impostorWon ? 0 : 1, impostorWon ? 1 : 0],
                  winner: noWinner
                      ? null
                      : (impostorWon ? 'الغريب' : 'اللمّة'),
                  extra:
                      'الكلمة كانت $_word · الجولة $_round',
                  variant: BigButtonVariant.gold,
                ),
                const SizedBox(height: 10),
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
                    child: const Text('بدّل الإعدادات'),
                  ),
                ),
              ],
            ),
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
}
