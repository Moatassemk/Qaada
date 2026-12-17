import 'package:flutter/material.dart';

import '../theme.dart';
import '../widgets/animated_background.dart';
import '../widgets/fun_motion.dart';

/// إطار مشترك لكل الألعاب: شريط عنوان + هامش موحّد.
class GamePage extends StatefulWidget {
  const GamePage({
    super.key,
    required this.title,
    required this.child,
    this.actions,
    this.padding = AppSpace.densePage,
    this.companionMood = QaadaChechiaCompanionMood.idle,
    this.companionPhrase,
    this.showCompanion = true,
  });

  final String title;
  final Widget child;
  final List<Widget>? actions;
  final EdgeInsetsGeometry padding;
  final QaadaChechiaCompanionMood companionMood;
  final String? companionPhrase;
  final bool showCompanion;

  @override
  State<GamePage> createState() => _GamePageState();
}

class _GamePageState extends State<GamePage> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (widget.showCompanion) ...[
              QaadaChechiaCompanion(
                size: 38,
                mood: widget.companionMood,
                phrase: widget.companionPhrase,
                phrases: const [
                  'يلا نلعبو؟',
                  'ركّز معايا!',
                  'شكون باش يربح؟',
                  'ما تقولهاش!',
                ],
              ),
              const SizedBox(width: AppSpace.xs),
            ],
            Flexible(
              child: Text(
                widget.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: widget.actions,
      ),
      body: AnimatedBackground(
        gradient: AppGradients.surface,
        child: SafeArea(
          child: Padding(
            padding: widget.padding,
            child: QaadaEntrance(
              offset: const Offset(0, 12),
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}

enum PaperCardVariant {
  standard,
  elevated,
  outlined,
  celebration;

  List<BoxShadow> get shadows => switch (this) {
        PaperCardVariant.standard => AppElevation.level1,
        PaperCardVariant.elevated => AppElevation.level2,
        PaperCardVariant.outlined => AppElevation.level0,
        PaperCardVariant.celebration =>
          AppShadows.colored(AppColors.accentGold),
      };

  double get radius => switch (this) {
        PaperCardVariant.standard => AppRadius.lg,
        PaperCardVariant.elevated => AppRadius.lg,
        PaperCardVariant.outlined => AppRadius.md,
        PaperCardVariant.celebration => AppRadius.lg,
      };

  Color get borderColor => switch (this) {
        PaperCardVariant.standard => AppColors.outline,
        PaperCardVariant.elevated => AppColors.primary,
        PaperCardVariant.outlined => AppColors.outlineStrong,
        PaperCardVariant.celebration => AppColors.accentGold,
      };
}

/// الكارت اللي عليه النص الكبير.
class PaperCard extends StatelessWidget {
  const PaperCard({
    super.key,
    required this.child,
    this.variant = PaperCardVariant.standard,
    this.borderColor,
    this.color = AppColors.surfaceRaised,
    this.padding = AppSpace.card,
    this.onTap,
    this.animateEntrance = true,
    this.entranceIndex = 0,
  });

  final Widget child;
  final PaperCardVariant variant;
  final Color? borderColor;
  final Color color;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final bool animateEntrance;
  final int entranceIndex;

  @override
  Widget build(BuildContext context) {
    final card = AnimatedContainer(
      duration: qaadaReduceMotion(context) ? Duration.zero : AppMotion.phase,
      curve: Curves.easeOutCubic,
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(variant.radius),
        border: Border.all(
          color: borderColor ?? variant.borderColor,
          width: AppStroke.hairline,
        ),
        boxShadow: variant.shadows,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Tunisian arch crest on elevated/celebration cards.
          if (variant != PaperCardVariant.standard) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 34,
                  height: 3,
                  decoration: BoxDecoration(
                    color: AppColors.accentGold,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  width: 7,
                  height: 7,
                  decoration: const BoxDecoration(
                    color: AppColors.harissaBright,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  width: 34,
                  height: 3,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpace.sm),
          ],
          child,
        ],
      ),
    );

    Widget result = card;
    if (onTap != null) {
      result = QaadaPressable(
        haptic: true,
        child: Material(
          color: AppColors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(variant.radius),
            onTap: onTap,
            child: card,
          ),
        ),
      );
    }
    if (!animateEntrance) return result;
    return QaadaEntrance(
      index: entranceIndex,
      offset: const Offset(0, 14),
      beginRotation: entranceIndex.isEven ? -0.006 : 0.006,
      child: result,
    );
  }
}

enum IconPosition { start, end }

enum BigButtonVariant {
  primary,
  secondary,
  success,
  error,
  gold,
  ghost;

  ({Color bg, Color fg}) get colors => switch (this) {
        BigButtonVariant.primary => (
            bg: AppColors.primary,
            fg: AppColors.onPrimary,
          ),
        BigButtonVariant.secondary => (
            bg: AppColors.surfaceSunken,
            fg: AppColors.onSurface,
          ),
        BigButtonVariant.success => (
            bg: AppColors.success,
            fg: AppColors.onSuccess,
          ),
        BigButtonVariant.error => (
            bg: AppColors.danger,
            fg: AppColors.onDanger,
          ),
        BigButtonVariant.gold => (
            bg: AppColors.accentGold,
            fg: AppColors.onAccentGold,
          ),
        BigButtonVariant.ghost => (
            bg: AppColors.transparent,
            fg: AppColors.primary,
          ),
      };
}

/// زر كبير ياخذ عرض الشاشة، مع حافة سفلى ملوّنة كيما في الموكاب.
class BigButton extends StatelessWidget {
  const BigButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = BigButtonVariant.primary,
    this.color,
    this.foreground,
    this.icon,
    this.iconPosition = IconPosition.start,
    this.iconTextDirection,
    this.isLoading = false,
    this.width,
  });

  final String label;
  final VoidCallback? onPressed;
  final BigButtonVariant variant;
  final Color? color;
  final Color? foreground;
  final IconData? icon;
  final IconPosition iconPosition;

  /// Set to [TextDirection.ltr] for a directional arrow so the icon font does
  /// not mirror it a second time.
  final TextDirection? iconTextDirection;
  final bool isLoading;
  final double? width;

  @override
  Widget build(BuildContext context) {
    final colors = color != null || foreground != null
        ? (bg: color ?? variant.colors.bg, fg: foreground ?? variant.colors.fg)
        : variant.colors;
    final enabled = onPressed != null;
    final radius = BorderRadius.circular(AppRadius.pill);

    final style = FilledButton.styleFrom(
      backgroundColor: colors.bg,
      foregroundColor: colors.fg,
      disabledBackgroundColor: colors.bg.withValues(alpha: 0.4),
      disabledForegroundColor: colors.fg.withValues(alpha: 0.4),
      minimumSize: const Size(0, 64),
      shape: RoundedRectangleBorder(borderRadius: radius),
      textStyle: AppType.button,
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpace.lg,
        vertical: AppSpace.sm,
      ),
    ).copyWith(
      overlayColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.pressed)) {
          return colors.fg.withValues(alpha: 0.15);
        }
        if (states.contains(WidgetState.hovered)) {
          return colors.fg.withValues(alpha: 0.08);
        }
        return null;
      }),
    );

    Widget child = isLoading
        ? Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: colors.fg,
                ),
              ),
              const SizedBox(width: AppSpace.sm),
              const QaadaLoadingDots(),
            ],
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null && iconPosition == IconPosition.start) ...[
                Icon(
                  icon,
                  size: AppIconSize.md,
                  textDirection: iconTextDirection,
                ),
                const SizedBox(width: AppSpace.sm),
              ],
              Flexible(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.visible,
                ),
              ),
              if (icon != null && iconPosition == IconPosition.end) ...[
                const SizedBox(width: AppSpace.sm),
                Icon(
                  icon,
                  size: AppIconSize.md,
                  textDirection: iconTextDirection,
                ),
              ],
            ],
          );

    if (variant == BigButtonVariant.ghost) {
      return QaadaPressable(
        enabled: enabled && !isLoading,
        haptic: enabled && !isLoading,
        child: SizedBox(
          width: width ?? double.infinity,
          child: FilledButton(
            style: style.copyWith(
              backgroundColor:
                  const WidgetStatePropertyAll<Color>(AppColors.transparent),
              foregroundColor: WidgetStatePropertyAll<Color>(colors.fg),
              minimumSize: const WidgetStatePropertyAll<Size>(Size(0, 56)),
            ),
            onPressed: onPressed,
            child: child,
          ),
        ),
      );
    }

    final edge = enabled
        ? Color.alphaBlend(
            AppColors.primaryDeep.withValues(alpha: 0.24),
            colors.bg,
          )
        : colors.bg.withValues(alpha: 0.4);

    return QaadaPressable(
      enabled: enabled && !isLoading,
      haptic: enabled && !isLoading,
      child: SizedBox(
        width: width ?? double.infinity,
        child: Container(
          decoration: BoxDecoration(
            color: edge,
            borderRadius: radius,
            boxShadow: [
              BoxShadow(
                color: AppColors.primaryDeep.withValues(alpha: 0.12),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          padding: const EdgeInsets.only(bottom: 5),
          child: FilledButton(style: style, onPressed: onPressed, child: child),
        ),
      ),
    );
  }
}

/// نص تفسيري صغير فوق الكارت.
class GameHint extends StatelessWidget {
  const GameHint(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return QaadaPhaseSwitcher(
      duration: AppMotion.fast,
      slide: const Offset(0, 6),
      child: Text(
        text,
        key: ValueKey<String>(text),
        textAlign: TextAlign.center,
        style: AppType.bodySmall.copyWith(color: AppColors.onSurface),
      ),
    );
  }
}
