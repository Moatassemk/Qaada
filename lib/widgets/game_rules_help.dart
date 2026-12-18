import 'package:flutter/material.dart';

import '../data/game_rules.dart';
import '../screens/game_rules_screen.dart';
import '../theme.dart';
import '../utils/animations.dart';
import 'fun_motion.dart';

/// زرّ «؟» موحّد يفتح قواعد اللعبة الحالية.
class GameRulesHelpButton extends StatelessWidget {
  const GameRulesHelpButton({
    super.key,
    required this.title,
    this.color = AppColors.primary,
    this.filled = false,
  });

  final String title;
  final Color color;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final ruleTitle = gameRuleTitleFor(title);
    if (ruleTitle == null) return const SizedBox.shrink();
    return QaadaPressable(
      haptic: true,
      child: IconButton(
        tooltip: 'القواعد',
        onPressed: () => openGameRules(context, ruleTitle),
        constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
        icon: Container(
          width: 36,
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: filled ? color : color.withValues(alpha: 0.10),
            shape: BoxShape.circle,
            border: Border.all(color: color.withValues(alpha: 0.35)),
          ),
          child: Text(
            '؟',
            style: AppType.title.copyWith(
              color: filled ? AppColors.onPrimary : color,
              fontWeight: FontWeight.w900,
              fontSize: 18,
              height: 1.1,
            ),
          ),
        ),
      ),
    );
  }
}

/// يفتح صفحة القواعد على لعبة معيّنة.
void openGameRules(BuildContext context, String? title) {
  Navigator.of(context).push(
    QaadaPageRoute<void>(
      builder: (_) => GameRulesScreen(initialGameTitle: title),
    ),
  );
}
