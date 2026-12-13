import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/party_content.dart';
import '../theme.dart';
import 'game_ui.dart';
import '../utils/feedback.dart';
import '../widgets/fun_motion.dart';

/// الحرف الأخير: كلمة تبدأ بآخر حرف من الكلمة اللي قبلها.
class LastLetterScreen extends StatefulWidget {
  const LastLetterScreen({super.key});

  @override
  State<LastLetterScreen> createState() => _LastLetterScreenState();
}

final Random _random = Random();

class _LastLetterScreenState extends State<LastLetterScreen> {
  int _players = 3;
  int _current = 0;
  late String _previous;
  String? _error;
  int _errorSerial = 0;
  int _successSerial = 0;
  late final List<String> _chain;
  final TextEditingController _controller = TextEditingController();

  @override
  void initState() {
    super.initState();
    _previous = lastLetterWords[_random.nextInt(lastLetterWords.length)];
    _chain = [_previous];
  }

  String _name(int index) => 'لاعب ${index + 1}';

  List<String> get _hints {
    final hints = <String>[];
    for (final word in lastLetterWords) {
      final normalized = normalizeArabic(word);
      if (normalized.startsWith(_requiredLetter) &&
          !_chain.any((used) => normalizeArabic(used) == normalized)) {
        hints.add(word);
        if (hints.length == 3) break;
      }
    }
    return hints;
  }

  String get _requiredLetter {
    final normalized = normalizeArabic(_previous);
    return normalized.isEmpty ? '' : normalized[normalized.length - 1];
  }

  void _submit() {
    final word = _controller.text.trim();
    final normalized = normalizeArabic(word);
    if (normalized.length < 2) {
      setState(() {
        _error = 'اكتب كلمة على الأقل حرفين.';
        _errorSerial++;
      });
      return;
    }
    if (!RegExp(r'^[\u0600-\u06FF]+$').hasMatch(word)) {
      setState(() {
        _error = 'اكتب الكلمة بالحروف العربية برك.';
        _errorSerial++;
      });
      return;
    }
    if (_chain.any((w) => normalizeArabic(w) == normalized)) {
      setState(() {
        _error = 'الكلمة هذه تعاودت. زيد كلمة أخرى.';
        _errorSerial++;
      });
      return;
    }
    if (normalized[0] != _requiredLetter) {
      setState(() {
        _error = 'لازم تبدا بـ «$_requiredLetter».';
        _errorSerial++;
      });
      return;
    }
    playHaptic(HapticFeedback.lightImpact);
    setState(() {
      _successSerial++;
      _chain.add(word);
      _previous = word;
      _current = (_current + 1) % _players;
      _error = null;
      _controller.clear();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GamePage(
      title: 'الحرف الأخير',
      companionMood: _error != null
          ? QaadaChechiaCompanionMood.worried
          : QaadaChechiaCompanionMood.thinking,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text(
                'لاعبين',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              ),
              for (var n = 2; n <= 6; n++)
                QaadaSelectionPop(
                  selected: _players == n,
                  child: ChoiceChip(
                    label: Text('$n'),
                    selected: _players == n,
                    onSelected: (_) => setState(() {
                      _players = n;
                      _current = 0;
                    }),
                  ),
                ),
            ],
          ),
          const Spacer(),
          Text(
            'الدور على',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16, color: AppColors.ink),
          ),
          QaadaTurnBanner(
            text: 'الدور على ${_name(_current)}',
            icon: Icons.person_rounded,
            color: AppColors.blue,
          ),
          const SizedBox(height: 8),
          QaadaPhaseSwitcher(
            duration: AppMotion.phase,
            slide: const Offset(0, 10),
            child: Text(
              _name(_current),
              key: ValueKey<int>(_current),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.w900,
                color: AppColors.blue,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              PaperCard(
                key: ValueKey<String>(_previous),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'الكلمة اللي قبل',
                      style: TextStyle(
                        fontSize: 14,
                        color: AppColors.onSurfaceMuted,
                      ),
                    ),
                    const SizedBox(height: 4),
                    QaadaPhaseSwitcher(
                      duration: AppMotion.phase,
                      slide: const Offset(0, 12),
                      child: Text(
                        _previous,
                        key: ValueKey<String>(_previous),
                        style: const TextStyle(
                          fontSize: 34,
                          fontWeight: FontWeight.w900,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    QaadaPulse(
                      maxScale: 1.04,
                      child: Text(
                        'لازم تبدا بـ «$_requiredLetter»',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.red,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                top: -30,
                child: QaadaSparkleBurst(trigger: _successSerial),
              ),
            ],
          ),
          if (_hints.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              'أمثلة من بنك الكلمات: ${_hints.join('، ')}',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.onSurfaceMuted,
              ),
            ),
          ],
          const SizedBox(height: 18),
          QaadaShake(
            trigger: _errorSerial,
            child: TextField(
              controller: _controller,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submit(),
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
              decoration: InputDecoration(
                filled: true,
                fillColor: Colors.white,
                hintText: 'اكتب كلمة…',
                errorText: _error,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          BigButton(
              label: 'سجّل', onPressed: _submit, icon: Icons.check_rounded),
          const Spacer(),
          if (_chain.length > 1)
            Wrap(
              spacing: 6,
              alignment: WrapAlignment.center,
              children: [
                for (var i = 0; i < _chain.reversed.take(5).length; i++)
                  QaadaEntrance(
                    index: i,
                    offset: const Offset(0, 8),
                    child: Chip(
                      label: Text(
                        _chain.reversed.take(5).toList().reversed.elementAt(i),
                      ),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
