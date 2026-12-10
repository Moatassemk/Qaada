import 'package:flutter/material.dart';

import '../theme.dart';

/// صف فيه كل الفرق ونقاطهم، والفريق اللي دورو يتبرز.
class ScoreBoard extends StatelessWidget {
  const ScoreBoard({
    super.key,
    required this.teamNames,
    required this.scores,
    required this.currentTeam,
  });

  final List<String> teamNames;
  final List<int> scores;
  final int currentTeam;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < teamNames.length; i++)
          Expanded(
            child: _TeamTile(
              name: teamNames[i],
              score: scores[i],
              color: AppColors.teams[i % AppColors.teams.length],
              active: i == currentTeam,
            ),
          ),
      ],
    );
  }
}

class _TeamTile extends StatelessWidget {
  const _TeamTile({
    required this.name,
    required this.score,
    required this.color,
    required this.active,
  });

  final String name;
  final int score;
  final Color color;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final foreground = active ? onColor(color) : AppColors.ink;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      margin: const EdgeInsets.symmetric(horizontal: 4),
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: BoxDecoration(
        color: active ? color : color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color, width: active ? 3 : 1.5),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: foreground,
            ),
          ),
          const SizedBox(height: 2),
          TweenAnimationBuilder<double>(
            key: ValueKey<int>(score),
            tween: Tween<double>(begin: 1.3, end: 1),
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
            builder: (context, value, child) =>
                Transform.scale(scale: value, child: child),
            child: Text(
              '$score',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w900,
                color: foreground,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
