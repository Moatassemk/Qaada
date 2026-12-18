import 'dart:io';
import 'dart:ui' as ui;

import 'package:qaada/flutter_material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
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

const _names = ['معتز', 'أمين', 'سارة', 'ياسين', 'نور', 'حمدي'];
const _ids = ['p1', 'p2', 'p3', 'p4', 'p5', 'p6'];

List<Map<String, dynamic>> _players({
  Set<String> ready = const {},
  Set<String> dead = const {},
  Map<String, String> roles = const {},
}) {
  return [
    for (var i = 0; i < _names.length; i++)
      {
        'id': _ids[i],
        'name': _names[i],
        'online': true,
        'ready': ready.contains(_ids[i]),
        'alive': !dead.contains(_ids[i]),
        'votes': 0,
        'voted': false,
        if (roles[_ids[i]] != null) 'role': roles[_ids[i]],
      },
  ];
}

Map<String, dynamic> _you({
  String id = 'p1',
  String? role,
  String team = 'village',
  List<String> wolves = const [],
  List<String> wolfIds = const [],
  bool ready = false,
  bool canAct = false,
  bool voted = false,
}) {
  return {
    'id': id,
    'name': _names[_ids.indexOf(id)],
    'token': 'tok',
    'online': true,
    'ready': ready,
    'alive': true,
    'role': role,
    'team': team,
    'loverId': null,
    'loverName': null,
    'wolves': wolves,
    'wolfIds': wolfIds,
    'seerSeen': const [],
    'extraCards': const [],
    'canAct': canAct,
    'acted': false,
    'witchVictims': const [],
    'healLeft': true,
    'killLeft': true,
    'isHunterShooter': false,
    'voted': voted,
  };
}

Map<String, dynamic> _base({
  required String phase,
  required List<Map<String, dynamic>> players,
  required Map<String, dynamic> you,
  int? night,
  int? endsIn,
  Map<String, dynamic>? step,
  List<Map<String, dynamic>> deaths = const [],
  Map<String, dynamic>? result,
  Map<String, dynamic>? composition,
  bool canStart = false,
}) {
  final now = DateTime.now();
  return {
    't': 'state',
    'game': 'loup',
    'code': '4821',
    'phase': phase,
    'host': 'p1',
    'players': players,
    'you': you,
    'aliveCount': players.where((p) => p['alive'] == true).length,
    'endsAt': endsIn == null
        ? null
        : now.add(Duration(seconds: endsIn)).millisecondsSinceEpoch,
    'now': now.millisecondsSinceEpoch,
    'minPlayers': 6,
    'maxPlayers': 18,
    'canStart': canStart,
    if (composition != null) 'composition': composition,
    if (night != null) ...{
      'night': night,
      'bigWolfActive': false,
      'curiousActive': true,
      'spyNamed': false,
      'deaths': deaths,
      if (step != null) 'step': step,
      if (result != null) 'result': result,
    },
  };
}

Map<String, dynamic> lobbyState() => _base(
      phase: 'lobby',
      players: _players(),
      you: _you(),
      canStart: true,
      composition: {
        'wolves': 1,
        'specials': ['seer', 'witch'],
      },
    );

Map<String, dynamic> revealState() => _base(
      phase: 'reveal',
      night: 1,
      endsIn: 45,
      players: _players(ready: {'p2', 'p3', 'p4', 'p5', 'p6'}),
      you: _you(role: 'seer'),
    );

Map<String, dynamic> nightState() => _base(
      phase: 'night',
      night: 2,
      endsIn: 28,
      players: _players(),
      you: _you(
        role: 'wolf',
        team: 'wolves',
        wolves: ['حمدي'],
        wolfIds: ['p6'],
        canAct: true,
      ),
      step: {
        'kind': 'wolves',
        'text': 'الذياب يفتحو عيونهم ويختارو ضحية.',
        'actors': ['p1', 'p6'],
        'deadline': 0,
      },
    );

Map<String, dynamic> voteState() => _base(
      phase: 'vote',
      night: 2,
      endsIn: 62,
      players: _players(dead: {'p4'}),
      you: _you(role: 'neighbor'),
    );

Map<String, dynamic> resultState() => _base(
      phase: 'result',
      night: 3,
      players: _players(
        dead: {'p4', 'p6'},
        roles: {
          'p1': 'seer',
          'p2': 'neighbor',
          'p3': 'witch',
          'p4': 'neighbor',
          'p5': 'neighbor',
          'p6': 'wolf',
        },
      ),
      you: _you(role: 'seer'),
      result: {
        'winner': 'village',
        'allRoles': [
          {
            'id': 'p1',
            'name': 'معتز',
            'role': 'seer',
            'alive': true,
          },
          {
            'id': 'p2',
            'name': 'أمين',
            'role': 'neighbor',
            'alive': true,
          },
          {
            'id': 'p3',
            'name': 'سارة',
            'role': 'witch',
            'alive': true,
          },
          {
            'id': 'p4',
            'name': 'ياسين',
            'role': 'neighbor',
            'alive': false,
          },
          {
            'id': 'p5',
            'name': 'نور',
            'role': 'neighbor',
            'alive': true,
          },
          {
            'id': 'p6',
            'name': 'حمدي',
            'role': 'wolf',
            'alive': false,
          },
        ],
      },
    );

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

  testWidgets('capture loup online screens', (tester) async {
    final dir = Platform.environment['QAADA_LOUP_ONLINE_SHOT_DIR'];
    if (dir == null || dir.isEmpty) {
      markTestSkipped('QAADA_LOUP_ONLINE_SHOT_DIR not set');
      return;
    }
    Directory(dir).createSync(recursive: true);
    SharedPreferences.setMockInitialValues({});
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final boundaryKey = GlobalKey();

    Future<void> show(Map<String, dynamic> state) async {
      await tester.pumpWidget(
        RepaintBoundary(
          key: boundaryKey,
          child: MaterialApp(
            locale: const Locale('ar'),
            supportedLocales: const [Locale('ar')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            theme: buildAppTheme(),
            debugShowCheckedModeBanner: false,
            home: LoupOnlineScreen(
              key: ValueKey<String>('${state['phase']}'),
              previewState: state,
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 700));
    }

    Future<void> shot(String name) async {
      final boundary = boundaryKey.currentContext!.findRenderObject()!
          as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 2);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        File('$dir/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
        image.dispose();
      });
    }

    // 412×915 ثم 360×640: الشاشات الصغيرة تكشف التقطيع.
    const sizes = [
      (w: 824.0, h: 1830.0, suffix: ''),
      (w: 720.0, h: 1280.0, suffix: '-360x640'),
    ];
    for (final size in sizes) {
      tester.view.physicalSize = Size(size.w, size.h);
      final suffix = size.suffix;
      await show(lobbyState());
      await shot('qaada-loup-online-lobby$suffix');
      await show(revealState());
      await shot('qaada-loup-online-reveal$suffix');
      await show(nightState());
      await shot('qaada-loup-online-night$suffix');
      await show(voteState());
      await shot('qaada-loup-online-vote$suffix');
      await show(resultState());
      await shot('qaada-loup-online-result$suffix');
    }
  });
}
