import 'package:flutter/material.dart';

export '../design/motion.dart';

/// Qaada page transition: smooth fade-through with an RTL-aware slide and a
/// gentle scale settle. The previous page parallaxes and dims slightly, so
/// navigation feels like moving through a stack of game cards.
class QaadaPageRoute<T> extends MaterialPageRoute<T> {
  QaadaPageRoute({required super.builder, super.settings});

  @override
  Duration get transitionDuration => const Duration(milliseconds: 320);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 260);

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final enter = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutQuint,
      reverseCurve: Curves.easeInCubic,
    );
    final secondary = CurvedAnimation(
      parent: secondaryAnimation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    return AnimatedBuilder(
      animation: Listenable.merge([enter, secondary]),
      child: child,
      builder: (context, child) {
        final value = enter.value.clamp(0.0, 1.0);
        final covered = secondary.value.clamp(0.0, 1.0);
        final direction = rtl ? -1.0 : 1.0;
        final fade = Curves.easeOut.transform(value);
        return Opacity(
          opacity: (fade * (1 - covered * 0.35)).clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(
              direction * 28 * (1 - value) - direction * 16 * covered,
              10 * (1 - value),
            ),
            child: Transform.scale(
              scale: (0.97 + 0.03 * value) * (1 - covered * 0.025),
              child: child,
            ),
          ),
        );
      },
    );
  }
}

/// A simple navigation service to access context for page routes.
/// Initialize in your app's main.dart after MaterialApp is created.
class NavigationService {
  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();
}
