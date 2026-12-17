import 'dart:math' as math;

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';

import '../design/brand/qaada_logo.dart';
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
import 'settings_screen.dart';
import 'style_specimen_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppColors.surface,
      body: AnimatedBackground(
        gradient: AppGradients.surface,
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

  void _showRules(BuildContext context) {
    showQaadaBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.transparent,
      builder: (_) => const _RulesSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.2,
      child: LayoutBuilder(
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
                            onDark: false,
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
                            foregroundColor: AppColors.primary,
                            side: BorderSide(
                              color: AppColors.primary.withValues(alpha: 0.65),
                              width: 1.5,
                            ),
                            minimumSize: const Size(double.infinity, 60),
                            shape: const RoundedRectangleBorder(
                              borderRadius: BorderRadius.all(
                                Radius.circular(AppRadius.md),
                              ),
                            ),
                            textStyle: AppType.button.copyWith(
                              color: AppColors.primary,
                            ),
                          ),
                          onPressed: () => _showRules(context),
                          child: const Text('كيفاش نلعبو؟'),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpace.md),
                    const StaggeredItem(
                      index: 7,
                      child: DeveloperCredit(compact: true, onDark: false),
                    ),
                    const SizedBox(height: AppSpace.xs),
                  ],
                ),
              ),
            ),
          ),
        );
      },
      ),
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
          color: AppColors.primary.withValues(alpha: 0.08),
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
                  color: AppColors.primaryDeep,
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
            color: AppColors.primary.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(
              color: AppColors.primary.withValues(alpha: 0.4),
              width: 1.3,
            ),
          ),
          child: const Icon(
            Icons.tune_rounded,
            color: AppColors.primary,
            size: AppIconSize.md,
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
      'لمّ النقاط',
      'صحيح يزيد نقطة. فوّت ينقّص نقطة. قالها ينقّص نقطة. '
          'النقاط ما تهبطش تحت 0.',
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
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                      ),
                      child: const Icon(
                        Icons.menu_book_rounded,
                        color: AppColors.onPrimary,
                        size: AppIconSize.md,
                      ),
                    ),
                    const SizedBox(width: AppSpace.md),
                    Expanded(
                      child: Text(
                        'كيفاش نلعبو؟',
                        style: AppType.headline.copyWith(
                          color: AppColors.primary,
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
        entranceIndex: number,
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
