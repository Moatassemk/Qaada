import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';

import '../design/brand/qaada_mascot.dart';
import '../design/brand/qaada_wordmark.dart';
import '../games/game_ui.dart';
import '../games/games_hub_screen.dart';
import '../settings_controller.dart';
import '../theme.dart';
import '../utils/animations.dart';
import '../utils/settings_feedback.dart';
import '../widgets/animated_background.dart';
import '../widgets/staggered_list.dart';
import 'settings_screen.dart';
import 'style_specimen_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: AnimatedBackground(
        gradient: AppGradients.primary,
        child: SafeArea(child: _HomeContent()),
      ),
    );
  }
}

void _showSettingsSheet(BuildContext context, VoidCallback openSettings) {
  final settings = SettingsController.instance;
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.transparent,
    builder: (sheetContext) => SafeArea(
      child: Container(
        padding: const EdgeInsetsDirectional.fromSTEB(
          AppSpace.lg,
          AppSpace.lg,
          AppSpace.lg,
          AppSpace.md,
        ),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.lg),
          ),
        ),
        child: ListenableBuilder(
          listenable: settings,
          builder: (context, _) => Material(
            color: AppColors.transparent,
            child: Column(
              mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'الإعدادات',
                style: AppType.sectionTitle.copyWith(
                  color: AppColors.onSurface,
                ),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  'الصوت',
                  style: AppType.bodyStrong.copyWith(
                    color: AppColors.onSurface,
                  ),
                ),
                value: settings.soundOn,
                onChanged: (value) => persistSetting(
                  context,
                  () => settings.setSoundOn(value),
                ),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  'الاهتزاز',
                  style: AppType.bodyStrong.copyWith(
                    color: AppColors.onSurface,
                  ),
                ),
                value: settings.hapticsOn,
                onChanged: (value) => persistSetting(
                  context,
                  () => settings.setHapticsOn(value),
                ),
              ),
              TextButton(
                onPressed: () {
                  Navigator.of(sheetContext).pop();
                  openSettings();
                },
                child: const Text('إعدادات أخرى'),
              ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _HomeContent extends StatelessWidget {
  const _HomeContent();

  void _openSettings(BuildContext context) {
    Navigator.of(context).push(
      QaadaPageRoute<void>(builder: (_) => const SettingsScreen()),
    );
  }

  void _showSettings(BuildContext context) =>
      _showSettingsSheet(context, () => _openSettings(context));

  void _openSpecimen(BuildContext context) {
    Navigator.of(context).push(
      QaadaPageRoute<void>(builder: (_) => const StyleSpecimenScreen()),
    );
  }

  void _showRules(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.transparent,
      builder: (_) => const _RulesSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: IntrinsicHeight(
            child: Padding(
              padding: AppSpace.screen,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: StaggeredItem(
                      index: 0,
                      child: IconButton(
                        tooltip: 'الإعدادات',
                        onPressed: () => _showSettings(context),
                        icon: Container(
                          padding: const EdgeInsets.all(AppSpace.sm),
                          decoration: BoxDecoration(
                            color: AppColors.onPrimary.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(AppRadius.sm),
                            border: Border.all(
                              color: AppColors.onPrimary.withValues(alpha: 0.3),
                            ),
                          ),
                          child: const Icon(
                            Icons.settings_rounded,
                            color: AppColors.onPrimary,
                            size: AppIconSize.md,
                          ),
                        ),
                        constraints: const BoxConstraints(
                          minWidth: 48,
                          minHeight: 48,
                        ),
                      ),
                    ),
                  ),
                  const Spacer(),
                  const StaggeredItem(
                    index: 1,
                    child: Center(
                      child: QaadaMascot(size: 128, pose: MascotPose.neutral),
                    ),
                  ),
                  const SizedBox(height: AppSpace.md),
                  StaggeredItem(
                    index: 2,
                    child: Center(
                      child: GestureDetector(
                        onLongPress:
                            kDebugMode ? () => _openSpecimen(context) : null,
                        child: const QaadaWordmark(
                          height: 64,
                          color: AppColors.onPrimary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpace.sm),
                  StaggeredItem(
                    index: 3,
                    child: Text(
                      'لعبة اللمّة بالدارجة',
                      textAlign: TextAlign.center,
                      style: AppType.title.copyWith(
                        color: AppColors.onPrimary,
                      ),
                    ),
                  ),
                  const Spacer(),
                  StaggeredItem(
                    index: 4,
                    child: BigButton(
                      label: 'ابدا اللعب',
                      variant: BigButtonVariant.gold,
                      icon: directionalForwardIcon(Directionality.of(context)),
                      iconPosition: IconPosition.end,
                      onPressed: () => Navigator.of(context).push(
                        QaadaPageRoute<void>(
                          builder: (_) => const GamesHubScreen(),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpace.md),
                  StaggeredItem(
                    index: 5,
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.onPrimary,
                        side: const BorderSide(
                          color: AppColors.onPrimary,
                          width: AppStroke.md,
                        ),
                        minimumSize: const Size(double.infinity, 60),
                        shape: const RoundedRectangleBorder(
                          borderRadius: BorderRadius.all(
                            Radius.circular(AppRadius.md),
                          ),
                        ),
                      ),
                      onPressed: () => _showRules(context),
                      child: const Text('كيفاش نلعبو؟'),
                    ),
                  ),
                  const SizedBox(height: AppSpace.lg),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RulesSheet extends StatelessWidget {
  const _RulesSheet();

  static const List<(String, String, IconData, Color)> _steps = [
    (
      'اشرح',
      'اشرح الكلمة لفريقك من غير ما تقول الكلمات الممنوعة، '
          'ولا الكلمة نفسها ولا جزء منها.',
      Icons.record_voice_over_rounded,
      AppColors.cardTaboo,
    ),
    (
      'خمّن',
      'مثّل الموقف من غير ما تحكي حتّى كلمة، وفريقك يخمّن.',
      Icons.theater_comedy_rounded,
      AppColors.accentGold,
    ),
    (
      'اجمع النقاط',
      'صحيح يزيد نقطة. فوّت ينقّص نقطة. قالها ينقّص نقطة. '
          'النقاط ما تنزلش تحت 0.',
      Icons.emoji_events_rounded,
      AppColors.success,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.88,
        ),
        child: Container(
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(AppRadius.lg),
            ),
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsetsDirectional.fromSTEB(
              AppSpace.xl,
              AppSpace.md,
              AppSpace.xl,
              AppSpace.xl,
            ),
            child: Column(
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
                const SizedBox(height: AppSpace.lg),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(AppSpace.md),
                      decoration: BoxDecoration(
                        gradient: AppGradients.gold,
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                      ),
                      child: const Icon(
                        Icons.menu_book_rounded,
                        color: AppColors.onPrimaryDeep,
                        size: AppIconSize.md,
                      ),
                    ),
                    const SizedBox(width: AppSpace.md),
                    Expanded(
                      child: Text(
                        'كيفاش نلعبو؟',
                        style: AppType.headline.copyWith(
                          color: AppColors.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpace.md),
                for (var index = 0; index < _steps.length; index++)
                  _RuleStep(
                    number: index + 1,
                    title: _steps[index].$1,
                    body: _steps[index].$2,
                    icon: _steps[index].$3,
                    color: _steps[index].$4,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RuleStep extends StatelessWidget {
  const _RuleStep({
    required this.number,
    required this.title,
    required this.body,
    required this.icon,
    required this.color,
  });

  final int number;
  final String title;
  final String body;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.md),
      child: PaperCard(
        padding: const EdgeInsets.all(AppSpace.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: Icon(icon, color: color, size: AppIconSize.md),
            ),
            const SizedBox(width: AppSpace.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$number. $title',
                    style: AppType.bodyStrong.copyWith(color: color),
                  ),
                  const SizedBox(height: AppSpace.xs),
                  Text(
                    body,
                    style: AppType.body.copyWith(color: AppColors.onSurface),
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
