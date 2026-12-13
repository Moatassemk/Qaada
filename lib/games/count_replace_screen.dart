import 'dart:math';

import 'package:flutter/material.dart';

import '../data/party_content.dart';
import '../theme.dart';
import 'game_ui.dart';

final Random _random = Random();

/// عدّ وبدّل: قاعدة تتغيّر كل دور من pool كبير.
class CountReplaceScreen extends StatefulWidget {
  const CountReplaceScreen({super.key});

  @override
  State<CountReplaceScreen> createState() => _CountReplaceScreenState();
}

class _CountReplaceScreenState extends State<CountReplaceScreen> {
  int _number = 1;
  bool _showAnswer = false;
  late CountReplacePrompt _prompt;

  @override
  void initState() {
    super.initState();
    _prompt = countReplacePrompts[_random.nextInt(countReplacePrompts.length)];
  }

  bool _mustReplace(int n) => _prompt.mustReplace(n);

  void _newRule() {
    setState(() {
      _prompt =
          countReplacePrompts[_random.nextInt(countReplacePrompts.length)];
      _number = 1;
      _showAnswer = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final replace = _mustReplace(_number);
    return GamePage(
      title: 'عدّ وبدّل',
      child: Column(
        children: [
          GameHint(_prompt.instruction),
          const Spacer(),
          PaperCard(
            borderColor: AppColors.blue,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'الرقم',
                  style: TextStyle(
                    fontSize: 18,
                    color: AppColors.onSurfaceMuted,
                  ),
                ),
                Text(
                  '$_number',
                  style: const TextStyle(
                    fontSize: 96,
                    fontWeight: FontWeight.w900,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 8),
                AnimatedSwitcher(
                  duration: AppMotion.fast,
                  child: _showAnswer
                      ? Text(
                          replace ? _prompt.word : '$_number',
                          key: ValueKey<String>('$replace-$_number'),
                          style: TextStyle(
                            fontSize: 40,
                            fontWeight: FontWeight.w900,
                            color: replace ? AppColors.red : AppColors.green,
                          ),
                        )
                      : const Text(
                          '؟',
                          style: TextStyle(
                            fontSize: 40,
                            fontWeight: FontWeight.w900,
                            color: AppColors.onSurfaceMuted,
                          ),
                        ),
                ),
              ],
            ),
          ),
          const Spacer(),
          OutlinedButton.icon(
            onPressed: () => setState(() => _showAnswer = !_showAnswer),
            icon: Icon(
              _showAnswer
                  ? Icons.visibility_off_rounded
                  : Icons.visibility_rounded,
            ),
            label: Text(_showAnswer ? 'خبّي الجواب' : 'ورّي الجواب'),
          ),
          const SizedBox(height: 10),
          BigButton(
            label: 'الرقم اللي بعدو',
            onPressed: () => setState(() {
              _number++;
              _showAnswer = false;
            }),
            icon: directionalForwardIcon(Directionality.of(context)),
            iconTextDirection: TextDirection.ltr,
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: _newRule,
            child: const Text('قاعدة جديدة ونعاودو من 1'),
          ),
        ],
      ),
    );
  }
}
