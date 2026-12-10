import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'data/card_history.dart';
import 'screens/home_screen.dart';
import 'screens/onboarding_screen.dart';
import 'settings.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppSettings.instance.load();
  await CardHistory.load();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const QaadaApp());
}

class QaadaApp extends StatelessWidget {
  const QaadaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'قعدة',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      // اللغة العربية تعطي اتجاه RTL أوتوماتيك لكل الواجهة.
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: AppSettings.instance.onboarded
          ? const HomeScreen()
          : const OnboardingScreen(),
    );
  }
}
