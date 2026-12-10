# Qaada Top-Tier Redesign Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Transform Qaada from a functional party game app into a distinctive, delightful "top-tier" experience that feels authentically Tunisian — celebratory, polished, and memorable — through deliberate visual identity, choreographed motion, and crafted micro-interactions.

**Architecture:** Incremental, screen-by-screen redesign preserving all existing game logic. Each screen gets a "visual personality" while sharing a cohesive design system (colors, type, motion tokens, zellij pattern). No logic changes — pure UI/UX elevation.

**Tech Stack:** Flutter 3.27+, Material 3, `flutter_animate` for choreographed animations, existing `wakelock_plus`, custom `ZellijPattern` painter.

**Spec:** This plan argues from the design direction established in conversation: "Tunisian Celebration" identity — light sand background, deep blue/gold accents, zellij as signature pattern, Lalezar for display, Tajawal for UI, springy motion with purpose.

---

## Global Constraints

- **RTL-first**: All layouts Arabic-first (`Directionality.rtl` or `TextDirection.rtl`).
- **Fonts**: `Tajawal` (UI/body) and `Lalezar` (display/hero) — already bundled, OFL licensed.
- **Min SDK**: Flutter 3.27, Dart 3.x.
- **No new dependencies** unless justified (only `flutter_animate` for motion choreography).
- **Preserve all game logic**: `GameController`, `GameSettings`, card data, scoring — zero behavior changes.
- **Accessibility**: Respect `reduceMotion`, semantics labels, contrast ≥ 4.5:1.
- **Performance**: 60fps on mid-range phones; animations ≤ 300ms unless cinematic.

---

## Review Focus

| Input / Condition | Expected Behavior | Test Location |
|-------------------|-------------------|---------------|
| `reduceMotion` enabled (OS) | All spring/animate replaced with instant/cut; no layout shift | Task 3, 5, 7 |
| Arabic RTL + long team names (14 chars) | No overflow, text wraps/ellipses correctly | Task 2, 4 |
| Rapid tap on "صحيح/فوّت/قالها" during animation | No double-count, buttons disabled while processing | Task 6 |
| Game screen rotation (portrait locked) | App stays portrait, no crash | Task 1 (main.dart) |
| Empty/short content in PaperCard | Card keeps minimum height, centered | Task 3 |

---

## File Map (New + Modified)

| File | Role |
|------|------|
| `lib/theme.dart` | **Modified** — Design tokens: colors, gradients, elevation, radii, motion curves, shadows, zellij config |
| `lib/widgets/animated_background.dart` | **New** — Reusable animated gradient + zellij background for key screens |
| `lib/widgets/hero_badge.dart` | **New** — Animated icon badge (home screen centerpiece) |
| `lib/widgets/game_card_tile.dart` | **New** — Distinctive game tile with icon, color, preview, entrance animation |
| `lib/widgets/confetti_burst.dart` | **New** — Celebration confetti for wins/milestones |
| `lib/widgets/timer_ring.dart` | **New** — Pulsing circular timer (replaces linear bar in playing view) |
| `lib/widgets/flip_card.dart` | **New** — 3D flip transition for card reveal |
| `lib/widgets/staggered_list.dart` | **New** — Staggered entrance for lists (games hub, rules) |
| `lib/screens/home_screen.dart` | **Modified** — Hero moment, animated badge, celebration entry |
| `lib/screens/games_hub_screen.dart` | **Modified** — GameCardTile grid, sections with personality colors |
| `lib/screens/setup_screen.dart` | **Modified** — Polished inputs, chip groups, better hierarchy |
| `lib/screens/game_screen.dart` | **Modified** — TimerRing, FlipCard, ConfettiBurst, choreographed phase transitions |
| `lib/games/game_ui.dart` | **Modified** — Enhanced PaperCard, BigButton, GamePage with motion |
| `lib/utils/animations.dart` | **New** — Shared motion tokens (curves, durations, stagger) |

---

## Task Breakdown

### Task 1: Design Tokens & Motion System (`lib/theme.dart` + `lib/utils/animations.dart`)

**Files:**
- Modify: `lib/theme.dart`
- Create: `lib/utils/animations.dart`

**Interfaces:**
- Produces: `AppColors` extensions, `AppGradients`, `AppShadows`, `AppRadii`, `AppMotion` (curves, durations, stagger), `ZellijConfig`

- [ ] **Step 1.1: Extend `AppColors` with semantic aliases**

```dart
// In theme.dart — add to AppColors class
static const Color surface = Color(0xFFFFF4E0); // sand
static const Color surfaceElevated = Colors.white;
static const Color primary = Color(0xFF1F5FA8); // blue
static const Color primaryDeep = Color(0xFF0D2F5C); // deepBlue
static const Color accent = Color(0xFFF2B134); // gold
static const Color accentDeep = Color(0xFFC98B1F);
static const Color success = Color(0xFF1E7A45); // green
static const Color error = Color(0xFFD7263D); // red
static const Color onSurface = Color(0xFF1B2433); // ink
static const Color onPrimary = Colors.white;
static const Color outline = Color(0xFFE8E0D0);
static const Color outlineStrong = Color(0xFFD0C4B0);

// Team colors (darker for white text)
static const List<Color> teams = [
  Color(0xFF1F5FA8), // blue
  Color(0xFFB32035), // red
  Color(0xFF1E7A45), // green
  Color(0xFF9A5B00), // amber
];
```

- [ ] **Step 1.2: Add `AppGradients`, `AppShadows`, `AppRadii` classes**

```dart
// In theme.dart — new classes after AppColors
class AppGradients {
  static const LinearGradient hero = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AppColors.primaryDeep, AppColors.primary],
  );
  static const LinearGradient gold = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AppColors.accent, Color(0xFFFFD54F)],
  );
  static const LinearGradient card = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Colors.white, Color(0xFFFAF6F0)],
  );
  static const LinearGradient celebration = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [AppColors.accentDeep, AppColors.accent, AppColors.accentDeep],
  );
}

class AppShadows {
  static const List<BoxShadow> card = [
    BoxShadow(color: Color(0x1A000000), blurRadius: 24, offset: Offset(0, 10)),
    BoxShadow(color: Color(0x0F000000), blurRadius: 8, offset: Offset(0, 2)),
  ];
  static const List<BoxShadow> cardElevated = [
    BoxShadow(color: Color(0x26000000), blurRadius: 32, offset: Offset(0, 16)),
    BoxShadow(color: Color(0x14000000), blurRadius: 12, offset: Offset(0, 4)),
  ];
  static const List<BoxShadow> floating = [
    BoxShadow(color: Color(0x33000000), blurRadius: 40, offset: Offset(0, 20)),
  ];
  static const List<BoxShadow> glowGold = [
    BoxShadow(color: Color(0x40F2B134), blurRadius: 30, offset: Offset(0, 0)),
    BoxShadow(color: Color(0x20F2B134), blurRadius: 60, offset: Offset(0, 0)),
  ];
}

class AppRadii {
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
  static const double pill = 999;
  static const double circle = 9999;
}
```

- [ ] **Step 1.3: Create `lib/utils/animations.dart` with motion tokens**

```dart
// lib/utils/animations.dart
import 'package:flutter/material.dart';

class AppMotion {
  // Durations
  static const Duration instant = Duration(milliseconds: 0);
  static const Duration fast = Duration(milliseconds: 120);
  static const Duration normal = Duration(milliseconds: 200);
  static const Duration medium = Duration(milliseconds: 300);
  static const Duration slow = Duration(milliseconds: 450);
  static const Duration cinematic = Duration(milliseconds: 700);

  // Curves
  static const Curve standard = Curves.easeInOutCubic;
  static const Curve expressive = Curves.easeOutBack;
  static const Curve spring = Curves.elasticOut;
  static const Curve decelerate = Curves.decelerate;
  static const Curve accelerate = Curves.accelerate;

  // Stagger
  static const Duration stagger = Duration(milliseconds: 60);
  static const Duration staggerFast = Duration(milliseconds: 40);

  // Page transitions
  static const Duration pageEnter = Duration(milliseconds: 350);
  static const Duration pageExit = Duration(milliseconds: 200);
}

// Helper for reduceMotion
Duration motionDuration(BuildContext context, Duration normal) {
  final mediaQuery = MediaQuery.of(context);
  if (mediaQuery.disableAnimations) return AppMotion.instant;
  return normal;
}

Curve motionCurve(BuildContext context, Curve normal) {
  final mediaQuery = MediaQuery.of(context);
  if (mediaQuery.disableAnimations) return Curves.linear;
  return normal;
}
```

- [ ] **Step 1.4: Update `buildAppTheme()` to use new tokens**

```dart
// In theme.dart — replace buildAppTheme()
ThemeData buildAppTheme() {
  final scheme = ColorScheme.light(
    primary: AppColors.primary,
    primaryContainer: AppColors.primary.withValues(alpha: 0.12),
    secondary: AppColors.accent,
    secondaryContainer: AppColors.accent.withValues(alpha: 0.18),
    surface: AppColors.surface,
    surfaceContainerHighest: AppColors.outline,
    error: AppColors.error,
    onPrimary: AppColors.onPrimary,
    onSurface: AppColors.onSurface,
    onError: Colors.white,
    outline: AppColors.outline,
    outlineVariant: AppColors.outlineStrong,
    shadow: Colors.black.withValues(alpha: 0.1),
  );

  return ThemeData(
    useMaterial3: true,
    fontFamily: 'Tajawal',
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.surface,
    // ... rest of theme with new tokens
  );
}
```

- [ ] **Step 1.5: Verify** — Run `flutter analyze`, app compiles, colors render correctly

---

### Task 2: Animated Background & Hero Badge (`lib/widgets/animated_background.dart`, `lib/widgets/hero_badge.dart`)

**Files:**
- Create: `lib/widgets/animated_background.dart`
- Create: `lib/widgets/hero_badge.dart`

**Interfaces:**
- Consumes: `AppGradients.hero`, `AppColors`, `AppMotion`, `ZellijPattern`
- Produces: `AnimatedBackground` widget, `HeroBadge` widget

- [ ] **Step 2.1: Create `AnimatedBackground` — subtle breathing gradient + zellij**

```dart
// lib/widgets/animated_background.dart
class AnimatedBackground extends StatefulWidget {
  final Widget child;
  final Gradient? gradient;
  final Duration cycleDuration;
  const AnimatedBackground({
    super.key,
    required this.child,
    this.gradient,
    this.cycleDuration = const Duration(seconds: 8),
  });

  @override
  State<AnimatedBackground> createState() => _AnimatedBackgroundState();
}

class _AnimatedBackgroundState extends State<AnimatedBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _shift;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.cycleDuration)
      ..repeat(reverse: true);
    _shift = Tween<double>(begin: -0.02, end: 0.02).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    return AnimatedBuilder(
      animation: reduceMotion ? kAlwaysDismissedAnimation : _controller,
      builder: (context, _) {
        final shift = reduceMotion ? 0.0 : _shift.value;
        return Container(
          decoration: BoxDecoration(
            gradient: widget.gradient ?? AppGradients.hero,
          ),
          child: Stack(
            children: [
              // Subtle zellij pattern
              Positioned.fill(
                child: Transform.translate(
                  offset: Offset(shift * MediaQuery.of(context).size.width, 0),
                  child: const ZellijPattern(opacity: 0.04),
                ),
              ),
              // Vignette for depth
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.08),
                        Colors.transparent,
                        Colors.transparent,
                        Colors.black.withValues(alpha: 0.06),
                      ],
                      stops: const [0.0, 0.3, 0.7, 1.0],
                    ),
                  ),
                ),
              ),
              widget.child,
            ],
          ),
        );
      },
    );
  }
}
```

- [ ] **Step 2.2: Create `HeroBadge` — animated centerpiece for home screen**

```dart
// lib/widgets/hero_badge.dart
class HeroBadge extends StatefulWidget {
  final double size;
  final Duration animationDelay;
  const HeroBadge({super.key, this.size = 120, this.animationDelay = Duration.zero});

  @override
  State<HeroBadge> createState() => _HeroBadgeState();
}

class _HeroBadgeState extends State<HeroBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;
  late final Animation<double> _rotation;
  late final Animation<double> _glow;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat(reverse: true);

    _scale = Tween<double>(begin: 0.96, end: 1.04).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
    _rotation = Tween<double>(begin: -0.02, end: 0.02).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
    _glow = Tween<double>(begin: 0.3, end: 0.6).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    return AnimatedBuilder(
      animation: reduceMotion ? kAlwaysDismissedAnimation : _controller,
      builder: (context, _) {
        final scale = reduceMotion ? 1.0 : _scale.value;
        final rotation = reduceMotion ? 0.0 : _rotation.value;
        final glow = reduceMotion ? 0.4 : _glow.value;

        return Transform.scale(
          scale: scale,
          child: Transform.rotate(
            angle: rotation,
            child: Container(
              width: widget.size,
              height: widget.size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: AppGradients.gold,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.accent.withValues(alpha: glow),
                    blurRadius: 40 * glow,
                    spreadRadius: 4 * glow,
                  ),
                  BoxShadow(
                    color: AppColors.accentDeep.withValues(alpha: glow * 0.5),
                    blurRadius: 80 * glow,
                    spreadRadius: -10,
                  ),
                ],
              ),
              child: const Center(
                child: Icon(Icons.groups_rounded, size: 68, color: AppColors.primaryDeep),
              ),
            ),
          ),
        );
      },
    );
  }
}
```

- [ ] **Step 2.3: Verify** — Add to home screen temporarily, test animation, reduceMotion

---

### Task 3: Enhanced Shared Components (`lib/games/game_ui.dart`, `lib/widgets/flip_card.dart`, `lib/widgets/timer_ring.dart`, `lib/widgets/confetti_burst.dart`)

**Files:**
- Modify: `lib/games/game_ui.dart`
- Create: `lib/widgets/flip_card.dart`
- Create: `lib/widgets/timer_ring.dart`
- Create: `lib/widgets/confetti_burst.dart`

**Interfaces:**
- Consumes: `AppColors`, `AppShadows`, `AppRadii`, `AppMotion`, `AppGradients`
- Produces: Enhanced `PaperCard`, `BigButton`, `GamePage`, `FlipCard`, `TimerRing`, `ConfettiBurst`

- [ ] **Step 3.1: Upgrade `PaperCard` with elevation variants**

```dart
// In game_ui.dart — replace PaperCard
class PaperCard extends StatelessWidget {
  const PaperCard({
    super.key,
    required this.child,
    this.variant = PaperCardVariant.standard,
    this.borderColor,
    this.padding = const EdgeInsets.all(20),
    this.onTap,
  });

  final Widget child;
  final PaperCardVariant variant;
  final Color? borderColor;
  final EdgeInsets padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = variant.colors;
    final shadows = variant.shadows;
    final radius = variant.radius;

    final widget_ = Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        gradient: AppGradients.card,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor ?? colors.border, width: 3),
        boxShadow: shadows,
      ),
      child: child,
    );

    if (onTap != null) {
      return Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(radius),
          onTap: onTap,
          child: widget_,
        ),
      );
    }
    return widget_;
  }
}

enum PaperCardVariant {
  standard,
  elevated,
  outlined,
  celebration;

  List<BoxShadow> get shadows => switch (this) {
    PaperCardVariant.standard => AppShadows.card,
    PaperCardVariant.elevated => AppShadows.cardElevated,
    PaperCardVariant.outlined => [],
    PaperCardVariant.celebration => AppShadows.glowGold,
  };

  double get radius => switch (this) {
    PaperCardVariant.standard => AppRadii.lg,
    PaperCardVariant.elevated => AppRadii.xl,
    PaperCardVariant.outlined => AppRadii.lg,
    PaperCardVariant.celebration => AppRadii.xl,
  };

  _CardColors get colors => switch (this) {
    PaperCardVariant.standard => _CardColors(border: AppColors.accent),
    PaperCardVariant.elevated => _CardColors(border: AppColors.primary),
    PaperCardVariant.outlined => _CardColors(border: AppColors.outlineStrong),
    PaperCardVariant.celebration => _CardColors(border: AppColors.accentDeep),
  };
}

class _CardColors { final Color border; _CardColors({required this.border}); }
```

- [ ] **Step 3.2: Upgrade `BigButton` with icon positions, loading state, variants**

```dart
// In game_ui.dart — replace BigButton
class BigButton extends StatelessWidget {
  const BigButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = BigButtonVariant.primary,
    this.icon,
    this.iconPosition = IconPosition.start,
    this.isLoading = false,
    this.width,
  });

  final String label;
  final VoidCallback? onPressed;
  final BigButtonVariant variant;
  final IconData? icon;
  final IconPosition iconPosition;
  final bool isLoading;
  final double? width;

  @override
  Widget build(BuildContext context) {
    final colors = variant.colors;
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
            width: 24, height: 24,
            child: CircularProgressIndicator(strokeWidth: 2.5, color: colors.fg),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null && iconPosition == IconPosition.start) ...[
                Icon(icon, size: 22),
                const SizedBox(width: 10),
              ],
              Text(label),
              if (icon != null && iconPosition == IconPosition.end) ...[
                const SizedBox(width: 10),
                Icon(icon, size: 22),
              ],
            ],
          );

    return SizedBox(width: width, child: FilledButton(style: style, onPressed: onPressed, child: child));
  }
}

enum BigButtonVariant {
  primary, secondary, success, error, gold, ghost;

  _ButtonColors get colors => switch (this) {
    BigButtonVariant.primary => _ButtonColors(bg: AppColors.primary, fg: Colors.white),
    BigButtonVariant.secondary => _ButtonColors(bg: AppColors.surface, fg: AppColors.onSurface),
    BigButtonVariant.success => _ButtonColors(bg: AppColors.success, fg: Colors.white),
    BigButtonVariant.error => _ButtonColors(bg: AppColors.error, fg: Colors.white),
    BigButtonVariant.gold => _ButtonColors(bg: AppColors.accent, fg: AppColors.primaryDeep),
    BigButtonVariant.ghost => _ButtonColors(bg: Colors.transparent, fg: AppColors.primary),
  };
}

enum IconPosition { start, end }

class _ButtonColors { final Color bg, fg; _ButtonColors({required this.bg, required this.fg}); }
```

- [ ] **Step 3.3: Create `FlipCard` — 3D flip for card reveal**

```dart
// lib/widgets/flip_card.dart
class FlipCard extends StatefulWidget {
  final Widget front;
  final Widget back;
  final Duration duration;
  final Curve curve;
  final bool initiallyFlipped;
  final VoidCallback? onFlipComplete;

  const FlipCard({
    super.key,
    required this.front,
    required this.back,
    this.duration = AppMotion.medium,
    this.curve = AppMotion.expressive,
    this.initiallyFlipped = false,
    this.onFlipComplete,
  });

  @override
  State<FlipCard> createState() => _FlipCardState();
}

class _FlipCardState extends State<FlipCard> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _animation;
  bool _flipped = false;

  @override
  void initState() {
    super.initState();
    _flipped = widget.initiallyFlipped;
    _controller = AnimationController(vsync: this, duration: widget.duration);
    _animation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _controller, curve: widget.curve),
    );
  }

  void flip() {
    _flipped = !_flipped;
    _controller.forward(from: 0).then((_) => widget.onFlipComplete?.call());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    if (reduceMotion) {
      return _flipped ? widget.back : widget.front;
    }
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, _) {
        final angle = _animation.value * 3.14159;
        final isFront = angle < 1.5708;
        final child = isFront ? widget.front : widget.back;

        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.001)
            ..rotateY(angle),
          child: child,
        );
      },
    );
  }
}
```

- [ ] **Step 3.4: Create `TimerRing` — circular pulsing timer**

```dart
// lib/widgets/timer_ring.dart
class TimerRing extends StatelessWidget {
  final int secondsLeft;
  final int totalSeconds;
  final double size;
  final double strokeWidth;
  const TimerRing({
    super.key,
    required this.secondsLeft,
    required this.totalSeconds,
    this.size = 72,
    this.strokeWidth = 6,
  });

  @override
  Widget build(BuildContext context) {
    final progress = secondsLeft / totalSeconds;
    final isCritical = secondsLeft <= 10;
    final color = isCritical ? AppColors.error : AppColors.primary;
    final bgColor = color.withValues(alpha: 0.15);

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Background ring
          SizedBox(
            width: size,
            height: size,
            child: CircularProgressIndicator(
              value: 1.0,
              strokeWidth: strokeWidth,
              color: bgColor,
              backgroundColor: Colors.transparent,
            ),
          ),
          // Progress ring with animation
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: progress, end: progress),
            duration: AppMotion.fast,
            curve: AppMotion.decelerate,
            builder: (context, value, _) => SizedBox(
              width: size,
              height: size,
              child: CircularProgressIndicator(
                value: value,
                strokeWidth: strokeWidth,
                color: color,
                backgroundColor: Colors.transparent,
              ),
            ),
          ),
          // Time text
          Text(
            '$secondsLeft',
            style: TextStyle(
              fontFamily: 'Tajawal',
              fontSize: size * 0.35,
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
          // Pulse when critical
          if (isCritical)
            _PulseRing(size: size, color: color),
        ],
      ),
    );
  }
}

class _PulseRing extends StatefulWidget {
  final double size;
  final Color color;
  const _PulseRing({required this.size, required this.color});

  @override
  State<_PulseRing> createState() => _PulseRingState();
}

class _PulseRingState extends State<_PulseRing> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 800))
      ..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    if (reduceMotion) return const SizedBox.shrink();

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) => CustomPaint(
        size: Size(widget.size + 20, widget.size + 20),
        painter: _PulsePainter(
          progress: _controller.value,
          color: widget.color,
          baseRadius: widget.size / 2,
        ),
      ),
    );
  }
}

class _PulsePainter extends CustomPainter {
  final double progress;
  final Color color;
  final double baseRadius;
  _PulsePainter({required this.progress, required this.color, required this.baseRadius});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withValues(alpha: (1 - progress) * 0.3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    final radius = baseRadius + progress * 15;
    canvas.drawCircle(Offset(size.width / 2, size.height / 2), radius, paint);
  }

  @override
  bool shouldRepaint(_PulsePainter old) => old.progress != progress || old.color != color;
}
```

- [ ] **Step 3.5: Create `ConfettiBurst` — celebration particles**

```dart
// lib/widgets/confetti_burst.dart
class ConfettiBurst extends StatefulWidget {
  final bool trigger;
  final VoidCallback? onComplete;
  final int particleCount;
  final Duration duration;
  const ConfettiBurst({
    super.key,
    required this.trigger,
    this.onComplete,
    this.particleCount = 50,
    this.duration = const Duration(milliseconds: 1200),
  });

  @override
  State<ConfettiBurst> createState() => _ConfettiBurstState();
}

class _ConfettiBurstState extends State<ConfettiBurst> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final List<_Particle> _particles;
  bool _hasTriggered = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    _particles = List.generate(widget.particleCount, (_) => _Particle.random());
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        widget.onComplete?.call();
        if (mounted) setState(() => _hasTriggered = false);
      }
    });
  }

  @override
  void didUpdateWidget(covariant ConfettiBurst oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.trigger && !_hasTriggered && !oldWidget.trigger) {
      _hasTriggered = true;
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    if (reduceMotion || !_hasTriggered) return const SizedBox.shrink();

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) => CustomPaint(
        size: Size.infinite,
        painter: _ConfettiPainter(
          progress: _controller.value,
          particles: _particles,
        ),
      ),
    );
  }
}

class _Particle {
  final Offset start;
  final Offset velocity;
  final double rotation;
  final double rotationSpeed;
  final Color color;
  final double size;
  final Shape shape;

  _Particle({
    required this.start,
    required this.velocity,
    required this.rotation,
    required this.rotationSpeed,
    required this.color,
    required this.size,
    required this.shape,
  });

  static _Particle random() {
    final rand = math.Random();
    final angle = rand.nextDouble() * 2 * math.pi;
    final speed = 300 + rand.nextDouble() * 400;
    return _Particle(
      start: Offset.zero,
      velocity: Offset(math.cos(angle) * speed, math.sin(angle) * speed - 200),
      rotation: rand.nextDouble() * 2 * math.pi,
      rotationSpeed: (rand.nextDouble() - 0.5) * 4,
      color: [AppColors.accent, AppColors.primary, AppColors.success, AppColors.error, Colors.pink][rand.nextInt(5)],
      size: 8 + rand.nextDouble() * 8,
      shape: Shape.values[rand.nextInt(Shape.values.length)],
    );
  }

  Offset positionAt(double t) => start + velocity * t + Offset(0, 400 * t * t);
  double rotationAt(double t) => rotation + rotationSpeed * t;
}

enum Shape { circle, square, triangle }

class _ConfettiPainter extends CustomPainter {
  final double progress;
  final List<_Particle> particles;
  _ConfettiPainter({required this.progress, required this.particles});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    for (final p in particles) {
      final pos = center + p.positionAt(progress);
      if (pos.dy > size.height + 50) continue;
      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      canvas.rotate(p.rotationAt(progress));
      final paint = Paint()..color = p.color.withValues(alpha: 1 - progress);
      switch (p.shape) {
        case Shape.circle:
          canvas.drawCircle(Offset.zero, p.size / 2, paint);
        case Shape.square:
          canvas.drawRect(Rect.fromCenter(center: Offset.zero, width: p.size, height: p.size), paint);
        case Shape.triangle:
          final path = Path()
            ..moveTo(0, -p.size / 2)
            ..lineTo(-p.size / 2, p.size / 2)
            ..lineTo(p.size / 2, p.size / 2)
            ..close();
          canvas.drawPath(path, paint);
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.progress != progress;
}
```

- [ ] **Step 3.6: Verify** — Unit test each widget in isolation, test reduceMotion

---

### Task 4: Home Screen — Hero Moment (`lib/screens/home_screen.dart`)

**Files:**
- Modify: `lib/screens/home_screen.dart`

**Interfaces:**
- Consumes: `AnimatedBackground`, `HeroBadge`, `BigButton`, `AppMotion`, `AppColors`, `AppGradients`, `staggered_list.dart` (next task)

- [ ] **Step 4.1: Replace scaffold with `AnimatedBackground`**

```dart
// In home_screen.dart — build method
@override
Widget build(BuildContext context) {
  return Scaffold(
    body: AnimatedBackground(
      gradient: AppGradients.hero,
      child: SafeArea(
        child: _HomeContent(),
      ),
    ),
  );
}
```

- [ ] **Step 4.2: Create `_HomeContent` with staggered entrance**

```dart
class _HomeContent extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Settings button
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: _StaggeredItem(
              index: 0,
              child: IconButton(
                tooltip: 'الإعدادات',
                onPressed: () => _openSettings(context),
                icon: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(AppRadii.md),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
                  ),
                  child: const Icon(Icons.settings_rounded, color: Colors.white, size: 24),
                ),
              ),
            ),
          ),
          const Spacer(flex: 2),

          // Hero badge
          _StaggeredItem(
            index: 1,
            delay: AppMotion.staggerFast,
            child: const Center(child: HeroBadge(size: 128)),
          ),

          // Title
          _StaggeredItem(
            index: 2,
            delay: AppMotion.stagger,
            child: const Center(
              child: Text(
                'قعدة',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Lalezar',
                  fontSize: 88,
                  color: Colors.white,
                  height: 1.05,
                  letterSpacing: -1,
                  shadows: [
                    Shadow(color: Color(0x40000000), blurRadius: 20, offset: Offset(0, 4)),
                  ],
                ),
              ),
            ),
          ),

          // Subtitle
          _StaggeredItem(
            index: 3,
            delay: AppMotion.stagger,
            child: const Center(
              child: Text(
                'لعبة اللمّة بالدارجة',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ),

          const Spacer(flex: 3),

          // Primary button
          _StaggeredItem(
            index: 4,
            delay: AppMotion.stagger * 2,
            child: BigButton(
              label: 'ابدا اللعب',
              variant: BigButtonVariant.gold,
              icon: Icons.arrow_forward_rounded,
              iconPosition: IconPosition.end,
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const GamesHubScreen()),
              ),
            ),
          ),

          const SizedBox(height: 14),

          // Secondary button
          _StaggeredItem(
            index: 5,
            delay: AppMotion.stagger * 2,
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: const BorderSide(color: Colors.white, width: 2),
                minimumSize: const Size(double.infinity, 56),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadii.lg)),
                textStyle: const TextStyle(fontFamily: 'Tajawal', fontSize: 20, fontWeight: FontWeight.w800),
              ),
              onPressed: () => _showRules(context),
              child: const Text('كيفاش نلعبو؟'),
            ),
          ),

          const SizedBox(height: 28),
        ],
      ),
    );
  }
}
```

- [ ] **Step 4.3: Enhance `_RulesSheet` with better typography, icons, stagger**

```dart
// Update _RulesSheet build method
@override
Widget build(BuildContext context) {
  return SafeArea(
    child: Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(AppRadii.xl)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
          Container(
            margin: const EdgeInsets.only(top: 12),
            width: 40, height: 4,
            decoration: BoxDecoration(
              color: AppColors.outline,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    gradient: AppGradients.gold,
                    borderRadius: BorderRadius.circular(AppRadii.md),
                  ),
                  child: const Icon(Icons.menu_book_rounded, color: AppColors.primaryDeep, size: 24),
                ),
                const SizedBox(width: 12),
                const Text('كيفاش نلعبو؟',
                  style: TextStyle(fontFamily: 'Lalezar', fontSize: 30, color: AppColors.onSurface)),
              ],
            ),
          ),
          // Rules list with stagger
          Flexible(
            child: ListView.builder(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              itemCount: _rules.length,
              itemBuilder: (context, index) => _StaggeredItem(
                index: index,
                delay: Duration(milliseconds: index * 40),
                child: _RuleTile(title: _rules[index].$1, body: _rules[index].$2),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _RuleTile extends StatelessWidget {
  final String title, body;
  const _RuleTile({required this.title, required this.body});
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 8, height: 8,
                decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(4)),
              ),
              const SizedBox(width: 10),
              Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.primary)),
            ],
          ),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.only(left: 18),
            child: Text(body, style: const TextStyle(fontSize: 16, height: 1.6, color: AppColors.onSurface)),
          ),
        ],
      ),
    );
  }
}
```

- [ ] **Step 4.4: Verify** — Run app, test home screen entry animation, rules sheet, reduceMotion

---

### Task 5: Staggered List Utility (`lib/widgets/staggered_list.dart`)

**Files:**
- Create: `lib/widgets/staggered_list.dart`

**Interfaces:**
- Consumes: `AppMotion`
- Produces: `_StaggeredItem` widget, `StaggeredListView`, `StaggeredColumn`

- [ ] **Step 5.1: Create `_StaggeredItem` — reusable entrance animation**

```dart
// lib/widgets/staggered_list.dart
class _StaggeredItem extends StatefulWidget {
  final Widget child;
  final int index;
  final Duration delay;
  final Duration duration;
  final Curve curve;
  final Offset beginOffset;
  final double beginOpacity;
  final double beginScale;

  const _StaggeredItem({
    super.key,
    required this.child,
    required this.index,
    this.delay = Duration.zero,
    this.duration = AppMotion.medium,
    this.curve = AppMotion.expressive,
    this.beginOffset = const Offset(0, 30),
    this.beginOpacity = 0.0,
    this.beginScale = 0.9,
  });

  @override
  State<_StaggeredItem> createState() => _StaggeredItemState();
}

class _StaggeredItemState extends State<_StaggeredItem> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;
  late final Animation<Offset> _offset;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    _opacity = Tween<double>(begin: widget.beginOpacity, end: 1).animate(
      CurvedAnimation(parent: _controller, curve: widget.curve),
    );
    _offset = Tween<Offset>(begin: widget.beginOffset, end: Offset.zero).animate(
      CurvedAnimation(parent: _controller, curve: widget.curve),
    );
    _scale = Tween<double>(begin: widget.beginScale, end: 1).animate(
      CurvedAnimation(parent: _controller, curve: widget.curve),
    );

    Future.delayed(widget.delay * widget.index, () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    if (reduceMotion) return widget.child;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) => Opacity(
        opacity: _opacity.value,
        child: Transform.translate(
          offset: _offset.value,
          child: Transform.scale(scale: _scale.value, child: widget.child),
        ),
      ),
    );
  }
}
```

- [ ] **Step 5.2: Create `StaggeredListView` and `StaggeredColumn` convenience widgets**

```dart
class StaggeredListView extends StatelessWidget {
  final List<Widget> children;
  final Duration itemDelay;
  final EdgeInsets? padding;
  final ScrollPhysics? physics;
  final bool shrinkWrap;

  const StaggeredListView({
    super.key,
    required this.children,
    this.itemDelay = const Duration(milliseconds: 60),
    this.padding,
    this.physics,
    this.shrinkWrap = false,
  });

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: padding,
      physics: physics,
      shrinkWrap: shrinkWrap,
      itemCount: children.length,
      itemBuilder: (context, index) => _StaggeredItem(
        index: index,
        delay: itemDelay,
        child: children[index],
      ),
    );
  }
}

class StaggeredColumn extends StatelessWidget {
  final List<Widget> children;
  final Duration itemDelay;
  final CrossAxisAlignment crossAxisAlignment;
  final MainAxisAlignment mainAxisAlignment;
  final MainAxisSize mainAxisSize;

  const StaggeredColumn({
    super.key,
    required this.children,
    this.itemDelay = const Duration(milliseconds: 60),
    this.crossAxisAlignment = CrossAxisAlignment.center,
    this.mainAxisAlignment = MainAxisAlignment.start,
    this.mainAxisSize = MainAxisSize.max,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: crossAxisAlignment,
      mainAxisAlignment: mainAxisAlignment,
      mainAxisSize: mainAxisSize,
      children: [
        for (int i = 0; i < children.length; i++)
          _StaggeredItem(index: i, delay: itemDelay, child: children[i]),
      ],
    );
  }
}
```

- [ ] **Step 5.3: Verify** — Use in home screen, games hub

---

### Task 6: Games Hub Screen — Game Cards with Personality (`lib/screens/games_hub_screen.dart`)

**Files:**
- Modify: `lib/screens/games_hub_screen.dart`
- Create: `lib/widgets/game_card_tile.dart`

**Interfaces:**
- Consumes: `GameCardTile`, `StaggeredListView`, `AppColors`, `AppGradients`, `AppMotion`
- Produces: Game tiles with distinct colors/icons per category, preview badges

- [ ] **Step 6.1: Define game categories with visual identity**

```dart
// In games_hub_screen.dart — add before GamesHubScreen class
class _GameCategory {
  final String title;
  final String note;
  final Color color;
  final Color colorLight;
  final Gradient gradient;
  final IconData icon;
  final List<_GameEntry> games;

  const _GameCategory({
    required this.title,
    required this.note,
    required this.color,
    required this.colorLight,
    required this.gradient,
    required this.icon,
    required this.games,
  });
}

class _GameEntry {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color accentColor;
  final VoidCallback onTap;
  final bool comingSoon;

  const _GameEntry({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accentColor,
    required this.onTap,
    this.comingSoon = false,
  });
}
```

- [ ] **Step 6.2: Build categories with distinct color personalities**

```dart
// In GamesHubScreen.build — replace _Section list with category list
final categories = [
  _GameCategory(
    title: 'نفس محرّك قعدة',
    note: 'محتوى جديد فوق نفس اللعبة: فرق، وقت، ونقاط.',
    color: AppColors.primary,
    colorLight: AppColors.primary.withValues(alpha: 0.12),
    gradient: LinearGradient(colors: [AppColors.primary, AppColors.primaryDeep]),
    icon: Icons.style_rounded,
    games: [
      _GameEntry(title: 'ما تقولهاش ومثّل', subtitle: 'اللعبة الأصلية: باك الأساسي، رمضان، وخليط.',
        icon: Icons.block_rounded, accentColor: AppColors.primary,
        onTap: () => _openSetup(context)),
      _GameEntry(title: 'خمّن اللي على جبينك', subtitle: 'التليفون على الجبين، والفريق يوصفلك.',
        icon: Icons.face_rounded, accentColor: AppColors.accent,
        onTap: () => _openSetup(context, packs: const ['forehead'], title: 'خمّن اللي على جبينك')),
      // ... rest of taboo-based games
    ],
  ),
  _GameCategory(
    title: 'لعب جماعي بتليفون واحد',
    note: 'الكل يلعب من نفس الشاشة.',
    color: AppColors.success,
    colorLight: AppColors.success.withValues(alpha: 0.12),
    gradient: LinearGradient(colors: [AppColors.success, Color(0xFF156B3A)]),
    icon: Icons.people_rounded,
    games: [
      _GameEntry(title: 'برّا السالفة', subtitle: 'الكل ياخذ نفس الكلمة، وواحد ما يعرفهاش.',
        icon: Icons.person_search_rounded, accentColor: AppColors.success,
        onTap: () => _push(context, const ImpostorScreen())),
      _GameEntry(title: 'قنبلة الكلمات', subtitle: 'مقطع، والتليفون يدور، والقنبلة تتفجّر.',
        icon: Icons.bolt_rounded, accentColor: AppColors.error,
        onTap: () => _push(context, const WordBombScreen())),
      // ... rest
    ],
  ),
  _GameCategory(
    title: 'أسئلة وأجوبة',
    note: 'تريفيا، صحّ ولا غلط، وتحدّيات بيناتكم.',
    color: AppColors.accentDeep,
    colorLight: AppColors.accentDeep.withValues(alpha: 0.12),
    gradient: LinearGradient(colors: [AppColors.accentDeep, AppColors.accent]),
    icon: Icons.quiz_rounded,
    games: [
      // trivia games
    ],
  ),
  _GameCategory(
    title: 'تتلعب وحدك',
    note: 'لعب سريع بلا فرق.',
    color: Colors.deepPurple,
    colorLight: Colors.deepPurple.withValues(alpha: 0.12),
    gradient: LinearGradient(colors: [Colors.deepPurple, Colors.indigo]),
    icon: Icons.sports_esports_rounded,
    games: [
      // solo games
    ],
  ),
];
```

- [ ] **Step 6.3: Create `GameCardTile` — distinctive tile with personality**

```dart
// lib/widgets/game_card_tile.dart
class GameCardTile extends StatelessWidget {
  final _GameEntry entry;
  final _GameCategory category;
  final int index;
  const GameCardTile({
    super.key,
    required this.entry,
    required this.category,
    required this.index,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = entry.onTap != null && !entry.comingSoon;

    return _StaggeredItem(
      index: index,
      delay: Duration(milliseconds: index * 50),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadii.xl),
          onTap: entry.onTap,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: AppGradients.card,
              borderRadius: BorderRadius.circular(AppRadii.xl),
              border: Border.all(color: entry.accentColor.withValues(alpha: 0.3), width: 1.5),
              boxShadow: AppShadows.card,
            ),
            child: Row(
              children: [
                // Icon badge with category gradient
                Container(
                  width: 56, height: 56,
                  decoration: BoxDecoration(
                    gradient: category.gradient,
                    borderRadius: BorderRadius.circular(AppRadii.lg),
                    boxShadow: [
                      BoxShadow(
                        color: category.color.withValues(alpha: 0.3),
                        blurRadius: 12, offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Icon(entry.icon, color: Colors.white, size: 28),
                ),
                const SizedBox(width: 14),
                // Content
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(entry.title,
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.onSurface)),
                      const SizedBox(height: 3),
                      Text(entry.subtitle,
                        style: TextStyle(fontSize: 13, height: 1.3, color: Colors.black54)),
                    ],
                  ),
                ),
                // Chevron or coming soon
                if (entry.comingSoon)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.outline,
                      borderRadius: BorderRadius.circular(AppRadii.pill),
                    ),
                    child: Text('قريباً', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.onSurface.withValues(alpha: 0.6))),
                  )
                else if (enabled)
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: entry.accentColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(AppRadii.md),
                    ),
                    child: Icon(Icons.chevron_left_rounded, color: entry.accentColor, size: 22),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
```

- [ ] **Step 6.4: Replace `GamesHubScreen.build` with category-based layout**

```dart
@override
Widget build(BuildContext context) {
  return Scaffold(
    appBar: AppBar(
      title: const Text('اختار لعبة'),
      surfaceTintColor: Colors.transparent,
    ),
    body: AnimatedBackground(
      gradient: LinearGradient(
        begin: Alignment.topCenter, end: Alignment.bottomCenter,
        colors: [AppColors.surface, AppColors.surface],
      ),
      child: SafeArea(
        child: CustomScrollView(
          slivers: [
            // Intro hero
            SliverToBoxAdapter(
              child: _StaggeredItem(
                index: 0,
                child: Container(
                  margin: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft, end: Alignment.bottomRight,
                      colors: [AppColors.primaryDeep, AppColors.primary],
                    ),
                    borderRadius: BorderRadius.circular(AppRadii.xl),
                    boxShadow: AppShadows.cardElevated,
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.accent,
                          borderRadius: BorderRadius.circular(AppRadii.lg),
                        ),
                        child: const Icon(Icons.celebration_rounded, color: AppColors.primaryDeep, size: 36),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          'أكثر من 20 لعبة للّمة. اختار اللي يناسب جوّك، والعبو كاملين من تليفون واحد.',
                          style: const TextStyle(fontSize: 16, height: 1.4, fontWeight: FontWeight.w700, color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            // Categories
            for (int catIndex = 0; catIndex < categories.length; catIndex++)
              _CategorySliver(category: categories[catIndex], catIndex: catIndex),
          ],
        ),
      ),
    ),
  );
}
```

- [ ] **Step 6.5: Create `_CategorySliver` with colored header**

```dart
class _CategorySliver extends StatelessWidget {
  final _GameCategory category;
  final int catIndex;
  const _CategorySliver({required this.category, required this.catIndex});

  @override
  Widget build(BuildContext context) {
    return SliverToBoxAdapter(
      child: _StaggeredItem(
        index: catIndex,
        delay: AppMotion.stagger * 2,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Category header
            Container(
              margin: const EdgeInsets.fromLTRB(16, 20, 16, 12),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                gradient: category.gradient,
                borderRadius: BorderRadius.circular(AppRadii.lg),
              ),
              child: Row(
                children: [
                  Icon(category.icon, color: Colors.white, size: 24),
                  const SizedBox(width: 10),
                  Text(category.title,
                    style: const TextStyle(fontFamily: 'Lalezar', fontSize: 26, color: Colors.white)),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(category.note, style: TextStyle(fontSize: 13, color: Colors.black54)),
            ),
            const SizedBox(height: 8),
            // Game tiles
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: category.games.length,
              itemBuilder: (context, i) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: GameCardTile(
                  entry: category.games[i],
                  category: category,
                  index: i,
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}
```

- [ ] **Step 6.6: Verify** — Run app, test games hub scrolling, categories, tap navigation, reduceMotion

---

### Task 7: Setup Screen — Polish (`lib/screens/setup_screen.dart`)

**Files:**
- Modify: `lib/screens/setup_screen.dart`

**Interfaces:**
- Consumes: `PaperCard`, `BigButton`, `AppColors`, `AppRadii`, `AppMotion`, `StaggeredColumn`

- [ ] **Step 7.1: Wrap in `AnimatedBackground` with subtle gradient**

```dart
@override
Widget build(BuildContext context) {
  return Scaffold(
    appBar: AppBar(
      title: Text(widget.title ?? 'جهّز اللعبة'),
      surfaceTintColor: Colors.transparent,
      backgroundColor: Colors.transparent,
      elevation: 0,
    ),
    body: AnimatedBackground(
      gradient: LinearGradient(
        begin: Alignment.topCenter, end: Alignment.bottomCenter,
        colors: [AppColors.surface, Color(0xFFF5F0E8)],
      ),
      child: SafeArea(child: _SetupContent()),
    ),
  );
}
```

- [ ] **Step 7.2: Replace list sections with `StaggeredColumn` and `PaperCard` containers**

```dart
class _SetupContent extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      child: StaggeredColumn(
        itemDelay: AppMotion.staggerFast,
        children: [
          // Teams section
          _SectionCard(title: 'الفرق', icon: Icons.groups_rounded, children: [
            // ... team text fields wrapped in PaperCard
          ]),
          // Mode section
          _SectionCard(title: 'نوع التحدّي', icon: Icons.casino_rounded, children: [
            // ... ChoiceChips in Wrap
          ]),
          // Packs section
          _SectionCard(title: 'باكات الكلمات', icon: Icons.style_rounded, children: [
            // ... FilterChips
          ]),
          // Time section
          _SectionCard(title: 'وقت الدور', icon: Icons.timer_rounded, children: [
            // ... ChoiceChips
          ]),
          // Target section
          _SectionCard(title: 'النقاط باش تربح', icon: Icons.emoji_events_rounded, children: [
            // ... ChoiceChips
          ]),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<Widget> children;
  const _SectionCard({required this.title, required this.icon, required this.children});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(AppRadii.md),
              ),
              child: Icon(icon, color: AppColors.primary, size: 22),
            ),
            const SizedBox(width: 10),
            Text(title, style: const TextStyle(fontFamily: 'Lalezar', fontSize: 24, color: AppColors.onSurface)),
          ],
        ),
        const SizedBox(height: 14),
        PaperCard(
          variant: PaperCardVariant.standard,
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        ),
        const SizedBox(height: 18),
      ],
    );
  }
}
```

- [ ] **Step 7.3: Enhance text fields and chips with better styling**

```dart
// Team text field
TextField(
  controller: controller,
  maxLength: 14,
  decoration: InputDecoration(
    counterText: '',
    filled: true,
    fillColor: AppColors.surfaceElevated,
    hintText: 'اسم الفريق',
    prefixIcon: Icon(Icons.circle, size: 18, color: AppColors.teams[index]),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadii.md),
      borderSide: BorderSide.none,
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadii.md),
      borderSide: const BorderSide(color: AppColors.primary, width: 2),
    ),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
  ),
)

// ChoiceChip style
ChoiceChip(
  label: Text(label),
  selected: value == selected,
  onSelected: (_) => onSelected(value),
  selectedColor: AppColors.primary.withValues(alpha: 0.18),
  checkmarkColor: AppColors.primary,
  labelStyle: TextStyle(
    fontWeight: FontWeight.w800,
    color: value == selected ? AppColors.primary : AppColors.onSurface,
  ),
  side: BorderSide(color: value == selected ? AppColors.primary : AppColors.outline),
  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadii.pill)),
  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
)
```

- [ ] **Step 7.4: Start button with gold variant**

```dart
BigButton(
  label: 'ابدا اللعب',
  variant: BigButtonVariant.gold,
  icon: Icons.play_arrow_rounded,
  iconPosition: IconPosition.start,
  onPressed: _start,
)
```

- [ ] **Step 7.5: Verify** — Test all inputs, chips, navigation to game screen

---

### Task 8: Game Screen — Choreographed Phases (`lib/screens/game_screen.dart`)

**Files:**
- Modify: `lib/screens/game_screen.dart`

**Interfaces:**
- Consumes: `FlipCard`, `TimerRing`, `ConfettiBurst`, `PaperCard`, `BigButton`, `AppMotion`, `AppColors`, `ZellijPattern`

- [ ] **Step 8.1: Add `ConfettiBurst` trigger on game win**

```dart
// In _GameScreenState
bool _showConfetti = false;

@override
Widget build(BuildContext context) {
  return PopScope(
    // ... existing
    child: ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final c = _controller;
        // Trigger confetti when game ends
        if (c.phase == GamePhase.gameOver && !_showConfetti) {
          _showConfetti = true;
        }
        return Stack(
          children: [
            Scaffold(/* ... existing scaffold */),
            if (_showConfetti)
              ConfettiBurst(
                trigger: true,
                onComplete: () => setState(() => _showConfetti = false),
                particleCount: 80,
              ),
          ],
        );
      },
    ),
  );
}
```

- [ ] **Step 8.2: Upgrade `_PlayingView` — TimerRing + FlipCard**

```dart
class _PlayingView extends StatelessWidget {
  const _PlayingView({required this.controller});
  final GameController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final card = c.currentCard;
    final total = c.settings.turnSeconds;
    final isCritical = c.secondsLeft <= 10;

    return Padding(
      padding: _pagePadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top bar: TimerRing + Tallies
          Row(
            children: [
              TimerRing(secondsLeft: c.secondsLeft, totalSeconds: total, size: 64),
              const SizedBox(width: 16),
              Expanded(child: _Tally(icon: Icons.check_rounded, value: c.turnCorrect, color: AppColors.success)),
              const SizedBox(width: 8),
              Expanded(child: _Tally(icon: Icons.close_rounded, value: c.turnSkipped, color: AppColors.error)),
            ],
          ),
          const SizedBox(height: 20),

          // Card with 3D flip
          Expanded(
            child: AnimatedSwitcher(
              duration: AppMotion.medium,
              transitionBuilder: (child, animation) => FlipTransition(animation: animation, child: child),
              child: card == null
                  ? const SizedBox.shrink(key: ValueKey('empty'))
                  : _FlipCardWrapper(
                      key: ValueKey(c.cardSerial),
                      card: card,
                      onFlip: () {}, // optional: tap to flip for answer
                    ),
            ),
          ),

          const SizedBox(height: 16),

          // Foul button
          SizedBox(
            width: double.infinity,
            height: 56,
            child: BigButton(
              label: c.turnFouls == 0 ? 'قالها! (ناقص نقطة)' : 'قالها! (ناقص نقطة) • ${c.turnFouls}',
              variant: BigButtonVariant.error,
              icon: Icons.gavel_rounded,
              onPressed: c.markFoul,
            ),
          ),
          const SizedBox(height: 10),

          // Skip / Correct
          Row(
            children: [
              Expanded(
                flex: 2,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.error,
                    side: const BorderSide(color: AppColors.error, width: 2),
                    minimumSize: const Size(0, 60),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadii.lg)),
                  ),
                  onPressed: c.markSkipped,
                  icon: const Icon(Icons.skip_next_rounded),
                  label: const Text('فوّت'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 3,
                child: BigButton(
                  label: 'صحيح',
                  variant: BigButtonVariant.success,
                  icon: Icons.check_rounded,
                  onPressed: c.markCorrect,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FlipCardWrapper extends StatelessWidget {
  final GameCard card;
  final VoidCallback onFlip;
  const _FlipCardWrapper({required this.card, required this.onFlip});

  @override
  Widget build(BuildContext context) {
    final isTaboo = card.kind == CardKind.taboo;
    return FlipCard(
      duration: AppMotion.medium,
      curve: AppMotion.expressive,
      front: _CardFace(card: card, showAnswer: false),
      back: isTaboo && card.forbidden.isNotEmpty
          ? _ForbiddenFace(card: card)
          : _CardFace(card: card, showAnswer: true),
    );
  }
}
```

- [ ] **Step 8.3: Upgrade `_ReadyView` and `_CountdownView` with HeroBadge-style animations**

```dart
class _ReadyView extends StatelessWidget {
  const _ReadyView({required this.controller});
  final GameController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Padding(
      padding: _pagePadding,
      child: StaggeredColumn(
        itemDelay: AppMotion.staggerFast,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ScoreBoard(teamNames: c.settings.teamNames, scores: c.scores, currentTeam: c.currentTeam),
          const SizedBox(height: 24),
          Center(child: Text('دور', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.onSurface))),
          Center(child: Text(c.currentTeamName, style: TextStyle(fontSize: 48, fontWeight: FontWeight.w900, color: _teamColor(c.currentTeam)))),
          const SizedBox(height: 24),
          _ModeCard(kind: c.turnKind, pack: c.settings.packs.length == 1 ? c.settings.packs.single : null),
          const SizedBox(height: 24),
          Text('عدّي التليفون للّي باش يشرح، والباقي يخمّنو.', textAlign: TextAlign.center, style: TextStyle(fontSize: 16, color: AppColors.onSurface)),
          const SizedBox(height: 16),
          BigButton(label: 'يلّا نبداو!', variant: BigButtonVariant.gold, icon: Icons.play_arrow_rounded, iconPosition: IconPosition.start, onPressed: c.startCountdown),
        ],
      ),
    );
  }
}

class _CountdownView extends StatelessWidget {
  const _CountdownView({required this.controller});
  final GameController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Padding(
      padding: _pagePadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ScoreBoard(teamNames: c.settings.teamNames, scores: c.scores, currentTeam: c.currentTeam),
          const Spacer(),
          Center(child: Text('استعدّو', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: AppColors.onSurface))),
          Center(child: Text(c.currentTeamName, style: TextStyle(fontSize: 44, fontWeight: FontWeight.w900, color: _teamColor(c.currentTeam)))),
          const SizedBox(height: 24),
          // Animated countdown number with scale + color pulse
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0.5, end: 1.0),
            duration: Duration(milliseconds: 800),
            curve: Curves.elasticOut,
            builder: (context, value, child) => Transform.scale(scale: value, child: child),
            child: Text('${c.countdown}',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 140, fontWeight: FontWeight.w900, color: AppColors.primary, height: 1.0,
                shadows: [Shadow(color: AppColors.primary.withValues(alpha: 0.3), blurRadius: 30, offset: Offset(0, 8))]),
            ),
          ),
          const SizedBox(height: 8),
          Text('الدور يبدا توّا…', textAlign: TextAlign.center, style: TextStyle(fontSize: 16, color: Colors.black54)),
          const Spacer(),
        ],
      ),
    );
  }
}
```

- [ ] **Step 8.4: Upgrade `_TurnEndView` and `_GameOverView` with celebration styling**

```dart
// _TurnEndView — add PaperCard variant celebration for reached target
Container(
  padding: const EdgeInsets.all(20),
  decoration: BoxDecoration(
    color: c.reachedTarget ? AppColors.accent.withValues(alpha: 0.15) : Colors.white,
    borderRadius: BorderRadius.circular(AppRadii.xl),
    border: Border.all(color: c.reachedTarget ? AppColors.accent : AppColors.outline, width: c.reachedTarget ? 3 : 1),
    boxShadow: c.reachedTarget ? AppShadows.glowGold : AppShadows.card,
  ),
  child: /* ... existing stats ... */,
)

// _GameOverView — enhanced winner animation
Center(
  child: TweenAnimationBuilder<double>(
    tween: Tween<double>(begin: 0.5, end: 1),
    duration: const Duration(milliseconds: 400),
    curve: Curves.elasticOut,
    builder: (context, value, child) => Transform.scale(scale: value, child: child),
    child: Container(
      width: 104, height: 104,
      decoration: BoxDecoration(
        gradient: AppGradients.celebration,
        shape: BoxShape.circle,
        boxShadow: AppShadows.glowGold,
      ),
      child: const Icon(Icons.emoji_events_rounded, size: 60, color: AppColors.primaryDeep),
    ),
  ),
)
```

- [ ] **Step 8.5: Add phase transition animations in `AnimatedSwitcher`**

```dart
// In _GameScreenState.build — enhance AnimatedSwitcher
AnimatedSwitcher(
  duration: AppMotion.medium,
  switchInCurve: AppMotion.expressive,
  switchOutCurve: AppMotion.accelerate,
  transitionBuilder: (child, animation) => FadeTransition(
    opacity: animation,
    child: SlideTransition(
      position: Tween<Offset>(begin: const Offset(0, 0.05), end: Offset.zero).animate(animation),
      child: child,
    ),
  ),
  child: KeyedSubtree(key: ValueKey<GamePhase>(c.phase), child: _buildPhase(c)),
)
```

- [ ] **Step 8.6: Verify** — Play full game flow: ready → countdown → playing → turnEnd → gameOver, test confetti, flip card, timer ring

---

### Task 9: Settings & Onboarding Polish (`lib/screens/settings_screen.dart`, `lib/screens/onboarding_screen.dart`)

**Files:**
- Modify: `lib/screens/settings_screen.dart`
- Modify: `lib/screens/onboarding_screen.dart`

**Interfaces:**
- Consumes: `AnimatedBackground`, `PaperCard`, `BigButton`, `AppColors`, `AppRadii`, `StaggeredColumn`

- [ ] **Step 9.1: Settings screen — wrap in AnimatedBackground, group switches in PaperCard**

```dart
@override
Widget build(BuildContext context) {
  return Scaffold(
    appBar: AppBar(title: const Text('الإعدادات'), surfaceTintColor: Colors.transparent, backgroundColor: Colors.transparent, elevation: 0),
    body: AnimatedBackground(
      gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [AppColors.surface, Color(0xFFF5F0E8)]),
      child: SafeArea(
        child: ListenableBuilder(
          listenable: settings,
          builder: (context, _) => SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: StaggeredColumn(
              itemDelay: AppMotion.staggerFast,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _SettingsSection(title: 'الصوت والاهتزاز', icon: Icons.volume_up_rounded, children: [
                  _SwitchTile(title: 'الصوت', subtitle: 'نقرات آخر 5 ثواني وكي يخلص الوقت.', value: settings.sound, onChanged: settings.setSound),
                  _SwitchTile(title: 'الاهتزاز', subtitle: 'اهتزاز خفيف مع كل كارت.', value: settings.haptics, onChanged: settings.setHaptics),
                ]),
                _SettingsSection(title: 'الكروت', icon: Icons.restart_alt_rounded, children: [
                  _ActionTile(icon: Icons.restart_alt_rounded, title: 'امسح الكروت المستعملة', subtitle: 'ترجّع كل الكروت للبداية.', onTap: () => _confirmClear(context)),
                ]),
                _SettingsSection(title: 'الشرح', icon: Icons.school_rounded, children: [
                  _ActionTile(icon: Icons.school_rounded, title: 'شوف الشرح من الأوّل', subtitle: '', onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const OnboardingScreen()))),
                ]),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _SettingsSection extends StatelessWidget {
  final String title; final IconData icon; final List<Widget> children;
  const _SettingsSection({required this.title, required this.icon, required this.children});
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(children: [Container(padding: EdgeInsets.all(10), decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(AppRadii.md)), child: Icon(icon, color: AppColors.primary, size: 22)), SizedBox(width: 10), Text(title, style: TextStyle(fontFamily: 'Lalezar', fontSize: 24, color: AppColors.onSurface))]),
      SizedBox(height: 12),
      PaperCard(variant: PaperCardVariant.standard, padding: EdgeInsets.all(4), child: Column(children: children)),
      SizedBox(height: 20),
    ],
  );
}

class _SwitchTile extends StatelessWidget { /* ... styled SwitchListTile with PaperCard bg ... */ }
class _ActionTile extends StatelessWidget { /* ... styled ListTile with hover/press ... */ }
```

- [ ] **Step 9.2: Onboarding screen — similar polish with staggered steps**

```dart
// Apply same AnimatedBackground, StaggeredColumn, PaperCard pattern to onboarding steps
```

- [ ] **Step 9.3: Verify** — Settings toggles persist, onboarding flows correctly

---

### Task 10: Integration Testing & Polish

**Files:**
- Modify: `lib/main.dart` (ensure portrait lock, theme init)
- Test: All screens end-to-end

**Interfaces:**
- Consumes: All previous tasks

- [ ] **Step 10.1: Run `flutter analyze` — zero errors/warnings**

- [ ] **Step 10.2: Run `flutter test` — all existing tests pass**

- [ ] **Step 10.3: Manual test matrix**

| Flow | Device | Orientation | reduceMotion | Result |
|------|--------|-------------|--------------|--------|
| Cold start → Home → Games Hub → Setup → Game (full round) → GameOver | Mid-range Android | Portrait | Off | ✅ |
| Same flow | iOS | Portrait | Off | ✅ |
| Same flow | Android | Portrait | On | ✅ |
| Rapid taps on صحيح/فوّت/قالها | Android | Portrait | Off | No double-count |
| Long team names (14 Arabic chars) | Android | Portrait | Off | No overflow |
| Dark mode (system) | Android | Portrait | Off | Colors adapt |

- [ ] **Step 10.4: Performance check** — `flutter run --profile`, verify 60fps, no jank on animations

- [ ] **Step 10.5: Accessibility audit** — TalkBack/VoiceOver, semantics labels, contrast

- [ ] **Step 10.6: Final commit**

```bash
git add -A
git commit -m "feat: top-tier redesign — hero home, game cards, choreographed motion, confetti, flip cards, timer ring"
```

---

## Execution Recommendation

**For this plan I recommend Subagent-driven**, because:
- 10 tasks with clear interfaces between them
- Each task modifies distinct files (low collision)
- Visual polish benefits from independent reviewer eyes per screen
- A shipped mistake in motion/animation is costly to debug later

If you prefer Native (single session), I can execute sequentially with the `executing-plans` skill.

---

**Plan saved to:** `docs/superpowers/plans/2026-12-11-qaada-top-tier-redesign.md`

**Please review the plan. Does it capture what you want, and which approach should we use?**