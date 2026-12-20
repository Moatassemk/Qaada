import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/game_stats.dart';
import '../data/party_content.dart';
import '../theme.dart';
import 'game_ui.dart';
import '../utils/feedback.dart';
import '../widgets/confetti_burst.dart';
import '../widgets/fun_motion.dart';
import '../reporting/card_report.dart';
import '../widgets/report_card_button.dart';

final Random _random = Random();

enum _Phase { setup, predict, voteHandoff, vote, tally }

/// شكون الأكثر احتمالاً؟: توقّع، تصويت سرّي، وفرز مشوّق.
class MostLikelyScreen extends StatefulWidget {
  const MostLikelyScreen({super.key});

  @override
  State<MostLikelyScreen> createState() => _MostLikelyScreenState();
}

class _MostLikelyScreenState extends State<MostLikelyScreen> {
  int _players = 4;
  _Phase _phase = _Phase.setup;
  String _question = '';
  int _predictor = 0;
  int? _prediction;
  int _voter = 0;
  final Map<int, int> _votes = {};
  final List<int> _scores = List<int>.filled(8, 0);
  int _round = 0;

  String _name(int index) => 'لاعب ${index + 1}';

  void _newRound() {
    setState(() {
      _question = mostLikely[_random.nextInt(mostLikely.length)];
      _predictor = _round % _players;
      _prediction = null;
      _voter = 0;
      _votes.clear();
      _phase = _Phase.predict;
    });
  }

  void _predict(int player) {
    setState(() {
      _prediction = player;
      _phase = _Phase.voteHandoff;
    });
  }

  void _vote(int target) {
    playHaptic(HapticFeedback.selectionClick);
    _votes[_voter] = target;
    if (_voter + 1 >= _players) {
      final tally = _tally;
      final top = _top;
      final predictionWon = top != null && _prediction == top;
      setState(() {
        _phase = _Phase.tally;
        _round++;
        if (predictionWon) {
          _scores[_predictor]++;
        }
        // tally kept for reveal
        assert(tally.isNotEmpty);
      });
      unawaited(
        GameStats.recordResult(
          'شكون الأكثر احتمالاً؟',
          _scores[_predictor],
          won: predictionWon,
        ),
      );
    } else {
      setState(() {
        _voter++;
        _phase = _Phase.voteHandoff;
      });
    }
  }

  Map<int, int> get _tally {
    final tally = <int, int>{};
    for (final target in _votes.values) {
      tally[target] = (tally[target] ?? 0) + 1;
    }
    return tally;
  }

  int? get _top {
    var best = 0;
    int? top;
    var tied = false;
    _tally.forEach((player, count) {
      if (count > best) {
        best = count;
        top = player;
        tied = false;
      } else if (count == best) {
        tied = true;
      }
    });
    return tied ? null : top;
  }

  @override
  Widget build(BuildContext context) {
    return switch (_phase) {
      _Phase.setup => _setup(),
      _Phase.predict => _predictPhase(),
      _Phase.voteHandoff => _handoff(),
      _Phase.vote => _votePhase(),
      _Phase.tally => _tallyPhase(),
    };
  }

  Widget _reportButton() => ReportCardButton(
        target: CardReportTarget.public(
          gameId: 'most_likely',
          gameTitle: 'شكون الأكثر احتمالاً؟',
          cardText: _question,
        ),
      );

  Widget _setup() {
    return GamePage(
      title: 'شكون الأكثر احتمالاً؟',
      companionMood: QaadaChechiaCompanionMood.cheer,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Spacer(),
          const QaadaChechiaCompanion(
            size: 104,
            mood: QaadaChechiaCompanionMood.cheer,
            phrases: ['شكون فيكم؟', 'صوّتو بسرّية!'],
            showPhrase: true,
          ),
          const Text(
            'شكون الأكثر احتمالاً؟',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 10),
          const GameHint(
            'واحد يتوقّع شكون ياخذ أكثر أصوات، وبعدها الكل يصوّت بسرّية. '
            'كان التوقّع صحّ، ياخذ نقطة.',
          ),
          const SizedBox(height: 22),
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
          const Spacer(),
          BigButton(
            label: 'ابدا',
            onPressed: _newRound,
            icon: Icons.play_arrow_rounded,
          ),
        ],
      ),
    );
  }

  Widget _questionCard() {
    return PaperCard(
      borderColor: AppColors.danger,
      child: Text(
        _question,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 28,
          fontWeight: FontWeight.w900,
          height: 1.35,
        ),
      ),
    );
  }

  Widget _playerButtons(void Function(int) onTap) {
    return Column(
      children: [
        for (var i = 0; i < _players; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: PaperCard(
              onTap: () => onTap(i),
              child: Row(
                children: [
                  const Icon(Icons.person_rounded, color: AppColors.danger),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _name(i),
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  Text('نقاط ${_scores[i]}'),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _predictPhase() {
    return GamePage(
      title: 'شكون الأكثر احتمالاً؟',
      companionMood: QaadaChechiaCompanionMood.thinking,
      actions: [_reportButton()],
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _questionCard(),
            const SizedBox(height: 16),
            QaadaTurnBanner(
              text: '${_name(_predictor)} يتوقّع: شكون ياخذ أكثر أصوات؟',
              icon: Icons.psychology_rounded,
              color: AppColors.danger,
            ),
            const SizedBox(height: 14),
            _playerButtons(_predict),
          ],
        ),
      ),
    );
  }

  Widget _handoff() {
    return GamePage(
      title: 'التصويت السرّي',
      companionMood: QaadaChechiaCompanionMood.shh,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Spacer(),
          const QaadaChechiaCompanion(
            size: 92,
            mood: QaadaChechiaCompanionMood.shh,
            phrases: ['ششش… صوتك سرّي!'],
            showPhrase: true,
          ),
          QaadaTurnBanner(
            text: 'عدّي التليفون لـ ${_name(_voter)}',
            icon: Icons.how_to_vote_rounded,
            color: AppColors.danger,
          ),
          const Spacer(),
          BigButton(
            label: 'أنا ${_name(_voter)}، نصوّت',
            onPressed: () => setState(() => _phase = _Phase.vote),
            icon: Icons.lock_rounded,
          ),
        ],
      ),
    );
  }

  Widget _votePhase() {
    return GamePage(
      title: 'شكون الأكثر احتمالاً؟',
      companionMood: QaadaChechiaCompanionMood.thinking,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _questionCard(),
            const SizedBox(height: 16),
            Text(
              '${_name(_voter)}، صوّت بسرّية',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 14),
            _playerButtons(_vote),
          ],
        ),
      ),
    );
  }

  Widget _tallyPhase() {
    final sorted = _tally.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final top = _top;
    final predictionWon = top != null && _prediction == top;
    return GamePage(
      title: 'نتيجة التصويت',
      companionMood: QaadaChechiaCompanionMood.celebrate,
      actions: [_reportButton()],
      child: Stack(
        children: [
          SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const QaadaChechiaCompanion(
                  size: 88,
                  mood: QaadaChechiaCompanionMood.celebrate,
                  phrases: ['النتيجة وصلت!'],
                  showPhrase: true,
                ),
                Text(
                  top == null
                      ? 'تعادل في القمّة!'
                      : '${_name(top)} هو الأكثر احتمالاً!',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  predictionWon
                      ? '${_name(_predictor)} توقّع صحّ وخذا نقطة!'
                      : 'توقّع ${_name(_predictor)} ما صدقش المرّة هذي.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 16),
                for (final (index, entry) in sorted.indexed)
                  QaadaEntrance(
                    index: index,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: PaperCard(
                        child: Row(
                          children: [
                            Expanded(child: Text(_name(entry.key))),
                            QaadaCountUp(
                              value: entry.value,
                              fromZero: true,
                              semanticLabel:
                                  '${_name(entry.key)} عندو ${entry.value} أصوات',
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w900,
                                color: AppColors.danger,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: 12),
                BigButton(
                  label: 'سؤال آخر',
                  onPressed: _newRound,
                  icon: Icons.refresh_rounded,
                ),
              ],
            ),
          ),
          if (predictionWon)
            const Positioned.fill(
              child: IgnorePointer(
                child: ConfettiBurst(trigger: true, particleCount: 36),
              ),
            ),
        ],
      ),
    );
  }
}
