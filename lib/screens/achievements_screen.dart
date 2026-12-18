import 'package:flutter/material.dart';

import '../data/achievements.dart';
import '../data/game_stats.dart';
import '../data/round_history.dart';
import '../games/game_ui.dart';
import '../theme.dart';
import '../widgets/animated_background.dart';
import '../widgets/fun_motion.dart';

/// الإنجازات والشارات: تتحدّث تلقائياً من إحصائيات اللعب والسجل.
class AchievementsScreen extends StatefulWidget {
  const AchievementsScreen({super.key});

  @override
  State<AchievementsScreen> createState() => _AchievementsScreenState();
}

class _AchievementsScreenState extends State<AchievementsScreen> {
  @override
  void initState() {
    super.initState();
    GameStats.load();
    RoundHistory.load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            QaadaChechiaCompanion(
              size: 36,
              mood: QaadaChechiaCompanionMood.cheer,
              phrases: ['شاراتك!', 'كمّل وربح!'],
            ),
            SizedBox(width: AppSpace.xs),
            Text('الإنجازات'),
          ],
        ),
      ),
      body: AnimatedBackground(
        gradient: AppGradients.surface,
        child: SafeArea(
          child: ListenableBuilder(
            listenable: Listenable.merge(
              [GameStats.notifier, RoundHistory.notifier],
            ),
            builder: (context, _) {
              final achievements = currentAchievements();
              final unlocked =
                  achievements.where((badge) => badge.unlocked).length;
              return ListView(
                padding: const EdgeInsets.all(AppSpace.lg),
                children: [
                  Container(
                    padding: const EdgeInsets.all(AppSpace.md),
                    decoration: BoxDecoration(
                      gradient: AppGradients.night,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.military_tech_rounded,
                          color: AppColors.accentGold,
                          size: 34,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '$unlocked من ${achievements.length} شارات',
                                style: AppType.title.copyWith(
                                  color: AppColors.jasmine,
                                  fontSize: 18,
                                ),
                              ),
                              Text(
                                'العب وربح باش تفتح الشارات الكل.',
                                style: AppType.label.copyWith(
                                  color: AppColors.jasmine
                                      .withValues(alpha: 0.78),
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpace.md),
                  for (final badge in achievements) ...[
                    _AchievementCard(badge: badge),
                    const SizedBox(height: AppSpace.sm),
                  ],
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _AchievementCard extends StatelessWidget {
  const _AchievementCard({required this.badge});

  final Achievement badge;

  @override
  Widget build(BuildContext context) {
    final unlocked = badge.unlocked;
    return PaperCard(
      variant: PaperCardVariant.standard,
      padding: const EdgeInsets.all(AppSpace.md),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: badge.color.withValues(alpha: unlocked ? 0.18 : 0.08),
              shape: BoxShape.circle,
              border: Border.all(
                color: badge.color.withValues(alpha: unlocked ? 0.6 : 0.2),
              ),
            ),
            child: Icon(
              unlocked ? badge.icon : Icons.lock_outline_rounded,
              color: unlocked ? badge.color : AppColors.outlineStrong,
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        badge.title,
                        style: AppType.bodyStrong.copyWith(
                          color: AppColors.onSurface,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    Text(
                      '${badge.current.clamp(0, badge.target)}/${badge.target}',
                      style: AppType.label.copyWith(
                        color: unlocked
                            ? AppColors.success
                            : AppColors.onSurfaceMuted,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  badge.description,
                  style: AppType.label.copyWith(
                    color: AppColors.onSurfaceMuted,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: badge.progress,
                    minHeight: 6,
                    backgroundColor: AppColors.surfaceSunken,
                    color: unlocked ? badge.color : badge.color.withValues(alpha: 0.5),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
