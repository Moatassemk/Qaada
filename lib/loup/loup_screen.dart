import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/game_results.dart';
import '../games/game_ui.dart';
import '../online/loup_online_screen.dart';
import '../theme.dart';
import '../utils/animations.dart';
import '../utils/feedback.dart';
import '../widgets/fun_motion.dart';
import '../widgets/game_rules_help.dart';
import '../widgets/share_result_button.dart';
import 'loup_engine.dart';
import 'loup_narrator.dart';
import 'loup_widgets.dart';

/// «ذيب في الحومة» — one-phone Loup Garou for Qaada.
///
/// A single stateful flow: intro → roles → setup → pass-the-phone reveal →
/// night (narrator-led, no haptics) → morning → discussion → vote → victory.
/// All rules live in [LoupGame] (loup_engine.dart); this file is UI only.
class LoupGarouScreen extends StatefulWidget {
  const LoupGarouScreen({super.key, this.seed});

  /// للاختبارات برك: بذرة ثابتة باش التوزيع يعاود نفسو.
  final int? seed;

  @override
  State<LoupGarouScreen> createState() => _LoupGarouScreenState();
}

enum _Phase {
  intro,
  roles,
  setup,
  pass,
  reveal,
  center,
  night,
  morning,
  hunter,
  discussion,
  vote,
  elimReveal,
  victory,
}

enum _WolvesTarget { victim, secondVictim, curiousSuspect }

enum _WitchMode { heal, kill, pass }

const List<String> _defaultNames = [
  'سامي',
  'نجلاء',
  'كريم',
  'أميرة',
  'وليد',
  'رحمة',
  'مروان',
  'ياسمين',
  'حاتم',
  'سيرين',
  'أنيس',
  'مريم',
  'زياد',
  'هالة',
  'بلال',
  'دنيا',
  'رامي',
  'إيمان',
  'آدم',
  'سارة',
  'يوسف',
  'ليلى',
  'فارس',
  'نور',
];

class _LoupGarouScreenState extends State<LoupGarouScreen> {
  _Phase _phase = _Phase.intro;
  final LoupNarrator _narrator = LoupNarrator();

  /// صوت الراوي: نفس المقطع للحي والميت، وما يتقالش في وضع الراوي البشري.
  void _speak(String clipId) {
    if (_settings.sound && !_settings.humanNarrator) _narrator.play(clipId);
  }

  // ── Setup state ──────────────────────────────────────────────────
  int _playerCount = 8;
  final List<TextEditingController> _nameControllers = [
    for (final name in _defaultNames) TextEditingController(text: name),
  ];
  LoupComposition _composition = suggestedComposition(8);
  LoupSettings _settings = const LoupSettings();
  bool _prefsLoaded = false;

  /// حالة لعبة واقفة انحفظت (لعبة + مرحلة + اختيارات). تظهر كارت
  /// «كمّل اللعبة» في الشاشة الأولى.
  Map<String, dynamic>? _savedGame;
  bool get _hasSavedGame => _savedGame != null && _game != null;

  // ── Roles browser ────────────────────────────────────────────────
  final PageController _rolesController = PageController();
  int _rolesPage = 0;

  // ── Game state ───────────────────────────────────────────────────
  LoupGame? _game;
  int _passIndex = 0;
  WinKind? _win;

  // Night
  List<NightStep> _steps = const [];
  int _stepIndex = 0;
  int _currentNight = 1;
  Timer? _fakeTimer;
  String? _nightError;
  bool _narratorPanelOpen = true;
  final Set<int> _sel = {}; // generic picks (cupid: 2, others: 1)
  int? _secondVictimId;
  int? _curiousSuspectId;
  _WolvesTarget _wolvesTarget = _WolvesTarget.victim;
  _WitchMode _witchMode = _WitchMode.pass;
  int? _witchHealId;
  int? _witchKillId;
  int? _thiefIndex;
  bool _thiefKeep = false;
  LoupRole? _seerResult;

  // Morning / hunter / elimination
  _Phase _hunterReturn = _Phase.morning;
  int? _hunterTargetId;
  int? _eliminatedId;
  String? _voteMessage;

  // Discussion
  Timer? _discussionTimer;
  int _discussionRemaining = 0;
  int _discussionTotal = 1;

  // Vote
  Map<int, int> _voteCounts = {};
  List<int>? _voteCandidates; // null = every alive player
  bool _isRevote = false;

  @override
  void initState() {
    super.initState();
    unawaited(_loadPrefs());
  }

  @override
  void dispose() {
    _fakeTimer?.cancel();
    _discussionTimer?.cancel();
    _rolesController.dispose();
    _narrator.dispose();
    for (final controller in _nameControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  // ── Persistence (composition + names + settings) ─────────────────
  /// Each section recovers independently: one corrupt/legacy value
  /// (wrong type, broken JSON, unknown role) falls back to its default
  /// without losing the rest or crashing — TypeError/ArgumentError from
  /// casts are Errors, not Exceptions, so catch Object throughout.
  Future<void> _loadPrefs() async {
    SharedPreferences? prefs;
    try {
      prefs = await SharedPreferences.getInstance();
    } on Object {
      _prefsLoaded = true;
      return;
    }
    T? read<T>(T? Function() getter) {
      try {
        return getter();
      } on Object {
        return null;
      }
    }

    final count = read(() => prefs!.getInt('loup_player_count'));
    final namesJson = read(() => prefs!.getString('loup_names'));
    final compositionJson = read(() => prefs!.getString('loup_composition'));
    final settingsJson = read(() => prefs!.getString('loup_settings'));
    final savedJson = read(() => prefs!.getString('loup_saved_game'));
    if (!mounted) return;
    setState(() {
      if (count != null && count >= 6 && count <= 24) {
        _playerCount = count;
      }
      if (namesJson != null) {
        try {
          final decoded = jsonDecode(namesJson);
          if (decoded is List) {
            for (var i = 0;
                i < decoded.length && i < _nameControllers.length;
                i++) {
              final name = decoded[i];
              if (name is String && name.trim().isNotEmpty) {
                _nameControllers[i].text = name;
              }
            }
          }
        } on Object {
          // أسماء خاسرة: نخلّيو الخانات فارغين.
        }
      }
      var compositionLoaded = false;
      if (compositionJson != null) {
        try {
          final decoded = jsonDecode(compositionJson);
          if (decoded is Map) {
            _composition = LoupComposition.fromJson(
              decoded.cast<String, dynamic>(),
            );
            compositionLoaded = true;
          }
        } on Object {
          // تركيبة خاسرة: نرجعو للاقتراح التلقائي تحت.
        }
      }
      if (!compositionLoaded) {
        _composition = suggestedComposition(_playerCount);
      }
      if (settingsJson != null) {
        try {
          final decoded = jsonDecode(settingsJson);
          if (decoded is Map) {
            bool flag(String key, bool fallback) =>
                decoded[key] is bool ? decoded[key] as bool : fallback;
            final seconds = decoded['discussionSeconds'];
            _settings = LoupSettings(
              humanNarrator: flag('humanNarrator', false),
              discussionSeconds:
                  seconds is num ? seconds.toInt().clamp(30, 600) : 180,
              revealOnDeath: flag('revealOnDeath', true),
              sound: flag('sound', true),
              firstNightNoKill: flag('firstNightNoKill', false),
              hiddenComposition: flag('hiddenComposition', false),
            );
          }
        } on Object {
          // إعدادات خاسرة: الافتراضي يخدم.
        }
      }
      if (savedJson != null) {
        try {
          final decoded = jsonDecode(savedJson);
          if (decoded is Map) {
            final map = Map<String, dynamic>.from(decoded);
            final rawGame = map['game'];
            final phaseName = '${map['phase']}';
            if (rawGame is Map &&
                phaseName.isNotEmpty &&
                phaseName != _Phase.victory.name &&
                phaseName != _Phase.setup.name &&
                phaseName != _Phase.intro.name &&
                phaseName != _Phase.roles.name) {
              _game = LoupGame.fromJson(
                Map<String, dynamic>.from(rawGame),
              );
              _savedGame = map;
            }
          }
        } on Object {
          // لعبة محفوظة خاسرة: نبداو من الأول بلا ما نطيّحو التطبيق.
          _game = null;
          _savedGame = null;
        }
      }
      _prefsLoaded = true;
    });
  }

  Future<void> _savePrefs() async {
    if (!_prefsLoaded) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('loup_player_count', _playerCount);
      await prefs.setString(
        'loup_names',
        jsonEncode([
          for (var i = 0; i < _playerCount; i++) _nameControllers[i].text,
        ]),
      );
      await prefs.setString(
        'loup_composition',
        jsonEncode(_composition.toJson()),
      );
      await prefs.setString(
        'loup_settings',
        jsonEncode({
          'humanNarrator': _settings.humanNarrator,
          'discussionSeconds': _settings.discussionSeconds,
          'revealOnDeath': _settings.revealOnDeath,
          'sound': _settings.sound,
          'firstNightNoKill': _settings.firstNightNoKill,
          'hiddenComposition': _settings.hiddenComposition,
        }),
      );
    } on Object {
      // Saving setup is best-effort; never block the game on it.
    }
  }

  void _persist() => unawaited(_savePrefs());

  bool get _gameInProgress =>
      _game != null &&
      _phase != _Phase.victory &&
      _phase != _Phase.intro &&
      _phase != _Phase.roles &&
      _phase != _Phase.setup;

  /// يحفظ اللعبة الجارية كاملة (المحرّك + المرحلة + الاختيارات) باش
  /// «كمّل اللعبة» يرجّعها من نفس البلاصة.
  Future<void> _saveGameState() async {
    if (!_prefsLoaded) return;
    final game = _game;
    Map<String, dynamic>? payload;
    if (game != null && _gameInProgress) {
      payload = {
        'game': game.toJson(),
        'phase': _phase.name,
        'passIndex': _passIndex,
        'stepIndex': _stepIndex,
        'currentNight': _currentNight,
        'sel': _sel.toList(),
        'secondVictimId': _secondVictimId,
        'curiousSuspectId': _curiousSuspectId,
        'wolvesTarget': _wolvesTarget.name,
        'witchMode': _witchMode.name,
        'witchHealId': _witchHealId,
        'witchKillId': _witchKillId,
        'thiefIndex': _thiefIndex,
        'thiefKeep': _thiefKeep,
        'seerResult': _seerResult?.name,
        'hunterReturn': _hunterReturn.name,
        'hunterTargetId': _hunterTargetId,
        'eliminatedId': _eliminatedId,
        'voteMessage': _voteMessage,
        'discussionRemaining': _discussionRemaining,
        'discussionTotal': _discussionTotal,
        'voteCounts': {
          for (final e in _voteCounts.entries) '${e.key}': e.value,
        },
        'voteCandidates': _voteCandidates,
        'isRevote': _isRevote,
      };
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      if (payload == null) {
        await prefs.remove('loup_saved_game');
      } else {
        await prefs.setString('loup_saved_game', jsonEncode(payload));
      }
    } on Object {
      // الحفظ باش نكمّلو اللعبة: ما يوقفش اللعب كان فشل.
    }
  }

  void _checkpointGame() => unawaited(_saveGameState());

  _Phase? _phaseByName(String name) {
    for (final p in _Phase.values) {
      if (p.name == name) return p;
    }
    return null;
  }

  void _resumeSavedGame() {
    final saved = _savedGame;
    final game = _game;
    if (saved == null || game == null) return;
    final phase = _phaseByName('${saved['phase']}');
    if (phase == null || phase == _Phase.victory) {
      setState(() {
        _savedGame = null;
        _game = null;
      });
      _checkpointGame();
      return;
    }
    int? intOf(Object? raw) => raw is num ? raw.toInt() : null;
    T? enumByName<T extends Enum>(List<T> values, Object? raw) {
      for (final v in values) {
        if (v.name == '$raw') return v;
      }
      return null;
    }

    final rawSel = saved['sel'];
    LoupRole? seerResult;
    final restoredNightSteps = game.nightSteps();
    final savedStep = intOf(saved['stepIndex']) ?? 0;
    final restoredStepIndex = restoredNightSteps.isEmpty
        ? 0
        : savedStep.clamp(0, restoredNightSteps.length - 1).toInt();
    final counts = <int, int>{};
    final rawCounts = saved['voteCounts'];
    if (rawCounts is Map) {
      for (final entry in rawCounts.entries) {
        final key = int.tryParse('${entry.key}');
        final value = entry.value;
        if (key != null && value is num) counts[key] = value.toInt();
      }
    }
    List<int>? candidates;
    final rawCandidates = saved['voteCandidates'];
    if (rawCandidates is List) {
      candidates = [
        for (final raw in rawCandidates)
          if (raw is num) raw.toInt(),
      ];
    }
    final savedDiscussion = intOf(saved['discussionRemaining']);
    final savedTotal = intOf(saved['discussionTotal']);

    setState(() {
      _settings = game.settings;
      _savedGame = null;
      _phase = phase;
      _passIndex = (intOf(saved['passIndex']) ?? 0)
          .clamp(0, game.players.length - 1)
          .toInt();
      _currentNight = game.night;
      _win = null;
      _steps = restoredNightSteps;
      _stepIndex = restoredStepIndex;
      _nightError = null;
      _sel
        ..clear()
        ..addAll([
          if (rawSel is List)
            for (final raw in rawSel)
              if (raw is num) raw.toInt(),
        ]);
      _secondVictimId = intOf(saved['secondVictimId']);
      _curiousSuspectId = intOf(saved['curiousSuspectId']);
      _wolvesTarget = enumByName(_WolvesTarget.values, saved['wolvesTarget']) ??
          _WolvesTarget.victim;
      _witchMode =
          enumByName(_WitchMode.values, saved['witchMode']) ?? _WitchMode.pass;
      _witchHealId = intOf(saved['witchHealId']);
      _witchKillId = intOf(saved['witchKillId']);
      _thiefIndex = intOf(saved['thiefIndex']);
      _thiefKeep = saved['thiefKeep'] == true;
      seerResult = enumByName(LoupRole.values, saved['seerResult']);
      _seerResult = seerResult;
      _hunterReturn =
          enumByName(_Phase.values, saved['hunterReturn']) ?? _Phase.morning;
      _hunterTargetId = intOf(saved['hunterTargetId']);
      _eliminatedId = intOf(saved['eliminatedId']);
      _voteMessage = saved['voteMessage'] is String
          ? saved['voteMessage'] as String
          : null;
      _discussionTotal = savedTotal != null && savedTotal > 0
          ? savedTotal
          : _settings.discussionSeconds;
      _discussionRemaining = savedDiscussion ?? _discussionTotal;
      _voteCounts = phase == _Phase.vote ? counts : <int, int>{};
      _voteCandidates = phase == _Phase.vote ? candidates : null;
      _isRevote = phase == _Phase.vote && saved['isRevote'] == true;
      if (_phase == _Phase.vote) {
        for (final p in game.alivePlayers) {
          if (_voteCandidates == null || _voteCandidates!.contains(p.id)) {
            _voteCounts.putIfAbsent(p.id, () => 0);
          }
        }
      }
    });
    _checkpointGame();
    if (_phase == _Phase.night) {
      if (_steps.isEmpty) {
        _finishNight();
      } else {
        _scheduleFakeStep();
      }
    } else if (_phase == _Phase.discussion) {
      _startDiscussionKeepRemaining();
    }
  }

  // ── Helpers ──────────────────────────────────────────────────────
  bool get _isNightPhase =>
      _phase == _Phase.intro ||
      _phase == _Phase.roles ||
      _phase == _Phase.pass ||
      _phase == _Phase.reveal ||
      _phase == _Phase.center ||
      _phase == _Phase.night ||
      _phase == _Phase.victory;

  void _go(_Phase phase) => setState(() => _phase = phase);

  String _stepLabel(NightStepKind kind) => switch (kind) {
        NightStepKind.thief => LoupRole.thief.title,
        NightStepKind.cupid => LoupRole.cupid.title,
        NightStepKind.loversMeet => 'العشّاق',
        NightStepKind.guard => LoupRole.guard.title,
        NightStepKind.wolves => 'الذياب',
        NightStepKind.curious => LoupRole.curious.title,
        NightStepKind.loneWolf => LoupRole.loneWolf.title,
        NightStepKind.seer => LoupRole.seer.title,
        NightStepKind.witch => LoupRole.witch.title,
      };

  String _causeText(String cause) {
    final known = switch (cause) {
      'wolves' || 'wolf' || 'bigWolf' => 'أكلوه الذياب',
      'witch' => 'قتلتو الحكيمة بدواء الموت',
      'hunter' => 'مات بآخر طلقة متاع الصيّاد',
      'lover' || 'grief' || 'lovers' => 'مات من الحزن على حبيبو',
      'vote' || 'voted' || 'elimination' => 'خرّجتو الحومة بالتصويت',
      'sheep' => 'خرج الكبش بسبب تعادل الأصوات',
      'loneWolf' => 'قتلو الذيب الوحداني',
      'curious' => 'تشدّت الفضولية وهي تتجسّس',
      _ => null,
    };
    if (known != null) return known;
    // Engine may already hand us a Tunisian sentence.
    if (RegExp(r'[\u0600-\u06FF]').hasMatch(cause)) return cause;
    return 'مات في الليل';
  }

  @override
  Widget build(BuildContext context) {
    final night = _isNightPhase;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: LoupBackground(
          night: night,
          child: SafeArea(
            child: QaadaPhaseSwitcher(
              child: KeyedSubtree(
                key: ValueKey(_phase),
                child: switch (_phase) {
                  _Phase.intro => _buildIntro(),
                  _Phase.roles => _buildRoles(),
                  _Phase.setup => _buildSetup(),
                  _Phase.pass => _buildPass(),
                  _Phase.reveal => _buildReveal(),
                  _Phase.center => _buildCenter(),
                  _Phase.night => _buildNight(),
                  _Phase.morning => _buildMorning(),
                  _Phase.hunter => _buildHunter(),
                  _Phase.discussion => _buildDiscussion(),
                  _Phase.vote => _buildVote(),
                  _Phase.elimReveal => _buildElimReveal(),
                  _Phase.victory => _buildVictory(),
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _topBar({
    required String title,
    required bool night,
    VoidCallback? onBack,
    Widget? trailing,
  }) {
    final fg = night ? LoupPalette.cream : AppColors.primary;
    return Row(
      children: [
        if (onBack != null)
          IconButton(
            tooltip: 'رجوع',
            onPressed: onBack,
            icon: const Icon(
              Icons.arrow_forward_rounded,
              textDirection: TextDirection.ltr,
            ),
            color: fg,
            style: IconButton.styleFrom(
              side: BorderSide(color: fg.withValues(alpha: 0.4)),
              shape: const CircleBorder(),
            ),
          ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontFamily: AppType.displayFamily,
              fontSize: 32,
              height: 1.3,
              color: night ? AppColors.accentGold : AppColors.primary,
            ),
          ),
        ),
        if (trailing != null) trailing,
        const SizedBox(width: 4),
        GameRulesHelpButton(
          title: 'ذيب في الحومة',
          color: night ? AppColors.accentGold : AppColors.primary,
        ),
      ],
    );
  }

  String _winLabel(WinKind? win) => switch (win) {
        WinKind.village => 'الحومة',
        WinKind.wolves => 'الذياب',
        WinKind.lovers => 'العشّاق',
        WinKind.loneWolf => 'الذيب الوحداني',
        null => 'الحومة',
      };

  void _recordVictory(WinKind win) {
    final game = _game;
    if (game == null) return;
    final label = _winLabel(win);
    final alive = game.players.where((p) => p.alive).length;
    unawaited(
      recordGameResult(
        game: 'ذيب في الحومة',
        teams: [label],
        scores: [alive],
        winner: label,
        detail: '${game.players.length} لاعبين · ${game.night} ليالي',
      ),
    );
  }

  // ── 1. Intro ─────────────────────────────────────────────────────
  Widget _buildIntro() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                tooltip: 'رجوع',
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(
                  Icons.arrow_forward_rounded,
                  textDirection: TextDirection.ltr,
                ),
                color: LoupPalette.cream,
                style: IconButton.styleFrom(
                  side: BorderSide(
                    color: LoupPalette.cream.withValues(alpha: 0.4),
                  ),
                  shape: const CircleBorder(),
                ),
              ),
            ],
          ),
          const LoupMoonWolfArt(height: 300),
          const SizedBox(height: 18),
          const Text(
            'ذيب في الحومة',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: AppType.displayFamily,
              fontSize: 56,
              height: 1.3,
              color: LoupPalette.cream,
            ),
          ),
          const Text(
            'ليلة في الحومة… وواحد فينا ذيب',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: AppType.bodyFamily,
              fontSize: 18,
              fontWeight: FontWeight.w700,
              height: 1.45,
              color: LoupPalette.creamMuted,
            ),
          ),
          const SizedBox(height: 20),
          const Row(
            children: [
              Expanded(
                child: _IntroCard(
                  icon: Icons.nightlight_round,
                  title: 'الليل',
                  text: 'الذياب ياكلو واحد من الحومة',
                ),
              ),
              SizedBox(width: 10),
              Expanded(
                child: _IntroCard(
                  icon: Icons.wb_sunny_rounded,
                  title: 'النهار',
                  text: 'نتناقشو ونتّهمو بعضنا',
                ),
              ),
              SizedBox(width: 10),
              Expanded(
                child: _IntroCard(
                  icon: Icons.how_to_vote_rounded,
                  title: 'التصويت',
                  text: 'واحد يخرج من الحومة',
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              LoupChipLabel(label: '6–24 لاعب'),
              LoupChipLabel(label: '20–40 دقيقة'),
              LoupChipLabel(label: 'تليفون واحد'),
            ],
          ),
          const SizedBox(height: 20),
          if (_hasSavedGame) ...[
            LoupSectionCard(
              night: true,
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
                    children: [
                      const Icon(Icons.pause_circle_filled_rounded,
                          size: 36, color: AppColors.accentGold),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'عندك لعبة واقفة',
                              style: TextStyle(
                                fontFamily: AppType.displayFamily,
                                fontSize: 26,
                                height: 1.35,
                                color: AppColors.accentGold,
                              ),
                            ),
                            Text(
                              'الليلة ${_game!.night} • '
                              '${_game!.alivePlayers.length} أحياء • '
                              '${_game!.players.length} لاعبين',
                              style: const TextStyle(
                                fontFamily: AppType.bodyFamily,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: LoupPalette.creamMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  LoupCta(
                    label: 'كمّل اللعبة',
                    icon: Icons.play_arrow_rounded,
                    haptic: true,
                    onPressed: _resumeSavedGame,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          LoupCta(
            label: 'ابدا اللعبة',
            icon: Icons.arrow_back_rounded,
            haptic: true,
            onPressed: () => _go(_Phase.setup),
          ),
          const SizedBox(height: 12),
          LoupGhostButton(
            label: 'العبو أونلاين — كل واحد في تليفونه',
            icon: Icons.wifi_rounded,
            onPressed: () => Navigator.of(context).push(
              QaadaPageRoute<void>(
                builder: (_) => const LoupOnlineScreen(),
              ),
            ),
          ),
          const SizedBox(height: 12),
          LoupGhostButton(
            label: 'شوف الأدوار الـ14',
            onPressed: () => _go(_Phase.roles),
          ),
        ],
      ),
    );
  }

  // ── 2. Roles browser ─────────────────────────────────────────────
  Widget _buildRoles() {
    final roles = LoupRole.values;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          child: _topBar(
            title: 'الأدوار الـ14',
            night: true,
            onBack: () => _go(_Phase.intro),
          ),
        ),
        Expanded(
          child: PageView.builder(
            controller: _rolesController,
            itemCount: roles.length,
            onPageChanged: (page) => setState(() => _rolesPage = page),
            itemBuilder: (context, index) {
              return SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(28, 16, 28, 8),
                child: LoupRoleCard(role: roles[index]),
              );
            },
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < roles.length; i++)
              AnimatedContainer(
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 200),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: i == _rolesPage ? 22 : 8,
                height: 8,
                decoration: BoxDecoration(
                  color: i == _rolesPage
                      ? AppColors.accentGold
                      : LoupPalette.nightLine,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: LoupCta(
            label: 'فهمت، نكملو',
            icon: Icons.arrow_back_rounded,
            haptic: true,
            onPressed: () => _go(_Phase.setup),
          ),
        ),
      ],
    );
  }

  // ── 3. Setup ─────────────────────────────────────────────────────
  Widget _buildSetup() {
    final validation = validateComposition(_playerCount, _composition);
    final neighbors = _composition.neighborsFor(_playerCount);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          child: _topBar(
            title: 'جهّز الحومة',
            night: false,
            onBack: () => _go(_Phase.intro),
            trailing: LoupChipLabel(
              label: '$_playerCount لاعب',
              background: AppColors.primary,
              foreground: Colors.white,
            ),
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
            children: [
              LoupSectionCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _SectionTitle('عدد اللاعبين'),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: AlignmentDirectional.centerStart,
                            child: const Text(
                              'من 6 حتى 24 لاعب',
                              style: TextStyle(
                                fontFamily: AppType.bodyFamily,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: AppColors.onSurfaceMuted,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        LoupStepper(
                          value: _playerCount,
                          onMinus: _playerCount > 6
                              ? () => setState(() {
                                    _playerCount--;
                                    _persist();
                                  })
                              : null,
                          onPlus: _playerCount < 24
                              ? () => setState(() {
                                    _playerCount++;
                                    _persist();
                                  })
                              : null,
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    const _SectionTitle('الأسماء'),
                    const SizedBox(height: 10),
                    for (var i = 0; i < _playerCount; i++) ...[
                      Row(
                        children: [
                          LoupAvatar(
                            name: _nameControllers[i].text.isEmpty
                                ? _defaultNames[i]
                                : _nameControllers[i].text,
                            seed: i,
                            size: 42,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: _nameControllers[i],
                              onChanged: (_) {
                                setState(() {});
                                _persist();
                              },
                              textInputAction: TextInputAction.next,
                              style: const TextStyle(
                                fontFamily: AppType.bodyFamily,
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: AppColors.onSurface,
                              ),
                              decoration: InputDecoration(
                                hintText: _defaultNames[i],
                                filled: true,
                                fillColor: AppColors.surfaceSunken
                                    .withValues(alpha: 0.55),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 10,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  borderSide: BorderSide.none,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (i < _playerCount - 1) const SizedBox(height: 8),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),
              LoupSectionCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(child: _SectionTitle('الأدوار الـ14')),
                        TextButton.icon(
                          onPressed: () => setState(() {
                            _composition = suggestedComposition(_playerCount);
                            _persist();
                          }),
                          icon:
                              const Icon(Icons.auto_awesome_rounded, size: 18),
                          label: const Text('اقتراح تلقائي'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    for (final role in LoupRole.values)
                      _roleSetupRow(role, neighbors),
                    const Divider(height: 24),
                    _switchRow(
                      title: 'التركيبة مخبية',
                      subtitle: _settings.hiddenComposition
                          ? 'الأدوار الكل تتنادى بالليل، حتى اللي ما همش في اللعبة'
                          : 'التركيبة معلنة: الكل يعرف الأدوار الموجودة',
                      value: _settings.hiddenComposition,
                      onChanged: (value) => setState(() {
                        _settings =
                            _settings.copyWith(hiddenComposition: value);
                        _persist();
                      }),
                    ),
                  ],
                ),
              ),
              if (validation.errors.isNotEmpty ||
                  validation.warnings.isNotEmpty) ...[
                const SizedBox(height: 14),
                LoupSectionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final error in validation.errors)
                        _validationLine(
                          icon: Icons.error_rounded,
                          color: AppColors.danger,
                          text: error,
                        ),
                      for (final warning in validation.warnings)
                        _validationLine(
                          icon: Icons.warning_amber_rounded,
                          color: AppColors.goldDeep,
                          text: warning,
                        ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 14),
              LoupSectionCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _SectionTitle('إعدادات اللعبة'),
                    const SizedBox(height: 12),
                    const _FieldLabel('شكون يقدّم؟'),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: _choiceChip(
                            label: 'التطبيق يقدّم',
                            icon: Icons.phone_iphone_rounded,
                            selected: !_settings.humanNarrator,
                            onTap: () => setState(() {
                              _settings =
                                  _settings.copyWith(humanNarrator: false);
                              _persist();
                            }),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _choiceChip(
                            label: 'شخص يقدّم',
                            icon: Icons.record_voice_over_rounded,
                            selected: _settings.humanNarrator,
                            onTap: () => setState(() {
                              _settings =
                                  _settings.copyWith(humanNarrator: true);
                              _persist();
                            }),
                          ),
                        ),
                      ],
                    ),
                    if (_settings.humanNarrator)
                      const Padding(
                        padding: EdgeInsets.only(top: 8),
                        child: Text(
                          'المقدّم ما يلعبش: يقرا النص من الشاشة ويشوف الأدوار الكل.',
                          style: TextStyle(
                            fontFamily: AppType.bodyFamily,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.onSurfaceMuted,
                          ),
                        ),
                      ),
                    const SizedBox(height: 16),
                    const _FieldLabel('وقت النقاش'),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        for (final minutes in const [2, 3, 4, 5]) ...[
                          Expanded(
                            child: _choiceChip(
                              label: '$minutes دقائق',
                              selected:
                                  _settings.discussionSeconds == minutes * 60,
                              onTap: () => setState(() {
                                _settings = _settings.copyWith(
                                  discussionSeconds: minutes * 60,
                                );
                                _persist();
                              }),
                            ),
                          ),
                          if (minutes < 5) const SizedBox(width: 8),
                        ],
                      ],
                    ),
                    const Divider(height: 28),
                    _switchRow(
                      title: 'كشف الدور عند الموت',
                      subtitle: 'كي يموت لاعب، دورو يتكشف للكل',
                      value: _settings.revealOnDeath,
                      onChanged: (value) => setState(() {
                        _settings = _settings.copyWith(revealOnDeath: value);
                        _persist();
                      }),
                    ),
                    _switchRow(
                      title: 'الصوت',
                      subtitle: 'صوت المقدّم والمؤثرات',
                      value: _settings.sound,
                      onChanged: (value) => setState(() {
                        _settings = _settings.copyWith(sound: value);
                        _persist();
                      }),
                    ),
                    _switchRow(
                      title: 'ليلة أولى بلا قتل',
                      subtitle: 'الذياب يتعرفو على بعضهم برك في الليلة الأولى',
                      value: _settings.firstNightNoKill,
                      onChanged: (value) => setState(() {
                        _settings = _settings.copyWith(firstNightNoKill: value);
                        _persist();
                      }),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            children: [
              Text(
                _settings.hiddenComposition
                    ? '$_playerCount لاعب • التركيبة مخبية'
                    : '$_playerCount لاعب • ${_composition.wolves} ذيب'
                        '${_composition.specials.isEmpty ? '' : ' • ${_composition.specials.length} دور خاص'}'
                        ' • $neighbors جار',
                style: const TextStyle(
                  fontFamily: AppType.bodyFamily,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.onSurfaceMuted,
                ),
              ),
              const SizedBox(height: 10),
              LoupCta(
                label: 'وزّع الأدوار',
                icon: Icons.arrow_back_rounded,
                color: AppColors.primary,
                foreground: Colors.white,
                haptic: true,
                onPressed:
                    validation.errors.isEmpty ? _startDistribution : null,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _roleSetupRow(LoupRole role, int neighbors) {
    final teamColor = loupTeamColor(role.team);
    Widget trailing;
    if (role == LoupRole.neighbor) {
      trailing = LoupChipLabel(
        label: neighbors < 0 ? '$neighbors' : '× $neighbors',
        background: neighbors < 0 ? AppColors.danger : AppColors.surfaceSunken,
        foreground: neighbors < 0 ? Colors.white : AppColors.onSurface,
      );
    } else if (role == LoupRole.wolf) {
      trailing = LoupStepper(
        value: _composition.wolves,
        onMinus: _composition.wolves > 0
            ? () => setState(() {
                  _composition = _composition.copyWith(
                    wolves: _composition.wolves - 1,
                  );
                  _persist();
                })
            : null,
        onPlus: _composition.wolves < 6
            ? () => setState(() {
                  _composition = _composition.copyWith(
                    wolves: _composition.wolves + 1,
                  );
                  _persist();
                })
            : null,
      );
    } else {
      final active = _composition.specials.contains(role);
      trailing = Switch(
        value: active,
        activeTrackColor: AppColors.primary,
        onChanged: (value) => setState(() {
          final specials = {..._composition.specials};
          if (value) {
            specials.add(role);
          } else {
            specials.remove(role);
          }
          _composition = _composition.copyWith(specials: specials);
          _persist();
        }),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: teamColor.withValues(alpha: 0.14),
            ),
            child: Icon(loupRoleIcon(role), color: teamColor, size: 24),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        role.title,
                        softWrap: true,
                        style: const TextStyle(
                          fontFamily: AppType.bodyFamily,
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                          height: 1.4,
                          color: AppColors.onSurface,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    LoupRoleInfoButton(role: role),
                  ],
                ),
                Row(
                  children: [
                    LoupChipLabel(
                      label: role.teamTitle,
                      background: teamColor.withValues(alpha: 0.14),
                      foreground: teamColor,
                      dense: true,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        role == LoupRole.neighbor
                            ? 'يتكمّلو وحدهم حسب عدد اللاعبين'
                            : role.tagline,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: AppType.bodyFamily,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          height: 1.4,
                          color: AppColors.onSurfaceMuted,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          trailing,
        ],
      ),
    );
  }

  Widget _switchRow({
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontFamily: AppType.bodyFamily,
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    height: 1.4,
                    color: AppColors.onSurface,
                  ),
                ),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontFamily: AppType.bodyFamily,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    height: 1.4,
                    color: AppColors.onSurfaceMuted,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            activeTrackColor: AppColors.primary,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }

  Widget _choiceChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
    IconData? icon,
  }) {
    return QaadaPressable(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            height: 52,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? AppColors.primary : AppColors.surfaceSunken,
              borderRadius: BorderRadius.circular(18),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icon != null) ...[
                  Icon(
                    icon,
                    size: 20,
                    color: selected ? Colors.white : AppColors.onSurface,
                  ),
                  const SizedBox(width: 6),
                ],
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: AppType.bodyFamily,
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      height: 1.35,
                      color: selected ? Colors.white : AppColors.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _validationLine({
    required IconData icon,
    required Color color,
    required String text,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontFamily: AppType.bodyFamily,
                fontSize: 15,
                fontWeight: FontWeight.w800,
                height: 1.45,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _startDistribution() {
    final seen = <String, int>{};
    final names = <String>[];
    for (var i = 0; i < _playerCount; i++) {
      var name = _nameControllers[i].text.trim();
      if (name.isEmpty) name = _defaultNames[i];
      final count = (seen[name] ?? 0) + 1;
      seen[name] = count;
      if (count > 1) name = '$name $count';
      names.add(name);
    }
    _prefsLoaded = true;
    _persist();
    final seed =
        widget.seed ?? (DateTime.now().microsecondsSinceEpoch & 0x7FFFFFFF);
    setState(() {
      _game = LoupGame.start(
        names: names,
        composition: _composition,
        settings: _settings,
        seed: seed,
      );
      _savedGame = null;
      _passIndex = 0;
      _win = null;
      _phase = _Phase.pass;
    });
    _checkpointGame();
  }

  // ── 4. Pass the phone / reveal / center ──────────────────────────
  Widget _buildPass() {
    final player = _game!.players[_passIndex];
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      child: Column(
        children: [
          _topBar(
            title: 'توزيع الأدوار',
            night: true,
            trailing: LoupChipLabel(
              label: '${_passIndex + 1} / ${_game!.players.length}',
            ),
          ),
          const Spacer(),
          LoupAvatar(name: player.name, seed: player.id, size: 128),
          const SizedBox(height: 24),
          Text(
            'مرّر التليفون لـ ${player.name}',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: AppType.displayFamily,
              fontSize: 42,
              height: 1.35,
              color: LoupPalette.cream,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'الباقي يغمّضو عينيهم… الدور سرّي!',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: AppType.bodyFamily,
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: LoupPalette.creamMuted,
            ),
          ),
          const Spacer(),
          LoupCta(
            label: 'أنا ${player.name}، شوف دوري',
            icon: Icons.visibility_rounded,
            haptic: true,
            onPressed: () => _go(_Phase.reveal),
          ),
        ],
      ),
    );
  }

  Widget _buildReveal() {
    final game = _game!;
    final player = game.players[_passIndex];
    final isLast = _passIndex >= game.players.length - 1;
    final isLoneWolf = player.role == LoupRole.loneWolf;
    final wolfMates = game.players
        .where((p) =>
            p.alive && p.role.isWolfTeam && (isLoneWolf || p.id != player.id))
        .toList();
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      child: Column(
        children: [
          _topBar(title: 'دورك يا ${player.name}', night: true),
          const SizedBox(height: 8),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Column(
                children: [
                  LoupRoleCard(role: player.role),
                  if (player.role.team == LoupTeam.wolves || isLoneWolf) ...[
                    const SizedBox(height: 14),
                    LoupSectionCard(
                      night: true,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isLoneWolf
                                ? 'الذياب اللي تعرفهم:'
                                : 'الذياب اللي معاك:',
                            style: const TextStyle(
                              fontFamily: AppType.bodyFamily,
                              fontSize: 15,
                              fontWeight: FontWeight.w900,
                              color: AppColors.accentGold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          if (wolfMates.isEmpty)
                            const Text(
                              'ما فماش ذياب آخرين أحياء توّا.',
                              style: TextStyle(
                                fontFamily: AppType.bodyFamily,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: LoupPalette.creamMuted,
                              ),
                            )
                          else
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                for (final wolf in wolfMates)
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      LoupAvatar(
                                        name: wolf.name,
                                        seed: wolf.id,
                                        size: 30,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        '${wolf.name} (${wolf.role.title})',
                                        style: const TextStyle(
                                          fontFamily: AppType.bodyFamily,
                                          fontSize: 14,
                                          fontWeight: FontWeight.w800,
                                          color: LoupPalette.cream,
                                        ),
                                      ),
                                    ],
                                  ),
                              ],
                            ),
                          const SizedBox(height: 8),
                          const Text(
                            'ما تقول لحد!',
                            style: TextStyle(
                              fontFamily: AppType.bodyFamily,
                              fontSize: 14,
                              fontWeight: FontWeight.w900,
                              color: AppColors.accentGold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          LoupCta(
            label: 'فهمت، خبّي الكارت',
            icon: Icons.visibility_off_rounded,
            haptic: true,
            onPressed: () {
              setState(() {
                if (isLast) {
                  _phase = _Phase.center;
                } else {
                  _passIndex++;
                  _phase = _Phase.pass;
                }
              });
              _checkpointGame();
            },
          ),
        ],
      ),
    );
  }

  Widget _buildCenter() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      child: Column(
        children: [
          _topBar(title: 'الليلة الأولى', night: true),
          const Spacer(),
          const LoupMoonWolfArt(height: 260),
          const SizedBox(height: 22),
          const Text(
            'حطو التليفون في الوسط',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: AppType.displayFamily,
              fontSize: 42,
              height: 1.35,
              color: LoupPalette.cream,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'اقعدو في دايرة، الكل يغمّض عينيه ويحط راسو على ذراعو.\n'
            'دقّو بأصابعكم خفيف على الطاولة باش تغطّيو الحركة.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: AppType.bodyFamily,
              fontSize: 16,
              fontWeight: FontWeight.w700,
              height: 1.55,
              color: LoupPalette.creamMuted,
            ),
          ),
          const Spacer(),
          LoupCta(
            label: 'ابدا الليلة الأولى',
            icon: Icons.nightlight_round,
            onPressed: _startNight,
          ),
        ],
      ),
    );
  }

  // ── 5. Night ─────────────────────────────────────────────────────
  void _startNight() {
    final game = _game!;
    _fakeTimer?.cancel();
    setState(() {
      _currentNight = game.night;
      _steps = game.nightSteps();
      _stepIndex = 0;
      _phase = _Phase.night;
      _resetStepSelection();
    });
    _speak('night_start');
    if (_settings.firstNightNoKill && _currentNight == 1) {
      _speak('first_night_no_kill');
    }
    if (_steps.isEmpty) {
      _finishNight();
    } else {
      _speak(loupWakeClip(_steps.first.kind));
      _scheduleFakeStep();
      _checkpointGame();
    }
  }

  void _resetStepSelection() {
    _sel.clear();
    _secondVictimId = null;
    _curiousSuspectId = null;
    _wolvesTarget = _WolvesTarget.victim;
    _witchMode = _WitchMode.pass;
    _witchHealId = null;
    _witchKillId = null;
    _thiefIndex = null;
    _thiefKeep = false;
    _seerResult = null;
    _nightError = null;
  }

  NightStep get _step => _steps[_stepIndex];

  void _scheduleFakeStep() {
    _fakeTimer?.cancel();
    if (_phase != _Phase.night || _stepIndex >= _steps.length) return;
    final step = _step;
    // Human narrator advances fake steps by tap; the app narrator waits
    // the full fake duration so silence never reveals who died.
    if (!step.isFake || _settings.humanNarrator) return;
    final seconds = step.fakeWaitSeconds.clamp(1, 20);
    _fakeTimer = Timer(Duration(seconds: seconds), () {
      if (mounted && _phase == _Phase.night) _advanceStep();
    });
  }

  void _advanceStep() {
    _fakeTimer?.cancel();
    _speak(loupSleepClip(_step.kind));
    if (_stepIndex >= _steps.length - 1) {
      _finishNight();
      return;
    }
    setState(() {
      _stepIndex++;
      _resetStepSelection();
    });
    _speak(loupWakeClip(_step.kind));
    _scheduleFakeStep();
    _checkpointGame();
  }

  void _finishNight() {
    _fakeTimer?.cancel();
    final game = _game!;
    game.resolveNight(); // also advances game.night for the next night
    _speak('night_end');
    _speak(loupDeathClip(game.phaseDeaths.length));
    if (game.pendingHunters.isNotEmpty) _speak('hunter_shot');
    playHaptic(HapticFeedback.mediumImpact);
    setState(() => _phase = _Phase.morning);
    _checkpointGame();
  }

  bool get _stepSelectionValid {
    final game = _game!;
    final step = _step;
    if (step.isFake) return true;
    return switch (step.kind) {
      NightStepKind.thief => _thiefKeep || _thiefIndex != null,
      NightStepKind.cupid => _sel.length == 2,
      NightStepKind.loversMeet => true,
      NightStepKind.guard => _sel.length == 1,
      NightStepKind.wolves => _wolvesSelectionValid(game),
      NightStepKind.curious => true,
      NightStepKind.loneWolf => true, // passing is allowed
      NightStepKind.seer => _seerResult != null || _sel.length == 1,
      NightStepKind.witch => switch (_witchMode) {
          _WitchMode.pass => true,
          _WitchMode.heal => _witchHealId != null,
          _WitchMode.kill => _witchKillId != null,
        },
    };
  }

  bool _wolvesSelectionValid(LoupGame game) {
    final noKillTonight = _settings.firstNightNoKill && _currentNight == 1;
    if (noKillTonight) return true;
    if (_sel.isEmpty) return false;
    if (_secondVictimId != null && _secondVictimId == _sel.first) {
      return false;
    }
    if (_secondVictimId != null &&
        (!game.bigWolfSecondVictimActive ||
            !game.playerById(_secondVictimId!).alive)) {
      return false;
    }
    return true;
  }

  void _confirmNightStep() {
    final game = _game!;
    final step = _step;
    if (step.isFake) {
      _advanceStep();
      return;
    }
    if (!_stepSelectionValid) {
      setState(() => _nightError = 'اختار قبل ما تكمّل.');
      return;
    }
    try {
      switch (step.kind) {
        case NightStepKind.thief:
          game.applyThief(_thiefKeep ? null : _thiefIndex);
        case NightStepKind.cupid:
          final picks = _sel.toList();
          game.applyCupid(picks[0], picks[1]);
        case NightStepKind.loversMeet:
          break;
        case NightStepKind.guard:
          game.applyGuard(_sel.first);
        case NightStepKind.wolves:
          final noKillTonight =
              _settings.firstNightNoKill && _currentNight == 1;
          final second = !noKillTonight && game.bigWolfSecondVictimActive
              ? _secondVictimId
              : null;
          game.applyWolves(
            victimId: noKillTonight || _sel.isEmpty ? null : _sel.first,
            secondVictimId: second,
            curiousSuspectId: _curiousSuspectId,
          );
        case NightStepKind.curious:
          break;
        case NightStepKind.loneWolf:
          game.applyLoneWolf(_sel.isEmpty ? null : _sel.first);
        case NightStepKind.seer:
          if (_seerResult == null) {
            final role = game.applySeer(_sel.first);
            setState(() {
              _seerResult = role;
              _nightError = null;
            });
            _checkpointGame();
            return; // stay on the reveal until the seer confirms
          }
        case NightStepKind.witch:
          game.applyWitch(
            healId: _witchMode == _WitchMode.heal ? _witchHealId : null,
            killId: _witchMode == _WitchMode.kill ? _witchKillId : null,
          );
      }
    } on StateError catch (error) {
      setState(() => _nightError = error.message);
      return;
    } on Exception {
      setState(() => _nightError = 'الاختيار هذا ما يمشيش، جرّب واحد آخر.');
      return;
    }
    // الحرامي ينجّم ياخذ دور عندو خطوة بعدو في نفس الليلة: نعاودو
    // نبنيو الخطوات باش الدور الجديد ياخذ دوره الليلة.
    if (step.kind == NightStepKind.thief) {
      final rebuilt = game.nightSteps();
      if (rebuilt.isNotEmpty && rebuilt.first.kind == NightStepKind.thief) {
        _steps = rebuilt;
      }
    }
    _advanceStep();
  }

  Widget _buildNight() {
    final step = _step;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          child: _topBar(
            title: 'الليلة $_currentNight',
            night: true,
            trailing: LoupChipLabel(
              label: 'مرحلة ${_stepIndex + 1} / ${_steps.length}',
            ),
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
            children: [
              if (_settings.humanNarrator) ...[
                _narratorPanel(),
                const SizedBox(height: 12),
              ],
              LoupNarratorCard(text: step.narratorText),
              const SizedBox(height: 12),
              _stepProgress(),
              const SizedBox(height: 16),
              if (step.isFake) _fakeStepBody(step) else _realStepBody(step),
              if (_nightError != null) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.danger.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.danger),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.error_rounded, color: Color(0xFFFF9D8A)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _nightError!,
                          style: const TextStyle(
                            fontFamily: AppType.bodyFamily,
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            height: 1.45,
                            color: LoupPalette.cream,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        if (!step.isFake || _settings.humanNarrator)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: LoupCta(
              label: _confirmLabel(step),
              icon: Icons.bedtime_rounded,
              // No haptics at night: a buzz on the table gives the role away.
              onPressed: _stepSelectionValid ? _confirmNightStep : null,
            ),
          ),
      ],
    );
  }

  String _confirmLabel(NightStep step) {
    if (step.isFake) return 'المقدّم: كمّل';
    return switch (step.kind) {
      NightStepKind.seer => _seerResult == null ? 'شوف دورو' : 'فهمت، نرقد',
      NightStepKind.loversMeet => 'تعرّفنا، نرقدو',
      NightStepKind.loneWolf => _sel.isEmpty ? 'نمرّر ونرقد' : 'أكّد ونرقد',
      NightStepKind.witch => switch (_witchMode) {
          _WitchMode.heal => 'انقذ ونرقد',
          _WitchMode.kill => 'اقتل ونرقد',
          _WitchMode.pass => 'نمرّر ونرقد',
        },
      _ => 'أكّد ونرقد',
    };
  }

  Widget _stepProgress() {
    final hidden = _settings.hiddenComposition;
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (var i = 0; i < _steps.length; i++)
          LoupChipLabel(
            label: hidden ? 'مرحلة ${i + 1}' : _stepLabel(_steps[i].kind),
            icon: i < _stepIndex
                ? Icons.check_rounded
                : (i == _stepIndex
                    ? Icons.nightlight_round
                    : Icons.schedule_rounded),
            background:
                i == _stepIndex ? AppColors.accentGold : LoupPalette.nightCard,
            foreground: i == _stepIndex
                ? AppColors.onAccentGold
                : (i < _stepIndex ? LoupPalette.creamMuted : LoupPalette.cream),
          ),
      ],
    );
  }

  Widget _fakeStepBody(NightStep step) {
    final seconds = step.fakeWaitSeconds.clamp(1, 20);
    return LoupSectionCard(
      night: true,
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          const Icon(
            Icons.bedtime_rounded,
            size: 52,
            color: AppColors.accentGold,
          ),
          const SizedBox(height: 12),
          Text(
            _settings.humanNarrator
                ? 'استنى شوية… وبعدها كمّل للمرحلة اللي بعدها.'
                : 'استنى شوية… الليل مازال ماشي.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: AppType.bodyFamily,
              fontSize: 17,
              fontWeight: FontWeight.w800,
              height: 1.5,
              color: LoupPalette.cream,
            ),
          ),
          if (!_settings.humanNarrator) ...[
            const SizedBox(height: 16),
            TweenAnimationBuilder<double>(
              key: ValueKey('fake-$_currentNight-$_stepIndex'),
              tween: Tween(begin: 0, end: 1),
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : Duration(seconds: seconds),
              builder: (context, value, _) => ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: value,
                  minHeight: 8,
                  backgroundColor: LoupPalette.nightLine,
                  color: AppColors.accentGold,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// Human-narrator overlay: next line, who wakes, every role, advance.
  Widget _narratorPanel() {
    final game = _game!;
    final nextText = _stepIndex + 1 < _steps.length
        ? _steps[_stepIndex + 1].narratorText
        : 'الليل عدّى. تفيّقو يا أهل الحومة.';
    return LoupSectionCard(
      night: true,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.record_voice_over_rounded,
                  size: 20, color: AppColors.accentGold),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'لوحة المقدّم (سرّية)',
                  style: TextStyle(
                    fontFamily: AppType.bodyFamily,
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: AppColors.accentGold,
                  ),
                ),
              ),
              IconButton(
                tooltip: _narratorPanelOpen
                    ? 'سكّر لوحة المقدّم'
                    : 'حلّ لوحة المقدّم',
                onPressed: () => setState(
                  () => _narratorPanelOpen = !_narratorPanelOpen,
                ),
                icon: Icon(
                  _narratorPanelOpen
                      ? Icons.expand_less_rounded
                      : Icons.expand_more_rounded,
                  color: LoupPalette.cream,
                ),
              ),
            ],
          ),
          if (_narratorPanelOpen) ...[
            Text(
              'اللي يتفيّق توّا: ${_stepLabel(_step.kind)}'
              '${_step.isFake ? ' (مرحلة وهمية — استنى وكمّل)' : ''}',
              style: const TextStyle(
                fontFamily: AppType.bodyFamily,
                fontSize: 15,
                fontWeight: FontWeight.w800,
                height: 1.45,
                color: LoupPalette.cream,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'النص الجاي: «$nextText»',
              style: const TextStyle(
                fontFamily: AppType.bodyFamily,
                fontSize: 14,
                fontWeight: FontWeight.w600,
                height: 1.5,
                color: LoupPalette.creamMuted,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'الأدوار الكل:',
              style: TextStyle(
                fontFamily: AppType.bodyFamily,
                fontSize: 13,
                fontWeight: FontWeight.w900,
                color: LoupPalette.creamMuted,
              ),
            ),
            const SizedBox(height: 6),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 150),
              child: SingleChildScrollView(
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final player in game.players)
                      LoupChipLabel(
                        label:
                            '${player.name}: ${player.role.title}${player.alive ? '' : ' (خرج)'}',
                        background: player.alive
                            ? LoupPalette.nightCardDeep
                            : LoupPalette.nightLine.withValues(alpha: 0.4),
                        foreground: player.alive
                            ? LoupPalette.cream
                            : LoupPalette.creamMuted,
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            LoupGhostButton(
              label: 'المقدّم: المرحلة اللي بعدها',
              icon: Icons.skip_next_rounded,
              onPressed: _stepSelectionValid ? _confirmNightStep : null,
            ),
          ],
        ],
      ),
    );
  }

  Widget _nightHint(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        text,
        style: const TextStyle(
          fontFamily: AppType.bodyFamily,
          fontSize: 16,
          fontWeight: FontWeight.w800,
          height: 1.5,
          color: LoupPalette.cream,
        ),
      ),
    );
  }

  Widget _pickGrid(
    List<LoupPlayer> candidates, {
    required bool Function(int id) isSelected,
    required void Function(int id) onPick,
    String? Function(LoupPlayer player)? subtitle,
  }) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 2.35,
      children: [
        for (final player in candidates)
          LoupPickTile(
            name: player.name,
            seed: player.id,
            selected: isSelected(player.id),
            subtitle: subtitle?.call(player),
            onTap: () => setState(() {
              onPick(player.id);
              _nightError = null;
            }),
          ),
      ],
    );
  }

  Widget _stepBrief(LoupRole role) {
    final tint = loupTeamColor(role.team);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: LoupPalette.nightCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: tint.withValues(alpha: 0.45)),
      ),
      child: Row(
        children: [
          Icon(loupRoleIcon(role), size: 18, color: AppColors.accentGold),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              'دورك: ${role.title}',
              style: const TextStyle(
                fontFamily: AppType.bodyFamily,
                fontSize: 14,
                fontWeight: FontWeight.w900,
                color: LoupPalette.cream,
              ),
            ),
          ),
          LoupRoleInfoButton(role: role),
        ],
      ),
    );
  }

  Widget _realStepBody(NightStep step) {
    final game = _game!;
    final alive = game.alivePlayers;
    final body = switch (step.kind) {
      NightStepKind.thief => _thiefBody(game),
      NightStepKind.cupid => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _nightHint('اختار اثنين يولّيو عشّاق (${_sel.length}/2):'),
            _pickGrid(
              alive,
              isSelected: _sel.contains,
              onPick: (id) {
                if (_sel.contains(id)) {
                  _sel.remove(id);
                } else if (_sel.length < 2) {
                  _sel.add(id);
                }
              },
            ),
          ],
        ),
      NightStepKind.loversMeet => _loversBody(game),
      NightStepKind.guard => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _nightHint(
              'اختار لاعب تحميه من الذياب الليلة. '
              'ما تنجّمش تحمي نفس الواحد ليلتين ورا بعضهم.',
            ),
            _pickGrid(
              alive,
              isSelected: _sel.contains,
              onPick: (id) => _sel
                ..clear()
                ..add(id),
            ),
          ],
        ),
      NightStepKind.wolves => _wolvesBody(game),
      NightStepKind.curious => _curiousBody(game),
      NightStepKind.loneWolf => _loneWolfBody(game),
      NightStepKind.seer => _seerBody(game),
      NightStepKind.witch => _witchBody(game),
    };
    final role = switch (step.kind) {
      NightStepKind.thief => LoupRole.thief,
      NightStepKind.cupid => LoupRole.cupid,
      NightStepKind.loversMeet => null,
      NightStepKind.guard => LoupRole.guard,
      NightStepKind.wolves => LoupRole.wolf,
      NightStepKind.curious => LoupRole.curious,
      NightStepKind.loneWolf => LoupRole.loneWolf,
      NightStepKind.seer => LoupRole.seer,
      NightStepKind.witch => LoupRole.witch,
    };
    if (role == null) return body;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _stepBrief(role),
        const SizedBox(height: 12),
        body,
      ],
    );
  }

  Widget _thiefBody(LoupGame game) {
    final extras = game.extraCards;
    final forcedWolf = extras.isNotEmpty &&
        extras.every((role) => role.team == LoupTeam.wolves);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _nightHint(
          forcedWolf
              ? 'الكارتين الزايدين ذياب! لازم تاخذ واحد منهم.'
              : 'هاذم الكارتين الزايدين: بدّل دورك بواحد منهم، ولا كمّل حرامي.',
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < extras.length; i++) ...[
              Expanded(
                child: QaadaPressable(
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => setState(() {
                        _thiefIndex = i;
                        _thiefKeep = false;
                        _nightError = null;
                      }),
                      borderRadius: BorderRadius.circular(28),
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(28),
                          border: Border.all(
                            color: _thiefIndex == i && !_thiefKeep
                                ? AppColors.accentGold
                                : Colors.transparent,
                            width: 3,
                          ),
                        ),
                        child: LoupRoleCard(role: extras[i], compact: true),
                      ),
                    ),
                  ),
                ),
              ),
              if (i < extras.length - 1) const SizedBox(width: 10),
            ],
          ],
        ),
        const SizedBox(height: 14),
        LoupPickTile(
          name: 'نكمّل بدوري (الحرامي)',
          seed: 7,
          selected: _thiefKeep,
          enabled: !forcedWolf,
          subtitle: forcedWolf ? 'ما تنجّمش: لازم تاخذ ذيب' : null,
          onTap: forcedWolf
              ? null
              : () => setState(() {
                    _thiefKeep = true;
                    _thiefIndex = null;
                    _nightError = null;
                  }),
        ),
      ],
    );
  }

  Widget _loversBody(LoupGame game) {
    final lovers = game.players.where((p) => p.loverId != null).toList();
    return LoupSectionCard(
      night: true,
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          const Icon(Icons.favorite_rounded,
              size: 48, color: Color(0xFFFF7A93)),
          const SizedBox(height: 12),
          const Text(
            'العشّاق يتفيّقو ويتعرفو على بعضهم',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: AppType.bodyFamily,
              fontSize: 18,
              fontWeight: FontWeight.w900,
              height: 1.5,
              color: LoupPalette.cream,
            ),
          ),
          const SizedBox(height: 16),
          if (lovers.length >= 2)
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _loverChip(lovers[0]),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 10),
                  child: Icon(Icons.favorite_rounded, color: Color(0xFFFF7A93)),
                ),
                _loverChip(lovers[1]),
              ],
            )
          else
            const Text(
              'مرّر التليفون للعشّاق في السرّ باش يتعرفو على بعضهم.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: AppType.bodyFamily,
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: LoupPalette.creamMuted,
              ),
            ),
          const SizedBox(height: 14),
          const Text(
            'كان مات واحد منكم، الثاني يموت من الحزن. '
            'كان بقيتو وحدكم أحياء، تربحو مع بعضكم.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: AppType.bodyFamily,
              fontSize: 14,
              fontWeight: FontWeight.w600,
              height: 1.5,
              color: LoupPalette.creamMuted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _loverChip(LoupPlayer player) {
    return Column(
      children: [
        LoupAvatar(name: player.name, seed: player.id, size: 64),
        const SizedBox(height: 6),
        Text(
          player.name,
          style: const TextStyle(
            fontFamily: AppType.bodyFamily,
            fontSize: 17,
            fontWeight: FontWeight.w900,
            color: LoupPalette.cream,
          ),
        ),
      ],
    );
  }

  Widget _wolvesBody(LoupGame game) {
    final pack = game.wolfTeamAlive();
    final packIds = pack.map((p) => p.id).toSet();
    final candidates =
        game.alivePlayers.where((p) => !packIds.contains(p.id)).toList();
    final noKillTonight = _settings.firstNightNoKill && _currentNight == 1;
    final showSecond = game.bigWolfSecondVictimActive && !noKillTonight;
    final showSuspect =
        game.roleAlive(LoupRole.curious) && !game.curiousSuspectUsed;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _nightHint(
          noKillTonight
              ? 'الليلة الأولى بلا قتل: تعرّفو على بعضكم برك.'
              : 'اختارو ضحية بصمت…',
        ),
        LoupSectionCard(
          night: true,
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'الذياب معاك:',
                style: TextStyle(
                  fontFamily: AppType.bodyFamily,
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                  color: LoupPalette.creamMuted,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final wolf in pack)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        LoupAvatar(name: wolf.name, seed: wolf.id, size: 34),
                        const SizedBox(width: 6),
                        Text(
                          '${wolf.name} (${wolf.role.title})',
                          style: const TextStyle(
                            fontFamily: AppType.bodyFamily,
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: LoupPalette.cream,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ],
          ),
        ),
        if (noKillTonight) ...[
          // الليلة الأولى بلا قتل: الضحية مخبية، أما تخمين الفضولية يبقى مسموح.
          if (showSuspect) ...[
            const SizedBox(height: 14),
            const Text(
              'تشكّو في شكون اللي هي الفضولية؟ (اختياري، مرة وحدة في اللعبة)',
              style: TextStyle(
                fontFamily: AppType.bodyFamily,
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: LoupPalette.cream,
              ),
            ),
            const SizedBox(height: 10),
            _pickGrid(
              candidates,
              isSelected: (id) => _curiousSuspectId == id,
              onPick: (id) =>
                  _curiousSuspectId = _curiousSuspectId == id ? null : id,
            ),
          ],
        ] else ...[
          const SizedBox(height: 14),
          if (showSecond || showSuspect)
            Row(
              children: [
                Expanded(
                  child: _nightChoiceChip(
                    label: 'الضحية',
                    selected: _wolvesTarget == _WolvesTarget.victim,
                    onTap: () =>
                        setState(() => _wolvesTarget = _WolvesTarget.victim),
                  ),
                ),
                if (showSecond) ...[
                  const SizedBox(width: 8),
                  Expanded(
                    child: _nightChoiceChip(
                      label: 'ضحية ثانية',
                      selected: _wolvesTarget == _WolvesTarget.secondVictim,
                      onTap: () => setState(
                        () => _wolvesTarget = _WolvesTarget.secondVictim,
                      ),
                    ),
                  ),
                ],
                if (showSuspect) ...[
                  const SizedBox(width: 8),
                  Expanded(
                    child: _nightChoiceChip(
                      label: 'شكّ في الفضولية',
                      selected: _wolvesTarget == _WolvesTarget.curiousSuspect,
                      onTap: () => setState(
                        () => _wolvesTarget = _WolvesTarget.curiousSuspect,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          const SizedBox(height: 12),
          Text(
            switch (_wolvesTarget) {
              _WolvesTarget.victim => 'شكون الضحية الليلة؟',
              _WolvesTarget.secondVictim =>
                'كبير الذياب ياكل ضحية ثانية: شكون؟',
              _WolvesTarget.curiousSuspect =>
                'تشكّو في شكون اللي هي الفضولية؟ (مرة وحدة في اللعبة، اختياري)',
            },
            style: const TextStyle(
              fontFamily: AppType.bodyFamily,
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: LoupPalette.cream,
            ),
          ),
          const SizedBox(height: 10),
          _pickGrid(
            candidates,
            isSelected: (id) => switch (_wolvesTarget) {
              _WolvesTarget.victim => _sel.contains(id),
              _WolvesTarget.secondVictim => _secondVictimId == id,
              _WolvesTarget.curiousSuspect => _curiousSuspectId == id,
            },
            onPick: (id) {
              switch (_wolvesTarget) {
                case _WolvesTarget.victim:
                  _sel
                    ..clear()
                    ..add(id);
                  if (_secondVictimId == id) _secondVictimId = null;
                case _WolvesTarget.secondVictim:
                  _secondVictimId = _secondVictimId == id ? null : id;
                  if (_sel.contains(id)) _sel.clear();
                case _WolvesTarget.curiousSuspect:
                  _curiousSuspectId = _curiousSuspectId == id ? null : id;
              }
            },
          ),
        ],
      ],
    );
  }

  Widget _curiousBody(LoupGame game) {
    final wolves = game.wolfTeamAlive();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _nightHint(
          wolves.isEmpty
              ? 'ما فماش الذياب أحياء توّا.'
              : 'هاذم الذياب اللي أحياء توّا (الذيب وكبير الذياب برك). '
                  'ما تشوفش شكون الضحية اللي اختاروها، وما تقول لحد:',
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final wolf in wolves)
              LoupChipLabel(
                label: '${wolf.name} (${wolf.role.title})',
                icon: Icons.visibility_rounded,
                background: LoupPalette.nightCard,
                foreground: LoupPalette.cream,
              ),
          ],
        ),
      ],
    );
  }

  Widget _loneWolfBody(LoupGame game) {
    final candidates =
        game.wolfTeamAlive().where((p) => p.role != LoupRole.loneWolf).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _nightHint(
          'من الليلة الثانية عندك محاولة وحدة في اللعبة: تنجّم تقتل ذيب '
          '(ولا كبير الذياب) من فريق الذياب، ولا تمرّر. '
          'كان الغفير حمى الهدف، المحاولة تتحرق. '
          'تربح كان بقيت وحدك حيّ في الحومة.',
        ),
        _pickGrid(
          candidates,
          isSelected: _sel.contains,
          subtitle: (player) => player.role.title,
          onPick: (id) {
            if (_sel.contains(id)) {
              _sel.clear();
            } else {
              _sel
                ..clear()
                ..add(id);
            }
          },
        ),
      ],
    );
  }

  Widget _seerBody(LoupGame game) {
    if (_seerResult != null && _sel.isNotEmpty) {
      final target = game.playerById(_sel.first);
      return Column(
        children: [
          Text(
            'دور ${target.name} الحقيقي هو:',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: AppType.bodyFamily,
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: LoupPalette.cream,
            ),
          ),
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: LoupRoleCard(role: _seerResult!, compact: true),
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _nightHint('اختار لاعب باش تعرف دورو الحقيقي:'),
        _pickGrid(
          game.alivePlayers,
          isSelected: _sel.contains,
          onPick: (id) => _sel
            ..clear()
            ..add(id),
        ),
      ],
    );
  }

  Widget _witchBody(LoupGame game) {
    final victims = [
      for (final id in game.witchVictimIds) game.playerById(id),
    ];
    final witch =
        game.players.where((p) => p.role == LoupRole.witch).firstOrNull;
    final poisonTargets = game.alivePlayers
        .where((p) => p.id != witch?.id && !game.witchVictimIds.contains(p.id))
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _nightHint(
          victims.isEmpty
              ? 'الذياب ما اختارو حتى ضحية الليلة.'
              : 'الذياب اختارو: ${victims.map((p) => p.name).join(' و')}. '
                  'تنقذ، تقتل، ولا تمرّر؟',
        ),
        Row(
          children: [
            Expanded(
              child: _nightChoiceChip(
                label: game.healPotionLeft ? 'انقذ' : 'دواء الشفاء وفى',
                selected: _witchMode == _WitchMode.heal,
                onTap: game.healPotionLeft && victims.isNotEmpty
                    ? () => setState(() {
                          _witchMode = _WitchMode.heal;
                          _witchHealId ??= victims.first.id;
                        })
                    : null,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _nightChoiceChip(
                label: game.killPotionLeft ? 'اقتل' : 'دواء الموت وفى',
                selected: _witchMode == _WitchMode.kill,
                onTap: game.killPotionLeft
                    ? () => setState(() => _witchMode = _WitchMode.kill)
                    : null,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _nightChoiceChip(
                label: 'مرّر',
                selected: _witchMode == _WitchMode.pass,
                onTap: () => setState(() => _witchMode = _WitchMode.pass),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (_witchMode == _WitchMode.heal) ...[
          _nightHint('شكون تنقذ بدواء الشفاء؟ (مرة وحدة في اللعبة)'),
          _pickGrid(
            victims,
            isSelected: (id) => _witchHealId == id,
            onPick: (id) => _witchHealId = id,
          ),
        ] else if (_witchMode == _WitchMode.kill) ...[
          _nightHint('شكون تقتل بدواء الموت؟ (مرة وحدة في اللعبة)'),
          _pickGrid(
            poisonTargets,
            isSelected: (id) => _witchKillId == id,
            onPick: (id) => _witchKillId = id,
          ),
        ] else
          const Text(
            'تحتفظ بالدواءين لليلة أخرى.',
            style: TextStyle(
              fontFamily: AppType.bodyFamily,
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: LoupPalette.creamMuted,
            ),
          ),
      ],
    );
  }

  Widget _nightChoiceChip({
    required String label,
    required bool selected,
    required VoidCallback? onTap,
  }) {
    return QaadaPressable(
      enabled: onTap != null,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            height: 52,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? AppColors.accentGold : LoupPalette.nightCard,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: selected ? AppColors.accentGold : LoupPalette.nightLine,
              ),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: AppType.bodyFamily,
                fontSize: 15,
                fontWeight: FontWeight.w900,
                height: 1.35,
                color: onTap == null
                    ? LoupPalette.creamMuted.withValues(alpha: 0.5)
                    : (selected ? AppColors.onAccentGold : LoupPalette.cream),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ── 6. Morning + hunter chain ────────────────────────────────────
  Widget _buildMorning() {
    final game = _game!;
    final deaths = game.phaseDeaths;
    final pendingHunters = game.pendingHunters;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          child: _topBar(
            title: 'النهار $_currentNight',
            night: false,
            trailing: LoupChipLabel(
              label: '${game.alivePlayers.length} أحياء',
              background: AppColors.primary,
              foreground: Colors.white,
            ),
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
            children: [
              const LoupSunriseArt(height: 180),
              const SizedBox(height: 16),
              const Text(
                'الصباح طلع… تفيّقو يا أهل الحومة!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: AppType.displayFamily,
                  fontSize: 36,
                  height: 1.35,
                  color: AppColors.onSurface,
                ),
              ),
              const SizedBox(height: 16),
              if (deaths.isEmpty)
                LoupSectionCard(
                  padding: const EdgeInsets.all(20),
                  child: const Column(
                    children: [
                      Icon(Icons.wb_sunny_rounded,
                          size: 48, color: AppColors.accentGold),
                      SizedBox(height: 10),
                      Text(
                        'الليلة ما مات حد!',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: AppType.bodyFamily,
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          color: AppColors.onSurface,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'الحومة نجت الليلة… أما الذياب مازالو بيناتنا.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: AppType.bodyFamily,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.onSurfaceMuted,
                        ),
                      ),
                    ],
                  ),
                )
              else
                LoupSectionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _SectionTitle('اللي ماتو الليلة'),
                      const SizedBox(height: 10),
                      for (final death in deaths)
                        _deathRow(game.playerById(death.playerId), death),
                    ],
                  ),
                ),
              if (pendingHunters.isNotEmpty) ...[
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.danger.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: AppColors.danger.withValues(alpha: 0.5),
                    ),
                  ),
                  child: Text(
                    'الصيّاد ${game.playerById(pendingHunters.first).name} '
                    'مات… وعندو آخر طلقة!',
                    style: const TextStyle(
                      fontFamily: AppType.bodyFamily,
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      height: 1.5,
                      color: AppColors.dangerDeep,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: pendingHunters.isNotEmpty
              ? LoupCta(
                  label: 'آخر طلقة متاع الصيّاد',
                  icon: Icons.gps_fixed_rounded,
                  color: AppColors.danger,
                  foreground: Colors.white,
                  haptic: true,
                  onPressed: () => setState(() {
                    _hunterReturn = _Phase.morning;
                    _hunterTargetId = null;
                    _phase = _Phase.hunter;
                  }),
                )
              : LoupCta(
                  label: 'نبداو النقاش',
                  icon: Icons.forum_rounded,
                  color: AppColors.primary,
                  foreground: Colors.white,
                  haptic: true,
                  onPressed: _afterDeathChain,
                ),
        ),
      ],
    );
  }

  Widget _deathRow(LoupPlayer player, DeathRecord death) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          LoupAvatar(
              name: player.name, seed: player.id, size: 46, dimmed: true),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  player.name,
                  style: const TextStyle(
                    fontFamily: AppType.bodyFamily,
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    height: 1.4,
                    color: AppColors.onSurface,
                  ),
                ),
                Text(
                  _causeText(death.cause),
                  style: const TextStyle(
                    fontFamily: AppType.bodyFamily,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    height: 1.4,
                    color: AppColors.onSurfaceMuted,
                  ),
                ),
              ],
            ),
          ),
          if (_settings.revealOnDeath)
            LoupChipLabel(
              label: player.role.title,
              background:
                  loupTeamColor(player.role.team).withValues(alpha: 0.14),
              foreground: loupTeamColor(player.role.team),
            ),
        ],
      ),
    );
  }

  void _finishHunter({int? targetId}) {
    final game = _game!;
    if (targetId == null) {
      game.hunterPass();
    } else {
      game.hunterShoot(targetId);
    }
    playHaptic(HapticFeedback.heavyImpact);
    setState(() {
      _hunterTargetId = null;
      // Another hunter may be queued by the chain
      // (lover grief / second hunter); stay here for them.
      if (game.pendingHunters.isEmpty) {
        _phase = _hunterReturn;
      }
    });
    _checkpointGame();
  }

  Widget _buildHunter() {
    final game = _game!;
    final hunter = game.playerById(game.pendingHunters.first);
    final candidates =
        game.alivePlayers.where((p) => p.id != hunter.id).toList();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          child: _topBar(title: 'آخر طلقة', night: false),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
            children: [
              Center(
                child: LoupAvatar(
                  name: hunter.name,
                  seed: hunter.id,
                  size: 96,
                  dimmed: true,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                '${hunter.name} الصيّاد مات…',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: AppType.displayFamily,
                  fontSize: 38,
                  height: 1.35,
                  color: AppColors.dangerDeep,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'قبل ما يخرج من الحومة، يضرب آخر طلقة ويختار شكون يموت معاه.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: AppType.bodyFamily,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  height: 1.5,
                  color: AppColors.onSurfaceMuted,
                ),
              ),
              const SizedBox(height: 18),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 2.35,
                children: [
                  for (final player in candidates)
                    LoupPickTile(
                      name: player.name,
                      seed: player.id,
                      night: false,
                      selected: _hunterTargetId == player.id,
                      onTap: () => setState(() => _hunterTargetId = player.id),
                    ),
                ],
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              LoupCta(
                label: _hunterTargetId == null
                    ? 'اختار الهدف'
                    : 'اطلق على ${game.playerById(_hunterTargetId!).name}',
                icon: Icons.gps_fixed_rounded,
                color: AppColors.danger,
                foreground: Colors.white,
                haptic: true,
                onPressed: _hunterTargetId == null
                    ? null
                    : () => _finishHunter(targetId: _hunterTargetId),
              ),
              const SizedBox(height: 10),
              LoupGhostButton(
                label: 'مرّر بلا طلقة',
                icon: Icons.block_rounded,
                night: false,
                onPressed: () => _finishHunter(),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// After a death chain (morning): victory, or discussion.
  void _afterDeathChain() {
    final win = _game!.checkWin();
    if (win != null) {
      _speak(loupWinClip(win));
      setState(() {
        _win = win;
        _phase = _Phase.victory;
      });
      _checkpointGame();
      _recordVictory(win);
    } else {
      _startDiscussion();
    }
  }

  // ── 7. Discussion ────────────────────────────────────────────────
  void _startDiscussion() {
    _speak('discussion');
    _discussionTimer?.cancel();
    setState(() {
      _discussionTotal = _settings.discussionSeconds;
      _discussionRemaining = _settings.discussionSeconds;
      _phase = _Phase.discussion;
    });
    _checkpointGame();
    _discussionTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted || _phase != _Phase.discussion) {
        timer.cancel();
        return;
      }
      setState(() {
        if (_discussionRemaining > 0) _discussionRemaining--;
        if (_discussionRemaining == 0) {
          timer.cancel();
          playHaptic(HapticFeedback.heavyImpact);
        }
      });
    });
  }

  String get _discussionClock {
    final minutes = _discussionRemaining ~/ 60;
    final seconds = _discussionRemaining % 60;
    return '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }

  Widget _buildDiscussion() {
    final game = _game!;
    final timeUp = _discussionRemaining == 0;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          child: _topBar(
            title: 'النقاش',
            night: false,
            trailing: LoupChipLabel(
              label:
                  'النهار $_currentNight • ${game.alivePlayers.length} أحياء',
              background: AppColors.primary,
              foreground: Colors.white,
            ),
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
            children: [
              LoupSectionCard(
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
                child: Column(
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.schedule_rounded,
                            color: AppColors.onSurfaceMuted),
                        const SizedBox(width: 6),
                        const Text(
                          'الوقت',
                          style: TextStyle(
                            fontFamily: AppType.bodyFamily,
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: AppColors.onSurfaceMuted,
                          ),
                        ),
                        const Spacer(),
                        OutlinedButton(
                          onPressed: () => setState(() {
                            _discussionRemaining += 30;
                            _discussionTotal += 30;
                            if (timeUp) _startDiscussionKeepRemaining();
                          }),
                          child: const Text('+30 ثانية'),
                        ),
                      ],
                    ),
                    Text(
                      timeUp ? 'وقت خلص!' : _discussionClock,
                      style: TextStyle(
                        fontFamily: AppType.bodyFamily,
                        fontSize: 72,
                        fontWeight: FontWeight.w900,
                        height: 1.25,
                        color: timeUp ? AppColors.danger : AppColors.onSurface,
                      ),
                    ),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: _discussionTotal == 0
                            ? 0
                            : _discussionRemaining / _discussionTotal,
                        minHeight: 9,
                        backgroundColor: AppColors.surfaceSunken,
                        color: timeUp ? AppColors.danger : AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 2.35,
                children: [
                  for (final player in game.players)
                    LoupPickTile(
                      name: player.name,
                      seed: player.id,
                      night: false,
                      selected: false,
                      dimmed: !player.alive,
                      subtitle: player.alive ? null : 'مات',
                      onTap: null,
                    ),
                ],
              ),
              const SizedBox(height: 14),
              const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.forum_rounded,
                      size: 18, color: AppColors.onSurfaceMuted),
                  SizedBox(width: 6),
                  Text(
                    'اتّهمو، دافعو، وراقبو اللي يتخبّى.',
                    style: TextStyle(
                      fontFamily: AppType.bodyFamily,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.onSurfaceMuted,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: LoupCta(
            label: 'نبداو التصويت',
            icon: Icons.how_to_vote_rounded,
            color: AppColors.primary,
            foreground: Colors.white,
            haptic: true,
            onPressed: _startVote,
          ),
        ),
      ],
    );
  }

  void _startDiscussionKeepRemaining() {
    // +30 after time-up restarts the countdown from the new remainder.
    _discussionTimer?.cancel();
    _discussionTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted || _phase != _Phase.discussion) {
        timer.cancel();
        return;
      }
      setState(() {
        if (_discussionRemaining > 0) _discussionRemaining--;
        if (_discussionRemaining == 0) {
          timer.cancel();
          playHaptic(HapticFeedback.heavyImpact);
        }
      });
    });
  }

  // ── 8. Voting ────────────────────────────────────────────────────
  void _startVote() {
    _speak('voting');
    _discussionTimer?.cancel();
    setState(() {
      _voteCandidates = null;
      _isRevote = false;
      _voteCounts = {for (final p in _game!.alivePlayers) p.id: 0};
      _phase = _Phase.vote;
    });
    _checkpointGame();
  }

  List<LoupPlayer> get _votePlayers {
    final game = _game!;
    final candidates = _voteCandidates;
    if (candidates == null) return game.alivePlayers;
    return [
      for (final id in candidates)
        if (game.playerById(id).alive) game.playerById(id),
    ];
  }

  int get _maxVotes => _voteCounts.values.fold(0, (a, b) => a > b ? a : b);

  List<int> get _leaders => [
        for (final entry in _voteCounts.entries)
          if (entry.value == _maxVotes && _maxVotes > 0) entry.key,
      ];

  Widget _buildVote() {
    final leaders = _leaders;
    final uniqueLeader = leaders.length == 1 ? leaders.first : null;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          child: _topBar(
            title: _isRevote ? 'إعادة التصويت' : 'التصويت',
            night: false,
            trailing: LoupChipLabel(
              label: 'النهار $_currentNight',
              background: AppColors.primary,
              foreground: Colors.white,
            ),
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
            children: [
              const Text(
                'على ثلاثة، كل واحد يشير بصبعو… واحد، اثنين، ثلاثة!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: AppType.bodyFamily,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  height: 1.5,
                  color: AppColors.onSurfaceMuted,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _isRevote
                    ? 'تعادل! التصويت هذا بين المتعادلين برك.'
                    : 'سجّل الأصوات قدام كل اسم.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: AppType.bodyFamily,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.onSurfaceMuted,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'تذكير: صوت المختار يتحسب بزوز، والغشيم المنكشف ما عادش عندو صوت.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: AppType.bodyFamily,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 14),
              for (final player in _votePlayers) ...[
                _voteRow(player, isLeader: leaders.contains(player.id)),
                const SizedBox(height: 10),
              ],
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: LoupCta(
            label: uniqueLeader != null
                ? 'خرّجو: ${_game!.playerById(uniqueLeader).name}'
                : (leaders.length > 1
                    ? 'أعلن النتيجة (تعادل)'
                    : 'سجّل الأصوات'),
            icon: Icons.how_to_vote_rounded,
            color: AppColors.danger,
            foreground: Colors.white,
            haptic: true,
            onPressed: _maxVotes > 0 ? _tallyVote : null,
          ),
        ),
      ],
    );
  }

  Widget _voteRow(LoupPlayer player, {required bool isLeader}) {
    final votes = _voteCounts[player.id] ?? 0;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: isLeader
            ? AppColors.danger.withValues(alpha: 0.1)
            : LoupPalette.dayCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isLeader ? AppColors.danger : LoupPalette.dayLine,
          width: isLeader ? 2.2 : 1.2,
        ),
      ),
      child: Row(
        children: [
          LoupAvatar(name: player.name, seed: player.id, size: 46),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  player.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: AppType.bodyFamily,
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    height: 1.4,
                    color: AppColors.onSurface,
                  ),
                ),
                if (isLeader)
                  const Text(
                    'يخرج',
                    style: TextStyle(
                      fontFamily: AppType.bodyFamily,
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      color: AppColors.danger,
                    ),
                  ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'نقّص صوت من ${player.name}',
            onPressed: votes > 0
                ? () => setState(() => _voteCounts[player.id] = votes - 1)
                : null,
            icon: const Icon(Icons.remove_circle_outline_rounded),
            color: AppColors.onSurfaceMuted,
          ),
          SizedBox(
            width: 36,
            child: Text(
              '$votes',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: AppType.bodyFamily,
                fontSize: 24,
                fontWeight: FontWeight.w900,
                color: isLeader ? AppColors.danger : AppColors.onSurface,
              ),
            ),
          ),
          IconButton(
            tooltip: 'زيد صوت لـ${player.name}',
            onPressed: () => setState(() => _voteCounts[player.id] = votes + 1),
            icon: const Icon(Icons.add_circle_rounded),
            color: AppColors.primary,
          ),
        ],
      ),
    );
  }

  void _tallyVote() {
    final game = _game!;
    final outcome = game.tallyVote(_voteCounts, isRevote: _isRevote);
    playHaptic(HapticFeedback.heavyImpact);

    if (outcome.eliminatedId == null &&
        outcome.tieIds.isNotEmpty &&
        !outcome.noExit) {
      // Tie without a sheep: revote among the tied players only.
      setState(() {
        _voteCandidates = outcome.tieIds;
        _isRevote = true;
        _voteCounts = {for (final id in outcome.tieIds) id: 0};
      });
      _speak('tie_revote');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تعادل في الأصوات! نعاودو التصويت بين المتعادلين.'),
        ),
      );
      _checkpointGame();
      return;
    }

    if (outcome.exposedIdiotId != null) {
      // الغشيم: أول تصويت يخرّجو ما يموتش، يتكشف دورو ويبقى حيّ بلا صوت.
      setState(() {
        game.beginDeathPhase();
        _eliminatedId = outcome.exposedIdiotId;
        _voteMessage = 'الغشيم انكشف! ما ماتش، أما ما عادش عندو صوت.';
        _phase = _Phase.elimReveal;
      });
      _checkpointGame();
      return;
    }

    _speak(outcome.noExit
        ? 'tie_none'
        : outcome.sheepExit
            ? 'tie_sheep'
            : 'elimination');
    setState(() {
      _eliminatedId = outcome.eliminatedId;
      _voteMessage = outcome.noExit
          ? 'تعادل مرة أخرى… ما يخرج حد اليوم.'
          : (outcome.sheepExit
              ? 'تعادل في الأصوات، والكبش هو اللي يخرج!'
              : null);
      if (outcome.eliminatedId != null) {
        game.beginDeathPhase();
        final eliminated = game.playerById(outcome.eliminatedId!);
        if (eliminated.alive) {
          game.killPlayer(
            eliminated.id,
            outcome.sheepExit ? 'sheep' : 'vote',
          );
        }
      }
      _phase = _Phase.elimReveal;
    });
    _checkpointGame();
  }

  Widget _buildElimReveal() {
    final game = _game!;
    final eliminated =
        _eliminatedId == null ? null : game.playerById(_eliminatedId!);
    final isExposedIdiot = eliminated != null &&
        eliminated.alive &&
        eliminated.role == LoupRole.idiot;
    final pendingHunters = game.pendingHunters;
    // Extra chain deaths (lover grief) recorded by the engine.
    final chainDeaths =
        game.phaseDeaths.where((d) => d.playerId != _eliminatedId).toList();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          child: _topBar(
            title: isExposedIdiot ? 'الغشيم انكشف' : 'نتيجة التصويت',
            night: false,
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
            children: [
              if (_voteMessage != null) ...[
                Text(
                  _voteMessage!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: AppType.bodyFamily,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    height: 1.5,
                    color: AppColors.dangerDeep,
                  ),
                ),
                const SizedBox(height: 16),
              ],
              if (eliminated == null)
                LoupSectionCard(
                  padding: const EdgeInsets.all(20),
                  child: const Column(
                    children: [
                      Icon(Icons.handshake_rounded,
                          size: 48, color: AppColors.primary),
                      SizedBox(height: 10),
                      Text(
                        'ما خرج حد',
                        style: TextStyle(
                          fontFamily: AppType.displayFamily,
                          fontSize: 36,
                          height: 1.35,
                          color: AppColors.onSurface,
                        ),
                      ),
                      Text(
                        'الحومة ما اتفقتش… والذياب يفرحو.',
                        style: TextStyle(
                          fontFamily: AppType.bodyFamily,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.onSurfaceMuted,
                        ),
                      ),
                    ],
                  ),
                )
              else ...[
                Center(
                  child: LoupAvatar(
                    name: eliminated.name,
                    seed: eliminated.id,
                    size: 104,
                    dimmed: !isExposedIdiot,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  isExposedIdiot
                      ? '${eliminated.name} هو الغشيم!'
                      : 'الحومة خرّجت ${eliminated.name}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: AppType.displayFamily,
                    fontSize: 40,
                    height: 1.35,
                    color: AppColors.onSurface,
                  ),
                ),
                const SizedBox(height: 14),
                if (isExposedIdiot || _settings.revealOnDeath)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: LoupRoleCard(
                      role: eliminated.role,
                      compact: true,
                    ),
                  )
                else
                  const Text(
                    'دورو يبقى سرّي…',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: AppType.bodyFamily,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.onSurfaceMuted,
                    ),
                  ),
                if (isExposedIdiot) ...[
                  const SizedBox(height: 12),
                  const Text(
                    'ما ماتش: يتكشف دورو ويبقى حيّ، أما ما عادش عندو صوت.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: AppType.bodyFamily,
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      height: 1.5,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ],
              if (chainDeaths.isNotEmpty) ...[
                const SizedBox(height: 16),
                LoupSectionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _SectionTitle('ومات معاه زادة'),
                      const SizedBox(height: 8),
                      for (final death in chainDeaths)
                        _deathRow(game.playerById(death.playerId), death),
                    ],
                  ),
                ),
              ],
              if (pendingHunters.isNotEmpty) ...[
                const SizedBox(height: 14),
                Text(
                  'الصيّاد ${game.playerById(pendingHunters.first).name} '
                  'عندو آخر طلقة!',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: AppType.bodyFamily,
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: AppColors.dangerDeep,
                  ),
                ),
              ],
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: pendingHunters.isNotEmpty
              ? LoupCta(
                  label: 'آخر طلقة متاع الصيّاد',
                  icon: Icons.gps_fixed_rounded,
                  color: AppColors.danger,
                  foreground: Colors.white,
                  haptic: true,
                  onPressed: () {
                    setState(() {
                      _hunterReturn = _Phase.elimReveal;
                      _hunterTargetId = null;
                      _phase = _Phase.hunter;
                    });
                    _checkpointGame();
                  },
                )
              : LoupCta(
                  label: 'ارقدو… الليلة الجاية',
                  icon: Icons.nightlight_round,
                  color: AppColors.primary,
                  foreground: Colors.white,
                  haptic: true,
                  onPressed: () {
                    final win = game.checkWin();
                    if (win != null) {
                      setState(() {
                        _win = win;
                        _phase = _Phase.victory;
                      });
                      _checkpointGame();
                      _recordVictory(win);
                    } else {
                      _startNight();
                    }
                  },
                ),
        ),
      ],
    );
  }

  // ── 9. Victory ───────────────────────────────────────────────────
  Widget _buildVictory() {
    final game = _game!;
    final (title, subtitle) = switch (_win) {
      WinKind.village => (
          'الحومة ربحت!',
          'الذياب الكل خرجو، والحومة ترقد في سلام.'
        ),
      WinKind.wolves => (
          'الذياب ربحو!',
          'الذياب ولّاو قدّ الباقيين… الحومة طاحت.'
        ),
      WinKind.lovers => (
          'العشّاق ربحو!',
          'بقاو وحدكم أحياء، والحب ربح على الذياب.'
        ),
      WinKind.loneWolf => (
          'الذيب الوحداني ربح!',
          'بقى وحدو حيّ… أخطر ذيب في الحومة.'
        ),
      null => ('وفات اللعبة', ''),
    };
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          child: _topBar(title: 'النتيجة', night: true),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
            children: [
              const LoupMoonWolfArt(height: 210),
              const SizedBox(height: 16),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: AppType.displayFamily,
                  fontSize: 52,
                  height: 1.3,
                  color: AppColors.accentGold,
                ),
              ),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: AppType.bodyFamily,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  height: 1.5,
                  color: LoupPalette.creamMuted,
                ),
              ),
              const SizedBox(height: 18),
              LoupSectionCard(
                night: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'الأدوار الكل تتكشف:',
                      style: TextStyle(
                        fontFamily: AppType.bodyFamily,
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: LoupPalette.cream,
                      ),
                    ),
                    if (game.seed != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        'كود اللعبة: ${game.seed}',
                        style: const TextStyle(
                          fontFamily: AppType.bodyFamily,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: LoupPalette.creamMuted,
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    for (final player in game.players)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 5),
                        child: Row(
                          children: [
                            LoupAvatar(
                              name: player.name,
                              seed: player.id,
                              size: 44,
                              dimmed: !player.alive,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                player.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: AppType.bodyFamily,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w900,
                                  height: 1.4,
                                  color: player.alive
                                      ? LoupPalette.cream
                                      : LoupPalette.creamMuted,
                                  decoration: player.alive
                                      ? null
                                      : TextDecoration.lineThrough,
                                ),
                              ),
                            ),
                            LoupChipLabel(
                              label: player.role.title,
                              background: loupTeamColor(player.role.team)
                                  .withValues(alpha: 0.25),
                              foreground: LoupPalette.cream,
                            ),
                            const SizedBox(width: 8),
                            LoupChipLabel(
                              label: player.alive ? 'حيّ' : 'خرج',
                              background: player.alive
                                  ? AppColors.success
                                  : AppColors.danger,
                              foreground: Colors.white,
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            children: [
              ShareResultButton(
                game: 'ذيب في الحومة',
                teams: [_winLabel(_win)],
                scores: [game.players.where((p) => p.alive).length],
                winner: _winLabel(_win),
                extra:
                    '${game.players.length} لاعبين · ${game.players.where((p) => !p.alive).length} خرجو',
                variant: BigButtonVariant.gold,
                label: 'شارك النتيجة',
                height: 52,
              ),
              const SizedBox(height: 10),
              LoupCta(
                label: 'العب مرة أخرى بنفس الأسماء',
                icon: Icons.replay_rounded,
                haptic: true,
                onPressed: _startDistribution,
              ),
              const SizedBox(height: 10),
              LoupGhostButton(
                label: 'بدّل الأدوار والإعدادات',
                icon: Icons.tune_rounded,
                onPressed: () {
                  setState(() {
                    _game = null;
                    _win = null;
                    _savedGame = null;
                    _phase = _Phase.setup;
                  });
                },
              ),
              const SizedBox(height: 10),
              LoupGhostButton(
                label: 'القائمة الرئيسية',
                onPressed: () => Navigator.of(context).maybePop(),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _IntroCard extends StatelessWidget {
  const _IntroCard({
    required this.icon,
    required this.title,
    required this.text,
  });

  final IconData icon;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 16),
      decoration: BoxDecoration(
        color: LoupPalette.nightCard.withValues(alpha: 0.75),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: LoupPalette.nightLine),
      ),
      child: Column(
        children: [
          Icon(icon, size: 30, color: AppColors.accentGold),
          const SizedBox(height: 8),
          Text(
            title,
            style: const TextStyle(
              fontFamily: AppType.bodyFamily,
              fontSize: 18,
              fontWeight: FontWeight.w900,
              height: 1.4,
              color: LoupPalette.cream,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            text,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: AppType.bodyFamily,
              fontSize: 13,
              fontWeight: FontWeight.w600,
              height: 1.45,
              color: LoupPalette.creamMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontFamily: AppType.bodyFamily,
        fontSize: 20,
        fontWeight: FontWeight.w900,
        height: 1.4,
        color: AppColors.onSurface,
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontFamily: AppType.bodyFamily,
        fontSize: 15,
        fontWeight: FontWeight.w900,
        height: 1.4,
        color: AppColors.onSurfaceMuted,
      ),
    );
  }
}
