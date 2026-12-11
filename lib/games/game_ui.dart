import 'package:flutter/material.dart';

import '../theme.dart';

/// إطار مشترك لكل الألعاب: شريط عنوان + هامش موحّد.
/// يخلّي الشاشة مضوية طول اللعب.
class GamePage extends StatefulWidget {
  const GamePage({
    super.key,
    required this.title,
    required this.child,
    this.actions,
    this.padding = const EdgeInsets.fromLTRB(20, 8, 20, 20),
  });

  final String title;
  final Widget child;
  final List<Widget>? actions;
  final EdgeInsets padding;

  @override
  State<GamePage> createState() => _GamePageState();
}

class _GamePageState extends State<GamePage> {
  @override
  void initState() {
    super.initState();
    // WakelockPlus.enable().catchError((Object _) {}); // Removed in original but in Task 1 code.
  }

  @override
  void dispose() {
    // WakelockPlus.disable().catchError((Object _) {});
    super.dispose();
  }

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
        PaperCardVariant.standard => AppShadows.level2,
        PaperCardVariant.elevated => AppShadows.level3,
        PaperCardVariant.outlined => [],
        PaperCardVariant.celebration => AppShadows.colored(AppColors.gold),
      };

  double get radius => switch (this) {
        PaperCardVariant.standard => AppRadii.lg,
        PaperCardVariant.elevated => AppRadii.xl,
        PaperCardVariant.outlined => AppRadii.lg,
        PaperCardVariant.celebration => AppRadii.xl,
      };

  Color get borderColor => switch (this) {
        PaperCardVariant.standard => AppColors.gold,
        PaperCardVariant.elevated => AppColors.primary,
        PaperCardVariant.outlined => AppColors.outlineVariant,
        PaperCardVariant.celebration => Color(0xFFC98B1F),
      };
}

/// الكارت الأبيض اللي عليه النص الكبير.
class PaperCard extends StatelessWidget {
  const PaperCard({
    super.key,
    required this.child,
    this.variant = PaperCardVariant.standard,
    this.borderColor,
    this.color = Colors.white,
    this.padding = const EdgeInsets.all(20),
    this.onTap,
  });

  final Widget child;
  final PaperCardVariant variant;
  final Color? borderColor;
  final Color color;
  final EdgeInsets padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final widget_ = Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(variant.radius),
        border: Border.all(
          color: borderColor ?? variant.borderColor,
          width: 3,
        ),
        boxShadow: variant.shadows,
      ),
      child: child,
    );

    if (onTap != null) {
      return Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(variant.radius),
          onTap: onTap,
          child: widget_,
        ),
      );
    }
    return widget_;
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
        BigButtonVariant.primary => (bg: AppColors.primary, fg: Colors.white),
        BigButtonVariant.secondary => (bg: AppColors.surface, fg: AppColors.onSurface),
        BigButtonVariant.success => (bg: AppColors.success, fg: Colors.white),
        BigButtonVariant.error => (bg: AppColors.error, fg: Colors.white),
        BigButtonVariant.gold => (bg: AppColors.gold, fg: AppColors.primaryContainer),
        BigButtonVariant.ghost => (bg: Colors.transparent, fg: AppColors.primary),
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
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadii.lg)),
      textStyle: const TextStyle(fontFamily: 'Tajawal', fontSize: 20, fontWeight: FontWeight.w900),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
    ).copyWith(
      overlayColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.pressed)) return Colors.white.withValues(alpha: 0.15);
        if (states.contains(WidgetState.hovered)) return Colors.white.withValues(alpha: 0.08);
        return null;
      }),
    );

    Widget child = isLoading
        ? SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(strokeWidth: 2.5, color: colors.fg),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null && iconPosition == IconPosition.start) ...[
                Icon(icon, size: 22),
                const SizedBox(width: 10),
              ],
              Flexible(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.visible,
                ),
              ),
              if (icon != null && iconPosition == IconPosition.end) ...[
                const SizedBox(width: 10),
                Icon(icon, size: 22),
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
      style: const TextStyle(fontSize: 16, height: 1.4, color: AppColors.onSurface),
    );
  }
}
