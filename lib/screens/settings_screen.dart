import '../flutter_material.dart';
import 'package:flutter/services.dart';

import '../data/card_history.dart';
import '../reporting/card_report.dart' show qaadaAppVersion;
import '../settings.dart';
import '../settings_controller.dart';
import '../theme.dart';
import '../utils/animations.dart';
import '../utils/settings_feedback.dart';
import '../widgets/animated_background.dart';
import '../widgets/card_reports_settings_section.dart';
import '../widgets/crash_log_section.dart';
import '../widgets/fun_motion.dart';
import '../widgets/staggered_list.dart';
import '../games/game_ui.dart';
import 'achievements_screen.dart';
import 'onboarding_screen.dart';
import 'rounds_history_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = SettingsController.instance;
    return Scaffold(
      appBar: AppBar(
        title: const FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Row(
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
                    title: 'إعدادات اللعب',
                    icon: Icons.tune_rounded,
                    children: [
                      _ChoiceSettingTile<int>(
                        icon: Icons.timer_outlined,
                        title: 'مدة الجولة',
                        subtitle:
                            'الوقت الافتراضي لكل دور في ما تقولهاش ومثّل.',
                        values: AppSettings.turnSecondsOptions,
                        selected: settings.turnSeconds,
                        labelFor: (value) => '$value ثانية',
                        onSelected: (value) => persistSetting(
                          context,
                          () => settings.setTurnSeconds(value),
                        ),
                      ),
                      _ChoiceSettingTile<int>(
                        icon: Icons.groups_rounded,
                        title: 'عدد الفرق',
                        subtitle: 'شحال فريق يبدا بيه التجهيز.',
                        values: AppSettings.teamCountOptions,
                        selected: settings.teamCount,
                        labelFor: (value) =>
                            value == 2 ? 'فريقين' : '$value فرق',
                        onSelected: (value) => persistSetting(
                          context,
                          () => settings.setTeamCount(value),
                        ),
                      ),
                      _ChoiceSettingTile<int>(
                        icon: Icons.emoji_events_rounded,
                        title: 'النقاط للفوز',
                        subtitle: 'هدف الجولة الافتراضي.',
                        values: AppSettings.targetScoreOptions,
                        selected: settings.targetScore,
                        labelFor: (value) => '$value نقطة',
                        onSelected: (value) => persistSetting(
                          context,
                          () => settings.setTargetScore(value),
                        ),
                      ),
                    ],
                  ),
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
                    title: 'السجل والإنجازات',
                    icon: Icons.history_rounded,
                    children: [
                      _ActionTile(
                        icon: Icons.history_rounded,
                        title: 'سجل الجولات',
                        subtitle: 'آخر النتائج، الفرق، والنقاط.',
                        onTap: () => Navigator.of(context).push(
                          QaadaPageRoute<void>(
                            builder: (_) => const RoundsHistoryScreen(),
                          ),
                        ),
                      ),
                      _ActionTile(
                        icon: Icons.military_tech_rounded,
                        title: 'إنجازاتي',
                        subtitle: 'الشارات اللي فتحتها.',
                        onTap: () => Navigator.of(context).push(
                          QaadaPageRoute<void>(
                            builder: (_) => const AchievementsScreen(),
                          ),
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
                  const CrashLogSection(),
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
                  _SettingsSection(
                    title: 'حول التطبيق',
                    icon: Icons.info_outline_rounded,
                    children: [
                      _ActionTile(
                        icon: Icons.privacy_tip_outlined,
                        title: 'سياسة الخصوصية',
                        subtitle: 'شنوّة ناخذو وشنوّة ما ناخذوش.',
                        onTap: () => _showPrivacy(context),
                      ),
                      _ActionTile(
                        icon: Icons.workspace_premium_outlined,
                        title: 'الترخيصات والمصادر',
                        subtitle: 'الخطوط: Cairo وLalezar (OFL).',
                        onTap: () => showLicensePage(
                          context: context,
                          applicationName: 'قعدة',
                          applicationVersion: qaadaAppVersion,
                        ),
                      ),
                      _ActionTile(
                        icon: Icons.forum_outlined,
                        title: 'باغ ولا اقتراح؟',
                        subtitle: 'قوللنا على GitHub.',
                        onTap: () => _openUrl(
                          context,
                          Uri.parse(
                            'https://github.com/Moatassemk/Qaada/issues',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpace.xl),
                  Text(
                    'قعدة $qaadaAppVersion — صنع في تونس 🇹🇳',
                    textAlign: TextAlign.center,
                    style: AppType.label.copyWith(
                      color: AppColors.onSurfaceMuted,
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

  /// يعرض سياسة الخصوصية في نافذة داخل التطبيق (بلا ما يحتاج متصفّح ولا
  /// إنترنت). النصّ هو الخلاصة اللي في `docs/store/privacy_policy.md`.
  Future<void> _showPrivacy(BuildContext context) async {
    await showQaadaDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('سياسة الخصوصية'),
        content: const SingleChildScrollView(
          child: Text(
            '• قعدة ما تطلبش حساب ولا إيميل وما تجمعش بيانات شخصية.\n\n'
            '• الألعاب المحلية (14 من 16) تخدم بلا إنترنت والكل يبقى في تليفونك.\n\n'
            '• الأونلاين («شكون ما يعرفش؟» و«ذيب في الحومة») يبعث الاسم اللي '
            'تكتبو وكود الغرفة للسيرفر باش اللاعبين يتلاقاو. السيرفر ينسى '
            'الغرفة كي تبقى خاملة ساعتين.\n\n'
            '• ما فماش إعلانات، ما فماش تتبّع، ما فماش بيع بيانات، ما فماش مشتريات.\n\n'
            '• آخر 10 أخطاء تتسجّل في تليفونك برك (ما تتبعثش وحدها)، وتنجّم '
            'تشاركهم من الإعدادات كان طلبت مساعدة.\n\n'
            '• الاسم يتحذف وحدو كي تسكّر الغرفة. تحب تمسح كل شي؟ امحي التطبيق.\n\n'
            'آخر تحديث: 16 ديسمبر 2026',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('فهمت'),
          ),
        ],
      ),
    );
  }

  Future<void> _openUrl(BuildContext context, Uri url) async {
    // بلا `url_launcher`: نتجنّبو تبعية جديدة برك لفتح رابط.
    var copied = false;
    try {
      await Clipboard.setData(ClipboardData(text: '$url'));
      copied = true;
    } on Object {
      copied = false;
    }
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          copied ? 'نسخنا الرابط: $url' : 'الرابط: $url',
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

class _ChoiceSettingTile<T> extends StatelessWidget {
  const _ChoiceSettingTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.values,
    required this.selected,
    required this.labelFor,
    required this.onSelected,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final List<T> values;
  final T selected;
  final String Function(T value) labelFor;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpace.lg,
        AppSpace.md,
        AppSpace.lg,
        AppSpace.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, color: AppColors.primary, size: AppIconSize.sm),
              const SizedBox(width: AppSpace.sm),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    title,
                    style: AppType.bodyStrong.copyWith(
                      color: AppColors.onSurface,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 28),
            child: Text(
              subtitle,
              style: AppType.label.copyWith(color: AppColors.onSurfaceMuted),
            ),
          ),
          const SizedBox(height: AppSpace.sm),
          Wrap(
            spacing: AppSpace.xs,
            runSpacing: AppSpace.xs,
            children: [
              for (final value in values)
                ChoiceChip(
                  label: Text(labelFor(value)),
                  selected: value == selected,
                  onSelected: (_) => onSelected(value),
                  selectedColor: AppColors.primary,
                  backgroundColor: AppColors.surfaceSunken,
                  labelStyle: AppType.label.copyWith(
                    color: value == selected
                        ? AppColors.onPrimary
                        : AppColors.onSurface,
                    fontWeight: FontWeight.w800,
                  ),
                  side: BorderSide(
                    color: value == selected
                        ? AppColors.primary
                        : AppColors.outline,
                  ),
                  showCheckmark: false,
                ),
            ],
          ),
        ],
      ),
    );
  }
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
