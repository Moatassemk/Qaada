import 'package:flutter/material.dart';

import '../theme.dart';
import '../widgets/animated_background.dart';
import '../widgets/zellij_pattern.dart';
import '../widgets/fun_motion.dart';
import '../widgets/game_rules_help.dart';

export '../widgets/qaada_choice_chip.dart';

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
        backgroundColor: AppColors.primaryDeep,
        foregroundColor: AppColors.surfaceRaised,
        titleTextStyle: AppType.appBar.copyWith(color: AppColors.surfaceRaised),
        iconTheme: const IconThemeData(color: AppColors.surfaceRaised),
        actionsIconTheme: const IconThemeData(color: AppColors.surfaceRaised),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(AppRadius.md)),
        ),
        flexibleSpace: ClipRRect(
          borderRadius: const BorderRadius.vertical(bottom: Radius.circular(AppRadius.md)),
          child: Stack(
            fit: StackFit.expand,
            children: [
              DecoratedBox(decoration: BoxDecoration(gradient: AppGradients.primary)),
              const ZellijPattern(
                primaryColor: AppColors.zelligeSecondary,
                secondaryColor: AppColors.accentGold,
                opacity: 0.22,
                tileSize: 64,
              ),
            ],
          ),
        ),
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (widget.showCompanion) ...[
              QaadaChechiaCompanion(
                size: 34,
                mood: widget.companionMood,
                phrase: widget.companionPhrase,
                phrases: const [
                  'يلا نلعبو؟',
                  'ركّز معايا!',
                  'شكون باش يربح؟',
                  'يلا!',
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
        actions: [
          ...?widget.actions,
          GameRulesHelpButton(
            title: widget.title,
            color: AppColors.surfaceRaised,
          ),
        ],
      ),
      body: AnimatedBackground(
        gradient: AppGradients.surface,
        child: SafeArea(
          child: Padding(
            padding: widget.padding,
            child: QaadaEntrance(
              offset: const Offset(0, 10),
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
          AppShadows.colored(Color(0xFFC97E06), alpha: 0.22),
      };

  double get radius => switch (this) {
        PaperCardVariant.standard => 20,
        PaperCardVariant.elevated => 20,
        PaperCardVariant.outlined => 16,
        PaperCardVariant.celebration => 20,
      };

  Color get borderColor => switch (this) {
        PaperCardVariant.standard => AppColors.outline,
        PaperCardVariant.elevated => AppColors.outline,
        PaperCardVariant.outlined => AppColors.outlineStrong,
        PaperCardVariant.celebration =>
          AppColors.accentGold.withValues(alpha: 0.55),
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
      child: child,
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
      offset: const Offset(0, 12),
      beginRotation: 0,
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

/// زرّ رئيسي موحّد: عالي 52، حواف ناعمة، وظلّ خفيف.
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
    this.height,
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
  final double? height;

  @override
  Widget build(BuildContext context) {
    final colors = color != null || foreground != null
        ? (bg: color ?? variant.colors.bg, fg: foreground ?? variant.colors.fg)
        : variant.colors;
    final enabled = onPressed != null;
    final radius = BorderRadius.circular(18);
    final ghost = variant == BigButtonVariant.ghost && color == null;
    final active = enabled && !isLoading;
    final Gradient? gradient = !ghost && color == null
        ? switch (variant) {
            BigButtonVariant.primary => AppGradients.royal,
            BigButtonVariant.success => AppGradients.success,
            BigButtonVariant.error => AppGradients.error,
            BigButtonVariant.gold => AppGradients.gold,
            _ => null,
          }
        : null;
    final useGradient = active && gradient != null;
    final shadowBase = color ??
        (variant == BigButtonVariant.gold ? AppColors.goldDeep : colors.bg);

    final style = FilledButton.styleFrom(
      backgroundColor: ghost || useGradient ? AppColors.transparent : colors.bg,
      foregroundColor: colors.fg,
      disabledBackgroundColor:
          ghost ? AppColors.transparent : colors.bg.withValues(alpha: 0.35),
      disabledForegroundColor: colors.fg.withValues(alpha: 0.4),
      minimumSize: Size(0, ghost ? 46 : (height ?? 52)),
      maximumSize: Size(double.infinity, height ?? 72),
      shape: RoundedRectangleBorder(borderRadius: radius),
      textStyle: AppType.button,
      elevation: 0,
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpace.lg,
        vertical: AppSpace.sm,
      ),
    ).copyWith(
      overlayColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.pressed)) {
          return colors.fg.withValues(alpha: 0.14);
        }
        if (states.contains(WidgetState.hovered)) {
          return colors.fg.withValues(alpha: 0.07);
        }
        return null;
      }),
    );

    Widget child = isLoading
        ? Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2.4,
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
                  size: 20,
                  textDirection: iconTextDirection,
                ),
                const SizedBox(width: AppSpace.sm),
              ],
              Flexible(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (icon != null && iconPosition == IconPosition.end) ...[
                const SizedBox(width: AppSpace.sm),
                Icon(
                  icon,
                  size: 20,
                  textDirection: iconTextDirection,
                ),
              ],
            ],
          );

    if (ghost) {
      return QaadaPressable(
        enabled: enabled && !isLoading,
        haptic: enabled && !isLoading,
        child: SizedBox(
          width: width ?? double.infinity,
          child: FilledButton(style: style, onPressed: onPressed, child: child),
        ),
      );
    }

    return QaadaPressable(
      enabled: enabled && !isLoading,
      haptic: enabled && !isLoading,
      child: SizedBox(
        width: width ?? double.infinity,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: radius,
            gradient: useGradient ? gradient : null,
            boxShadow: enabled
                ? [
                    BoxShadow(
                      color: shadowBase.withValues(alpha: 0.30),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                    BoxShadow(
                      color: shadowBase.withValues(alpha: 0.18),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: ClipRRect(
            borderRadius: radius,
            child:
                FilledButton(style: style, onPressed: onPressed, child: child),
          ),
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
        style: AppType.bodySmall.copyWith(color: AppColors.onSurfaceMuted),
      ),
    );
  }
}
