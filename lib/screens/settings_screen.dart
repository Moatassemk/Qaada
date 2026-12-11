import 'package:flutter/material.dart';

import '../data/card_history.dart';
import '../settings.dart';
import '../theme.dart';
import '../utils/animations.dart';
import '../widgets/animated_background.dart';
import '../widgets/staggered_list.dart';
import '../games/game_ui.dart';
import 'onboarding_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = AppSettings.instance;
    return Scaffold(
      appBar: AppBar(
        title: const Text('الإعدادات'),
        surfaceTintColor: Colors.transparent,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: AnimatedBackground(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.surface, AppColors.surfaceContainerLow],
        ),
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
                        value: settings.sound,
                        onChanged: settings.setSound,
                      ),
                      _SwitchTile(
                        title: 'الاهتزاز',
                        subtitle: 'اهتزاز خفيف مع كل كارت.',
                        value: settings.haptics,
                        onChanged: settings.setHaptics,
                      ),
                    ],
                  ),
                  _SettingsSection(
                    title: 'الكروت',
                    icon: Icons.restart_alt_rounded,
                    children: [
                      _ActionTile(
                        icon: Icons.restart_alt_rounded,
                        title: 'امسح الكروت المستعملة',
                        subtitle: 'ترجّع كل الكروت للبداية.',
                        onTap: () => _confirmClear(context),
                      ),
                    ],
                  ),
                  _SettingsSection(
                    title: 'الشرح',
                    icon: Icons.school_rounded,
                    children: [
                      _ActionTile(
                        icon: Icons.school_rounded,
                        title: 'شوف الشرح من الأوّل',
                        subtitle: '',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const OnboardingScreen()),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'قعدة 0.1.0 — خط Tajawal وLalezar بترخيص OFL.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant),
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
    final ok = await showDialog<bool>(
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
      const SnackBar(content: Text('تمحى تاريخ الكروت.')),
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
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(AppRadii.md),
                ),
                child: Icon(icon, color: AppColors.primary, size: 22),
              ),
              const SizedBox(width: 10),
              Text(
                title,
                style: const TextStyle(
                  fontFamily: 'Lalezar',
                  fontSize: 24,
                  color: AppColors.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          PaperCard(
            variant: PaperCardVariant.standard,
            padding: const EdgeInsets.all(4),
            child: Column(children: children),
          ),
          const SizedBox(height: 20),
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
    return PaperCard(
      variant: PaperCardVariant.standard,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(
          title,
          style: const TextStyle(
            fontFamily: 'Tajawal',
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppColors.onSurface,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(
            fontFamily: 'Tajawal',
            fontSize: 14,
            color: AppColors.onSurfaceVariant,
          ),
        ),
        value: value,
        onChanged: onChanged,
        activeThumbColor: AppColors.primary,
        activeTrackColor: AppColors.primary.withValues(alpha: 0.3),
        inactiveThumbColor: AppColors.outlineVariant,
        inactiveTrackColor: AppColors.surfaceContainerHigh,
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
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      onTap: onTap,
      child: Row(
        children: [
          Icon(icon, color: AppColors.primary, size: 24),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontFamily: 'Tajawal',
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.onSurface,
                  ),
                ),
                if (subtitle.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontFamily: 'Tajawal',
                      fontSize: 14,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const Icon(Icons.chevron_left_rounded, color: AppColors.outlineVariant, size: 24),
        ],
      ),
    );
  }
}