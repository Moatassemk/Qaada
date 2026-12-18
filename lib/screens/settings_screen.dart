import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/card_history.dart';
import '../reporting/card_report.dart' show qaadaAppVersion;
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
import 'daily_challenge_screen.dart';
import 'game_rules_screen.dart';
import 'onboarding_screen.dart';
import 'print_cards_screen.dart';
import 'round_history_screen.dart';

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
                    title: 'القعدة الافتراضية',
                    icon: Icons.tune_rounded,
                    children: [
                      _ChoiceTile(
                        title: 'مدة الدور',
                        subtitle: 'الوقت اللي يبدا بيه كل دور في الألعاب.',
                        value: settings.turnSeconds,
                        options: const [
                          (45, '45 ثانية'),
                          (60, '60 ثانية'),
                          (90, '90 ثانية'),
                        ],
                        onChanged: (value) => persistSetting(
                          context,
                          () => settings.setTurnSeconds(value),
                        ),
                      ),
                      _ChoiceTile(
                        title: 'عدد الفرق',
                        subtitle: 'عدد الفرق اللي تلقاهم جاهزين في التجهيز.',
                        value: settings.teamCount,
                        options: const [
                          (2, 'فريقين'),
                          (3, '3 فرق'),
                          (4, '4 فرق'),
                        ],
                        onChanged: (value) => persistSetting(
                          context,
                          () => settings.setTeamCount(value),
                        ),
                      ),
                    ],
                  ),
                  _SettingsSection(
                    title: 'أدوات القعدة',
                    icon: Icons.auto_awesome_rounded,
                    children: [
                      _ActionTile(
                        icon: Icons.today_rounded,
                        title: 'تحدي اليوم',
                        subtitle: '7 أسئلة تريفيا بنفس الترتيب للجميع.',
                        onTap: () => _open(context, const DailyChallengeScreen()),
                      ),
                      _ActionTile(
                        icon: Icons.emoji_events_rounded,
                        title: 'الإنجازات والشارات',
                        subtitle: 'شوف شحال كمّلت وشحال فتحت شارة.',
                        onTap: () => _open(context, const AchievementsScreen()),
                      ),
                      _ActionTile(
                        icon: Icons.history_rounded,
                        title: 'سجل الجولات',
                        subtitle: 'آخر 30 جولة لعبتهم: النقاط والرابح.',
                        onTap: () => _open(context, const RoundHistoryScreen()),
                      ),
                      _ActionTile(
                        icon: Icons.print_rounded,
                        title: 'بطاقات للطباعة',
                        subtitle: 'ولّد بطاقات HTML واطبعها ولا حوّلها PDF.',
                        onTap: () => _open(context, const PrintCardsScreen()),
                      ),
                      _ActionTile(
                        icon: Icons.menu_book_rounded,
                        title: 'قواعد الألعاب',
                        subtitle: 'قلّب على قاعدة وابدا اللعبة مباشرة.',
                        onTap: () => _open(context, const GameRulesScreen()),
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

  void _open(BuildContext context, Widget screen) {
    Navigator.of(context).push(QaadaPageRoute<void>(builder: (_) => screen));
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

class _ChoiceTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final int value;
  final List<(int, String)> options;
  final ValueChanged<int> onChanged;

  const _ChoiceTile({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return PaperCard(
      variant: PaperCardVariant.standard,
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpace.lg,
        vertical: AppSpace.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppType.bodyStrong.copyWith(color: AppColors.onSurface),
          ),
          if (subtitle.isNotEmpty) ...[
            const SizedBox(height: AppSpace.xs),
            Text(
              subtitle,
              style: AppType.label.copyWith(color: AppColors.onSurfaceMuted),
            ),
          ],
          const SizedBox(height: AppSpace.sm),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final option in options)
                ChoiceChip(
                  label: Text(option.$2),
                  selected: value == option.$1,
                  onSelected: (_) => onChanged(option.$1),
                  selectedColor: AppColors.primary.withValues(alpha: 0.18),
                  labelStyle: AppType.label.copyWith(
                    color: value == option.$1
                        ? AppColors.primaryDeep
                        : AppColors.onSurfaceMuted,
                    fontWeight: FontWeight.w800,
                  ),
                ),
            ],
          ),
        ],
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
