import 'package:flutter/material.dart';

import '../theme.dart';

/// صف فيه كل الفرق ونقاطهم، والفريق اللي دورو يتبرز.
/// كل فريق عندو لون وشكل باش يتعرّف عليه بلا ألوان.
class ScoreBoard extends StatelessWidget {
  const ScoreBoard({
    super.key,
    required this.teamNames,
    required this.scores,
    required this.currentTeam,
    this.targetScore,
  });

  final List<String> teamNames;
  final List<int> scores;
  final int currentTeam;
  final int? targetScore;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < teamNames.length; i++)
          Expanded(
            child: _TeamTile(
              index: i,
              name: teamNames[i],
              score: scores[i],
              active: i == currentTeam,
              targetScore: targetScore,
            ),
          ),
      ],
    );
  }
}

class _TeamTile extends StatelessWidget {
  const _TeamTile({
    required this.index,
    required this.name,
    required this.score,
    required this.active,
    required this.targetScore,
  });

  final int index;
  final String name;
  final int score;
  final bool active;
  final int? targetScore;

  @override
  Widget build(BuildContext context) {
    final team = AppTeams.team(index);
    final foreground = active ? team.onColor : AppColors.onSurface;

    return Container(
      margin: const EdgeInsetsDirectional.symmetric(horizontal: AppSpace.xs),
      padding: const EdgeInsetsDirectional.symmetric(
        vertical: AppSpace.sm,
        horizontal: AppSpace.xs,
      ),
      decoration: BoxDecoration(
        color: active ? team.color : team.color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(
          color: active ? team.onColor : team.color,
          width: AppStroke.md,
        ),
        boxShadow: active ? AppElevation.level1 : AppElevation.level0,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              TeamMark(
                teamIndex: index,
                size: 10,
                color: foreground,
              ),
              const SizedBox(width: AppSpace.xs),
              Flexible(
                child: Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppType.label.copyWith(
                    color: foreground,
                    fontWeight: active ? FontWeight.w800 : FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.xs),
          AnimatedSwitcher(
            duration: context.motionDuration(AppMotion.short),
            switchInCurve: AppMotion.cardSwapCurve,
            switchOutCurve: AppMotion.cardSwapCurve,
            transitionBuilder: (child, animation) =>
                FadeTransition(opacity: animation, child: child),
            child: Text(
              '$score',
              key: ValueKey<int>(score),
              style: AppType.score.copyWith(color: foreground),
            ),
          ),
          if (targetScore != null) ...[
            const SizedBox(height: AppSpace.xs),
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.pill),
              child: LinearProgressIndicator(
                value: targetScore! <= 0
                    ? 1
                    : (score / targetScore!).clamp(0.0, 1.0),
                minHeight: 3,
                backgroundColor: foreground.withValues(alpha: 0.18),
                valueColor: AlwaysStoppedAnimation<Color>(
                  active ? team.onColor : team.color,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
