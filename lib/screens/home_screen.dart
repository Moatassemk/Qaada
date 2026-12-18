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
import '../widgets/soft_glow.dart';
import '../widgets/staggered_list.dart';
import 'achievements_screen.dart';
import 'daily_challenge_screen.dart';
import 'game_rules_screen.dart';
import 'print_cards_screen.dart';
import 'round_history_screen.dart';
import 'settings_screen.dart';
import 'style_specimen_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppColors.primaryDeep,
      body: AnimatedBackground(
        gradient: AppGradients.night,
        patternOpacity: 0.24,
        showSprigs: false,
        child: SafeArea(bottom: false, child: _HomeContent()),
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
          color: AppColors.surfaceRaised,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(28),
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
    Navigator.of(
      context,
    ).push(QaadaPageRoute<void>(builder: (_) => const GameRulesScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.2,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact =
              constraints.maxHeight < 700 || constraints.maxWidth < 370;
          final logoSize =
              compact ? 126.0 : math.min(176.0, constraints.maxHeight * 0.24);
          final wordmarkHeight = compact ? 38.0 : 48.0;

          return Stack(
            children: [
              Positioned(
                top: compact ? 24 : 60,
                left: 0,
                right: 0,
                child: Center(
                  child: SoftGlow(
                    size: logoSize * 2.15,
                    color: AppColors.accentGold.withValues(alpha: 0.20),
                  ),
                ),
              ),
              SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: IntrinsicHeight(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: const EdgeInsetsDirectional.fromSTEB(
                            AppSpace.lg,
                            AppSpace.md,
                            AppSpace.lg,
                            0,
                          ),
                          child: Row(
                            children: [
                              StaggeredItem(
                                index: 0,
                                child: _SettingsButton(
                                  onPressed: () => _showSettings(context),
                                ),
                              ),
                              const Spacer(),
                              const StaggeredItem(
                                index: 0,
                                child: _TunisiaBadge(),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(height: compact ? 0 : 8),
                        Padding(
                          padding: const EdgeInsetsDirectional.symmetric(
                            horizontal: AppSpace.xl,
                          ),
                          child: Column(
                            children: [
                              StaggeredItem(
                                index: 1,
                                child: Center(
                                  child: GestureDetector(
                                    onLongPress: kDebugMode
                                        ? () => _openSpecimen(context)
                                        : null,
                                    child: QaadaLogoLockup(
                                      markSize: logoSize,
                                      wordmarkHeight: wordmarkHeight,
                                      onDark: true,
                                    ),
                                  ),
                                ),
                              ),
                              SizedBox(height: compact ? 8 : 14),
                              const StaggeredItem(
                                index: 2,
                                child: Center(child: _HomeFeaturePill()),
                              ),
                            ],
                          ),
                        ),
                        const Spacer(),
                        SizedBox(height: compact ? 12 : 18),
                        StaggeredItem(
                          index: 4,
                          child: _BottomSheetSurface(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _QuickPartyCard(
                                  onPressed: () => Navigator.of(context).push(
                                    QaadaPageRoute<void>(
                                      builder: (_) => const QuickPartyScreen(),
                                    ),
                                  ),
                                ),
                                SizedBox(height: compact ? 8 : 12),
                                StaggeredItem(
                                  index: 5,
                                  child: BigButton(
                                    label: 'ابدا اللعب',
                                    variant: BigButtonVariant.primary,
                                    height: compact ? 52 : 56,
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
                                const SizedBox(height: AppSpace.sm),
                                const StaggeredItem(
                                  index: 6,
                                  child: _HomeTools(),
                                ),
                                const SizedBox(height: AppSpace.xs),
                                StaggeredItem(
                                  index: 7,
                                  child: QaadaPressable(
                                    haptic: true,
                                    child: OutlinedButton(
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: AppColors.primaryDeep,
                                        backgroundColor:
                                            AppColors.surfaceRaised,
                                        side: BorderSide(
                                          color: AppColors.primaryDeep
                                              .withValues(alpha: 0.16),
                                          width: 1.2,
                                        ),
                                        minimumSize: Size(
                                          double.infinity,
                                          compact ? 46 : 50,
                                        ),
                                        shape: const RoundedRectangleBorder(
                                          borderRadius: BorderRadius.all(
                                            Radius.circular(18),
                                          ),
                                        ),
                                        textStyle: AppType.button.copyWith(
                                          color: AppColors.primaryDeep,
                                          fontSize: 15,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      onPressed: () => _openRules(context),
                                      child: const Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.menu_book_rounded,
                                            size: 18,
                                          ),
                                          SizedBox(width: 6),
                                          Flexible(
                                            child: Text(
                                              'كيفاش نلعبو؟',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                SizedBox(height: compact ? 8 : 12),
                                const StaggeredItem(
                                  index: 8,
                                  child: DeveloperCredit(
                                    compact: true,
                                    onDark: false,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// اختصارات سريعة لأدوات القعدة من الشاشة الرئيسية.
class _HomeTools extends StatelessWidget {
  const _HomeTools();

  @override
  Widget build(BuildContext context) {
    final items = <(IconData, String, Widget)>[
      (Icons.today_rounded, 'تحدي اليوم', const DailyChallengeScreen()),
      (Icons.emoji_events_rounded, 'الإنجازات', const AchievementsScreen()),
      (Icons.history_rounded, 'السجل', const RoundHistoryScreen()),
      (Icons.print_rounded, 'كروت للطباعة', const PrintCardsScreen()),
    ];
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final item in items)
          QaadaPressable(
            haptic: true,
            child: OutlinedButton.icon(
              onPressed: () => Navigator.of(context).push(
                QaadaPageRoute<void>(builder: (_) => item.$3),
              ),
              icon: Icon(item.$1, size: 15),
              label: Text(item.$2),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primaryDeep,
                backgroundColor: AppColors.surfaceRaised,
                side: BorderSide(
                  color: AppColors.primaryDeep.withValues(alpha: 0.14),
                ),
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                minimumSize: const Size(0, 34),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                textStyle: AppType.label.copyWith(
                  fontWeight: FontWeight.w800,
                  fontSize: 11.5,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// اللوحة الكريمية اللي تجمع الأزرار فوق الخلفية الليلية.
class _BottomSheetSurface extends StatelessWidget {
  const _BottomSheetSurface({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.surfaceRaised, Color(0xFFF7EFE0)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
        border: Border(
          top: BorderSide(
            color: AppColors.accentGold.withValues(alpha: 0.55),
            width: 1.2,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryDeep.withValues(alpha: 0.38),
            blurRadius: 30,
            offset: const Offset(0, -10),
          ),
        ],
      ),
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpace.lg,
        AppSpace.md,
        AppSpace.lg,
        AppSpace.xs,
      ),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: AppSpace.sm),
        child: child,
      ),
    );
  }
}

class _TunisiaBadge extends StatelessWidget {
  const _TunisiaBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: 10,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: AppColors.jasmine.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.jasmine.withValues(alpha: 0.16)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.auto_awesome_rounded,
            color: AppColors.accentGold,
            size: 13,
          ),
          const SizedBox(width: 5),
          Text(
            'صنع في تونس',
            style: AppType.label.copyWith(
              color: AppColors.jasmine.withValues(alpha: 0.88),
              fontWeight: FontWeight.w700,
              fontSize: 11.5,
            ),
          ),
        ],
      ),
    );
  }
}

/// مدخل «قعدة سريعة»: بطاقة حارّة بلمسة تونسية فوق زر اللعب.
class _QuickPartyCard extends StatelessWidget {
  const _QuickPartyCard({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(22);
    return Semantics(
      button: true,
      label: 'قعدة سريعة: اختار الوقت وعدد اللاعبين ونركّبولك القعدة',
      child: QaadaPressable(
        haptic: true,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: radius,
            gradient: AppGradients.harissa,
            boxShadow: [
              BoxShadow(
                color: AppColors.danger.withValues(alpha: 0.34),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Material(
            color: AppColors.transparent,
            borderRadius: radius,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onPressed,
              child: Stack(
                children: [
                  PositionedDirectional(
                    end: -16,
                    top: -28,
                    child: Icon(
                      Icons.auto_awesome_rounded,
                      size: 110,
                      color: AppColors.jasmine.withValues(alpha: 0.09),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      12,
                      11,
                      12,
                      11,
                    ),
                    child: Row(
                      children: [
                        const QaadaChechiaCompanion(
                          size: 46,
                          mood: QaadaChechiaCompanionMood.cheer,
                          phrases: ['قعدة سريعة!', 'يلا نبداو؟'],
                        ),
                        const SizedBox(width: AppSpace.md),
                        _QuickPartyText(
                          title: 'قعدة سريعة',
                          subtitle: '10، 20 ولا 30 دقيقة؟ نركّبلك قعدة كاملة.',
                        ),
                        const SizedBox(width: AppSpace.sm),
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: AppColors.accentGold,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.jasmine.withValues(alpha: 0.35),
                              width: 1.5,
                            ),
                          ),
                          child: const Icon(
                            Icons.bolt_rounded,
                            color: AppColors.primaryDeep,
                            size: 21,
                          ),
                        ),
                      ],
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

class _QuickPartyText extends StatelessWidget {
  const _QuickPartyText({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppType.title.copyWith(
              color: AppColors.jasmine,
              fontWeight: FontWeight.w900,
              fontSize: 18,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppType.bodySmall.copyWith(
              color: AppColors.jasmine.withValues(alpha: 0.88),
              fontWeight: FontWeight.w600,
              fontSize: 12.5,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}

class _HomeFeaturePill extends StatelessWidget {
  const _HomeFeaturePill();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: 14,
        vertical: 7,
      ),
      decoration: BoxDecoration(
        color: AppColors.jasmine.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.jasmine.withValues(alpha: 0.18)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.style_rounded,
            color: AppColors.accentGold,
            size: 16,
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              '16 لعبة • تليفون واحد • لمّة كاملة',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppType.label.copyWith(
                color: AppColors.jasmine,
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
            ),
          ),
        ],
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
        constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
        icon: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: AppColors.jasmine.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: AppColors.jasmine.withValues(alpha: 0.20),
            ),
          ),
          child: const Icon(
            Icons.tune_rounded,
            color: AppColors.jasmine,
            size: 20,
          ),
        ),
      ),
    );
  }
}
