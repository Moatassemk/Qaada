import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../games/game_ui.dart';
import '../theme.dart';
import '../utils/feedback.dart';
import '../widgets/fun_motion.dart';
import 'invite_link.dart';

typedef InviteShare = Future<void> Function(String text);

/// كارت دعوة الغرفة: QR، رابط، نسخ ومشاركة.
class QaadaInviteCard extends StatelessWidget {
  const QaadaInviteCard({
    super.key,
    required this.code,
    this.game = QaadaGame.impostor,
    this.onShare,
    this.onCopy,
  });

  final String code;
  final QaadaGame game;

  /// للاختبارات: بديل على نافذة المشاركة الأصلية.
  final InviteShare? onShare;

  /// للاختبارات: بديل على الحافظة.
  final Future<void> Function(String text)? onCopy;

  Future<void> _copy(BuildContext context, String text, String message) async {
    if (onCopy != null) {
      await onCopy!(text);
    } else {
      await Clipboard.setData(ClipboardData(text: text));
    }
    playHaptic(HapticFeedback.selectionClick);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle_rounded, color: Colors.white),
            const SizedBox(width: 8),
            Text(message),
          ],
        ),
      ),
    );
  }

  Future<void> _share(BuildContext context) async {
    final text = QaadaInviteLink.shareText(code, game: game);
    try {
      if (onShare != null) {
        await onShare!(text);
      } else {
        await SharePlus.instance.share(
          ShareParams(
            text: text,
            subject: game == QaadaGame.loup
                ? 'دعوة قعدة — ذيب في الحومة'
                : 'دعوة قعدة — شكون ما يعرفش؟',
          ),
        );
      }
      playHaptic(HapticFeedback.lightImpact);
    } on Object {
      if (!context.mounted) return;
      await _copy(context, text, 'ما تفتحتش المشاركة، تنسخت الدعوة');
    }
  }

  void _enlarge(BuildContext context, String link) {
    showQaadaDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('امسح وادخل للغرفة'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _Qr(link: link, size: 260),
            const SizedBox(height: AppSpace.sm),
            Text(
              code,
              textDirection: TextDirection.ltr,
              style: AppType.headline.copyWith(
                color: AppColors.primary,
                letterSpacing: 6,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('سكّر'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!QaadaInviteLink.isValidCode(code)) return const SizedBox.shrink();
    final link = QaadaInviteLink.build(code, game: game).toString();
    return PaperCard(
      borderColor: AppColors.accentGold,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const QaadaChechiaCompanion(
                size: 44,
                mood: QaadaChechiaCompanionMood.cheer,
                phrases: ['جيب صحابك!', 'امسح وادخل!'],
              ),
              const SizedBox(width: AppSpace.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'ادعو صحابك للغرفة',
                      style: AppType.sectionTitle
                          .copyWith(color: AppColors.onSurface),
                    ),
                    Text(
                      'يمسحو الـQR ولا يفتحو الرابط، ويدخلو طول.',
                      style: AppType.bodySmall
                          .copyWith(color: AppColors.onSurfaceMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.md),
          Center(
            child: Semantics(
              button: true,
              label: 'رمز QR لدعوة الغرفة $code. اضغط للتكبير.',
              child: QaadaPressable(
                haptic: true,
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  onTap: () => _enlarge(context, link),
                  child: _Qr(link: link, size: 176),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpace.sm),
          SelectableText(
            link,
            textDirection: TextDirection.ltr,
            textAlign: TextAlign.center,
            style: AppType.label.copyWith(color: AppColors.primary),
          ),
          const SizedBox(height: AppSpace.xs),
          Text(
            'الكود هو مفتاح الغرفة: شاركو كان مع اللي تحب تلعب معاهم.',
            textAlign: TextAlign.center,
            style: AppType.label.copyWith(color: AppColors.onSurfaceMuted),
          ),
          const SizedBox(height: AppSpace.md),
          Row(
            children: [
              Expanded(
                child: BigButton(
                  label: 'شارك الدعوة',
                  icon: Icons.share_rounded,
                  onPressed: () => _share(context),
                ),
              ),
              const SizedBox(width: AppSpace.sm),
              Expanded(
                child: BigButton(
                  label: 'انسخ الرابط',
                  icon: Icons.link_rounded,
                  variant: BigButtonVariant.secondary,
                  onPressed: () => _copy(context, link, 'تنسخ الرابط'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Qr extends StatelessWidget {
  const _Qr({required this.link, required this.size});

  final String link;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpace.sm),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.outline),
      ),
      child: QrImageView(
        data: link,
        size: size,
        padding: EdgeInsets.zero,
        backgroundColor: Colors.white,
        eyeStyle: const QrEyeStyle(
          eyeShape: QrEyeShape.square,
          color: AppColors.primaryDeep,
        ),
        dataModuleStyle: const QrDataModuleStyle(
          dataModuleShape: QrDataModuleShape.square,
          color: AppColors.primaryDeep,
        ),
        semanticsLabel: 'رمز QR لدعوة غرفة قعدة',
      ),
    );
  }
}
