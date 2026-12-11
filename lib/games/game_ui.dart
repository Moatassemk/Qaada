import 'package:flutter/material.dart';

import '../theme.dart';

/// إطار مشترك لكل الألعاب: شريط عنوان + هامش موحّد.
class GamePage extends StatefulWidget {
  const GamePage({
    super.key,
    required this.title,
    required this.child,
    this.actions,
    this.padding = AppSpace.densePage,
  });

  final String title;
  final Widget child;
  final List<Widget>? actions;
  final EdgeInsetsGeometry padding;

  @override
  State<GamePage> createState() => _GamePageState();
}

class _GamePageState extends State<GamePage> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.title), actions: widget.actions),
      body: SafeArea(
        child: Padding(padding: widget.padding, child: widget.child),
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
        PaperCardVariant.standard => AppElevation.level2,
        PaperCardVariant.elevated => AppElevation.level3,
        PaperCardVariant.outlined => AppElevation.level0,
        PaperCardVariant.celebration => AppShadows.colored(AppColors.accentGold),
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
    this.color = AppColors.cardFace,
    this.padding = AppSpace.card,
    this.onTap,
  });

  final Widget child;
  final PaperCardVariant variant;
  final Color? borderColor;
  final Color color;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final card = Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(variant.radius),
        border: Border.all(
          color: borderColor ?? variant.borderColor,
          width: AppStroke.md,
        ),
        boxShadow: variant.shadows,
      ),
      child: child,
    );

    if (onTap != null) {
      return Material(
        color: AppColors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(variant.radius),
          onTap: onTap,
          child: card,
        ),
      );
    }
    return card;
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

/// زر كبير ياخذ عرض الشاشة.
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
  final bool isLoading;
  final double? width;

  @override
  Widget build(BuildContext context) {
    final colors = color != null || foreground != null
        ? (bg: color ?? variant.colors.bg, fg: foreground ?? variant.colors.fg)
        : variant.colors;

    final style = FilledButton.styleFrom(
      backgroundColor: colors.bg,
      foregroundColor: colors.fg,
      disabledBackgroundColor: colors.bg.withValues(alpha: 0.4),
      disabledForegroundColor: colors.fg.withValues(alpha: 0.4),
      minimumSize: Size(width ?? double.infinity, 64),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(AppRadius.md)),
      ),
      textStyle: AppType.button,
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpace.xl,
        vertical: AppSpace.lg,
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
        ? SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: colors.fg,
            ),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null && iconPosition == IconPosition.start) ...[
                Icon(icon, size: AppIconSize.md),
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
                Icon(icon, size: AppIconSize.md),
              ],
            ],
          );

    return SizedBox(
      width: width ?? double.infinity,
      child: FilledButton(style: style, onPressed: onPressed, child: child),
    );
  }
}

/// نص تفسيري صغير فوق الكارت.
class GameHint extends StatelessWidget {
  const GameHint(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      textAlign: TextAlign.center,
      style: AppType.bodySmall.copyWith(color: AppColors.onSurface),
    );
  }
}
