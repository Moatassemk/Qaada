import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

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
import 'achievements_screen.dart';
import 'daily_challenge_screen.dart';
import 'game_rules_screen.dart';
import 'onboarding_screen.dart';
import 'print_cards_screen.dart';
import 'round_history_screen.dart';

/// إعدادات التطبيق الكاملة: صوت، اهتزاز، فحص كروت، سجل، وباغات.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        centerTitle: false,
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            QaadaChechiaCompanion(
              size: 36,
              mood: QaadaChechiaCompanionMood.shh,
              phrases: ['إعدادات اللمّة', 'بدّل كيف ما تحب!'],
            ),
            SizedBox(width: AppSpace.sm),
            Flexible(
              child: Text(
                'الإعدادات',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
      body: AnimatedBackground(
        gradient: AppGradients.surface,
        child: SafeArea(
          child: ListenableBuilder(
            listenable: SettingsController.instance,
            builder: (context, _) {
              final settings = SettingsController.instance;
              return ListView(
                padding: const EdgeInsets.all(AppSpace.lg),
                children: [
                  _SettingsSection(
                    title: 'الصوت والجوّ',
                    icon: Icons.volume_up_rounded,
                    children: [
                      QaadaSelectionPop(
                        selected: settings.soundOn,
                        child: SwitchListTile(
                          contentPadding: const EdgeInsetsDirectional.only(
                            start: AppSpace.lg,
                            end: AppSpace.sm,
                          ),
                          title: Text(
                            'أصوات اللعبة',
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
                      ),
                      QaadaSelectionPop(
                        selected: settings.hapticsOn,
                        child: SwitchListTile(
                          contentPadding: const EdgeInsetsDirectional.only(
                            start: AppSpace.lg,
                            end: AppSpace.sm,
                          ),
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
                  _SettingsSection(
                    title: 'معلومات تقنية',
                    icon: Icons.code_rounded,
                    children: [
                      _ActionTile(
                        icon: Icons.person_outline_rounded,
                        title: 'حول المطوّر',
                        subtitle: 'زور صفحة GitHub الخاصة بـ Moatassem.',
                        onTap: () => _openUrl(
                          context,
                          Uri.parse('https://github.com/Moatassemk'),
                        ),
                      ),
                      _ActionTile(
                        icon: Icons.code_rounded,
                        title: 'حول التطبيق (Repository)',
                        subtitle: 'شوف كود المصدر على GitHub.',
                        onTap: () => _openUrl(
                          context,
                          Uri.parse('https://github.com/Moatassemk/Qaada'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpace.xl),
                  Center(
                    child: QaadaPressable(
                      haptic: true,
                      child: InkWell(
                        onTap: () => _openUrl(
                          context,
                          Uri.parse('https://github.com/Moatassemk'),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: Text(
                            'قعدة $qaadaAppVersion — زيارة بروفايل المطوّر في GitHub ↗',
                            textAlign: TextAlign.center,
                            style: AppType.label.copyWith(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  void _open(BuildContext context, Widget screen) {
    Navigator.of(context).push(QaadaPageRoute<void>(builder: (_) => screen));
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
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('إيه، فسّخ'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    CardHistory.clear();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('تمّ فسْخ السجل وإرجاع الكروت الكل!')),
    );
  }

  /// يوريك سياسة الخصوصية مبسطة (ما نجمعوش بيانات، الألعاب المحلية بلا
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
    try {
      if (await canLaunchUrl(url)) {
        await launchUrl(url, mode: LaunchMode.externalApplication);
      } else {
        throw Exception('Could not launch $url');
      }
    } on Object {
      if (!context.mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      await Clipboard.setData(ClipboardData(text: '$url'));
      messenger.showSnackBar(
        SnackBar(content: Text('ما نجمناش نفتحو الرابط، نسخناهولك: $url')),
      );
    }
  }
}

class _SettingsSection extends StatelessWidget {
  const _SettingsSection({
    required this.title,
    required this.icon,
    required this.children,
  });

  final String title;
  final IconData icon;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: AppColors.primary),
              const SizedBox(width: 8),
              Text(
                title,
                style: AppType.label.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w900,
                  fontSize: 14,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.sm),
          Material(
            color: AppColors.surfaceRaised,
            shadowColor: AppColors.shadow,
            elevation: 1,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: const BorderSide(color: AppColors.outline),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < children.length; i++) ...[
                  if (i > 0)
                    Divider(
                      height: 1,
                      thickness: 1,
                      color: AppColors.outline.withValues(alpha: 0.5),
                      indent: 16,
                      endIndent: 16,
                    ),
                  children[i],
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.md),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: AppColors.primary, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppType.bodyStrong.copyWith(
                        color: AppColors.onSurface,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (subtitle.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: AppType.label.copyWith(
                          color: AppColors.onSurfaceMuted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                directionalForwardIcon(Directionality.of(context)),
                color: AppColors.onSurfaceMuted,
                size: 18,
                textDirection: TextDirection.ltr,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
