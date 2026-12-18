import '../flutter_material.dart';

import '../data/game_rules.dart';
import '../theme.dart';
import '../widgets/fun_motion.dart' show showQaadaBottomSheet;
import '../widgets/game_rule_view.dart';

/// ورقة قواعد اللعبة الحالية: يفتحها زر «؟» من داخل شاشة اللعب.
Future<void> showGameRulesSheet(
  BuildContext context, {
  String? gameId,
  String? title,
}) async {
  final rule = gameRuleFor(id: gameId, title: title);
  await showQaadaBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.transparent,
    builder: (sheetContext) => SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.86,
        ),
        child: Container(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppSpace.lg,
            AppSpace.md,
            AppSpace.lg,
            AppSpace.lg,
          ),
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(AppRadius.lg),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.outlineStrong,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: AppSpace.md),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(AppSpace.sm),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                    child: const Icon(
                      Icons.menu_book_rounded,
                      color: AppColors.primary,
                      size: AppIconSize.md,
                    ),
                  ),
                  const SizedBox(width: AppSpace.sm),
                  Expanded(
                    child: Text(
                      'قواعد ${rule.title}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppType.sectionTitle.copyWith(
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'سكّر',
                    onPressed: () => Navigator.of(sheetContext).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.sm),
              Flexible(
                child: SingleChildScrollView(
                  child: GameRuleView(rule: rule, compact: true),
                ),
              ),
              const SizedBox(height: AppSpace.sm),
              FilledButton(
                onPressed: () => Navigator.of(sheetContext).pop(),
                child: const Text('فهمت، نكمّلو'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// زر «؟» صغير موحّد داخل شاشات اللعب.
class InGameHelpButton extends StatelessWidget {
  const InGameHelpButton({
    super.key,
    this.gameId,
    this.title,
    this.foreground = AppColors.cardFace,
    this.background = AppColors.transparent,
  });

  final String? gameId;
  final String? title;
  final Color foreground;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'قواعد اللعبة',
      onPressed: () =>
          showGameRulesSheet(context, gameId: gameId, title: title),
      constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
      style: IconButton.styleFrom(backgroundColor: background),
      icon: Icon(Icons.help_outline_rounded, color: foreground, size: 24),
    );
  }
}
