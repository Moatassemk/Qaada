import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'data/card_history.dart';
import 'online/invite_link.dart';
import 'online/loup_online_screen.dart';
import 'online/online_game_screen.dart';
import 'reporting/crash_log.dart';
import 'screens/splash_screen.dart';
import 'widgets/animated_background.dart';
import 'settings.dart';
import 'settings_controller.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await CrashLog.load();
  CrashLog.install();
  await AppSettings.instance.load();
  SettingsController.instance.loadFromAppSettings();
  await CardHistory.load();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runZonedGuarded(
    () => runApp(const QaadaApp()),
    (error, stack) {
      unawaited(CrashLog.record(error, stack, context: 'zone'));
    },
  );
}

class QaadaApp extends StatefulWidget {
  const QaadaApp({
    super.key,
    this.initialLink,
    this.linkStream,
    this.home,
  });

  /// للاختبارات: رابط بداية بدل قراءته من النظام.
  final Future<Uri?>? initialLink;

  /// للاختبارات: روابط واردة بدل stream النظام.
  final Stream<Uri>? linkStream;

  /// للاختبارات: شاشة بداية خفيفة بدل splash.
  final Widget? home;

  @override
  State<QaadaApp> createState() => _QaadaAppState();
}

class _QaadaAppState extends State<QaadaApp> {
  final _navigatorKey = GlobalKey<NavigatorState>();
  StreamSubscription<Uri>? _linkSub;
  String? _lastHandledLink;

  @override
  void initState() {
    super.initState();
    _initLinks();
  }

  Future<void> _initLinks() async {
    try {
      final initial = await (widget.initialLink ?? AppLinks().getInitialLink());
      _handleLink(initial);
    } on Object {
      // رابط ما يتقراش ما يمنعش فتح التطبيق عادي.
    }
    final stream = widget.linkStream ?? AppLinks().uriLinkStream;
    _linkSub = stream.listen(_handleLink, onError: (_) {});
  }

  void _handleLink(Uri? uri) {
    if (uri == null || !QaadaInviteLink.isQaadaLink(uri)) return;
    final raw = uri.toString();
    if (_lastHandledLink == raw) return;
    _lastHandledLink = raw;
    final code = QaadaInviteLink.parse(uri);
    final loup = QaadaInviteLink.isLoup(uri);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final navigator = _navigatorKey.currentState;
      if (!mounted || navigator == null) return;
      navigator.push(
        MaterialPageRoute<void>(
          builder: (_) => loup
              ? LoupOnlineScreen(
                  initialCode: code,
                  initialError: code == null
                      ? 'رابط الدعوة هذا ما يتعرفش ولا وفى. اكتب كود الغرفة يدوياً.'
                      : null,
                )
              : OnlineGameScreen(
                  initialCode: code,
                  initialError: code == null
                      ? 'رابط الدعوة هذا ما يتعرفش ولا وفى. اكتب كود الغرفة يدوياً.'
                      : null,
                ),
        ),
      );
    });
  }

  @override
  void dispose() {
    _linkSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: _navigatorKey,
      title: 'قعدة',
      debugShowCheckedModeBanner: false,
      showPerformanceOverlay: const bool.fromEnvironment(
        'SHOW_PERFORMANCE_OVERLAY',
      ),
      theme: buildAppTheme(),
      builder: (context, child) => MediaQuery.withClampedTextScaling(
        maxScaleFactor: 2,
        child: Stack(
          children: [
            const Positioned.fill(
              child: AnimatedBackground(
                gradient: AppGradients.surface,
                child: SizedBox.expand(),
              ),
            ),
            child!,
          ],
        ),
      ),
      // اللغة العربية تعطي اتجاه RTL أوتوماتيك لكل الواجهة.
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: widget.home ??
          SplashScreen(onboarded: AppSettings.instance.onboarded),
    );
  }
}
