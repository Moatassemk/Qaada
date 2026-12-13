import 'package:flutter/material.dart';

class AppMotion {
  AppMotion._();

  static const Duration instant = Duration.zero;
  static const Duration extraFast = Duration(milliseconds: 100);
  static const Duration fast = Duration(milliseconds: 150);
  static const Duration short = Duration(milliseconds: 160);
  static const Duration cardSwap = Duration(milliseconds: 200);
  static const Duration cardGridStagger = Duration(milliseconds: 35);
  static const Duration pageTransition = Duration(milliseconds: 260);
  static const Duration press = Duration(milliseconds: 110);
  static const Duration entrance = Duration(milliseconds: 360);
  static const Duration phase = Duration(milliseconds: 280);
  static const Duration shake = Duration(milliseconds: 420);
  static const Duration sparkle = Duration(milliseconds: 720);
  static const Duration companionIdle = Duration(milliseconds: 2800);
  static const Duration shimmer = Duration(milliseconds: 1600);
  static const Duration medium240 = Duration(milliseconds: 240);
  static const Duration countdownScale = Duration(milliseconds: 250);
  static const Duration medium = Duration(milliseconds: 250);
  static const Duration scorePop = Duration(milliseconds: 280);
  static const Duration long = Duration(milliseconds: 300);
  static const Duration slow = long;
  static const Duration turnEndCountUp = Duration(milliseconds: 400);
  static const Duration timerPulseCycle = Duration(milliseconds: 1000);
  static const Duration countdownStep = Duration(seconds: 1);
  static const Duration confetti = Duration(milliseconds: 1800);
  static const Duration winHapticSpacing = Duration(milliseconds: 120);
  static const Duration extraSlow = long;

  static const Duration tap = extraFast;
  static const Duration dialogEnter = fast;
  static const Duration dialogExit = fast;
  static const Duration snackbar = medium;
  static const Duration tooltip = extraFast;
  static const Duration chip = fast;
  static const Duration fab = medium;
  static const Duration cardHover = fast;
  static const Duration loading = medium;
  static const Duration stagger = Duration(milliseconds: 45);
  static const Duration staggerFast = Duration(milliseconds: 35);

  static const double pageSlideDistance = 16;
  static const double cardSwapSlideDistance = 24;
  static const Curve linear = Curves.linear;
  static const Curve easeIn = Curves.easeIn;
  static const Curve easeOut = Curves.easeOut;
  static const Curve easeInOut = Curves.easeInOut;
  static const Curve fastOutSlowIn = Curves.fastOutSlowIn;
  static const Curve slowMiddle = Cubic(0.4, 0.0, 0.2, 1.0);
  static const Curve standard = slowMiddle;
  static const Curve cardSwapCurve = Curves.easeOutCubic;
  static const Curve cardExitCurve = Curves.easeInCubic;
  static const Curve scorePopCurve = Curves.easeOut;
  static const Curve timerPulseCurve = Curves.easeInOut;
  static const Curve expressive = Curves.easeOutBack;
  static const Curve emphasized = Cubic(0.2, 0.0, 0.0, 1.0);
  static const Curve decelerated = Cubic(0.0, 0.0, 0.2, 1.0);
  static const Curve accelerated = Cubic(0.4, 0.0, 1.0, 1.0);
  static const Curve accelerate = Cubic(0.4, 0.0, 1.0, 1.0);

  static const MotionToken standardFast = MotionToken(fast, standard);
  static const MotionToken standardMedium = MotionToken(medium, standard);
  static const MotionToken standardSlow = MotionToken(slow, standard);
  static const MotionToken emphasizedMedium = MotionToken(medium, emphasized);
  static const MotionToken deceleratedFast = MotionToken(fast, decelerated);
  static const MotionToken acceleratedFast = MotionToken(fast, accelerated);
  static const MotionToken expressiveFast = MotionToken(fast, expressive);
  static const MotionToken expressiveMedium = MotionToken(medium, expressive);

  static Curve curveFor(BuildContext context, Curve curve) =>
      MediaQuery.disableAnimationsOf(context) ? Curves.linear : curve;

  static Duration durationFor(BuildContext context, Duration duration) =>
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : duration;
}

class MotionToken {
  const MotionToken(this.duration, this.curve);

  final Duration duration;
  final Curve curve;
}

extension MotionContext on BuildContext {
  bool get reduceMotion => MediaQuery.disableAnimationsOf(this);

  Duration motionDuration(Duration duration) =>
      AppMotion.durationFor(this, duration);

  Curve motionCurve(Curve curve) => AppMotion.curveFor(this, curve);

  MotionToken get motionFast => MotionToken(AppMotion.fast, AppMotion.standard);

  MotionToken get motionMedium => AppMotion.standardMedium;

  MotionToken get motionSlow => MotionToken(AppMotion.slow, AppMotion.standard);
}
