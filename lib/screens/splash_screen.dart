import 'dart:async';

import 'package:flutter/material.dart';

import '../design/brand/qaada_logo.dart';
import '../utils/animations.dart';
import '../theme.dart';
import '../widgets/animated_background.dart';
import '../widgets/qaada_band.dart';
import 'home_screen.dart';
import 'onboarding_screen.dart';

/// Polished first frame shown briefly when Qaada opens.
///
/// It never traps the user: tapping skips it, reduced-motion users get a
/// shorter static presentation, and routing follows the existing onboarded
/// state supplied by `main`.
class SplashScreen extends StatefulWidget {
  const SplashScreen({
    super.key,
    required this.onboarded,
    this.duration = const Duration(milliseconds: 1500),
    this.destinationBuilder,
  });

  final bool onboarded;
  final Duration duration;

  /// Test seam; production routing is onboarding vs home.
  final WidgetBuilder? destinationBuilder;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  Timer? _timer;
  late final AnimationController _controller;
  bool _leaving = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final reduceMotion = MediaQuery.disableAnimationsOf(context);
      if (reduceMotion) {
        _controller.value = 1;
      } else {
        _controller.forward();
      }
      _timer = Timer(
        reduceMotion ? const Duration(milliseconds: 450) : widget.duration,
        _leave,
      );
    });
  }

  void _leave() {
    if (!mounted || _leaving) return;
    _leaving = true;
    _timer?.cancel();
    final destination = widget.destinationBuilder?.call(context) ??
        (widget.onboarded ? const HomeScreen() : const OnboardingScreen());
    Navigator.of(context)
        .pushReplacement(QaadaPageRoute<void>(builder: (_) => destination));
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final compact = size.height < 700 || size.width < 380;
    final markSize = compact ? 168.0 : 208.0;
    final wordmarkHeight = compact ? 58.0 : 72.0;

    return Scaffold(
      backgroundColor: AppColors.primaryDeep,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _leave,
        child: AnimatedBackground(
          gradient: AppGradients.primary,
          patternOpacity: 0.22,
          child: Column(
            children: [
              Expanded(
                child: SafeArea(
                  bottom: false,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      return SingleChildScrollView(
                        physics: const NeverScrollableScrollPhysics(),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: constraints.maxHeight,
                          ),
                          child: IntrinsicHeight(
                            child: Padding(
                              padding: const EdgeInsetsDirectional.fromSTEB(
                                AppSpace.xl,
                                AppSpace.lg,
                                AppSpace.xl,
                                AppSpace.lg,
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Spacer(),
                                  FadeTransition(
                                    opacity: CurvedAnimation(
                                      parent: _controller,
                                      curve: Curves.easeOut,
                                    ),
                                    child: ScaleTransition(
                                      scale: Tween<double>(begin: 0.94, end: 1)
                                          .animate(
                                        CurvedAnimation(
                                          parent: _controller,
                                          curve: Curves.easeOutCubic,
                                        ),
                                      ),
                                      child: QaadaLogoLockup(
                                        markSize: markSize,
                                        wordmarkHeight: wordmarkHeight,
                                      ),
                                    ),
                                  ),
                                  SizedBox(height: compact ? 22 : 32),
                                  const _SplashProgress(),
                                  const SizedBox(height: 14),
                                  Text(
                                    'حضّر اللمّة… اللعب يبدا توّة',
                                    textAlign: TextAlign.center,
                                    style: AppType.bodySmall.copyWith(
                                      color: AppColors.cardFace.withValues(
                                        alpha: 0.82,
                                      ),
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const Spacer(),
                                  const DeveloperCredit(),
                                  const SizedBox(height: AppSpace.sm),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              const SafeArea(
                top: false,
                child: QaadaBand(height: 16, background: AppColors.surface),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SplashProgress extends StatelessWidget {
  const _SplashProgress();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'قاعد يحضّر',
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < 3; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            Transform.rotate(
              angle: 0.785398,
              child: Container(
                width: i == 1 ? 9 : 7,
                height: i == 1 ? 9 : 7,
                decoration: BoxDecoration(
                  color: i == 1
                      ? AppColors.accentGold
                      : AppColors.cardFace.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
