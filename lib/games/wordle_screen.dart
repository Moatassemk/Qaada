import '../flutter_material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/game_results.dart';
import '../data/party_content.dart';
import '../theme.dart';
import 'game_ui.dart';
import '../utils/feedback.dart';
import '../utils/result_share.dart';
import '../widgets/confetti_burst.dart';
import '../widgets/fun_motion.dart';

enum _LetterState { empty, absent, present, correct }

/// كلمة اليوم: كلمة من 5 حروف في 6 محاولات.
class WordleScreen extends StatefulWidget {
  const WordleScreen({super.key});

  @override
  State<WordleScreen> createState() => _WordleScreenState();
}

class _WordleScreenState extends State<WordleScreen> {
  late final String _answer;
  final List<String> _guesses = [];
  final Map<String, _LetterState> _keys = {};
  String _current = '';
  int _invalidSerial = 0;
  int _winSerial = 0;
  int _streak = 0;
  bool _streakRecorded = false;

  static const _rows = [
    ['ا', 'ب', 'ت', 'ث', 'ج', 'ح', 'خ', 'د', 'ذ', 'ر'],
    ['ز', 'س', 'ش', 'ص', 'ض', 'ط', 'ظ', 'ع', 'غ', 'ف'],
    ['ق', 'ك', 'ل', 'م', 'ن', 'ه', 'و', 'ي', 'ة', 'ء'],
  ];

  @override
  void initState() {
    super.initState();
    final days = DateTime.now().difference(DateTime(2024, 1, 1)).inDays;
    final index = days < 0 ? 0 : days % wordleWords.length;
    _answer = wordleWords[index];
    _loadStreak();
  }

  Future<void> _loadStreak() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (mounted) setState(() => _streak = prefs.getInt('wordle_streak') ?? 0);
    } on Object {
      // بلا تخزين: السلسلة تبدأ من صفر.
    }
  }

  Future<void> _recordStreak() async {
    if (_streakRecorded || !_finished) return;
    _streakRecorded = true;
    final next = _won ? _streak + 1 : 0;
    if (mounted) setState(() => _streak = next);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('wordle_streak', next);
    } on Object {
      // بلا تخزين: السلسلة تبدأ من صفر.
    }
    final score = _won ? (_guesses.length <= 6 ? 7 - _guesses.length : 1) : 0;
    final unlocked = await GameResults.instance.record(
      gameId: 'wordle',
      gameTitle: 'كلمة اليوم',
      summary: _won ? 'فزت في ${_guesses.length}/6' : 'ما لقيناهاش · $_answer',
      score: score,
      won: _won,
      detail: '${_guesses.length}/6',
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

  bool get _won =>
      _guesses.isNotEmpty &&
      normalizeArabic(_guesses.last) == normalizeArabic(_answer);

  bool get _lost => !_won && _guesses.length >= 6;

  bool get _finished => _won || _lost;

  void _enter() {
    if (_finished) return;
    if (_current.length != 5) {
      setState(() => _invalidSerial++);
      playHaptic(HapticFeedback.heavyImpact);
      _snack('الكلمة لازم تكون 5 حروف.');
      return;
    }
    setState(() {
      _guesses.add(_current);
      _updateKeys(_current);
      _current = '';
    });
    if (_finished) _recordStreak();
    if (_won) {
      _winSerial++;
      playHaptic(HapticFeedback.heavyImpact);
      playClick();
    } else if (_lost) {
      playHaptic(HapticFeedback.heavyImpact);
    }
  }

  void _updateKeys(String guess) {
    final result = _statuses(guess);
    for (var i = 0; i < 5; i++) {
      final letter = _displayLetter(guess, i);
      final state = result[i];
      final old = _keys[letter] ?? _LetterState.empty;
      if (_rank(state) > _rank(old)) _keys[letter] = state;
    }
  }

  int _rank(_LetterState state) => switch (state) {
        _LetterState.empty => 0,
        _LetterState.absent => 1,
        _LetterState.present => 2,
        _LetterState.correct => 3,
      };

  String _displayLetter(String word, int index) => word[index];

  List<_LetterState> _statuses(String guess) {
    final answer = normalizeArabic(_answer).split('');
    final letters = normalizeArabic(guess).split('');
    final result = List<_LetterState>.filled(5, _LetterState.absent);
    final remaining = <String, int>{};
    for (var i = 0; i < 5; i++) {
      if (letters[i] == answer[i]) {
        result[i] = _LetterState.correct;
      } else {
        remaining[answer[i]] = (remaining[answer[i]] ?? 0) + 1;
      }
    }
    for (var i = 0; i < 5; i++) {
      if (result[i] == _LetterState.correct) continue;
      final count = remaining[letters[i]] ?? 0;
      if (count > 0) {
        result[i] = _LetterState.present;
        remaining[letters[i]] = count - 1;
      }
    }
    return result;
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.info_outline_rounded, color: Colors.white),
            const SizedBox(width: 8),
            Expanded(child: Text(message)),
          ],
        ),
        duration: const Duration(seconds: 1),
      ),
    );
  }

  String _shareText() {
    final score = _won ? '${_guesses.length}/6' : 'X/6';
    final lines = _guesses.map((guess) {
      return _statuses(guess).map((state) {
        return switch (state) {
          _LetterState.correct => '🟩',
          _LetterState.present => '🟨',
          _LetterState.absent => '⬛',
          _LetterState.empty => '⬛',
        };
      }).join();
    }).join('\n');
    return 'قعدة — كلمة اليوم $score · سلسلة $_streak\n\n$lines\n\nالعب قعدة';
  }

  Future<void> _share() async {
    final data = ResultShareData(
      gameTitle: 'كلمة اليوم',
      headline: _won ? 'فزت في كلمة اليوم' : 'كلمة اليوم',
      detail: '${_won ? _guesses.length : 'X'}/6 · سلسلة $_streak',
      playedAt: DateTime.now(),
    );
    await shareResultWithFeedback(context, data);
    // النص مع النتيجة يبقى متاح حتى كان المشاركة كصورة ما خدمتش.
    try {
      await Clipboard.setData(
        ClipboardData(text: '${data.shareText}\n\n${_shareText()}'),
      );
    } on Object {
      // الحافظة اختيارية.
    }
  }

  void _key(String letter) {
    if (_finished || _current.length >= 5) return;
    setState(() => _current += letter);
  }

  void _backspace() {
    if (_finished || _current.isEmpty) return;
    setState(() => _current = _current.substring(0, _current.length - 1));
  }

  @override
  Widget build(BuildContext context) {
    final showBanner = _finished;
    return GamePage(
      title: 'كلمة اليوم',
      companionMood: _won
          ? QaadaChechiaCompanionMood.celebrate
          : (_lost
              ? QaadaChechiaCompanionMood.worried
              : QaadaChechiaCompanionMood.thinking),
      child: Stack(
        children: [
          Column(
            children: [
              if (!showBanner && _guesses.length == 5)
                const QaadaTurnBanner(
                  text: 'الفرصة الأخيرة! تخمين واحد برك',
                  icon: Icons.timer_rounded,
                  color: AppColors.danger,
                ),
              if (_streak > 0)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Center(
                    child: QaadaStreakBadge(
                      streak: _streak,
                      label: 'أيام ورا بعضهم',
                    ),
                  ),
                ),
              if (!showBanner)
                const GameHint(
                  'خمّن الكلمة في 6 محاولات. الأخضر يعني الحرف في بلاصتو، '
                  'والأصفر يعني الحرف موجود في بلاصة أخرى.',
                ),
              if (showBanner)
                QaadaEntrance(
                  beginScale: 0.9,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Column(
                      children: [
                        Text(
                          _won ? 'برافو! لقيتها' : 'خسرت… الكلمة كانت',
                          style: AppType.label.copyWith(
                            color: _won ? AppColors.success : AppColors.danger,
                          ),
                        ),
                        Text(
                          _answer,
                          style: AppType.headline.copyWith(
                            color: AppColors.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              Expanded(
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var row = 0; row < 6; row++) ...[
                        QaadaShake(
                          trigger: row == _guesses.length ? _invalidSerial : 0,
                          child: _GuessRow(
                            rowIndex: row,
                            letters: _lettersForRow(row),
                            states: _statesForRow(row),
                          ),
                        ),
                        if (row < 5) const SizedBox(height: 6),
                      ],
                    ],
                  ),
                ),
              ),
              if (!_finished) ...[
                _Keyboard(
                  keys: _keys,
                  onKey: _key,
                  onBackspace: _backspace,
                  onEnter: _enter,
                ),
              ] else
                BigButton(
                  label: 'شارك النتيجة',
                  onPressed: _share,
                  icon: Icons.share_rounded,
                ),
            ],
          ),
          if (_won)
            Positioned.fill(
              child: IgnorePointer(
                child: ConfettiBurst(
                  trigger: true,
                  burstId: _winSerial,
                  particleCount: 42,
                ),
              ),
            ),
        ],
      ),
    );
  }

  List<String> _lettersForRow(int row) {
    if (row < _guesses.length) return _guesses[row].split('');
    if (row == _guesses.length) {
      final chars = _current.split('');
      return [
        ...chars,
        for (var i = chars.length; i < 5; i++) '',
      ];
    }
    return List.filled(5, '');
  }

  List<_LetterState> _statesForRow(int row) {
    if (row < _guesses.length) return _statuses(_guesses[row]);
    return List.filled(5, _LetterState.empty);
  }
}

class _GuessRow extends StatelessWidget {
  const _GuessRow({
    required this.letters,
    required this.states,
    this.rowIndex = 0,
  });

  final List<String> letters;
  final List<_LetterState> states;
  final int rowIndex;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < 5; i++) ...[
          _Cell(letter: letters[i], state: states[i], index: rowIndex * 5 + i),
          if (i < 4) const SizedBox(width: 6),
        ],
      ],
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell({required this.letter, required this.state, this.index = 0});

  final String letter;
  final _LetterState state;
  final int index;

  @override
  Widget build(BuildContext context) {
    final color = switch (state) {
      _LetterState.empty => Colors.white,
      _LetterState.absent => AppColors.outlineVariant,
      _LetterState.present => AppColors.gold,
      _LetterState.correct => AppColors.green,
    };
    final textColor = switch (state) {
      _LetterState.empty => AppColors.ink,
      _LetterState.present => AppColors.ink,
      _ => Colors.white,
    };
    final stateLabel = switch (state) {
      _LetterState.empty => 'فارغ',
      _LetterState.absent => 'ماهوش موجود',
      _LetterState.present => 'موجود في بلاصة أخرى',
      _LetterState.correct => 'في بلاصتو',
    };
    return Semantics(
      label: letter.isEmpty ? stateLabel : '$letter، $stateLabel',
      child: ExcludeSemantics(
        child: QaadaEntrance(
          index: index,
          offset: const Offset(0, 8),
          beginScale: 0.88,
          child: AnimatedContainer(
            duration:
                qaadaReduceMotion(context) ? Duration.zero : AppMotion.phase,
            curve: Curves.easeOutBack,
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: state == _LetterState.empty ? Colors.black12 : color,
                width: 2,
              ),
            ),
            child: Center(
              child: QaadaPhaseSwitcher(
                duration: AppMotion.fast,
                slide: const Offset(0, 8),
                child: Text(
                  letter,
                  key: ValueKey<String>('$letter-${state.name}'),
                  style: AppType.title.copyWith(
                    color: textColor,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Keyboard extends StatelessWidget {
  const _Keyboard({
    required this.keys,
    required this.onKey,
    required this.onBackspace,
    required this.onEnter,
  });

  final Map<String, _LetterState> keys;
  final ValueChanged<String> onKey;
  final VoidCallback onBackspace;
  final VoidCallback onEnter;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final row in _WordleScreenState._rows) ...[
          Row(
            children: [
              for (final letter in row)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(2),
                    child: _KeyButton(
                      label: letter,
                      state: keys[letter] ?? _LetterState.empty,
                      onTap: () => onKey(letter),
                    ),
                  ),
                ),
            ],
          ),
        ],
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              flex: 2,
              child: QaadaPressable(
                haptic: true,
                child: OutlinedButton(
                  onPressed: onBackspace,
                  child: const Icon(Icons.backspace_rounded),
                ),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              flex: 3,
              child: QaadaPressable(
                haptic: true,
                child: FilledButton(
                  onPressed: onEnter,
                  child: const Text('دخول'),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _KeyButton extends StatelessWidget {
  const _KeyButton({
    required this.label,
    required this.state,
    required this.onTap,
  });

  final String label;
  final _LetterState state;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = switch (state) {
      _LetterState.empty => Colors.white,
      _LetterState.absent => AppColors.outlineVariant,
      _LetterState.present => AppColors.gold,
      _LetterState.correct => AppColors.green,
    };
    final textColor = switch (state) {
      _LetterState.empty => AppColors.ink,
      _LetterState.present => AppColors.ink,
      _ => Colors.white,
    };
    return QaadaSelectionPop(
      selected: state == _LetterState.correct,
      child: Material(
        color: color,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onTap,
          child: AnimatedContainer(
            duration:
                qaadaReduceMotion(context) ? Duration.zero : AppMotion.phase,
            curve: Curves.easeOutCubic,
            height: 46,
            child: Center(
              child: Text(
                label,
                style: AppType.button.copyWith(
                  color: textColor,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
