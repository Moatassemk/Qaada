import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../games/game_ui.dart';
import '../reporting/card_report.dart';
import '../theme.dart';
import '../utils/feedback.dart';
import 'fun_motion.dart';

/// قسم الإعدادات متاع بلاغات الكروت: العدد، التصدير/المشاركة، والفسخ.
/// البلاغات متخزّنة محلياً برك حتى يختار اللاعب يشاركهم.
class CardReportsSettingsSection extends StatefulWidget {
  const CardReportsSettingsSection({super.key, this.onShare});

  /// للاختبارات: بديل على مشاركة النظام.
  final Future<void> Function(String text)? onShare;

  @override
  State<CardReportsSettingsSection> createState() =>
      _CardReportsSettingsSectionState();
}

class _CardReportsSettingsSectionState
    extends State<CardReportsSettingsSection> {
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    CardReportStore.load().then((_) {
      if (mounted) setState(() => _loaded = true);
    });
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle_rounded, color: Colors.white),
            const SizedBox(width: 8),
            Expanded(child: Text(message)),
          ],
        ),
      ),
    );
  }

  Future<void> _copy(String text, String message) async {
    await Clipboard.setData(ClipboardData(text: text));
    playHaptic(HapticFeedback.lightImpact);
    if (mounted) _snack(message);
  }

  Future<void> _share() async {
    final text = CardReportStore.exportText();
    try {
      if (widget.onShare != null) {
        await widget.onShare!(text);
      } else {
        await SharePlus.instance.share(
          ShareParams(text: text, subject: 'بلاغات كروت قعدة'),
        );
      }
      playHaptic(HapticFeedback.lightImpact);
    } on Object {
      if (!mounted) return;
      await _copy(text, 'ما تفتحتش المشاركة، تنسخو البلاغات');
    }
  }

  Future<void> _confirmClear() async {
    final ok = await showQaadaDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('نفسّخو البلاغات الكل؟'),
        content: const Text(
          'البلاغات المتخزّنة في التليفون باش تتمسح وما ترجعش. '
          'صدّرهم قبل كان تحب تحتفظ بيهم.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('لا'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('إيه، فسّخ'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await CardReportStore.clear();
    if (!mounted) return;
    setState(() {});
    _snack('تفسّخو البلاغات.');
  }

  @override
  Widget build(BuildContext context) {
    final count = CardReportStore.count;
    final hasReports = _loaded && count > 0;
    return Column(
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
              child: const Icon(
                Icons.flag_rounded,
                color: AppColors.primary,
                size: AppIconSize.md,
              ),
            ),
            const SizedBox(width: AppSpace.sm),
            Expanded(
              child: Text(
                'بلاغات الكروت',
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
          child: Column(
            children: [
              _Tile(
                icon: Icons.flag_outlined,
                title: !_loaded
                    ? 'قاعدين نحمّلو البلاغات…'
                    : count == 0
                        ? 'ما فمّا حتى بلاغ'
                        : 'عندك $count ${count == 1 ? 'بلاغ' : 'بلاغات'}',
                subtitle: 'اضغط على العلم في أي لعبة كان كارت فيه مشكلة. '
                    'البلاغات يقعدو في تليفونك حتى تصدّرهم.',
                onTap: null,
                dimmed: false,
              ),
              _Tile(
                icon: Icons.share_rounded,
                title: 'شارك البلاغات',
                subtitle: 'نص مقروء يتبعث لأي تطبيق.',
                onTap: hasReports ? _share : null,
              ),
              _Tile(
                icon: Icons.copy_rounded,
                title: 'انسخ JSON',
                subtitle: 'حزمة كاملة للّي يصلّح المحتوى.',
                onTap: hasReports
                    ? () => _copy(
                          CardReportStore.exportJson(),
                          'تنسخت البلاغات (JSON).',
                        )
                    : null,
              ),
              _Tile(
                icon: Icons.delete_outline_rounded,
                title: 'فسّخ البلاغات الكل',
                subtitle: 'يمسح البلاغات المتخزّنة في التليفون.',
                onTap: hasReports ? _confirmClear : null,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.lg),
      ],
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.dimmed = true,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return PaperCard(
      variant: PaperCardVariant.standard,
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpace.lg,
        vertical: AppSpace.md,
      ),
      onTap: onTap,
      child: Opacity(
        opacity: enabled || !dimmed ? 1 : 0.45,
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
                  const SizedBox(height: AppSpace.xs),
                  Text(
                    subtitle,
                    style: AppType.label.copyWith(
                      color: AppColors.onSurfaceMuted,
                    ),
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
