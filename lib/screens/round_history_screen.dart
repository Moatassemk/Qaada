import 'package:flutter/material.dart';

import '../data/round_history.dart';
import '../games/game_ui.dart';
import '../theme.dart';
import '../widgets/animated_background.dart';
import '../widgets/fun_motion.dart';

/// سجل الجولات السابقة: اللعبة، الفرق، النقاط، والرابح.
class RoundHistoryScreen extends StatefulWidget {
  const RoundHistoryScreen({super.key});

  @override
  State<RoundHistoryScreen> createState() => _RoundHistoryScreenState();
}

class _RoundHistoryScreenState extends State<RoundHistoryScreen> {
  @override
  void initState() {
    super.initState();
    RoundHistory.load();
  }

  String _formatDate(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '${date.year}/$month/$day — $hour:$minute';
  }

  Future<void> _clear() async {
    final ok = await showQaadaDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('نمسحو سجل الجولات؟'),
        content: const Text('السجل كامل باش يتمحى من التليفون.'),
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
    if (ok == true) await RoundHistory.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('سجل الجولات'),
        actions: [
          IconButton(
            tooltip: 'امسح السجل',
            onPressed: _clear,
            icon: const Icon(Icons.delete_outline_rounded),
          ),
        ],
      ),
      body: AnimatedBackground(
        gradient: AppGradients.surface,
        child: SafeArea(
          child: ListenableBuilder(
            listenable: RoundHistory.notifier,
            builder: (context, _) {
              final rounds = RoundHistory.notifier.value;
              if (rounds.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpace.xl),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const QaadaChechiaCompanion(
                          size: 96,
                          mood: QaadaChechiaCompanionMood.thinking,
                          phrase: 'مازال ما لعبتوش!',
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'ما فماش جولات مسجّلة',
                          style: AppType.title.copyWith(
                            color: AppColors.primaryDeep,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'كي تكمّل جولة، تلقى نتيجتها هنا.',
                          textAlign: TextAlign.center,
                          style: AppType.bodySmall.copyWith(
                            color: AppColors.onSurfaceMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }
              return ListView.separated(
                padding: const EdgeInsets.all(AppSpace.lg),
                itemCount: rounds.length,
                separatorBuilder: (_, __) => const SizedBox(height: AppSpace.md),
                itemBuilder: (context, index) {
                  final round = rounds[index];
                  return PaperCard(
                    variant: PaperCardVariant.standard,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: AppColors.primary.withValues(alpha: 0.10),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.sports_esports_rounded,
                                color: AppColors.primary,
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    round.game,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppType.title.copyWith(
                                      color: AppColors.primaryDeep,
                                      fontSize: 17,
                                    ),
                                  ),
                                  Text(
                                    _formatDate(round.date),
                                    style: AppType.label.copyWith(
                                      color: AppColors.onSurfaceMuted,
                                      fontSize: 11.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (round.winner != null)
                              Container(
                                padding: const EdgeInsetsDirectional.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.accentGold
                                      .withValues(alpha: 0.22),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.emoji_events_rounded,
                                      color: AppColors.goldDeep,
                                      size: 14,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      round.winner!,
                                      style: AppType.label.copyWith(
                                        color: AppColors.primaryDeep,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 11.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                        if (round.teams.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              for (var i = 0;
                                  i < round.teams.length &&
                                      i < round.scores.length;
                                  i++)
                                Container(
                                  padding: const EdgeInsetsDirectional.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.surfaceSunken,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(color: AppColors.outline),
                                  ),
                                  child: Text(
                                    '${round.teams[i]}: ${round.scores[i]}',
                                    style: AppType.label.copyWith(
                                      color: AppColors.onSurface,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ],
                        if (round.detail.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(
                            round.detail,
                            style: AppType.bodySmall.copyWith(
                              color: AppColors.onSurfaceMuted,
                            ),
                          ),
                        ],
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}
