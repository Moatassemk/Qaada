import 'package:flutter/material.dart';
import '../design/motion.dart';

export '../design/motion.dart';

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
    return AnimatedBuilder(
      animation: animation,
      child: child,
      builder: (context, child) => Opacity(
        opacity: animation.value,
        child: Transform.translate(
          offset: Offset(
            0,
            AppMotion.pageSlideDistance * (1 - animation.value),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// A simple navigation service to access context for page routes.
/// Initialize in your app's main.dart after MaterialApp is created.
class NavigationService {
  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();
}
