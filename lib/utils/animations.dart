import 'package:flutter/material.dart';
import '../design/motion.dart';

export '../design/motion.dart';

/// Qaada page transition: RTL-aware slide, fade and a tiny scale settle.
/// The previous page parallaxes slightly, so navigation feels like moving
/// through a stack of game cards rather than replacing a flat screen.
class QaadaPageRoute<T> extends MaterialPageRoute<T> {
  QaadaPageRoute({required super.builder, super.settings});

  @override
  Duration get transitionDuration => AppMotion.pageTransition;

  @override
  Duration get reverseTransitionDuration => AppMotion.pageTransition;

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
      curve: Curves.easeOutCubic,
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
        return Opacity(
          opacity: value * (1 - covered * 0.18),
          child: Transform.translate(
            offset: Offset(
              direction * 26 * (1 - value) - direction * 12 * covered,
              AppMotion.pageSlideDistance * (1 - value),
            ),
            child: Transform.scale(
              scale: (0.982 + 0.018 * value) * (1 - covered * 0.018),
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
