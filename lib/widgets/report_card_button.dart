import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../games/game_ui.dart';
import '../reporting/card_report.dart';
import '../theme.dart';
import '../utils/feedback.dart';
import 'fun_motion.dart';

/// زر صغير وهادئ «الكارت هذا فيه مشكلة» يتحط في شريط اللعبة.
/// ما يبدّلش سير اللعب: يفتح ورقة من تحت، والمؤقّت ينجّم يتوقّف
/// بـ[onSheetOpen]/[onSheetClose] حتى تتسكّر الورقة.
class ReportCardButton extends StatelessWidget {
  const ReportCardButton({
    super.key,
    required this.target,
    this.color,
    this.onSheetOpen,
    this.onSheetClose,
  });

  final CardReportTarget target;
  final Color? color;
  final VoidCallback? onSheetOpen;
  final VoidCallback? onSheetClose;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'الكارت هذا فيه مشكلة',
      icon: Icon(
        Icons.flag_outlined,
        color: color ?? IconTheme.of(context).color ?? AppColors.onSurfaceMuted,
        size: AppIconSize.md,
      ),
      onPressed: () async {
        playHaptic(HapticFeedback.selectionClick);
        onSheetOpen?.call();
        try {
          await showReportCardSheet(context, target);
        } finally {
          onSheetClose?.call();
        }
      },
    );
  }
}

/// ورقة البلاغ: سبب + ملاحظة اختيارية. ترجّع true كان تسجّل بلاغ جديد،
/// false كان مكرّر، وnull كان تسكّرت من غير إرسال.
/// النص السرّي ما يظهرش هنا أبداً.
Future<bool?> showReportCardSheet(
  BuildContext context,
  CardReportTarget target,
) async {
  final saved = await showQaadaBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _ReportCardSheet(target: target),
  );
  if (saved == null || !context.mounted) return saved;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Row(
        children: [
          const Icon(Icons.check_circle_rounded, color: Colors.white),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              saved
                  ? 'وصل البلاغ، يعيّشك! تلقاه في الإعدادات.'
                  : 'البلاغ هذا مسجّل من قبل، شكراً!',
            ),
          ),
        ],
      ),
    ),
  );
  return saved;
}

class _ReportCardSheet extends StatefulWidget {
  const _ReportCardSheet({required this.target});

  final CardReportTarget target;

  @override
  State<_ReportCardSheet> createState() => _ReportCardSheetState();
}

class _ReportCardSheetState extends State<_ReportCardSheet> {
  CardReportReason? _reason;
  final TextEditingController _note = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final reason = _reason;
    if (reason == null || _saving) return;
    setState(() => _saving = true);
    final added = await CardReportStore.add(
      CardReport.fromTarget(widget.target, reason: reason, note: _note.text),
    );
    playHaptic(HapticFeedback.lightImpact);
    if (!mounted) return;
    Navigator.of(context).pop(added);
  }

  @override
  Widget build(BuildContext context) {
    final target = widget.target;
    return SafeArea(
      child: Padding(
        // الورقة تطلع وحدها فوق الكيبورد؛ ما نزيدوش inset آخر.
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 5,
                  decoration: BoxDecoration(
                    color: AppColors.outline,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: AppSpace.md),
              Row(
                children: [
                  const QaadaChechiaCompanion(
                    size: 44,
                    mood: QaadaChechiaCompanionMood.thinking,
                    phrases: ['شنوة المشكلة؟', 'سمعتك!'],
                  ),
                  const SizedBox(width: AppSpace.sm),
                  Expanded(
                    child: Text(
                      'الكارت هذا فيه مشكلة',
                      style: AppType.sectionTitle.copyWith(
                        color: AppColors.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.sm),
              if (target.secret)
                const GameHint(
                  'الكلمة سرّية، ما باش تظهرش هنا ولا تتخزّن: '
                  'يتسجّل كان معرّف الكارت.',
                )
              else
                PaperCard(
                  variant: PaperCardVariant.outlined,
                  padding: const EdgeInsets.all(AppSpace.md),
                  animateEntrance: false,
                  child: Text(
                    target.previewText ?? '',
                    textAlign: TextAlign.center,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: AppType.bodyStrong.copyWith(
                      color: AppColors.onSurface,
                    ),
                  ),
                ),
              const SizedBox(height: AppSpace.md),
              Text(
                'شنوة المشكلة؟',
                style: AppType.bodyStrong.copyWith(color: AppColors.onSurface),
              ),
              const SizedBox(height: AppSpace.sm),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final reason in CardReportReason.values)
                    QaadaSelectionPop(
                      selected: _reason == reason,
                      child: ChoiceChip(
                        label: Text(reason.label),
                        labelStyle: TextStyle(
                          color: _reason == reason
                              ? AppColors.onPrimary
                              : AppColors.onSurface,
                          fontWeight: FontWeight.w700,
                        ),
                        backgroundColor: AppColors.surfaceSunken,
                        selectedColor: AppColors.primary,
                        side: BorderSide(
                          color: _reason == reason
                              ? AppColors.primary
                              : AppColors.outlineStrong,
                        ),
                        selected: _reason == reason,
                        onSelected: (_) => setState(() => _reason = reason),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppSpace.md),
              TextField(
                controller: _note,
                maxLines: 2,
                maxLength: 280,
                decoration: const InputDecoration(
                  labelText: 'ملاحظة (اختيارية)',
                  hintText: 'مثال: الكلمة تتكتب بالشين موش بالسين',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: AppSpace.sm),
              BigButton(
                label: 'سجّل البلاغ',
                icon: Icons.flag_rounded,
                isLoading: _saving,
                onPressed: _reason == null ? null : _submit,
              ),
              const SizedBox(height: AppSpace.xs),
              Text(
                'البلاغ يتخزّن في تليفونك برك، وتنجّم تصدّرو من الإعدادات.',
                textAlign: TextAlign.center,
                style: AppType.label.copyWith(color: AppColors.onSurfaceMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
