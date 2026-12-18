import 'dart:math';

import '../flutter_material.dart';
import 'package:flutter/services.dart';

import '../data/game_results.dart';
import '../data/party_content.dart';
import '../models.dart';
import '../theme.dart';
import 'game_ui.dart';
import '../utils/feedback.dart';
import '../widgets/confetti_burst.dart';
import '../widgets/fun_motion.dart';

final Random _random = Random();

/// جمّع الكلمات: 16 كلمة، 4 مجموعات مخفية.
class ConnectionsScreen extends StatefulWidget {
  const ConnectionsScreen({super.key});

  @override
  State<ConnectionsScreen> createState() => _ConnectionsScreenState();
}

class _ConnectionsScreenState extends State<ConnectionsScreen> {
  late WordPuzzle _puzzle;
  late List<String> _remaining;
  final List<WordGroup> _solved = [];
  final Set<String> _selected = {};
  int _mistakes = 0;
  bool _done = false;
  bool _won = false;
  int _solvedSerial = 0;
  int _mistakeSerial = 0;
  String? _message;
  bool _hintUsed = false;
  bool _recorded = false;

  static const _maxMistakes = 4;

  Color _colorFor(WordGroup group) {
    final index = _puzzle.groups.indexOf(group);
    return switch (index) {
      0 => AppColors.blue,
      1 => AppColors.green,
      2 => AppColors.gold,
      _ => AppColors.red,
    };
  }

  @override
  void initState() {
    super.initState();
    _newPuzzle();
  }

  void _newPuzzle() {
    _puzzle = wordPuzzles[_random.nextInt(wordPuzzles.length)];
    _remaining = [for (final group in _puzzle.groups) ...group.words]
      ..shuffle(_random);
    _solved.clear();
    _selected.clear();
    _mistakes = 0;
    _done = false;
    _won = false;
    _message = null;
    _hintUsed = false;
    _recorded = false;
  }

  Future<void> _recordResult({required bool won}) async {
    if (_recorded) return;
    _recorded = true;
    final solved = _solved.length;
    final unlocked = await GameResults.instance.record(
      gameId: 'connections',
      gameTitle: 'جمّع الكلمات',
      summary: won
          ? 'ربحت اللغز · $solved/4 مجموعات'
          : 'خلصت المحاولات · $solved/4 مجموعات',
      score: solved + (won ? 1 : 0),
      won: won,
      detail: '$solved/4 مجموعات',
    );
    if (!mounted || unlocked.isEmpty) return;
    final titles = [
      for (final id in unlocked)
        for (final achievement in achievementDefinitions)
          if (achievement.id == id) achievement.title,
    ];
    if (titles.isEmpty) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('إنجاز جديد: ${titles.join('، ')}')),
    );
  }

  void _toggle(String word) {
    if (_solved.any((group) => group.words.contains(word))) return;
    setState(() {
      if (_selected.contains(word)) {
        _selected.remove(word);
      } else if (_selected.length < 4) {
        _selected.add(word);
      }
    });
  }

  void _check() {
    if (_selected.length != 4) return;
    WordGroup? found;
    for (final group in _puzzle.groups) {
      if (_solved.contains(group)) continue;
      if (group.words.toSet().containsAll(_selected) &&
          _selected.containsAll(group.words)) {
        found = group;
        break;
      }
    }
    if (found != null) {
      playHaptic(HapticFeedback.mediumImpact);
      setState(() {
        _solvedSerial++;
        _solved.add(found!);
        _remaining.removeWhere(_selected.contains);
        _selected.clear();
        _message = 'لقيتو مجموعة!';
        if (_solved.length == _puzzle.groups.length) {
          _done = true;
          _won = true;
        }
      });
      if (_done) _recordResult(won: true);
    } else {
      playHaptic(HapticFeedback.heavyImpact);
      final oneAway = _puzzle.groups.any(
        (group) =>
            !_solved.contains(group) &&
            group.words.where(_selected.contains).length == 3,
      );
      setState(() {
        _mistakeSerial++;
        _mistakes++;
        _message =
            oneAway ? 'قريب برشا! وحدة برك غالطة.' : 'ماهيش مجموعة صحيحة.';
        _selected.clear();
        if (_mistakes >= _maxMistakes) {
          _done = true;
          _won = false;
        }
      });
      if (_done) _recordResult(won: false);
    }
  }

  void _useHint() {
    if (_done || _hintUsed) return;
    final group = _puzzle.groups.firstWhere(
      (group) => !_solved.contains(group),
    );
    setState(() {
      _hintUsed = true;
      _message = 'تلميح: فما مجموعة «${group.name}».';
    });
  }

  @override
  Widget build(BuildContext context) {
    return GamePage(
      title: 'جمّع الكلمات',
      companionMood: _done
          ? (_won
              ? QaadaChechiaCompanionMood.celebrate
              : QaadaChechiaCompanionMood.worried)
          : QaadaChechiaCompanionMood.thinking,
      actions: [
        QaadaPressable(
          haptic: true,
          child: IconButton(
            tooltip: 'لغز آخر',
            onPressed: () => setState(_newPuzzle),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ),
      ],
      child: Stack(
        children: [
          ListView(
            children: [
              GameHint(
                _done
                    ? (_won
                        ? 'برافو! كمّلت المجموعات الكل.'
                        : 'خلصت المحاولات. هذي المجموعات الصحيحة:')
                    : 'اختار 4 كلمات من نفس المجموعة. عندك $_maxMistakes محاولات غالطة.',
              ),
              if (_message != null) ...[
                const SizedBox(height: 8),
                QaadaTurnBanner(
                  text: _message!,
                  icon: Icons.lightbulb_rounded,
                  color: AppColors.accentGold,
                ),
              ],
              const SizedBox(height: 10),
              Row(
                children: [
                  for (var i = 0; i < _maxMistakes; i++)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 6),
                      child: QaadaPhaseSwitcher(
                        duration: AppMotion.fast,
                        slide: const Offset(0, 5),
                        child: Icon(
                          i < _mistakes
                              ? Icons.cancel_rounded
                              : Icons.circle_outlined,
                          key: ValueKey<bool>(i < _mistakes),
                          color: i < _mistakes ? AppColors.red : Colors.black26,
                        ),
                      ),
                    ),
                  const Spacer(),
                  QaadaPhaseSwitcher(
                    duration: AppMotion.fast,
                    slide: const Offset(0, 5),
                    child: Text(
                      '${_solved.length} / 4',
                      key: ValueKey<int>(_solved.length),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              QaadaAnimatedProgress(
                value: _solved.length / 4,
                color: AppColors.success,
              ),
              const SizedBox(height: 12),
              for (var i = 0; i < _solved.length; i++) ...[
                QaadaEntrance(
                  index: i,
                  offset: const Offset(0, 14),
                  beginScale: 0.94,
                  child: _SolvedGroup(
                    group: _solved[i],
                    color: _colorFor(_solved[i]),
                  ),
                ),
                const SizedBox(height: 8),
              ],
              if (_done && !_won) ...[
                for (final group in _puzzle.groups)
                  if (!_solved.contains(group)) ...[
                    _SolvedGroup(group: group, color: _colorFor(group)),
                    const SizedBox(height: 8),
                  ],
              ],
              if (!_done) ...[
                QaadaShake(
                  trigger: _mistakeSerial,
                  child: GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _remaining.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 4,
                      mainAxisExtent: 62,
                      crossAxisSpacing: 6,
                      mainAxisSpacing: 6,
                    ),
                    itemBuilder: (context, index) {
                      final word = _remaining[index];
                      final selected = _selected.contains(word);
                      return QaadaEntrance(
                        index: index,
                        offset: const Offset(0, 10),
                        beginRotation: index.isEven ? -0.012 : 0.012,
                        child: QaadaSelectionPop(
                          selected: selected,
                          child: Material(
                            color: selected ? AppColors.deepBlue : Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(12),
                              onTap: () => _toggle(word),
                              child: AnimatedContainer(
                                duration: qaadaReduceMotion(context)
                                    ? Duration.zero
                                    : AppMotion.phase,
                                curve: Curves.easeOutCubic,
                                alignment: Alignment.center,
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 4),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: selected
                                        ? AppColors.deepBlue
                                        : Colors.black12,
                                    width: 2,
                                  ),
                                ),
                                child: Text(
                                  word,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    color:
                                        selected ? Colors.white : AppColors.ink,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 14),
                TextButton.icon(
                  onPressed: _hintUsed ? null : _useHint,
                  icon: const Icon(Icons.lightbulb_rounded),
                  label: Text(_hintUsed ? 'وفى التلميح' : 'تلميح واحد'),
                ),
                BigButton(
                  label: 'أكّد الاختيار',
                  onPressed: _selected.length == 4 ? _check : null,
                ),
              ] else
                BigButton(
                  label: 'لغز آخر',
                  onPressed: () => setState(_newPuzzle),
                  icon: Icons.refresh_rounded,
                ),
              const SizedBox(height: 20),
            ],
          ),
          if (_done && _won)
            const Positioned.fill(
              child: IgnorePointer(
                child: ConfettiBurst(trigger: true, particleCount: 44),
              ),
            ),
          Positioned(
            top: 54,
            left: 0,
            right: 0,
            child: Center(
              child: QaadaSparkleBurst(
                trigger: _solvedSerial,
                color: AppColors.success,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SolvedGroup extends StatelessWidget {
  const _SolvedGroup({required this.group, required this.color});

  final WordGroup group;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: qaadaReduceMotion(context) ? Duration.zero : AppMotion.phase,
      curve: Curves.easeOutCubic,
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color, width: 2),
      ),
      child: Column(
        children: [
          Text(
            group.name,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            group.words.join(' • '),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
        ],
      ),
    );
  }
}
