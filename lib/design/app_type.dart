import 'package:flutter/material.dart';

/// Type scale. Cairo is the UI face; Lalezar is the display face.
///
/// Arabic styles use line height 1.3–1.5 so diacritics (shadda, fatha…)
/// are not clipped.
class AppType {
  AppType._();

  static const String bodyFamily = 'Cairo';
  static const String displayFamily = 'Lalezar';

  /// Wordmark and biggest moments. 72sp (allowed range 56–76).
  static const TextStyle display = TextStyle(
    fontFamily: displayFamily,
    fontSize: 72,
    fontWeight: FontWeight.w400,
    height: 1.3,
  );

  /// Screen and modal titles. 34sp.
  static const TextStyle headline = TextStyle(
    fontFamily: displayFamily,
    fontSize: 34,
    fontWeight: FontWeight.w400,
    height: 1.35,
  );

  /// Section headers inside a screen. Cairo, not Lalezar, per the mock.
  static const TextStyle sectionTitle = TextStyle(
    fontFamily: bodyFamily,
    fontSize: 20,
    fontWeight: FontWeight.w800,
    height: 1.35,
  );

  /// App bar title. Display face, smaller than a headline.
  static const TextStyle appBar = TextStyle(
    fontFamily: displayFamily,
    fontSize: 30,
    fontWeight: FontWeight.w400,
    height: 1.3,
  );

  /// Focal team name. Auto-fit with FittedBox.
  static const TextStyle teamName = TextStyle(
    fontFamily: displayFamily,
    fontSize: 42,
    fontWeight: FontWeight.w400,
    height: 1.3,
  );

  /// Default title. 20sp.
  static const TextStyle title = TextStyle(
    fontFamily: bodyFamily,
    fontSize: 20,
    fontWeight: FontWeight.w700,
    height: 1.4,
  );

  /// Body copy. 16sp.
  static const TextStyle body = TextStyle(
    fontFamily: bodyFamily,
    fontSize: 16,
    fontWeight: FontWeight.w400,
    height: 1.5,
  );

  static const TextStyle bodyStrong = TextStyle(
    fontFamily: bodyFamily,
    fontSize: 16,
    fontWeight: FontWeight.w700,
    height: 1.45,
  );

  /// Short helper lines inside dense game screens.
  static const TextStyle bodySmall = TextStyle(
    fontFamily: bodyFamily,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.45,
  );

  /// Captions and small labels.
  static const TextStyle label = TextStyle(
    fontFamily: bodyFamily,
    fontSize: 13,
    fontWeight: FontWeight.w600,
    height: 1.4,
  );

  /// Button label. 18sp.
  static const TextStyle button = TextStyle(
    fontFamily: bodyFamily,
    fontSize: 18,
    fontWeight: FontWeight.w700,
    height: 1.3,
  );

  /// Card word. 56sp, auto-fit by the card.
  static const TextStyle cardWord = TextStyle(
    fontFamily: displayFamily,
    fontSize: 56,
    fontWeight: FontWeight.w400,
    height: 1.35,
  );

  /// Card word for Taboo (forbidden words visible) — slightly smaller to fit.
  static const TextStyle cardWordTaboo = TextStyle(
    fontFamily: displayFamily,
    fontSize: 48,
    fontWeight: FontWeight.w400,
    height: 1.3,
  );

  /// Card body for Charades — larger for readability from distance.
  static const TextStyle cardBodyCharades = TextStyle(
    fontFamily: displayFamily,
    fontSize: 34,
    fontWeight: FontWeight.w400,
    height: 1.35,
  );

  /// Timer display (seconds remaining). Large, digits only.
  static const TextStyle timerLarge = TextStyle(
    fontFamily: bodyFamily,
    fontSize: 72,
    fontWeight: FontWeight.w900,
    height: 1.0,
  );

  /// Timer display medium.
  static const TextStyle timerMedium = TextStyle(
    fontFamily: bodyFamily,
    fontSize: 48,
    fontWeight: FontWeight.w900,
    height: 1.0,
  );

  /// Score numbers and tallies. Cairo Black, digits only.
  static const TextStyle score = TextStyle(
    fontFamily: bodyFamily,
    fontSize: 28,
    fontWeight: FontWeight.w900,
    height: 1.1,
  );

  static const TextStyle tally = TextStyle(
    fontFamily: bodyFamily,
    fontSize: 20,
    fontWeight: FontWeight.w900,
    height: 1.1,
  );

  /// Countdown number. Digits only.
  static const TextStyle countdown = TextStyle(
    fontFamily: bodyFamily,
    fontSize: 140,
    fontWeight: FontWeight.w900,
    height: 1.0,
  );
}
