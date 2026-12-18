import '../flutter_material.dart';

import '../data/game_results.dart';
import '../theme.dart';
import '../utils/result_share.dart';
import '../widgets/animated_background.dart';
import '../widgets/fun_motion.dart' show showQaadaDialog;
import '../widgets/scale_down_row.dart';
import '../games/game_ui.dart' show PaperCard;

class RoundsHistoryScreen extends StatelessWidget {
  const RoundsHistoryScreen({super.key});

  Future<void> _confirmClear(BuildContext context) async {
    final confirmed = await showQaadaDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('نمسحو السجل؟'),
        content: const Text(
          'السجل والإنجازات وأفضل النتائج الكل باش يتمسحو. عمرك ما ترجعهم.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('لا'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('إيه، امسح'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await GameResults.instance.clearAll();
    }
  }

  @override
  Widget build(BuildContext context) {
    final results = GameResults.instance;
    return Scaffold(
      appBar: AppBar(
        title: const Text('سجل الجولات'),
        actions: [
          ListenableBuilder(
            listenable: results,
            builder: (context, _) {
              if (results.history.isEmpty) return const SizedBox.shrink();
              return IconButton(
                tooltip: 'امسح السجل',
                onPressed: () => _confirmClear(context),
                icon: const Icon(Icons.delete_outline_rounded),
              );
            },
          ),
        ],
      ),
      body: AnimatedBackground(
        gradient: AppGradients.surface,
        child: SafeArea(
          child: ListenableBuilder(
            listenable: results,
            builder: (context, _) {
              final history = results.history;
              if (history.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpace.xl),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.history_rounded,
                          size: 64,
                          color: AppColors.primary,
                        ),
                        const SizedBox(height: AppSpace.md),
                        Text(
                          'ما زال ما لعبتش جولة كاملة.',
                          textAlign: TextAlign.center,
                          style: AppType.title.copyWith(
                            color: AppColors.onSurface,
                          ),
                        ),
                        const SizedBox(height: AppSpace.sm),
                        Text(
                          'كي تكمّل لعبة، النتيجة والفرق والنقاط تتسجّل هنا.',
                          textAlign: TextAlign.center,
                          style: AppType.body.copyWith(
                            color: AppColors.onSurfaceMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }
              return ListView(
                padding: const EdgeInsets.all(AppSpace.lg),
                children: [
                  _HistorySummary(
                    rounds: results.completedRounds,
                    wins: results.totalWins,
                    streak: results.dailyStreak(),
                    bestCount: results.bestScores.length,
                  ),
                  const SizedBox(height: AppSpace.lg),
                  for (final round in history)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpace.md),
                      child: _RoundTile(round: round),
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

class _HistorySummary extends StatelessWidget {
  const _HistorySummary({
    required this.rounds,
    required this.wins,
    required this.streak,
    required this.bestCount,
  });

  final int rounds;
  final int wins;
  final int streak;
  final int bestCount;

  @override
  Widget build(BuildContext context) {
    final stats = <(String, String, IconData)>[
      ('جولات', '$rounds', Icons.sports_esports_rounded),
      ('انتصارات', '$wins', Icons.emoji_events_rounded),
      ('سلسلة اليوم', '$streak', Icons.local_fire_department_rounded),
      ('ألعاب', '$bestCount', Icons.style_rounded),
    ];
    return Wrap(
      spacing: AppSpace.sm,
      runSpacing: AppSpace.sm,
      children: [
        for (final stat in stats)
          Container(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AppSpace.md,
              vertical: AppSpace.sm,
            ),
            decoration: BoxDecoration(
              color: AppColors.surfaceRaised,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: AppColors.outline),
            ),
            child: ScaleDownRow(
              children: [
                Icon(stat.$3, color: AppColors.primary, size: 18),
                const SizedBox(width: AppSpace.xs),
                Text(
                  '${stat.$2} ${stat.$1}',
                  style: AppType.label.copyWith(
                    color: AppColors.onSurface,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _RoundTile extends StatelessWidget {
  const _RoundTile({required this.round});

  final GameRoundRecord round;

  String get _dateLabel {
    final date = round.playedAt;
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '${date.year}/${date.month.toString().padLeft(2, '0')}/'
        '${date.day.toString().padLeft(2, '0')} · $hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    final scoresText =
        round.teams.length == round.scores.length && round.teams.isNotEmpty
            ? [
                for (var i = 0; i < round.teams.length; i++)
                  '${round.teams[i]}: ${round.scores[i]}',
              ].join(' · ')
            : null;
    return PaperCard(
      padding: const EdgeInsets.all(AppSpace.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            child: Icon(
              round.won
                  ? Icons.emoji_events_rounded
                  : Icons.sports_esports_rounded,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(width: AppSpace.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  round.gameTitle,
                  style: AppType.bodyStrong.copyWith(
                    color: AppColors.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  round.summary,
                  style: AppType.body.copyWith(color: AppColors.onSurface),
                ),
                if (scoresText != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    scoresText,
                    style: AppType.label.copyWith(
                      color: AppColors.onSurfaceMuted,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpace.xs),
                Text(
                  _dateLabel,
                  style: AppType.label.copyWith(
                    color: AppColors.onSurfaceMuted,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            key: ValueKey<String>('share-round-${round.id}'),
            tooltip: 'شارك النتيجة',
            onPressed: () => shareResultWithFeedback(
              context,
              ResultShareData.fromRound(round),
            ),
            icon: const Icon(Icons.share_rounded),
            color: AppColors.primary,
          ),
        ],
      ),
    );
  }
}
