import '../flutter_material.dart';

import '../data/game_rules.dart';
import '../theme.dart';

/// عرض تفاصيل قاعدة لعبة: ملخّص، عدد اللاعبين/الوقت، خطوات، ونصائح.
class GameRuleView extends StatelessWidget {
  const GameRuleView({super.key, required this.rule, this.compact = false});

  final GameRuleInfo rule;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          rule.summary,
          style: AppType.body.copyWith(color: AppColors.onSurface),
        ),
        const SizedBox(height: AppSpace.sm),
        Wrap(
          spacing: AppSpace.xs,
          runSpacing: AppSpace.xs,
          children: [
            _InfoChip(icon: Icons.groups_rounded, label: rule.players),
            _InfoChip(icon: Icons.timer_outlined, label: rule.duration),
          ],
        ),
        const SizedBox(height: AppSpace.md),
        for (var i = 0; i < rule.steps.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpace.sm),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 26,
                  height: 26,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '${i + 1}',
                    textDirection: TextDirection.ltr,
                    style: AppType.label.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpace.sm),
                Expanded(
                  child: Text(
                    rule.steps[i],
                    style:
                        (compact ? AppType.bodySmall : AppType.body).copyWith(
                      color: AppColors.onSurface,
                      height: 1.45,
                    ),
                  ),
                ),
              ],
            ),
          ),
        if (rule.tips.isNotEmpty) ...[
          const SizedBox(height: AppSpace.xs),
          Container(
            padding: const EdgeInsets.all(AppSpace.sm),
            decoration: BoxDecoration(
              color: AppColors.accentGold.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(AppRadius.sm),
              border: Border.all(
                color: AppColors.accentGold.withValues(alpha: 0.5),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final tip in rule.tips)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(
                      '💡 $tip',
                      style: AppType.bodySmall.copyWith(
                        color: AppColors.onSurface,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpace.sm,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: AppColors.surfaceSunken,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: AppColors.outline),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: AlignmentDirectional.centerStart,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: AppColors.primary),
            const SizedBox(width: 5),
            Text(
              label,
              style: AppType.label.copyWith(
                color: AppColors.onSurfaceMuted,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
