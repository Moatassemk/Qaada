import 'package:flutter/material.dart';

import '../theme.dart';
import 'fun_motion.dart';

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
    Widget tile(int i) => QaadaEntrance(
          index: i,
          offset: const Offset(0, 10),
          child: _TeamTile(
            index: i,
            name: teamNames[i],
            score: scores[i],
            active: i == currentTeam,
            targetScore: targetScore,
          ),
        );

    if (teamNames.length <= 2) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < teamNames.length; i++) Expanded(child: tile(i))
        ],
      );
    }

    // Three or four teams: two rows keep the names readable on a phone.
    return LayoutBuilder(
      builder: (context, constraints) {
        final half = constraints.maxWidth / 2;
        return Wrap(
          runSpacing: AppSpace.xs,
          children: [
            for (var i = 0; i < teamNames.length; i++)
              SizedBox(width: half, child: tile(i)),
          ],
        );
      },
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
    final progress =
        targetScore == null || targetScore! <= 0 ? 0.0 : score / targetScore!;

    return AnimatedContainer(
      duration: qaadaReduceMotion(context) ? Duration.zero : AppMotion.phase,
      curve: Curves.easeOutCubic,
      margin: const EdgeInsetsDirectional.symmetric(horizontal: 4),
      padding: const EdgeInsetsDirectional.fromSTEB(10, 8, 10, 9),
      decoration: BoxDecoration(
        color: active ? team.color : AppColors.surfaceRaised,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(
          color: active ? team.color : AppColors.outline,
          width: AppStroke.hairline,
        ),
        boxShadow: [
          if (active)
            BoxShadow(
              color: AppColors.primaryDeep.withValues(alpha: 0.22),
              blurRadius: 0,
              offset: const Offset(0, 3),
            ),
          ...AppElevation.level1,
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              TeamMark(
                teamIndex: index,
                size: 11,
                color: foreground,
              ),
              const SizedBox(width: 5),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    name,
                    maxLines: 1,
                    style: AppType.label.copyWith(
                      color: foreground,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: QaadaCountUp(
              value: score,
              semanticLabel: 'نقاط $name $score',
              style: AppType.score.copyWith(
                color: foreground,
                fontSize: 26,
              ),
            ),
          ),
          if (targetScore != null) ...[
            const SizedBox(height: 5),
            QaadaAnimatedProgress(
              value: progress,
              minHeight: 5,
              color: active ? AppColors.accentGold : team.color,
              backgroundColor: active
                  ? foreground.withValues(alpha: 0.22)
                  : AppColors.surfaceSunken,
            ),
          ],
        ],
      ),
    );
  }
}
