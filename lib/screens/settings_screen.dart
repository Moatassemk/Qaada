import 'package:flutter/material.dart';

import '../data/card_history.dart';
import '../settings_controller.dart';
import '../theme.dart';
import '../utils/animations.dart';
import '../utils/settings_feedback.dart';
import '../widgets/animated_background.dart';
import '../widgets/card_reports_settings_section.dart';
import '../widgets/fun_motion.dart';
import '../widgets/staggered_list.dart';
import '../games/game_ui.dart';
import 'onboarding_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = SettingsController.instance;
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            QaadaChechiaCompanion(
              size: 38,
              mood: QaadaChechiaCompanionMood.thinking,
              phrases: ['ريقل القعدة!', 'الصوت؟ الاهتزاز؟'],
            ),
            SizedBox(width: AppSpace.xs),
            Text('الإعدادات'),
          ],
        ),
      ),
      body: AnimatedBackground(
        gradient: AppGradients.surface,
        child: SafeArea(
          child: ListenableBuilder(
            listenable: settings,
            builder: (context, _) => SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: StaggeredColumn(
                itemDelay: AppMotion.staggerFast,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _SettingsSection(
                    title: 'الصوت والاهتزاز',
                    icon: Icons.volume_up_rounded,
                    children: [
                      _SwitchTile(
                        title: 'الصوت',
                        subtitle: 'نقرات آخر 5 ثواني وكي يخلص الوقت.',
                        value: settings.soundOn,
                        onChanged: (value) => persistSetting(
                          context,
                          () => settings.setSoundOn(value),
                        ),
                      ),
                      _SwitchTile(
                        title: 'الاهتزاز',
                        subtitle: 'اهتزاز خفيف مع كل كارت.',
                        value: settings.hapticsOn,
                        onChanged: (value) => persistSetting(
                          context,
                          () => settings.setHapticsOn(value),
                        ),
                      ),
                    ],
                  ),
                  _SettingsSection(
                    title: 'الكروت',
                    icon: Icons.restart_alt_rounded,
                    children: [
                      _ActionTile(
                        icon: Icons.restart_alt_rounded,
                        title: 'فسّخ الكروت اللي تلعبت',
                        subtitle: 'يرجعو الكروت الكل من الأوّل.',
                        onTap: () => _confirmClear(context),
                      ),
                    ],
                  ),
                  const CardReportsSettingsSection(),
                  _SettingsSection(
                    title: 'الشرح',
                    icon: Icons.school_rounded,
                    children: [
                      _ActionTile(
                        icon: Icons.school_rounded,
                        title: 'شوف الشرح من الأوّل',
                        subtitle: '',
                        onTap: () => Navigator.of(context).push(
                          QaadaPageRoute<void>(
                            builder: (_) => const OnboardingScreen(),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpace.xl),
                  Text(
                    'قعدة 0.1.0 — خط Cairo وLalezar بترخيص OFL.',
                    textAlign: TextAlign.center,
                    style: AppType.label.copyWith(
                      color: AppColors.onSurfaceMuted,
                    ),
                  ),
                  const SizedBox(height: AppSpace.xs),
                  // OFL تطلب ذكر الترخيص للمستخدم؛ الملفات الكاملة في
                  // assets/fonts/OFL-*.txt وفي شاشة «التراخيص».
                  TextButton(
                    onPressed: () => showLicensePage(
                      context: context,
                      applicationName: 'قعدة',
                      applicationVersion: '0.1.0',
                    ),
                    child: Text(
                      'الترخيصات والمصادر',
                      style: AppType.label.copyWith(
                        color: AppColors.primary,
                        decoration: TextDecoration.underline,
                      ),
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

  Future<void> _confirmClear(BuildContext context) async {
    final ok = await showQaadaDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('نمسحو الكروت المستعملة؟'),
        content: const Text('من بعد، الكروت اللي شفتها تنجّم ترجع من جديد.'),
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
    if (ok != true || !context.mounted) return;
    await CardHistory.clear();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Row(
          children: [
            Icon(Icons.check_circle_rounded, color: Colors.white),
            SizedBox(width: 8),
            Text('تفسّخ تاريخ الكروت.'),
          ],
        ),
      ),
    );
  }
}

class _SettingsSection extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<Widget> children;

  const _SettingsSection({
    required this.title,
    required this.icon,
    required this.children,
  });

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(AppSpace.md),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child:
                    Icon(icon, color: AppColors.primary, size: AppIconSize.md),
              ),
              const SizedBox(width: AppSpace.sm),
              Expanded(
                child: Text(
                  title,
                  style: AppType.sectionTitle.copyWith(
                    color: AppColors.onSurface,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.md),
          PaperCard(
            variant: PaperCardVariant.standard,
            padding: const EdgeInsets.all(AppSpace.xs),
            child: Column(children: children),
          ),
          const SizedBox(height: AppSpace.lg),
        ],
      );
}

class _SwitchTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _SwitchTile({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return QaadaSelectionPop(
      selected: value,
      child: PaperCard(
        variant: PaperCardVariant.standard,
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: AppSpace.lg,
          vertical: AppSpace.sm,
        ),
        child: Material(
          color: AppColors.transparent,
          child: SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(
              title,
              style: AppType.bodyStrong.copyWith(color: AppColors.onSurface),
            ),
            subtitle: Text(
              subtitle,
              style: AppType.label.copyWith(color: AppColors.onSurfaceMuted),
            ),
            value: value,
            onChanged: onChanged,
            activeThumbColor: AppColors.primary,
            activeTrackColor: AppColors.primary.withValues(alpha: 0.3),
            inactiveThumbColor: AppColors.outline,
            inactiveTrackColor: AppColors.surfaceSunken,
          ),
        ),
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return PaperCard(
      variant: PaperCardVariant.standard,
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpace.lg,
        vertical: AppSpace.md,
      ),
      onTap: onTap,
      child: Row(
        children: [
          Icon(icon, color: AppColors.primary, size: AppIconSize.md),
          const SizedBox(width: AppSpace.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppType.bodyStrong.copyWith(
                    color: AppColors.onSurface,
                  ),
                ),
                if (subtitle.isNotEmpty) ...[
                  const SizedBox(height: AppSpace.xs),
                  Text(
                    subtitle,
                    style: AppType.label.copyWith(
                      color: AppColors.onSurfaceMuted,
                    ),
                  ),
                ],
              ],
            ),
          ),
          Icon(
            directionalBackIcon(Directionality.of(context)),
            textDirection: TextDirection.ltr,
            color: AppColors.outlineStrong,
            size: AppIconSize.md,
          ),
        ],
      ),
    );
  }
}
