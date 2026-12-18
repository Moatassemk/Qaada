import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme.dart';
import '../widgets/arch_frame.dart';
import '../widgets/fun_motion.dart';
import '../widgets/zellij_pattern.dart';
import 'loup_engine.dart';

/// Shared visual pieces for «ذيب في الحومة» (Loup Garou).
///
/// Night surfaces are deep navy with the eight-point star field, gold
/// Lalezar titles and blue arch cards with a dotted gold border. Day
/// surfaces are cream with blue CTAs; red is reserved for vote/eliminate.

class LoupPalette {
  LoupPalette._();

  static const Color night = Color(0xFF071233);
  static const Color nightCard = Color(0xFF12234D);
  static const Color nightCardDeep = Color(0xFF0E1D42);
  static const Color nightLine = Color(0xFF2A4070);
  static const Color archBlue = Color(0xFF12306E);
  static const Color cream = Color(0xFFFBF3E2);
  static const Color creamMuted = Color(0xFFC9D4EC);
  static const Color dayCard = Color(0xFFFFFCF6);
  static const Color dayLine = Color(0xFFE5DAC7);
  static const Color jasmine = Color(0xFFFFFBF2);
  static const Color harissa = Color(0xFFE0331F);
  static const Color saffron = Color(0xFFF2A81D);
}

/// Coloured initial-avatar palette (matches the discussion mock).
const List<Color> loupAvatarColors = [
  Color(0xFF1B4DB1),
  Color(0xFF1F6F43),
  Color(0xFF7B3FA0),
  Color(0xFF0E7490),
  Color(0xFF9A5B13),
  Color(0xFFB4234A),
  Color(0xFF334155),
  Color(0xFFC0341D),
  Color(0xFF5B7C1E),
  Color(0xFF2563EB),
];

Color loupAvatarColor(int seed) =>
    loupAvatarColors[seed.abs() % loupAvatarColors.length];

IconData loupRoleIcon(LoupRole role) => switch (role) {
      LoupRole.neighbor => Icons.home_rounded,
      LoupRole.seer => Icons.visibility_rounded,
      LoupRole.witch => Icons.science_rounded,
      LoupRole.hunter => Icons.gps_fixed_rounded,
      LoupRole.cupid => Icons.favorite_rounded,
      LoupRole.guard => Icons.shield_rounded,
      LoupRole.curious => Icons.search_rounded,
      LoupRole.sheep => Icons.pets_rounded,
      LoupRole.wolf => Icons.nightlight_round,
      LoupRole.bigWolf => Icons.dark_mode_rounded,
      LoupRole.thief => Icons.swap_horiz_rounded,
      LoupRole.loneWolf => Icons.brightness_3_rounded,
      LoupRole.mayor => Icons.account_balance_rounded,
      LoupRole.idiot => Icons.theater_comedy_rounded,
    };

Color loupTeamColor(LoupTeam team) => switch (team) {
      LoupTeam.village => AppColors.success,
      LoupTeam.wolves => AppColors.danger,
      LoupTeam.independent => const Color(0xFF7B3FA0),
    };

/// Full-screen star-pattern background, night navy or day cream.
class LoupBackground extends StatelessWidget {
  const LoupBackground({super.key, required this.night, required this.child});

  final bool night;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: night ? LoupPalette.night : LoupPalette.cream,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (night)
            const ZellijPattern(
              primaryColor: Color(0xFF2C5DB8),
              secondaryColor: AppColors.accentGold,
              opacity: 0.32,
              tileSize: 96,
            )
          else
            const ZellijPattern(
              primaryColor: Color(0xFFC7CFDE),
              secondaryColor: AppColors.accentGold,
              opacity: 0.4,
              tileSize: 96,
            ),
          child,
        ],
      ),
    );
  }
}

/// Big rounded CTA: gold on night, blue on day, red for vote/eliminate.
class LoupCta extends StatelessWidget {
  const LoupCta({
    super.key,
    required this.label,
    required this.onPressed,
    this.color = AppColors.accentGold,
    this.foreground = AppColors.onAccentGold,
    this.icon,
    this.haptic = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final Color color;
  final Color foreground;
  final IconData? icon;
  final bool haptic;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    // المعطّل يبقى مقروء: خلفية باهتة والنص بلون الزرّ الكامل.
    final face = enabled ? color : color.withValues(alpha: 0.22);
    return QaadaPressable(
      enabled: enabled,
      haptic: haptic && enabled,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(28),
          child: Container(
            height: 64,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: face,
              borderRadius: BorderRadius.circular(28),
              boxShadow: enabled
                  ? [
                      BoxShadow(
                        color: Color.alphaBlend(
                          Colors.black.withValues(alpha: 0.35),
                          color,
                        ),
                        offset: const Offset(0, 5),
                      ),
                    ]
                  : null,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: AppType.displayFamily,
                      fontSize: 26,
                      height: 1.3,
                      color: enabled ? foreground : color,
                    ),
                  ),
                ),
                if (icon != null) ...[
                  const SizedBox(width: 10),
                  Icon(
                    icon,
                    color: enabled ? foreground : color,
                    size: 24,
                    textDirection: TextDirection.ltr,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Outlined secondary button (night or day flavour).
class LoupGhostButton extends StatelessWidget {
  const LoupGhostButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.night = true,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool night;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final fg = night ? LoupPalette.cream : AppColors.primary;
    return QaadaPressable(
      enabled: onPressed != null,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(28),
          child: Container(
            height: 56,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              border: Border.all(
                color: night
                    ? LoupPalette.cream.withValues(alpha: 0.55)
                    : AppColors.primary.withValues(alpha: 0.6),
                width: 1.6,
              ),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: AppType.bodyFamily,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      height: 1.4,
                      color: fg,
                    ),
                  ),
                ),
                if (icon != null) ...[
                  const SizedBox(width: 8),
                  Icon(icon, color: fg, size: 22),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Coloured circle with the player's initial.
class LoupAvatar extends StatelessWidget {
  const LoupAvatar({
    super.key,
    required this.name,
    required this.seed,
    this.size = 48,
    this.dimmed = false,
  });

  final String name;
  final int seed;
  final double size;
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    final trimmed = name.trim();
    final initial =
        trimmed.isEmpty ? '؟' : String.fromCharCode(trimmed.runes.first);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: dimmed ? const Color(0xFF64748B) : loupAvatarColor(seed),
      ),
      child: Text(
        initial,
        style: TextStyle(
          fontFamily: AppType.bodyFamily,
          fontSize: size * 0.44,
          fontWeight: FontWeight.w900,
          height: 1.2,
          color: Colors.white,
        ),
      ),
    );
  }
}

class LoupChipLabel extends StatelessWidget {
  const LoupChipLabel({
    super.key,
    required this.label,
    this.background,
    this.foreground,
    this.icon,
    this.dense = false,
  });

  final String label;
  final Color? background;
  final Color? foreground;
  final IconData? icon;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final bg = background ?? LoupPalette.nightCard;
    final fg = foreground ?? LoupPalette.cream;
    return Container(
      padding: dense
          ? const EdgeInsets.symmetric(horizontal: 10, vertical: 4)
          : const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 16, color: fg),
            const SizedBox(width: 6),
          ],
          Text(
            label,
            style: TextStyle(
              fontFamily: AppType.bodyFamily,
              fontSize: dense ? 12 : 14,
              fontWeight: FontWeight.w800,
              height: 1.35,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}

/// The blue arch role card with the dotted gold border.
class LoupRoleCard extends StatelessWidget {
  const LoupRoleCard({super.key, required this.role, this.compact = false});

  final LoupRole role;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final teamColor = loupTeamColor(role.team);
    return ArchFrame(
      frameColor: AppColors.primary,
      dotColor: AppColors.accentGold,
      innerColor: LoupPalette.archBlue,
      showCrownStar: true,
      padding: EdgeInsets.fromLTRB(18, compact ? 8 : 16, 18, 18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          LoupChipLabel(
            label: role.teamTitle,
            background: teamColor,
            foreground: Colors.white,
          ),
          SizedBox(height: compact ? 10 : 16),
          Container(
            width: compact ? 64 : 84,
            height: compact ? 64 : 84,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: LoupPalette.night,
            ),
            child: Icon(
              loupRoleIcon(role),
              size: compact ? 34 : 44,
              color: AppColors.accentGold,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            role.title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: AppType.displayFamily,
              fontSize: compact ? 34 : 44,
              height: 1.3,
              color: LoupPalette.cream,
            ),
          ),
          Text(
            role.tagline,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: AppType.bodyFamily,
              fontSize: 16,
              fontWeight: FontWeight.w700,
              height: 1.45,
              color: AppColors.accentGold,
            ),
          ),
          const SizedBox(height: 14),
          const Divider(color: LoupPalette.nightLine, height: 1),
          const SizedBox(height: 12),
          _RoleFact(label: 'شنوة تعمل؟', text: role.ability),
          const SizedBox(height: 10),
          _RoleFact(label: 'تفيّق وقتاش؟', text: role.wakeInfo),
        ],
      ),
    );
  }
}

class _RoleFact extends StatelessWidget {
  const _RoleFact({required this.label, required this.text});

  final String label;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(
            fontFamily: AppType.bodyFamily,
            fontSize: 13,
            fontWeight: FontWeight.w900,
            height: 1.4,
            color: LoupPalette.creamMuted,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          text,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontFamily: AppType.bodyFamily,
            fontSize: 16,
            fontWeight: FontWeight.w600,
            height: 1.5,
            color: LoupPalette.cream,
          ),
        ),
      ],
    );
  }
}

/// Opens a day-themed popup with the full explanation of a role.
Future<void> showLoupRoleInfo(BuildContext context, LoupRole role) {
  return showDialog<void>(
    context: context,
    barrierColor: LoupPalette.night.withValues(alpha: 0.55),
    builder: (_) => _LoupRoleInfoDialog(role: role),
  );
}

/// Small info dot shown beside a role name; taps open [showLoupRoleInfo].
class LoupRoleInfoButton extends StatelessWidget {
  const LoupRoleInfoButton({super.key, required this.role});

  final LoupRole role;

  @override
  Widget build(BuildContext context) {
    final tint = loupTeamColor(role.team);
    return IconButton(
      tooltip: 'شرح دور ${role.title}',
      onPressed: () => showLoupRoleInfo(context, role),
      icon: Icon(Icons.info_outline_rounded, size: 20, color: tint),
      visualDensity: VisualDensity.compact,
      style: IconButton.styleFrom(
        backgroundColor: tint.withValues(alpha: 0.10),
        shape: const CircleBorder(),
        side: BorderSide(color: tint.withValues(alpha: 0.25)),
      ),
    );
  }
}

class _LoupRoleInfoDialog extends StatelessWidget {
  const _LoupRoleInfoDialog({required this.role});

  final LoupRole role;

  @override
  Widget build(BuildContext context) {
    final teamColor = loupTeamColor(role.team);
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 420,
          maxHeight: MediaQuery.sizeOf(context).height * 0.84,
        ),
        child: Material(
          color: LoupPalette.dayCard,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
            side: BorderSide(color: teamColor.withValues(alpha: 0.35)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: double.infinity,
                color: teamColor,
                padding: const EdgeInsets.fromLTRB(18, 14, 8, 14),
                child: Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.18),
                      ),
                      child: Icon(
                        loupRoleIcon(role),
                        color: Colors.white,
                        size: 28,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            role.teamTitle,
                            style: TextStyle(
                              fontFamily: AppType.bodyFamily,
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              height: 1.35,
                              color: Colors.white.withValues(alpha: 0.88),
                            ),
                          ),
                          Text(
                            role.title,
                            style: const TextStyle(
                              fontFamily: AppType.displayFamily,
                              fontSize: 30,
                              height: 1.25,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'سدّ',
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                      color: Colors.white,
                    ),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        role.tagline,
                        style: TextStyle(
                          fontFamily: AppType.bodyFamily,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          height: 1.45,
                          color: teamColor,
                        ),
                      ),
                      const SizedBox(height: 14),
                      const Divider(color: LoupPalette.dayLine, height: 1),
                      const SizedBox(height: 14),
                      _RoleInfoBlock(
                        label: 'شنوة تعمل؟',
                        text: role.ability,
                      ),
                      const SizedBox(height: 14),
                      _RoleInfoBlock(
                        label: 'تفيّق وقتاش؟',
                        text: role.wakeInfo,
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
                child: LoupCta(
                  label: 'فهمت',
                  color: AppColors.primary,
                  foreground: Colors.white,
                  haptic: true,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoleInfoBlock extends StatelessWidget {
  const _RoleInfoBlock({required this.label, required this.text});

  final String label;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontFamily: AppType.bodyFamily,
            fontSize: 13,
            fontWeight: FontWeight.w900,
            height: 1.4,
            color: AppColors.onSurfaceMuted,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          text,
          style: const TextStyle(
            fontFamily: AppType.bodyFamily,
            fontSize: 16,
            fontWeight: FontWeight.w600,
            height: 1.55,
            color: AppColors.onSurface,
          ),
        ),
      ],
    );
  }
}

/// «المقدّم يحكي» narrator card: the exact line read aloud at night.
class LoupNarratorCard extends StatelessWidget {
  const LoupNarratorCard({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
      decoration: BoxDecoration(
        color: LoupPalette.nightCard,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: LoupPalette.nightLine),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.mic_rounded, size: 18, color: AppColors.accentGold),
              SizedBox(width: 6),
              Text(
                'المقدّم يحكي',
                style: TextStyle(
                  fontFamily: AppType.bodyFamily,
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                  height: 1.4,
                  color: AppColors.accentGold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            text,
            style: const TextStyle(
              fontFamily: AppType.bodyFamily,
              fontSize: 20,
              fontWeight: FontWeight.w800,
              height: 1.55,
              color: LoupPalette.cream,
            ),
          ),
        ],
      ),
    );
  }
}

/// Rounded section card for setup/day lists.
class LoupSectionCard extends StatelessWidget {
  const LoupSectionCard({
    super.key,
    required this.child,
    this.night = false,
    this.padding = const EdgeInsets.all(16),
  });

  final Widget child;
  final bool night;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: night ? LoupPalette.nightCard : LoupPalette.dayCard,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: night ? LoupPalette.nightLine : LoupPalette.dayLine,
        ),
      ),
      child: child,
    );
  }
}

/// − value + stepper.
class LoupStepper extends StatelessWidget {
  const LoupStepper({
    super.key,
    required this.value,
    required this.onMinus,
    required this.onPlus,
    this.night = false,
  });

  final int value;
  final VoidCallback? onMinus;
  final VoidCallback? onPlus;
  final bool night;

  @override
  Widget build(BuildContext context) {
    final fg = night ? LoupPalette.cream : AppColors.onSurface;
    Widget button(IconData icon, VoidCallback? onTap, String label) {
      return IconButton(
        tooltip: label,
        onPressed: onTap,
        icon: Icon(icon),
        color: fg,
        disabledColor: fg.withValues(alpha: 0.3),
        style: IconButton.styleFrom(
          backgroundColor:
              night ? LoupPalette.nightCardDeep : AppColors.surfaceSunken,
          shape: const CircleBorder(),
        ),
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        button(Icons.remove_rounded, onMinus, 'نقّص'),
        SizedBox(
          width: 52,
          child: Text(
            '$value',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: AppType.bodyFamily,
              fontSize: 24,
              fontWeight: FontWeight.w900,
              height: 1.3,
              color: fg,
            ),
          ),
        ),
        button(Icons.add_rounded, onPlus, 'زيد'),
      ],
    );
  }
}

/// Selectable player row used by every night/day picker.
class LoupPickTile extends StatelessWidget {
  const LoupPickTile({
    super.key,
    required this.name,
    required this.seed,
    required this.selected,
    required this.onTap,
    this.subtitle,
    this.night = true,
    this.enabled = true,
    this.dimmed = false,
    this.badge,
  });

  final String name;
  final int seed;
  final bool selected;
  final VoidCallback? onTap;
  final String? subtitle;
  final bool night;
  final bool enabled;
  final bool dimmed;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    final fg = night ? LoupPalette.cream : AppColors.onSurface;
    final border = selected
        ? AppColors.accentGold
        : (night ? LoupPalette.nightLine : LoupPalette.dayLine);
    return QaadaPressable(
      enabled: enabled && onTap != null,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: BorderRadius.circular(20),
          child: AnimatedContainer(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 160),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: selected
                  ? (night ? const Color(0xFF1D3468) : const Color(0xFFFBE8BE))
                  : (night ? LoupPalette.nightCard : LoupPalette.dayCard),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: border, width: selected ? 2.2 : 1.2),
            ),
            child: Row(
              children: [
                LoupAvatar(name: name, seed: seed, size: 44, dimmed: dimmed),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: AppType.bodyFamily,
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          height: 1.4,
                          color: dimmed ? fg.withValues(alpha: 0.55) : fg,
                          decoration:
                              dimmed ? TextDecoration.lineThrough : null,
                        ),
                      ),
                      if (subtitle != null)
                        Text(
                          subtitle!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: AppType.bodyFamily,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            height: 1.4,
                            color: night
                                ? LoupPalette.creamMuted
                                : AppColors.onSurfaceMuted,
                          ),
                        ),
                    ],
                  ),
                ),
                if (badge != null)
                  LoupChipLabel(
                    label: badge!,
                    background: AppColors.danger,
                    foreground: Colors.white,
                  )
                else if (selected)
                  const Icon(
                    Icons.check_circle_rounded,
                    color: AppColors.accentGold,
                    size: 26,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Intro hero: arch, full moon, wolf-head silhouette and rooftops.
class LoupMoonWolfArt extends StatelessWidget {
  const LoupMoonWolfArt({super.key, this.height = 320});

  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: ArchFrame(
        frameColor: AppColors.primary,
        dotColor: AppColors.accentGold,
        innerColor: LoupPalette.nightCardDeep,
        watermark: false,
        padding: EdgeInsets.zero,
        child: CustomPaint(
          painter: _MoonWolfPainter(),
          size: Size.infinite,
        ),
      ),
    );
  }
}

class _MoonWolfPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Gold diamond stars.
    final starPaint = Paint()..color = AppColors.accentGold;
    for (final p in const [
      Offset(0.16, 0.30),
      Offset(0.24, 0.16),
      Offset(0.50, 0.08),
      Offset(0.78, 0.16),
      Offset(0.86, 0.32),
      Offset(0.70, 0.42),
      Offset(0.30, 0.44),
    ]) {
      final c = Offset(p.dx * w, p.dy * h);
      const r = 5.0;
      canvas.drawPath(
        Path()
          ..moveTo(c.dx, c.dy - r)
          ..lineTo(c.dx + r, c.dy)
          ..lineTo(c.dx, c.dy + r)
          ..lineTo(c.dx - r, c.dy)
          ..close(),
        starPaint,
      );
    }

    // Full moon.
    final moonCentre = Offset(w * 0.5, h * 0.40);
    final moonR = math.min(w, h) * 0.27;
    canvas.drawCircle(
      moonCentre,
      moonR,
      Paint()..color = const Color(0xFFF7EFDB),
    );
    final crater = Paint()..color = const Color(0xFFE4D9BE);
    canvas.drawCircle(moonCentre + Offset(-moonR * 0.45, -moonR * 0.35),
        moonR * 0.13, crater);
    canvas.drawCircle(
        moonCentre + Offset(moonR * 0.5, -moonR * 0.15), moonR * 0.11, crater);
    canvas.drawCircle(
        moonCentre + Offset(-moonR * 0.25, moonR * 0.55), moonR * 0.10, crater);
    canvas.drawCircle(
        moonCentre + Offset(moonR * 0.35, moonR * 0.5), moonR * 0.14, crater);

    // Wolf head silhouette: pointed ears, cheeks, tapered muzzle.
    final cx = moonCentre.dx;
    final cy = moonCentre.dy;
    final s = moonR;
    final wolf = Path()
      ..moveTo(cx - s * 0.42, cy - s * 0.62) // left ear tip
      ..lineTo(cx - s * 0.16, cy - s * 0.34) // inner left ear
      ..lineTo(cx + s * 0.16, cy - s * 0.34)
      ..lineTo(cx + s * 0.42, cy - s * 0.62) // right ear tip
      ..lineTo(cx + s * 0.44, cy - s * 0.05)
      ..quadraticBezierTo(
          cx + s * 0.42, cy + s * 0.42, cx + s * 0.18, cy + s * 0.62)
      ..quadraticBezierTo(cx, cy + s * 0.74, cx - s * 0.18, cy + s * 0.62)
      ..quadraticBezierTo(
          cx - s * 0.42, cy + s * 0.42, cx - s * 0.44, cy - s * 0.05)
      ..close();
    canvas.drawPath(wolf, Paint()..color = LoupPalette.night);

    // Slanted gold eyes.
    final eyePaint = Paint()
      ..color = AppColors.accentGold
      ..strokeWidth = math.max(3, s * 0.055)
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(cx - s * 0.30, cy - s * 0.02),
        Offset(cx - s * 0.10, cy + s * 0.08), eyePaint);
    canvas.drawLine(Offset(cx + s * 0.30, cy - s * 0.02),
        Offset(cx + s * 0.10, cy + s * 0.08), eyePaint);

    // Rooftops with lit windows and arched doors.
    final house = Paint()..color = const Color(0xFF16306B);
    final door = Paint()..color = AppColors.primary;
    final windowPaint = Paint()..color = const Color(0xFFFFC95C);
    void building(double x, double width, double top) {
      canvas.drawRect(Rect.fromLTRB(x, top, x + width, h), house);
      final doorW = width * 0.26;
      final doorH = h * 0.16;
      final dx = x + (width - doorW) / 2;
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTRB(dx, h - doorH, dx + doorW, h),
          topLeft: Radius.circular(doorW / 2),
          topRight: Radius.circular(doorW / 2),
        ),
        door,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(x + width * 0.72, top + h * 0.07),
            width: 13,
            height: 20,
          ),
          const Radius.circular(7),
        ),
        windowPaint,
      );
    }

    building(-w * 0.02, w * 0.36, h * 0.76);
    building(w * 0.36, w * 0.30, h * 0.68);
    building(w * 0.68, w * 0.34, h * 0.78);
  }

  @override
  bool shouldRepaint(_MoonWolfPainter oldDelegate) => false;
}

/// Morning hero: sunrise over the rooftops.
class LoupSunriseArt extends StatelessWidget {
  const LoupSunriseArt({super.key, this.height = 190});

  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: ArchFrame(
        frameColor: AppColors.primary,
        dotColor: AppColors.accentGold,
        innerColor: const Color(0xFFFBE8BE),
        watermark: false,
        padding: EdgeInsets.zero,
        child: CustomPaint(
          painter: _SunrisePainter(),
          size: Size.infinite,
        ),
      ),
    );
  }
}

class _SunrisePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final centre = Offset(w * 0.5, h * 0.78);
    final r = math.min(w, h) * 0.34;

    final rayPaint = Paint()
      ..color = AppColors.accentGold
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 7; i++) {
      final angle = math.pi + i * math.pi / 6;
      final from = centre + Offset(math.cos(angle), math.sin(angle)) * (r + 12);
      final to = centre + Offset(math.cos(angle), math.sin(angle)) * (r + 30);
      canvas.drawLine(from, to, rayPaint);
    }
    canvas.drawCircle(centre, r, Paint()..color = AppColors.accentGold);
    canvas.drawCircle(
      centre,
      r * 0.78,
      Paint()..color = const Color(0xFFFFC95C),
    );

    final house = Paint()..color = AppColors.primary;
    final door = Paint()..color = AppColors.primaryDeep;
    void building(double x, double width, double top) {
      canvas.drawRect(Rect.fromLTRB(x, top, x + width, h), house);
      final doorW = width * 0.24;
      final dx = x + (width - doorW) / 2;
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTRB(dx, h - h * 0.2, dx + doorW, h),
          topLeft: Radius.circular(doorW / 2),
          topRight: Radius.circular(doorW / 2),
        ),
        door,
      );
    }

    building(-w * 0.02, w * 0.34, h * 0.72);
    building(w * 0.68, w * 0.34, h * 0.74);
    canvas.drawRect(
      Rect.fromLTRB(0, h * 0.94, w, h),
      Paint()..color = AppColors.primaryDeep,
    );
  }

  @override
  bool shouldRepaint(_SunrisePainter oldDelegate) => false;
}
