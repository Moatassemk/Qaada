import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qaada/loup/loup_screen.dart';
import 'package:qaada/online/loup_online_screen.dart';
import 'package:qaada/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _loadFont(String family, String path) async {
  final file = File(path);
  if (!file.existsSync()) return;
  final bytes = await file.readAsBytes();
  final loader = FontLoader(family)
    ..addFont(Future<ByteData>.value(ByteData.sublistView(bytes)));
  await loader.load();
}

Widget _app(Widget home, double scale) => MaterialApp(
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: buildAppTheme(),
      debugShowCheckedModeBanner: false,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(scale),
        ),
        child: child!,
      ),
      home: home,
    );

const _names = ['معتز', 'أمين', 'سارة', 'ياسين', 'نور', 'حمدي'];

List<Map<String, dynamic>> _players({Set<String> dead = const {}}) => [
      for (var i = 0; i < _names.length; i++)
        {
          'id': 'p${i + 1}',
          'name': _names[i],
          'alive': !dead.contains('p${i + 1}'),
          'online': true,
          'ready': false,
          'voted': false,
          'votes': 0,
          'canVote': true,
        },
    ];

Map<String, dynamic> _state({
  required String phase,
  required Map<String, dynamic> you,
  Map<String, dynamic>? step,
  Map<String, dynamic>? result,
  bool canStart = false,
  bool host = true,
}) {
  final now = DateTime.now();
  return {
    't': 'state',
    'game': 'loup',
    'code': '4821',
    'phase': phase,
    'host': host ? 'p1' : 'p2',
    'players': _players(dead: {'p4'}),
    'you': you,
    'aliveCount': 5,
    'endsAt': now.add(const Duration(seconds: 90)).millisecondsSinceEpoch,
    'now': now.millisecondsSinceEpoch,
    'minPlayers': 6,
    'maxPlayers': 24,
    'canStart': canStart,
    'settings': {
      'humanNarrator': false,
      'discussionSeconds': 150,
      'revealOnDeath': true,
      'sound': false,
      'firstNightNoKill': false,
      'hiddenComposition': false,
    },
    if (phase == 'lobby')
      'composition': {
        'wolves': 2,
        'specials': ['seer', 'witch', 'hunter'],
      },
    if (phase != 'lobby') ...{
      'night': 2,
      'deaths': const [],
      if (step != null) 'step': step,
      if (result != null) 'result': result,
    },
  };
}

Map<String, dynamic> _you({
  String id = 'p1',
  String? role = 'neighbor',
  String team = 'village',
  bool canAct = false,
  bool canVote = true,
  int voteWeight = 1,
}) =>
    {
      'id': id,
      'name': _names[int.parse(id.substring(1)) - 1],
      'token': 'tok',
      'online': true,
      'ready': false,
      'alive': true,
      'role': role,
      'team': team,
      'loverId': null,
      'loverName': null,
      'wolves': const <String>[],
      'wolfIds': const <String>[],
      'seerSeen': const <Map<String, dynamic>>[],
      'extraCards': const <String>[],
      'spiedWolves': const <Map<String, dynamic>>[],
      'canAct': canAct,
      'acted': false,
      'canVote': canVote,
      'voteWeight': voteWeight,
      'witchVictims': const <Map<String, dynamic>>[],
      'healLeft': true,
      'killLeft': true,
      'isHunterShooter': false,
      'voted': false,
    };

void main() {
  setUpAll(() async {
    await _loadFont('Cairo', 'assets/fonts/Cairo-Regular.ttf');
    await _loadFont('Cairo', 'assets/fonts/Cairo-SemiBold.ttf');
    await _loadFont('Cairo', 'assets/fonts/Cairo-Bold.ttf');
    await _loadFont('Cairo', 'assets/fonts/Cairo-Black.ttf');
    await _loadFont('Lalezar', 'assets/fonts/Lalezar-Regular.ttf');
    final flutterRoot = Platform.environment['FLUTTER_ROOT'];
    if (flutterRoot != null) {
      await _loadFont(
        'MaterialIcons',
        '$flutterRoot/bin/cache/artifacts/material_fonts/'
            'MaterialIcons-Regular.otf',
      );
    }
  });
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('المحلي: الشاشة الأولى والإعداد على 360x640 · خط 1.3',
      (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_app(const LoupGarouScreen(seed: 1), 1.3));
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.takeException(), isNull, reason: 'intro');

    final start = find.text('ابدا اللعبة');
    await tester.ensureVisible(start);
    await tester.tap(start);
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.takeException(), isNull, reason: 'setup');

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });

  final onlineStates = <String, Map<String, dynamic>>{
    'لوبي (صاحب الغرفة)': _state(
      phase: 'lobby',
      you: _you(),
      canStart: true,
    ),
    'ليل': _state(
      phase: 'night',
      you: _you(
        role: 'wolf',
        team: 'wolves',
        canAct: true,
      ),
      step: {
        'kind': 'wolves',
        'text': 'الذياب يفتحو عيونهم ويختارو ضحية.',
        'deadline': 0,
      },
    ),
    'تصويت': _state(
      phase: 'vote',
      you: _you(role: 'mayor', voteWeight: 2),
    ),
    'نتيجة': _state(
      phase: 'result',
      you: _you(role: 'seer'),
      result: {
        'winner': 'village',
        'allRoles': [
          for (var i = 0; i < _names.length; i++)
            {
              'id': 'p${i + 1}',
              'name': _names[i],
              'role': i == 5 ? 'wolf' : 'neighbor',
              'alive': i != 3 && i != 5,
            },
        ],
      },
    ),
  };

  for (final entry in onlineStates.entries) {
    testWidgets('أونلاين: ${entry.key} على 360x640 · خط 1.3', (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        _app(LoupOnlineScreen(previewState: entry.value), 1.3),
      );
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.takeException(), isNull, reason: entry.key);

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    });
  }
}
