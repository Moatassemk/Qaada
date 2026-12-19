import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qaada/design/brand/brand_assets.dart';
import 'package:qaada/design/brand/qaada_logo.dart';
import 'package:qaada/screens/home_screen.dart';
import 'package:qaada/screens/onboarding_screen.dart';
import 'package:qaada/screens/splash_screen.dart';
import 'package:qaada/theme.dart';

Widget _app(Widget home, {bool disableAnimations = false}) {
  return MaterialApp(
    locale: const Locale('ar'),
    supportedLocales: const [Locale('ar')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: buildAppTheme(),
    builder: (context, child) => MediaQuery(
      data:
          MediaQuery.of(context).copyWith(disableAnimations: disableAnimations),
      child: child!,
    ),
    home: home,
  );
}

void main() {
  testWidgets('splash shows logo lockup and developer credit', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_app(const SplashScreen(onboarded: true)));
    await tester.pump();

    expect(find.byType(QaadaLogoImage), findsOneWidget);
    expect(find.byType(DeveloperCredit), findsOneWidget);
    expect(find.textContaining('SADA DIGITAL'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pump(const Duration(milliseconds: 2500));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(HomeScreen), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('splash routes new users to onboarding and can be tapped', (
    tester,
  ) async {
    await tester.pumpWidget(_app(const SplashScreen(onboarded: false)));
    await tester.pump();
    await tester.tapAt(const Offset(20, 20));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(find.byType(OnboardingScreen), findsOneWidget);
    expect(find.byType(QaadaMascotImage), findsWidgets);
    expect(find.textContaining('SADA DIGITAL'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('reduced-motion splash leaves promptly', (tester) async {
    await tester.pumpWidget(
      _app(const SplashScreen(onboarded: true), disableAnimations: true),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(HomeScreen), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('home shows app logo without SADA credit', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_app(const HomeScreen()));
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(QaadaMascotImage), findsWidgets);
    expect(find.byType(DeveloperCredit), findsNothing);
    expect(find.textContaining('SADA'), findsNothing);
    expect(find.text('ابدا اللعب'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
