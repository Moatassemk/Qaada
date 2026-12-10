import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/party_content.dart';
import '../theme.dart';
import 'game_ui.dart';
import '../utils/feedback.dart';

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

  static const _rows = [
    ['ا', 'ب', 'ت', 'ث', 'ج', 'ح', 'خ', 'د', 'ذ', 'ر'],
    ['ز', 'س', 'ش', 'ص', 'ض', 'ط', 'ظ', 'ع', 'غ', 'ف'],
    ['ق', 'ك', 'ل', 'م', 'ن', 'ه', 'و', 'ي', 'ة'],
  ];

  @override
  void initState() {
    super.initState();
    final days = DateTime.now().difference(DateTime(2024, 1, 1)).inDays;
    final index = days < 0 ? 0 : days % wordleWords.length;
    _answer = wordleWords[index];
  }

  bool get _won =>
      _guesses.isNotEmpty &&
      normalizeArabic(_guesses.last) == normalizeArabic(_answer);

  bool get _lost => !_won && _guesses.length >= 6;

  bool get _finished => _won || _lost;

  void _enter() {
    if (_finished) return;
    if (_current.length != 5) {
      _snack('الكلمة لازم فيها 5 حروف.');
      return;
    }
    setState(() {
      _guesses.add(_current);
      _updateKeys(_current);
      _current = '';
    });
    if (_won) {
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
      SnackBar(content: Text(message), duration: const Duration(seconds: 1)),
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
    return 'قعدة — كلمة اليوم $score\n\n$lines\n\nالعب قعدة';
  }

  Future<void> _share() async {
    await Clipboard.setData(ClipboardData(text: _shareText()));
    if (!mounted) return;
    _snack('تنسخت النتيجة. ابعثها لصحابك!');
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
      child: Column(
        children: [
          if (!showBanner)
            const GameHint(
              'خمّن الكلمة في 6 محاولات. الأخضر يعني الحرف في بلاصتو، '
              'والأصفر يعني الحرف موجود في بلاصة أخرى.',
            ),
          if (showBanner)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Column(
                children: [
                  Text(
                    _won ? 'برافو! لقيتها' : 'خسّرت… الكلمة كانت',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: _won ? AppColors.green : AppColors.red,
                    ),
                  ),
                  Text(
                    _answer,
                    style: const TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w900,
                      color: AppColors.ink,
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var row = 0; row < 6; row++) ...[
                    _GuessRow(
                      letters: _lettersForRow(row),
                      states: _statesForRow(row),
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
  const _GuessRow({required this.letters, required this.states});

  final List<String> letters;
  final List<_LetterState> states;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < 5; i++) ...[
          _Cell(letter: letters[i], state: states[i]),
          if (i < 4) const SizedBox(width: 6),
        ],
      ],
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell({required this.letter, required this.state});

  final String letter;
  final _LetterState state;

  @override
  Widget build(BuildContext context) {
    final color = switch (state) {
      _LetterState.empty => Colors.white,
      _LetterState.absent => const Color(0xFF6B7280),
      _LetterState.present => AppColors.gold,
      _LetterState.correct => AppColors.green,
    };
    final textColor = switch (state) {
      _LetterState.empty => AppColors.ink,
      _LetterState.present => AppColors.ink,
      _ => Colors.white,
    };
    return Container(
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
        child: Text(
          letter,
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w900,
            color: textColor,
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
              child: OutlinedButton(
                onPressed: onBackspace,
                child: const Icon(Icons.backspace_rounded),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              flex: 3,
              child: FilledButton(
                onPressed: onEnter,
                child: const Text('دخول'),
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
      _LetterState.absent => const Color(0xFF6B7280),
      _LetterState.present => AppColors.gold,
      _LetterState.correct => AppColors.green,
    };
    final textColor = switch (state) {
      _LetterState.empty => AppColors.ink,
      _LetterState.present => AppColors.ink,
      _ => Colors.white,
    };
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: SizedBox(
          height: 46,
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: textColor,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
