import 'package:flutter/material.dart';

/// Motion tokens for consistent animation timing and curves across the app.
class AppMotion {
  AppMotion._();

  // ──────────────────────────────────────────────────────────────
  // Duration tokens
  // ──────────────────────────────────────────────────────────────
  static const Duration instant = Duration.zero;
  static const Duration extraFast = Duration(milliseconds: 100);
  static const Duration fast = Duration(milliseconds: 150);
  static const Duration medium = Duration(milliseconds: 250);
  static const Duration slow = Duration(milliseconds: 350);
  static const Duration extraSlow = Duration(milliseconds: 500);

  // Semantic aliases
  static const Duration tap = extraFast;
  static const Duration pageTransition = medium;
  static const Duration dialogEnter = fast;
  static const Duration dialogExit = fast;
  static const Duration snackbar = medium;
  static const Duration tooltip = extraFast;
  static const Duration chip = fast;
  static const Duration fab = medium;
  static const Duration cardHover = fast;
  static const Duration loading = medium;

  // ──────────────────────────────────────────────────────────────
  // Curve tokens
  // ──────────────────────────────────────────────────────────────
  static const Curve linear = Curves.linear;
  static const Curve easeIn = Curves.easeIn;
  static const Curve easeOut = Curves.easeOut;
  static const Curve easeInOut = Curves.easeInOut;
  static const Curve fastOutSlowIn = Curves.fastOutSlowIn;
  static const Curve slowMiddle = Cubic(0.4, 0.0, 0.2, 1.0); // Material 3 standard

  // Semantic aliases
  static const Curve standard = slowMiddle;
  static const Curve expressive = Curves.easeOutBack; // Bouncy/elastic feel
  static const Curve emphasized = Cubic(0.2, 0.0, 0.0, 1.0); // Material 3 emphasized
  static const Curve decelerated = Cubic(0.0, 0.0, 0.2, 1.0); // Material 3 decelerated
  static const Curve accelerated = Cubic(0.4, 0.0, 1.0, 1.0); // Material 3 accelerated
  static const Curve accelerate = Cubic(0.4, 0.0, 1.0, 1.0);

  // Stagger durations
  static const Duration stagger = Duration(milliseconds: 60);
  static const Duration staggerFast = Duration(milliseconds: 40);

  // ──────────────────────────────────────────────────────────────
  // Common combinations (duration + curve)
  // ──────────────────────────────────────────────────────────────
  static final MotionToken standardFast = MotionToken(fast, standard);
  static final MotionToken standardMedium = MotionToken(medium, standard);
  static final MotionToken standardSlow = MotionToken(slow, standard);
  static final MotionToken emphasizedMedium = MotionToken(medium, emphasized);
  static final MotionToken deceleratedFast = MotionToken(fast, decelerated);
  static final MotionToken acceleratedFast = MotionToken(fast, accelerated);
  static final MotionToken expressiveFast = MotionToken(fast, expressive);
  static final MotionToken expressiveMedium = MotionToken(medium, expressive);

  /// Returns a [Curve] that respects the user's "reduce motion" accessibility setting.
  /// If reduce motion is enabled, returns [Curves.linear].
  static Curve curveFor(BuildContext context, Curve curve) {
    if (_reduceMotion(context)) {
      return Curves.linear;
    }
    return curve;
  }

  /// Returns a [Duration] that respects the user's "reduce motion" accessibility setting.
  /// If reduce motion is enabled, returns [Duration.zero].
  static Duration durationFor(BuildContext context, Duration duration) {
    if (_reduceMotion(context)) {
      return Duration.zero;
    }
    return duration;
  }

  /// Returns a [Tween] that animates from 0 to 1 with reduced motion support.
  /// Use with [AnimatedBuilder] or [TweenAnimationBuilder].
  static Tween<double> tweenFor(BuildContext context) {
    if (_reduceMotion(context)) {
      return Tween<double>(begin: 1.0, end: 1.0);
    }
    return Tween<double>(begin: 0.0, end: 1.0);
  }

  /// Wraps a widget with reduced-motion-aware animation.
  /// If reduce motion is enabled, returns the child without animation.
  static Widget animate({
    required BuildContext context,
    required Widget child,
    Duration? duration,
    Curve? curve,
    required Widget Function(Widget child, Animation<double> animation) builder,
  }) {
    if (_reduceMotion(context)) {
      return builder(child, AlwaysStoppedAnimation(1.0));
    }
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: duration ?? medium,
      curve: curve ?? standard,
      builder: (context, value, child) {
        return builder(child!, AlwaysStoppedAnimation(value));
      },
      child: child,
    );
  }

  /// Creates a [PageRouteBuilder] with reduced-motion-aware transitions.
  static PageRouteBuilder<T> pageRoute<T>({
    required Widget page,
    required RouteSettings settings,
    Duration? duration,
    Curve? curve,
    AxisDirection direction = AxisDirection.left,
  }) {
    final context = NavigationService.navigatorKey.currentContext;
    if (context == null) {
      // Fallback if navigator not initialized
      return PageRouteBuilder<T>(
        settings: settings,
        pageBuilder: (context, animation, secondaryAnimation) => page,
        transitionDuration: Duration.zero,
        reverseTransitionDuration: Duration.zero,
      );
    }

    final reduceMotion = _reduceMotion(context);

    if (reduceMotion) {
      return PageRouteBuilder<T>(
        settings: settings,
        pageBuilder: (context, animation, secondaryAnimation) => page,
        transitionDuration: Duration.zero,
        reverseTransitionDuration: Duration.zero,
      );
    }

    return PageRouteBuilder<T>(
      settings: settings,
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionDuration: duration ?? pageTransition,
      reverseTransitionDuration: duration ?? pageTransition,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(parent: animation, curve: curve ?? standard);
        final tween = _slideTween(direction);
        return SlideTransition(position: tween.animate(curved), child: child);
      },
    );
  }

  static Tween<Offset> _slideTween(AxisDirection direction) {
    switch (direction) {
      case AxisDirection.left:
        return Tween<Offset>(begin: const Offset(1.0, 0.0), end: Offset.zero);
      case AxisDirection.right:
        return Tween<Offset>(begin: const Offset(-1.0, 0.0), end: Offset.zero);
      case AxisDirection.up:
        return Tween<Offset>(begin: const Offset(0.0, 1.0), end: Offset.zero);
      case AxisDirection.down:
        return Tween<Offset>(begin: const Offset(0.0, -1.0), end: Offset.zero);
    }
  }

  /// Checks if the user has "reduce motion" enabled in accessibility settings.
  static bool _reduceMotion(BuildContext context) {
    // Use disableAnimations which is the standard Flutter property for reduce motion
    return MediaQuery.of(context).disableAnimations;
  }
}

/// A simple token holding a duration and curve pair.
class MotionToken {
  final Duration duration;
  final Curve curve;

  const MotionToken(this.duration, this.curve);
}

/// Extension on BuildContext for easy access to motion tokens.
extension MotionContext on BuildContext {
  /// Whether the user has reduced motion enabled.
  bool get reduceMotion => MediaQuery.of(this).disableAnimations;

  /// Returns a duration adjusted for reduce motion.
  Duration motionDuration(Duration duration) => AppMotion.durationFor(this, duration);

  /// Returns a curve adjusted for reduce motion.
  Curve motionCurve(Curve curve) => AppMotion.curveFor(this, curve);

  /// Returns a standard fast motion token.
  MotionToken get motionFast => AppMotion.standardFast;

  /// Returns a standard medium motion token.
  MotionToken get motionMedium => AppMotion.standardMedium;

  /// Returns a standard slow motion token.
  MotionToken get motionSlow => AppMotion.standardSlow;
}

/// A simple navigation service to access context for page routes.
/// Initialize in your app's main.dart after MaterialApp is created.
class NavigationService {
  static final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
}