import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../games/game_ui.dart';
import '../reporting/crash_log.dart';
import '../theme.dart';
import '../utils/feedback.dart';
import 'fun_motion.dart';

/// قسم الإعدادات متاع سجل الأخطاء: العدد، المشاركة، والمسح.
/// كل شي محلّي في التليفون — ما يتبعثش حتى شيء وحدو.
class CrashLogSection extends StatefulWidget {
  const CrashLogSection({super.key, this.onShare});

  /// للاختبارات: بديل على مشاركة النظام.
  final Future<void> Function(String text)? onShare;

  @override
  State<CrashLogSection> createState() => _CrashLogSectionState();
}

class _CrashLogSectionState extends State<CrashLogSection> {
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    CrashLog.load().then((_) {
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

  Future<void> _share() async {
    final text = CrashLog.exportText();
    try {
      if (widget.onShare != null) {
        await widget.onShare!(text);
      } else {
        await SharePlus.instance.share(
          ShareParams(text: text, subject: 'سجل أخطاء قعدة'),
        );
      }
      playHaptic(HapticFeedback.lightImpact);
    } on Object {
      if (!mounted) return;
      await Clipboard.setData(ClipboardData(text: text));
      playHaptic(HapticFeedback.lightImpact);
      if (mounted) _snack('ما تفتحتش المشاركة، تنسخ سجل الأخطاء.');
    }
  }

  Future<void> _clear() async {
    final ok = await showQaadaDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('نفسّخو سجل الأخطاء؟'),
        content: const Text('السجل المتخزّن في التليفون باش يتمسح.'),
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
    await CrashLog.clear();
    if (!mounted) return;
    setState(() {});
    _snack('تفسّخ سجل الأخطاء.');
  }

  @override
  Widget build(BuildContext context) {
    final count = CrashLog.count;
    final hasEntries = _loaded && count > 0;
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
                Icons.bug_report_rounded,
                color: AppColors.primary,
                size: AppIconSize.md,
              ),
            ),
            const SizedBox(width: AppSpace.sm),
            Expanded(
              child: Text(
                'سجل الأخطاء',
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
              Padding(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: AppSpace.lg,
                  vertical: AppSpace.md,
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.science_outlined,
                      color: AppColors.primary,
                      size: AppIconSize.md,
                    ),
                    const SizedBox(width: AppSpace.lg),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            hasEntries
                                ? '$count أخطاء مسجّلة'
                                : 'ما فماش أخطاء مسجّلة',
                            style: AppType.bodyStrong.copyWith(
                              color: AppColors.onSurface,
                            ),
                          ),
                          const SizedBox(height: AppSpace.xs),
                          Text(
                            'الأخطاء تتسجّل في تليفونك برك باش تنجّم '
                            'تشاركهم كان طلبت مساعدة.',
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
              if (hasEntries)
                Padding(
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: AppSpace.md,
                    vertical: AppSpace.sm,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextButton.icon(
                          onPressed: _share,
                          icon: const Icon(Icons.share_rounded),
                          label: const Text('شارك السجل'),
                        ),
                      ),
                      Expanded(
                        child: TextButton.icon(
                          onPressed: _clear,
                          icon: const Icon(Icons.delete_outline_rounded),
                          label: const Text('امسح'),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.lg),
      ],
    );
  }
}
