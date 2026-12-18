import '../flutter_material.dart';

import '../data/game_results.dart';
import '../theme.dart';
import '../widgets/animated_background.dart';
import '../games/game_ui.dart' show PaperCard;

class AchievementsScreen extends StatelessWidget {
  const AchievementsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final results = GameResults.instance;
    return Scaffold(
      appBar: AppBar(title: const Text('إنجازاتي')),
      body: AnimatedBackground(
        gradient: AppGradients.surface,
        child: SafeArea(
          child: ListenableBuilder(
            listenable: results,
            builder: (context, _) {
              final unlocked = results.unlockedAchievementIds;
              final items = [
                for (final definition in achievementDefinitions)
                  (
                    definition,
                    definition.earnedBy(results),
                    definition.progress(results),
                  ),
              ];
              return ListView(
                padding: const EdgeInsets.all(AppSpace.lg),
                children: [
                  Container(
                    padding: const EdgeInsets.all(AppSpace.md),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.25),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.military_tech_rounded,
                          color: AppColors.accentGold,
                          size: 32,
                        ),
                        const SizedBox(width: AppSpace.sm),
                        Expanded(
                          child: Text(
                            'فتحت ${unlocked.length} من '
                            '${achievementDefinitions.length} إنجاز.',
                            style: AppType.bodyStrong.copyWith(
                              color: AppColors.onSurface,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpace.lg),
                  for (final item in items)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpace.md),
                      child: _AchievementTile(
                        definition: item.$1,
                        earned: item.$2,
                        progress: item.$3,
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _AchievementTile extends StatelessWidget {
  const _AchievementTile({
    required this.definition,
    required this.earned,
    required this.progress,
  });

  final AchievementDefinition definition;
  final bool earned;
  final int progress;

  IconData get _icon {
    return switch (definition.iconName) {
      'flag' => Icons.flag_rounded,
      'trophy' => Icons.emoji_events_rounded,
      'star' => Icons.star_rounded,
      'explore' => Icons.explore_rounded,
      'fire' => Icons.local_fire_department_rounded,
      'check' => Icons.verified_rounded,
      _ => Icons.military_tech_rounded,
    };
  }

  @override
  Widget build(BuildContext context) {
    final tint = earned ? AppColors.primary : AppColors.onSurfaceMuted;
    final clampedProgress = progress.clamp(0, definition.target);
    final ratio = definition.target == 0
        ? 0.0
        : (clampedProgress / definition.target).clamp(0.0, 1.0);
    return Semantics(
      label: earned
          ? '${definition.title} — مفتوح'
          : '${definition.title} — $clampedProgress من '
              '${definition.target}',
      child: PaperCard(
        padding: const EdgeInsets.all(AppSpace.md),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: tint.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(color: tint.withValues(alpha: 0.35)),
              ),
              child: Icon(_icon, color: tint, size: 28),
            ),
            const SizedBox(width: AppSpace.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          definition.title,
                          style: AppType.bodyStrong.copyWith(
                            color: AppColors.onSurface,
                          ),
                        ),
                      ),
                      if (earned)
                        const Icon(
                          Icons.verified_rounded,
                          color: AppColors.success,
                          size: 20,
                        ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    definition.description,
                    style: AppType.label.copyWith(
                      color: AppColors.onSurfaceMuted,
                    ),
                  ),
                  const SizedBox(height: AppSpace.xs),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      value: ratio,
                      minHeight: 6,
                      color: earned ? AppColors.success : AppColors.primary,
                      backgroundColor: AppColors.surfaceSunken,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    earned
                        ? 'مفتوح ✓'
                        : '$clampedProgress / ${definition.target}',
                    style: AppType.label.copyWith(
                      color:
                          earned ? AppColors.success : AppColors.onSurfaceMuted,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
