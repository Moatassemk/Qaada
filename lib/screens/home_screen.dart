import 'dart:math' as math;

import 'package:flutter/foundation.dart' show kDebugMode;
import '../flutter_material.dart';

import '../design/brand/qaada_logo.dart';
import '../games/daily_challenge_screen.dart';
import '../games/game_ui.dart';
import '../games/games_hub_screen.dart';
import '../quick_party/quick_party_screen.dart';
import '../settings_controller.dart';
import '../theme.dart';
import '../utils/animations.dart';
import '../utils/settings_feedback.dart';
import '../widgets/animated_background.dart';
import '../widgets/fun_motion.dart';
import '../widgets/qaada_band.dart';
import '../widgets/staggered_list.dart';
import 'achievements_screen.dart';
import 'print_cards_screen.dart';
import 'rounds_history_screen.dart';
import 'rules_page.dart';
import 'settings_screen.dart';
import 'style_specimen_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppColors.primaryDeep,
      body: AnimatedBackground(
        gradient: AppGradients.primary,
        child: Column(
          children: [
            Expanded(child: SafeArea(bottom: false, child: _HomeContent())),
            SafeArea(
              top: false,
              child: QaadaBand(height: 16, background: AppColors.surface),
            ),
          ],
        ),
      ),
    );
  }
}

void _showSettingsSheet(BuildContext context, VoidCallback openSettings) {
  final settings = SettingsController.instance;
  showQaadaBottomSheet<void>(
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
                QaadaSelectionPop(
                  selected: settings.soundOn,
                  child: SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      'الصوت',
                      style: AppType.bodyStrong.copyWith(
                        color: AppColors.onSurface,
                      ),
                    ),
                    value: settings.soundOn,
                    onChanged: (value) => persistSetting(
                        context, () => settings.setSoundOn(value)),
                  ),
                ),
                QaadaSelectionPop(
                  selected: settings.hapticsOn,
                  child: SwitchListTile(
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
                ),
                TextButton(
                  onPressed: () {
                    Navigator.of(sheetContext).pop();
                    openSettings();
                  },
                  child: const Text('بقية الإعدادات'),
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
    Navigator.of(context)
        .push(QaadaPageRoute<void>(builder: (_) => const SettingsScreen()));
  }

  void _showSettings(BuildContext context) =>
      _showSettingsSheet(context, () => _openSettings(context));

  void _openSpecimen(BuildContext context) {
    Navigator.of(
      context,
    ).push(QaadaPageRoute<void>(builder: (_) => const StyleSpecimenScreen()));
  }

  void _openRules(BuildContext context) {
    Navigator.of(context).push(
      QaadaPageRoute<void>(builder: (_) => const GameRulesPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact =
            constraints.maxHeight < 720 || constraints.maxWidth < 390;
        final logoSize =
            compact ? 188.0 : math.min(252.0, constraints.maxHeight * 0.34);
        final wordmarkHeight = compact ? 56.0 : 72.0;

        return SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: IntrinsicHeight(
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  AppSpace.xl,
                  AppSpace.sm,
                  AppSpace.xl,
                  AppSpace.lg,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: StaggeredItem(
                        index: 0,
                        child: _SettingsButton(
                          onPressed: () => _showSettings(context),
                        ),
                      ),
                    ),
                    const Spacer(),
                    StaggeredItem(
                      index: 1,
                      child: Center(
                        child: GestureDetector(
                          onLongPress:
                              kDebugMode ? () => _openSpecimen(context) : null,
                          child: QaadaLogoLockup(
                            markSize: logoSize,
                            wordmarkHeight: wordmarkHeight,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(height: compact ? AppSpace.md : AppSpace.lg),
                    StaggeredItem(
                      index: 2,
                      child: Center(
                        child: GestureDetector(
                          onLongPress:
                              kDebugMode ? () => _openSpecimen(context) : null,
                          child: const _HomeFeaturePill(),
                        ),
                      ),
                    ),
                    const Spacer(),
                    SizedBox(height: compact ? AppSpace.lg : AppSpace.xl),
                    StaggeredItem(
                      index: 4,
                      child: _QuickPartyCard(
                        onPressed: () => Navigator.of(context).push(
                          QaadaPageRoute<void>(
                            builder: (_) => const QuickPartyScreen(),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpace.md),
                    StaggeredItem(
                      index: 5,
                      child: BigButton(
                        label: 'ابدا اللعب',
                        variant: BigButtonVariant.gold,
                        icon: directionalForwardIcon(
                          Directionality.of(context),
                        ),
                        iconTextDirection: TextDirection.ltr,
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
                      index: 6,
                      child: QaadaPressable(
                        haptic: true,
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.cardFace,
                            side: BorderSide(
                              color: AppColors.cardFace.withValues(alpha: 0.75),
                              width: 1.5,
                            ),
                            minimumSize: const Size(double.infinity, 60),
                            shape: const RoundedRectangleBorder(
                              borderRadius: BorderRadius.all(
                                Radius.circular(AppRadius.md),
                              ),
                            ),
                            textStyle: AppType.button.copyWith(
                              color: AppColors.cardFace,
                            ),
                          ),
                          onPressed: () => _openRules(context),
                          child: const Text('كيفاش نلعبو؟'),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpace.md),
                    StaggeredItem(
                      index: 7,
                      child: Wrap(
                        alignment: WrapAlignment.center,
                        spacing: AppSpace.sm,
                        runSpacing: AppSpace.sm,
                        children: [
                          _HomeShortcut(
                            icon: Icons.today_rounded,
                            label: 'تحدّي اليوم',
                            onTap: () => Navigator.of(context).push(
                              QaadaPageRoute<void>(
                                builder: (_) => const DailyChallengeScreen(),
                              ),
                            ),
                          ),
                          _HomeShortcut(
                            icon: Icons.history_rounded,
                            label: 'سجل الجولات',
                            onTap: () => Navigator.of(context).push(
                              QaadaPageRoute<void>(
                                builder: (_) => const RoundsHistoryScreen(),
                              ),
                            ),
                          ),
                          _HomeShortcut(
                            icon: Icons.military_tech_rounded,
                            label: 'إنجازاتي',
                            onTap: () => Navigator.of(context).push(
                              QaadaPageRoute<void>(
                                builder: (_) => const AchievementsScreen(),
                              ),
                            ),
                          ),
                          _HomeShortcut(
                            icon: Icons.print_rounded,
                            label: 'بلا تليفون',
                            onTap: () => Navigator.of(context).push(
                              QaadaPageRoute<void>(
                                builder: (_) => const PrintCardsScreen(),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpace.sm),
                    const StaggeredItem(
                      index: 8,
                      child: DeveloperCredit(compact: true),
                    ),
                    const SizedBox(height: AppSpace.xs),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// مدخل «قعدة سريعة»: بطاقة ذهبية بارزة فوق زر اللعب العادي،
/// بالشاشية الحيّة، باش القعدة الجاهزة تكون أول حاجة تشوفها العين.
class _QuickPartyCard extends StatelessWidget {
  const _QuickPartyCard({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'قعدة سريعة: اختار الوقت وعدد اللاعبين ونركّبولك القعدة',
      child: QaadaPressable(
        haptic: true,
        child: Material(
          color: AppColors.transparent,
          child: InkWell(
            onTap: onPressed,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            child: Container(
              padding: const EdgeInsetsDirectional.fromSTEB(
                AppSpace.lg,
                AppSpace.md,
                AppSpace.md,
                AppSpace.md,
              ),
              decoration: BoxDecoration(
                gradient: AppGradients.gold,
                borderRadius: BorderRadius.circular(AppRadius.lg),
                boxShadow: AppShadows.colored(AppColors.accentGold),
              ),
              child: Row(
                children: [
                  const QaadaChechiaCompanion(
                    size: 56,
                    mood: QaadaChechiaCompanionMood.cheer,
                    phrases: ['قعدة سريعة!', 'يلا نبداو؟'],
                  ),
                  const SizedBox(width: AppSpace.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'قعدة سريعة',
                          style: AppType.sectionTitle.copyWith(
                            color: AppColors.onAccentGold,
                            fontSize: 24,
                          ),
                        ),
                        Text(
                          '10 ولا 20 ولا 30 دقيقة؟ نركّبولك القعدة محطة بعد محطة.',
                          style: AppType.bodySmall.copyWith(
                            color: AppColors.onAccentGold,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpace.sm),
                  Container(
                    padding: const EdgeInsets.all(AppSpace.sm),
                    decoration: BoxDecoration(
                      color: AppColors.onAccentGold.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                    child: const Icon(
                      Icons.bolt_rounded,
                      color: AppColors.onAccentGold,
                      size: AppIconSize.md,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HomeFeaturePill extends StatelessWidget {
  const _HomeFeaturePill();

  @override
  Widget build(BuildContext context) {
    return QaadaShimmer(
      child: Container(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: AppSpace.md,
          vertical: AppSpace.sm,
        ),
        decoration: BoxDecoration(
          color: AppColors.cardFace.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(AppRadius.pill),
          border:
              Border.all(color: AppColors.accentGold.withValues(alpha: 0.55)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.style_rounded,
              color: AppColors.accentGold,
              size: 18,
            ),
            const SizedBox(width: AppSpace.sm),
            Flexible(
              child: Text(
                '16 لعبة • تليفون واحد • لمّة كاملة',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppType.label.copyWith(
                  color: AppColors.cardFace,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingsButton extends StatelessWidget {
  const _SettingsButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return QaadaPressable(
      haptic: true,
      child: IconButton(
        tooltip: 'الإعدادات',
        onPressed: onPressed,
        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
        icon: Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: AppColors.cardFace.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(
              color: AppColors.cardFace.withValues(alpha: 0.45),
              width: 1.3,
            ),
          ),
          child: const Icon(
            Icons.tune_rounded,
            color: AppColors.cardFace,
            size: AppIconSize.md,
          ),
        ),
      ),
    );
  }
}

class _HomeShortcut extends StatelessWidget {
  const _HomeShortcut({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return QaadaPressable(
      haptic: true,
      child: Material(
        color: AppColors.cardFace.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          child: Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AppSpace.md,
              vertical: AppSpace.sm,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, color: AppColors.accentGold, size: 18),
                const SizedBox(width: AppSpace.xs),
                Text(
                  label,
                  style: AppType.label.copyWith(
                    color: AppColors.cardFace,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
