import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qaada_core/loup_client.dart';
import 'package:qaada_core/loup_room.dart';
import 'package:qaada_core/room_client.dart' show serverUrl;
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/game_results.dart';
import '../games/game_ui.dart';
import '../loup/loup_narrator.dart';
import '../loup/loup_widgets.dart';
import '../theme.dart';
import '../utils/feedback.dart';
import '../widgets/game_rules_help.dart';
import '../widgets/share_result_button.dart';
import 'invite_link.dart';
import 'online_game_screen.dart' show defaultServer;
import 'room_input.dart';

NightStepKind? stepKindOf(String? name) {
  for (final kind in NightStepKind.values) {
    if (kind.name == name) return kind;
  }
  return null;
}

/// «ذيب في الحومة» أونلاين: كل لاعب على تليفونه، والغرفة بكود.
class LoupOnlineScreen extends StatefulWidget {
  const LoupOnlineScreen({
    super.key,
    this.initialCode,
    this.initialError,
    this.previewState,
  });

  final String? initialCode;
  final String? initialError;

  /// للاختبارات واللقطات برك: تبدأ الشاشة بحالة جاهزة بلا اتصال.
  final Map<String, dynamic>? previewState;

  @override
  State<LoupOnlineScreen> createState() => _LoupOnlineScreenState();
}

class _LoupOnlineScreenState extends State<LoupOnlineScreen> {
  final _name = TextEditingController();
  final _server = TextEditingController(text: defaultServer);
  final _code = TextEditingController();

  LoupClient? _client;
  StreamSubscription<Map<String, dynamic>>? _stateSub;
  StreamSubscription<String>? _errorSub;
  StreamSubscription<void>? _closedSub;
  Timer? _ticker;
  Map<String, dynamic>? _state;
  String? _error;
  bool _busy = false;
  bool _reconnecting = false;
  bool _userLeft = false;
  String? _token;
  String? _roomCode;
  String? _roomName;
  String? _url;
  Map<String, String>? _saved;

  final Set<String> _picks = {};
  String? _second;
  String? _suspect;
  String? _selectionKey;

  final LoupNarrator _narrator = LoupNarrator();
  bool _sound = true;
  String? _lastPhase;
  String? _lastStep;
  String? _lastHostId;

  static const _pCode = 'loup_online_code';
  static const _pToken = 'loup_online_token';
  static const _pName = 'loup_online_name';
  static const _pServer = 'loup_online_server';

  @override
  void initState() {
    super.initState();
    _state = widget.previewState;
    final code = normalizeRoomCode(widget.initialCode ?? '');
    if (code != null && code.isNotEmpty) _code.text = code;
    if (widget.initialError != null) _error = widget.initialError;
    if (widget.previewState == null) _loadSaved();
  }

  @override
  void dispose() {
    _userLeft = true;
    _ticker?.cancel();
    unawaited(_narrator.dispose());
    _stateSub?.cancel();
    _errorSub?.cancel();
    _closedSub?.cancel();
    _client?.leave();
    _client?.close();
    _name.dispose();
    _server.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _connect({required bool create}) async {
    if (_busy) return;
    final name = normalizeRoomName(_name.text);
    if (name.isEmpty) {
      setState(() => _error = 'اكتب اسمك باش يعرفوك صحابك.');
      return;
    }
    final code = normalizeRoomCode(_code.text) ?? '';
    if (!create && code.isEmpty) {
      setState(() => _error = 'اكتب كود الغرفة (6 أرقام).');
      return;
    }
    String url;
    try {
      url = serverUrl(_server.text);
    } on FormatException {
      setState(() => _error = 'عنوان السيرفر ما يتعرفش.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final client = await LoupClient.connect(url);
      if (!mounted) {
        await client.close();
        return;
      }
      _url = url;
      _roomName = name;
      _userLeft = false;
      _attach(client);
      if (create) {
        client.create(name);
      } else {
        _roomCode = code;
        client.join(code, name);
      }
      playHaptic(HapticFeedback.lightImpact);
    } on Object {
      if (mounted) {
        setState(() {
          _error =
              'ما نجّمناش نتصلو بالسيرفر. شوف الإنترنت، ولا تسنّى شوية: أول اتصال ينجّم ياخذ دقيقة.';
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _attach(LoupClient client) {
    final previous = _client;
    _client = client;
    if (previous != null && !identical(previous, client)) {
      previous.close().catchError((Object _) {});
    }
    _stateSub?.cancel();
    _errorSub?.cancel();
    _closedSub?.cancel();
    _stateSub = client.states.listen(_onState);
    _errorSub = client.errors.listen(_onError);
    _closedSub = client.closed.listen((_) => _onClosed());
    _ticker ??= Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  void _onState(Map<String, dynamic> state) {
    final you = state['you'];
    final previousHost = _lastHostId;
    final host = '${state['host'] ?? ''}';
    _lastHostId = host.isEmpty ? previousHost : host;
    final phase = '${state['phase']}';
    final previousPhase = _state?['phase'];
    if (phase == 'result' && previousPhase != 'result') {
      _recordResult(state);
    }
    setState(() {
      _state = state;
      _error = null;
      _reconnecting = false;
      _roomCode = '${state['code'] ?? ''}';
      if (you is Map) {
        _roomName = '${you['name'] ?? _roomName}';
        final token = you['token'];
        if (token is String) _token = token;
      }
    });
    if (previousHost != null &&
        host.isNotEmpty &&
        host != previousHost &&
        !_userLeft) {
      final youId = you is Map ? '${you['id']}' : null;
      final text = youId != null && host == youId
          ? 'صاحب الغرفة خرج — ولّيت إنت صاحب الغرفة.'
          : 'صاحب الغرفة تبدّل.';
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
      });
    }
    _saveSession();
    _speak(state);
  }

  /// راوي أونلاين: نفس مقاطع وضع التليفون الواحد، بلا أسماء وبلا تداخل.
  void _speak(Map<String, dynamic> state) {
    if (!_sound) return;
    final phase = '${state['phase']}';
    final step = stepKindOf('${(state['step'] as Map?)?['kind']}');
    if (phase == 'night') {
      if (_lastPhase != 'night') _narrator.play('night_start');
      if (_lastStep != step?.name) {
        final previous = _lastStep;
        if (previous != null) {
          final kind = stepKindOf(previous);
          if (kind != null) _narrator.play(loupSleepClip(kind));
        }
        if (step != null) _narrator.play(loupWakeClip(step));
      }
      _lastStep = step?.name;
      _lastPhase = phase;
      return;
    }
    _lastStep = null;
    if (_lastPhase != phase) {
      switch (phase) {
        case 'hunterShot':
          _narrator.play('hunter_shot');
        case 'morning':
          _narrator.play('night_end');
          _narrator.play(
            loupDeathClip(((state['deaths'] as List?) ?? const []).length),
          );
        case 'discuss':
          _narrator.play('discussion');
        case 'vote':
          _narrator.play(
            (state['tieIds'] as List?)?.isNotEmpty == true
                ? 'tie_revote'
                : 'voting',
          );
        case 'tally':
          final tied = (state['tieIds'] as List?)?.isNotEmpty == true;
          final deaths = (state['deaths'] as List?) ?? const [];
          _narrator.play(
            tied && deaths.isEmpty ? 'tie_none' : 'elimination',
          );
        case 'result':
          final winner = (state['result'] as Map?)?['winner'];
          for (final kind in WinKind.values) {
            if (kind.name == '$winner') {
              _narrator.play(loupWinClip(kind));
              break;
            }
          }
      }
    }
    _lastPhase = phase;
  }

  void _onError(String message) {
    if (mounted) setState(() => _error = message);
  }

  void _onClosed() {
    if (_userLeft || !mounted || _state == null) return;
    _reconnect();
  }

  Future<void> _reconnect() async {
    if (_reconnecting || _userLeft) return;
    final code = _roomCode;
    final name = _roomName;
    final url = _url;
    if (code == null || name == null || url == null) return;
    setState(() {
      _reconnecting = true;
      _error = null;
    });
    var wait = const Duration(seconds: 2);
    for (var attempt = 0; attempt < 6; attempt++) {
      await Future<void>.delayed(wait);
      if (!mounted || _userLeft) return;
      try {
        final client = await LoupClient.connect(
          url,
          // Render المجاني يفيق في ~60 ثانية؛ مهلة 20 ثانية كانت
          // تخلّي أول محاولة تفشل ديما بعد نوم السيرفر.
          timeout: const Duration(seconds: 90),
        );
        if (!mounted || _userLeft) {
          await client.close();
          return;
        }
        // ما نقولوش «رجعت» غير كي يجي state فعلي.
        final ready = client.states
            .firstWhere((_) => true)
            .then((_) => true)
            .timeout(const Duration(seconds: 20));
        _attach(client);
        client.rejoin(code, name, _token ?? '');
        final rejected = client.errors.first.then((message) => message);
        try {
          // نسابقو: إما state (نجحنا) ولا error (رفض بسرعة).
          final winner = await Future.any<Object?>([
            ready,
            rejected,
          ]);
          if (winner != true) {
            await client.close();
            wait = wait * 2;
            continue;
          }
        } on Object {
          await client.close();
          wait = wait * 2;
          continue;
        }
        // كان السيرفر رفض الرجوع دقايق بعد: نبطّلو ونسكّرو.
        final error = await Future.any<String?>([
          rejected,
          Future<String?>.delayed(const Duration(milliseconds: 900)),
        ]);
        if (error != null && !_reconnecting) {
          await client.close();
          wait = wait * 2;
          continue;
        }
        if (mounted) setState(() => _reconnecting = false);
        return;
      } on Object {
        wait = wait * 2;
      }
    }
    if (!mounted) return;
    setState(() {
      _reconnecting = false;
      _error = 'ما قدرناش نرجعو للغرفة. جرّب من جديد: بلاصتك محفوظة 10 دقايق.';
    });
  }

  Future<void> _loadSaved() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final code = prefs.getString(_pCode);
      final token = prefs.getString(_pToken);
      final savedName = prefs.getString(_pName) ?? '';
      if (!mounted) return;
      setState(() {
        if (_name.text.trim().isEmpty && savedName.isNotEmpty) {
          _name.text = savedName;
        }
        if (code != null && token != null) {
          _saved = {
            'code': code,
            'token': token,
            'name': savedName,
            'server': prefs.getString(_pServer) ?? defaultServer,
          };
        }
      });
    } on Object {
      // بلا تخزين: ما يمنعش اللعب.
    }
  }

  Future<void> _saveSession() async {
    final code = _roomCode;
    final token = _token;
    final url = _url;
    if (code == null || token == null || url == null) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_pCode, code);
      await prefs.setString(_pToken, token);
      await prefs.setString(_pName, _roomName ?? '');
      await prefs.setString(_pServer, url);
    } on Object {
      // بلا تخزين.
    }
  }

  Future<void> _clearSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_pCode);
      await prefs.remove(_pToken);
    } on Object {
      // بلا تخزين.
    }
  }

  Future<void> _rejoinSaved() async {
    final saved = _saved;
    if (saved == null || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final url = serverUrl(saved['server']!);
      final name =
          _name.text.trim().isEmpty ? saved['name']! : _name.text.trim();
      final client = await LoupClient.connect(url);
      if (!mounted) {
        await client.close();
        return;
      }
      _url = url;
      _roomCode = saved['code'];
      _roomName = name;
      _token = saved['token'];
      _userLeft = false;
      _attach(client);
      client.rejoin(saved['code']!, name, saved['token']!);
    } on Object {
      if (mounted) {
        setState(() => _error = 'ما نجّمناش نتصلو بالسيرفر.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _leave() async {
    _userLeft = true;
    _lastHostId = null;
    _ticker?.cancel();
    await _stateSub?.cancel();
    await _errorSub?.cancel();
    await _closedSub?.cancel();
    // نخبّرو السيرفر بالخروج باش الهوست ينتقل في الحين بلا ما نستنّاو
    // تسكير الـsocket (اللي ينجّم يتأخّر على Render).
    _client?.leave();
    await _client?.close();
    await _clearSession();
    if (!mounted) return;
    setState(() {
      _client = null;
      _state = null;
      _reconnecting = false;
    });
  }

  void _act(Map<String, dynamic> action) {
    _client?.act(action);
    setState(() {
      _picks.clear();
      _second = null;
      _suspect = null;
    });
    playHaptic(HapticFeedback.lightImpact);
  }

  void _vote(String id) {
    _client?.vote(id);
    playHaptic(HapticFeedback.selectionClick);
  }

  /// دعوة الغرفة: نافذة المشاركة الأصلية (فيها واتساب).
  /// بلا حزمة زايدة، وكان المشاركة ما تفتحتش، الدعوة تتنسخ.
  Future<void> _shareRoom(String code) async {
    final text = QaadaInviteLink.shareText(code, game: QaadaGame.loup);
    try {
      await SharePlus.instance.share(
        ShareParams(text: text, subject: 'غرفة ذيب في الحومة $code'),
      );
      playHaptic(HapticFeedback.lightImpact);
    } on Object {
      await Clipboard.setData(ClipboardData(text: text));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ما تفتحتش المشاركة، الدعوة تنسخت')),
      );
    }
  }

  // ── Helpers ──────────────────────────────────────────────────────
  Map<String, dynamic>? get _you {
    final you = _state?['you'];
    return you is Map<String, dynamic> ? you : null;
  }

  List<Map<String, dynamic>> _list(Map<String, dynamic> state, String key) {
    final raw = state[key];
    if (raw is! List) return const [];
    return [
      for (final e in raw)
        if (e is Map) Map<String, dynamic>.from(e),
    ];
  }

  LoupRole? _role(String? name) {
    if (name == null) return null;
    for (final r in LoupRole.values) {
      if (r.name == name) return r;
    }
    return null;
  }

  int _left(Map<String, dynamic> state) {
    final ends = state['endsAt'];
    if (ends is! int) return 0;
    final ms = ends - DateTime.now().millisecondsSinceEpoch;
    return ms <= 0 ? 0 : (ms / 1000).ceil();
  }

  String _mmss(int seconds) =>
      '${(seconds ~/ 60).toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')}';

  void _recordResult(Map<String, dynamic> state) {
    final result = state['result'];
    final resultMap = result is Map ? Map<String, dynamic>.from(result) : null;
    final winner = resultMap?['winner'] as String?;
    final label = _winnerLabel(winner);
    final roles = resultMap == null ? const <Map<String, dynamic>>[] : _list(resultMap, 'allRoles');
    final alive = roles.where((p) => p['alive'] == true).length;
    unawaited(
      recordGameResult(
        game: 'ذيب في الحومة',
        teams: [label],
        scores: [roles.isEmpty ? alive : (roles.length - alive)],
        winner: label,
        detail: 'أونلاين · ${roles.length} لاعبين · $alive باقيين',
      ),
    );
  }

  String _winnerLabel(String? winner) => switch (winner) {
        'village' => 'ربحت الحومة',
        'wolves' => 'ربح الذياب',
        'lovers' => 'ربح العشّاق',
        'loneWolf' => 'ربح الذيب الوحداني',
        _ => 'اللعبة كمّلت',
      };

  bool _isNightPhase(String phase) =>
      phase == 'night' ||
      phase == 'reveal' ||
      phase == 'lobby' ||
      phase == 'result' ||
      phase == 'hunterShot';

  // ── Build ────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final state = _state;
    if (state == null) {
      return GamePage(title: 'ذيب أونلاين', child: _setup());
    }
    final phase = '${state['phase']}';
    final night = _isNightPhase(phase);
    final fg = night ? LoupPalette.cream : AppColors.primary;
    // على شاشات 360px العنوان الطويل يتقصّ: نستعمل عنوان قصير.
    final narrow = MediaQuery.sizeOf(context).width < 380;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: LoupBackground(
          night: night,
          child: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: Row(
                    children: [
                      IconButton(
                        tooltip: 'اخرج من الغرفة',
                        onPressed: _leave,
                        icon: const Icon(Icons.logout_rounded),
                        color: fg,
                        style: IconButton.styleFrom(
                          side: BorderSide(color: fg.withValues(alpha: 0.35)),
                          shape: const CircleBorder(),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          narrow ? 'ذيب أونلاين' : 'ذيب في الحومة — أونلاين',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: AppType.displayFamily,
                            fontSize: 24,
                            height: 1.3,
                            color: night
                                ? AppColors.accentGold
                                : AppColors.primary,
                          ),
                        ),
                      ),
                      GameRulesHelpButton(
                        title: 'ذيب أونلاين',
                        color: fg,
                      ),
                      IconButton(
                        tooltip: _sound ? 'اسكت الراوي' : 'شغّل الراوي',
                        onPressed: () => setState(() => _sound = !_sound),
                        icon: Icon(
                          _sound
                              ? Icons.volume_up_rounded
                              : Icons.volume_off_rounded,
                        ),
                        color: fg,
                      ),
                      GestureDetector(
                        onTap: () {
                          final code = '${state['code']}';
                          Clipboard.setData(ClipboardData(text: code));
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('الكود $code تنسخ')),
                          );
                        },
                        child: LoupChipLabel(
                          label: 'غرفة ${state['code']}',
                          icon: Icons.copy_rounded,
                          background:
                              night ? LoupPalette.nightCard : AppColors.primary,
                          foreground: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: Column(
                    children: [
                      if (_reconnecting) _banner('نرجعو للغرفة…'),
                      if (!_reconnecting && _error != null)
                        _banner(_error!, error: true),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                    child: _phaseBody(state, phase, night),
                  ),
                ),
                if (_footer(state, phase, night) case final footer?)
                  Container(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                    decoration: BoxDecoration(
                      color: night ? LoupPalette.night : LoupPalette.cream,
                      border: Border(
                        top: BorderSide(
                          color:
                              night ? LoupPalette.nightLine : AppColors.outline,
                        ),
                      ),
                    ),
                    child: footer,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _setup() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
      children: [
        const Text(
          'كل واحد في تليفونه: الذياب، الشوّافة، الحكيمة والبقية. '
          'الراوي هو التطبيق، والقواعد نفسها متاع وضع التليفون الواحد.',
          style: TextStyle(
            fontFamily: AppType.bodyFamily,
            fontSize: 15,
            height: 1.6,
            fontWeight: FontWeight.w600,
            color: AppColors.onSurfaceMuted,
          ),
        ),
        const SizedBox(height: 18),
        _field(_name, 'اسمك', 'مثال: معتز'),
        const SizedBox(height: 12),
        _field(_server, 'السيرفر', defaultServer, keyboard: TextInputType.url),
        const SizedBox(height: 12),
        _field(_code, 'كود الغرفة (للدخول برك)', '123456',
            keyboard: TextInputType.number, length: 6),
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(
            _error!,
            style: const TextStyle(
              fontFamily: AppType.bodyFamily,
              color: AppColors.danger,
              fontWeight: FontWeight.w700,
              height: 1.4,
            ),
          ),
        ],
        const SizedBox(height: 18),
        LoupCta(
          label: _busy ? 'نتصلو…' : 'اعمل غرفة جديدة',
          icon: Icons.add_circle_outline_rounded,
          haptic: true,
          onPressed: _busy ? null : () => _connect(create: true),
        ),
        const SizedBox(height: 10),
        LoupGhostButton(
          label: 'ادخل بكود الغرفة',
          icon: Icons.login_rounded,
          night: false,
          onPressed: _busy ? null : () => _connect(create: false),
        ),
        if (_saved != null) ...[
          const SizedBox(height: 10),
          LoupGhostButton(
            label: 'ارجع لغرفة ${_saved!['code']}',
            icon: Icons.refresh_rounded,
            night: false,
            onPressed: _busy ? null : _rejoinSaved,
          ),
        ],
        const SizedBox(height: 20),
        const Text(
          'لازم 6 لاعبين على الأقل. صاحب الغرفة برك يبدا اللعبة.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: AppType.bodyFamily,
            fontSize: 13,
            height: 1.5,
            color: AppColors.onSurfaceMuted,
          ),
        ),
      ],
    );
  }

  Widget _field(
    TextEditingController controller,
    String label,
    String hint, {
    TextInputType? keyboard,
    int? length,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboard,
      maxLength: length,
      textDirection: TextDirection.rtl,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        counterText: '',
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }

  Widget _banner(String text, {bool error = false}) {
    final night = _state == null || _isNightPhase('${_state!['phase']}');
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: error
            ? AppColors.danger.withValues(alpha: 0.14)
            : (night ? LoupPalette.nightCard : AppColors.surfaceSunken),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontFamily: AppType.bodyFamily,
          fontSize: 14,
          height: 1.4,
          fontWeight: FontWeight.w700,
          color: error
              ? AppColors.danger
              : (night ? LoupPalette.cream : AppColors.primary),
        ),
      ),
    );
  }

  /// أزرار أساسية ثابتة في الأسفل: ما تحتاجش سكرول على 360×640.
  Widget? _footer(
    Map<String, dynamic> state,
    String phase,
    bool night,
  ) {
    final you = _you;
    final isHost = you != null && '${state['host']}' == '${you['id']}';
    switch (phase) {
      case 'lobby':
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LoupGhostButton(
              label: 'شارك الغرفة في واتساب',
              icon: Icons.share_rounded,
              night: night,
              onPressed: () => _shareRoom('${state['code']}'),
            ),
            const SizedBox(height: 8),
            if (isHost)
              LoupCta(
                label: 'ابدا اللعبة',
                icon: Icons.play_arrow_rounded,
                haptic: true,
                onPressed:
                    state['canStart'] == true ? () => _client?.start() : null,
              )
            else
              Text(
                'تسنّى صاحب الغرفة يبدا.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: AppType.bodyFamily,
                  fontWeight: FontWeight.w700,
                  color:
                      night ? LoupPalette.creamMuted : AppColors.onSurfaceMuted,
                ),
              ),
          ],
        );
      case 'reveal':
        final ready = you?['ready'] == true;
        return LoupCta(
          label: ready ? 'تسنّى الباقي…' : 'فهمت دوري',
          icon: Icons.visibility_rounded,
          haptic: true,
          onPressed: ready ? null : () => _client?.ready(),
        );
      default:
        return null;
    }
  }

  Widget _phaseBody(
    Map<String, dynamic> state,
    String phase,
    bool night,
  ) {
    final step = state['step'];
    final key = '$phase-${state['night']}-${step is Map ? step['kind'] : ''}';
    if (_selectionKey != key) {
      _selectionKey = key;
      _picks.clear();
      _second = null;
      _suspect = null;
    }
    return switch (phase) {
      'lobby' => _lobby(state, night),
      'reveal' => _reveal(state, night),
      'night' => _night(state, night),
      'morning' => _morning(state, night),
      'discuss' => _discuss(state, night),
      'vote' => _voteBody(state, night),
      'tally' => _tally(state, night),
      'hunterShot' => _hunter(state, night),
      'result' => _result(state, night),
      _ => const SizedBox.shrink(),
    };
  }

  // ── Lobby ────────────────────────────────────────────────────────
  Widget _lobby(Map<String, dynamic> state, bool night) {
    final players = _list(state, 'players');
    final you = _you;
    final composition = state['composition'];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'اللاعبين (${players.length})',
          style: TextStyle(
            fontFamily: AppType.displayFamily,
            fontSize: 28,
            color: night ? AppColors.accentGold : AppColors.primary,
          ),
        ),
        const SizedBox(height: 10),
        for (var i = 0; i < players.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _playerRow(
              players[i],
              night,
              isHost: '${state['host']}' == '${players[i]['id']}',
              isYou: '${you?['id']}' == '${players[i]['id']}',
            ),
          ),
        const SizedBox(height: 12),
        if (composition is Map)
          LoupSectionCard(
            night: night,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'التركيبة (تتوزّع وحدها)',
                  style: TextStyle(
                    fontFamily: AppType.bodyFamily,
                    fontWeight: FontWeight.w800,
                    color: night ? LoupPalette.cream : AppColors.primary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${composition['wolves']} ذياب + '
                  '${(composition['specials'] as List).length} أدوار خاصة + جيران\n'
                  'أونلاين: المختار والغشيم يتزادو وحدهم حسب العدد.',
                  style: TextStyle(
                    fontFamily: AppType.bodyFamily,
                    fontSize: 14,
                    height: 1.5,
                    color: night
                        ? LoupPalette.creamMuted
                        : AppColors.onSurfaceMuted,
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 12),
        _settingsCard(state, night),
        const SizedBox(height: 16),
        if (players.length < 6)
          Text(
            'مازلنا نستنّاو: لازم 6 لاعبين على الأقل.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: AppType.bodyFamily,
              fontWeight: FontWeight.w700,
              color: night ? LoupPalette.creamMuted : AppColors.onSurfaceMuted,
            ),
          ),
      ],
    );
  }

  /// إعدادات الغرفة: صاحب الغرفة يبدّلها في اللوبي، والباقي يشوفوها.
  Widget _settingsCard(Map<String, dynamic> state, bool night) {
    final you = _you;
    final isHost = you != null && '${state['host']}' == '${you['id']}';
    final raw = state['settings'];
    final map = raw is Map
        ? Map<String, dynamic>.from(raw)
        : const <String, dynamic>{};
    final seconds = (map['discussionSeconds'] as num?)?.toInt() ??
        LoupRoom.defaultSettings.discussionSeconds;
    final reveal = map['revealOnDeath'] != false;
    final firstNoKill = map['firstNightNoKill'] == true;
    final hidden = map['hiddenComposition'] == true;
    final titleColor = night ? LoupPalette.cream : AppColors.primary;
    final mutedColor =
        night ? LoupPalette.creamMuted : AppColors.onSurfaceMuted;
    return LoupSectionCard(
      night: night,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'إعدادات الغرفة',
            style: TextStyle(
              fontFamily: AppType.bodyFamily,
              fontWeight: FontWeight.w800,
              color: titleColor,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            isHost
                ? 'إنت صاحب الغرفة: بدّل اللي تحبّ قبل ما تبدا.'
                : 'صاحب الغرفة برك ينجّم يبدّلهم.',
            style: TextStyle(
              fontFamily: AppType.bodyFamily,
              fontSize: 12,
              height: 1.4,
              color: mutedColor,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'وقت النقاش: ${_mmss(seconds)}',
            style: TextStyle(
              fontFamily: AppType.bodyFamily,
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: titleColor,
            ),
          ),
          const SizedBox(height: 6),
          if (isHost)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final option in const [60, 120, 150, 180, 240, 300])
                  _settingChip(
                    label: option == 150 ? '2:30' : '${option ~/ 60} د',
                    selected: seconds == option,
                    onTap: () => _client?.setLoupSettings(
                      discussionSeconds: option,
                    ),
                  ),
              ],
            )
          else
            Text(
              _mmss(seconds),
              style: TextStyle(
                fontFamily: AppType.bodyFamily,
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: mutedColor,
              ),
            ),
          const SizedBox(height: 8),
          _onlineSwitchRow(
            title: 'كشف الدور عند الموت',
            subtitle: 'كي يموت لاعب، دورو يتكشف للكل',
            value: reveal,
            night: night,
            onChanged: isHost
                ? (value) => _client?.setLoupSettings(revealOnDeath: value)
                : null,
          ),
          _onlineSwitchRow(
            title: 'ليلة أولى بلا قتل',
            subtitle: 'الذياب يتعرفو على بعضهم برك في الليلة الأولى',
            value: firstNoKill,
            night: night,
            onChanged: isHost
                ? (value) =>
                    _client?.setLoupSettings(firstNightNoKill: value)
                : null,
          ),
          _onlineSwitchRow(
            title: 'تركيبة مخفية',
            subtitle: 'الأدوار الغايبة تتنادى كيما الحاضرة',
            value: hidden,
            night: night,
            onChanged: isHost
                ? (value) =>
                    _client?.setLoupSettings(hiddenComposition: value)
                : null,
          ),
        ],
      ),
    );
  }

  Widget _settingChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.accentGold : LoupPalette.nightCard,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? AppColors.accentGold : LoupPalette.nightLine,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: AppType.bodyFamily,
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: selected ? AppColors.onAccentGold : LoupPalette.cream,
          ),
        ),
      ),
    );
  }

  Widget _onlineSwitchRow({
    required String title,
    required String subtitle,
    required bool value,
    required bool night,
    required ValueChanged<bool>? onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontFamily: AppType.bodyFamily,
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    height: 1.4,
                    color: night ? LoupPalette.cream : AppColors.onSurface,
                  ),
                ),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontFamily: AppType.bodyFamily,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    height: 1.4,
                    color: night
                        ? LoupPalette.creamMuted
                        : AppColors.onSurfaceMuted,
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

  Widget _playerRow(
    Map<String, dynamic> player,
    bool night, {
    bool isHost = false,
    bool isYou = false,
  }) {
    final alive = player['alive'] != false;
    final online = player['online'] != false;
    final role = _role(player['role'] as String?);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: night ? LoupPalette.nightCard : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: night ? LoupPalette.nightLine : const Color(0xFFE2E8F0),
        ),
      ),
      child: Row(
        children: [
          LoupAvatar(
            name: '${player['name']}',
            seed: '${player['id']}'.hashCode,
            size: 40,
            dimmed: !alive || !online,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${player['name']}${isYou ? ' (إنت)' : ''}',
                  style: TextStyle(
                    fontFamily: AppType.bodyFamily,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: night ? LoupPalette.cream : AppColors.primary,
                  ),
                ),
                if (role != null ||
                    !alive ||
                    !online ||
                    player['canVote'] == false)
                  Text(
                    [
                      if (!alive) 'ميّت',
                      if (!online) 'غير متصل',
                      if (role != null) role.title,
                      if (alive && player['canVote'] == false) 'بلا صوت',
                    ].join(' · '),
                    style: TextStyle(
                      fontFamily: AppType.bodyFamily,
                      fontSize: 12,
                      height: 1.4,
                      color: night
                          ? LoupPalette.creamMuted
                          : AppColors.onSurfaceMuted,
                    ),
                  ),
              ],
            ),
          ),
          if (isHost)
            const Icon(Icons.workspace_premium_rounded,
                color: AppColors.accentGold, size: 22),
          if (player['ready'] == true)
            const Padding(
              padding: EdgeInsets.only(right: 6),
              child: Icon(Icons.check_circle_rounded,
                  color: AppColors.success, size: 20),
            ),
        ],
      ),
    );
  }

  // ── Reveal ───────────────────────────────────────────────────────
  Widget _reveal(Map<String, dynamic> state, bool night) {
    final you = _you;
    final role = _role(you?['role'] as String?);
    final wolves = (you?['wolves'] as List?) ?? const [];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'دورك برك تشوفو',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: AppType.displayFamily,
            fontSize: 30,
            color: night ? AppColors.accentGold : AppColors.primary,
          ),
        ),
        const SizedBox(height: 12),
        if (role != null) LoupRoleCard(role: role),
        if (wolves.isNotEmpty) ...[
          const SizedBox(height: 14),
          LoupSectionCard(
            night: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  role == LoupRole.loneWolf
                      ? 'الذياب اللي تعرفهم'
                      : 'الذياب اللي معاك',
                  style: const TextStyle(
                    fontFamily: AppType.bodyFamily,
                    fontWeight: FontWeight.w800,
                    color: AppColors.accentGold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  wolves.join('، '),
                  style: const TextStyle(
                    fontFamily: AppType.bodyFamily,
                    fontSize: 15,
                    height: 1.5,
                    color: LoupPalette.cream,
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 14),
        Text(
          '${_mmss(_left(state))} — كي يكمّل الجميع، تبدأ الليلة الأولى.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: AppType.bodyFamily,
            fontSize: 13,
            color: night ? LoupPalette.creamMuted : AppColors.onSurfaceMuted,
          ),
        ),
      ],
    );
  }

  // ── Night ────────────────────────────────────────────────────────
  Widget _night(Map<String, dynamic> state, bool night) {
    final step = state['step'];
    final stepMap = step is Map ? Map<String, dynamic>.from(step) : null;
    final you = _you ?? const <String, dynamic>{};
    final canAct = you['canAct'] == true;
    final acted = you['acted'] == true;
    final kind = '${stepMap?['kind']}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            LoupChipLabel(
              label: 'الليلة ${state['night']}',
              background: LoupPalette.nightCard,
              foreground: AppColors.accentGold,
              icon: Icons.nightlight_round,
            ),
            const Spacer(),
            if (stepMap != null && _left(state) > 0)
              LoupChipLabel(
                label: _mmss(_left(state)),
                background: LoupPalette.nightCard,
                foreground: LoupPalette.cream,
                icon: Icons.timer_outlined,
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (stepMap != null)
          LoupSectionCard(
            night: true,
            child: Text(
              '${stepMap['text']}',
              style: const TextStyle(
                fontFamily: AppType.bodyFamily,
                fontSize: 16,
                height: 1.6,
                fontWeight: FontWeight.w700,
                color: LoupPalette.cream,
              ),
            ),
          ),
        const SizedBox(height: 14),
        if (canAct) _nightAction(kind, you, stepMap) else _waiting(acted),
        if (!canAct && (you['seerSeen'] as List?)?.isNotEmpty == true) ...[
          const SizedBox(height: 12),
          LoupChipLabel(
            label: 'شفت: ${(you['seerSeen'] as List).last['name']} = '
                '${_role('${(you['seerSeen'] as List).last['role']}')?.title ?? ''}',
            background: AppColors.primary,
            foreground: Colors.white,
            icon: Icons.visibility_rounded,
          ),
        ],
      ],
    );
  }

  Widget _waiting(bool acted) {
    return Column(
      children: [
        const SizedBox(height: 8),
        const Icon(Icons.hourglass_bottom_rounded,
            color: AppColors.accentGold, size: 34),
        const SizedBox(height: 8),
        Text(
          acted
              ? 'سجّلنا اختيارك. تسنّى الباقي.'
              : 'تسنّى… الدور موش متاعك في هالخطوة.',
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontFamily: AppType.bodyFamily,
            fontSize: 15,
            height: 1.5,
            fontWeight: FontWeight.w700,
            color: LoupPalette.creamMuted,
          ),
        ),
      ],
    );
  }

  Widget _nightAction(
    String kind,
    Map<String, dynamic> you,
    Map<String, dynamic>? step,
  ) {
    final players =
        _list(_state!, 'players').where((p) => p['alive'] != false).toList();
    final roleName = '${you['role']}';
    final meId = '${you['id']}';
    switch (kind) {
      case 'thief':
        final cards = (you['extraCards'] as List?) ?? const [];
        if (cards.isEmpty) return _waiting(you['acted'] == true);
        final forcedWolf = cards.every(
          (card) => _role('$card')?.team == LoupTeam.wolves,
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              forcedWolf
                  ? 'الكارتين الزوز ذياب: لازم تاخذ واحد منهم.'
                  : 'الكارتين الزايدين: بدّل دورك ولا كمّل.',
              style: const TextStyle(
                fontFamily: AppType.bodyFamily,
                fontSize: 15,
                color: LoupPalette.cream,
              ),
            ),
            const SizedBox(height: 10),
            for (var i = 0; i < cards.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: LoupGhostButton(
                  label: 'بدّل لـ«${_role('${cards[i]}')?.title ?? cards[i]}»',
                  icon: Icons.swap_horiz_rounded,
                  onPressed: () => _act({'step': 'thief', 'take': i}),
                ),
              ),
            if (!forcedWolf)
              LoupGhostButton(
                label: 'خلّي دوري (الحرامي)',
                icon: Icons.block_rounded,
                onPressed: () => _act({'step': 'thief'}),
              ),
          ],
        );
      case 'cupid':
        return _picker(
          players: players,
          selected: _picks,
          min: 2,
          max: 2,
          title: 'اختار زوز عاشقين',
          onTap: _togglePick,
          onConfirm: _picks.length == 2
              ? () => _act({
                    'step': 'cupid',
                    'a': _picks.first,
                    'b': _picks.last,
                  })
              : null,
        );
      case 'guard':
        return _picker(
          players: players,
          selected: _picks,
          title: 'اختار اللي تحميه الليلة',
          onTap: _togglePick,
          onConfirm: _picks.isEmpty
              ? null
              : () => _act({'step': 'guard', 'target': _picks.first}),
        );
      case 'wolves':
        final isBigWolf = roleName == 'bigWolf';
        final noPackAttack = you['noPackAttackTonight'] == true;
        final bigActive = you['bigWolfActive'] == true && !noPackAttack;
        final curious = you['curiousActive'] == true;
        final spyUsed = you['spyNamed'] == true;
        final wolfIds = {
          for (final e in (you['wolfIds'] as List?) ?? const []) '$e',
        };
        final targets = players
            .where(
                (p) => !wolfIds.contains('${p['id']}') && '${p['id']}' != meId)
            .toList();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (noPackAttack)
              const Text(
                'الليلة الأولى بلا قتل: تعرّفو على بعضكم برك. '
                'تنجّمو تخمّنو الفضولية كان تحبّو.',
                style: TextStyle(
                  fontFamily: AppType.bodyFamily,
                  fontSize: 15,
                  height: 1.5,
                  fontWeight: FontWeight.w700,
                  color: LoupPalette.cream,
                ),
              )
            else ...[
              const Text(
                'ضحيتكم الليلة',
                style: TextStyle(
                  fontFamily: AppType.bodyFamily,
                  fontSize: 15,
                  height: 1.5,
                  fontWeight: FontWeight.w800,
                  color: LoupPalette.cream,
                ),
              ),
              const SizedBox(height: 8),
              _chips(targets, _picks, _togglePick),
            ],
            if (isBigWolf && bigActive) ...[
              const SizedBox(height: 10),
              Text(
                'ضحية ثانية (كبير الذياب)',
                style: const TextStyle(
                  fontFamily: AppType.bodyFamily,
                  fontWeight: FontWeight.w800,
                  color: AppColors.accentGold,
                ),
              ),
              _chips(
                targets.where((p) => p['id'] != _picks.firstOrNull).toList(),
                {if (_second != null) _second!},
                (id) => setState(() => _second = id == _second ? null : id),
              ),
            ],
            if (curious && !spyUsed) ...[
              const SizedBox(height: 10),
              Text(
                'شكّ في شكون هي الفضولية؟ (اختياري، مرة وحدة في اللعبة)',
                style: TextStyle(
                  fontFamily: AppType.bodyFamily,
                  fontWeight: FontWeight.w800,
                  color: LoupPalette.creamMuted,
                ),
              ),
              _chips(
                targets,
                {if (_suspect != null) _suspect!},
                (id) => setState(() => _suspect = id == _suspect ? null : id),
              ),
            ],
            const SizedBox(height: 12),
            LoupCta(
              label: noPackAttack
                  ? (_suspect != null ? 'أكّد الشك' : 'مرّر')
                  : 'أكّد الضحية',
              icon: Icons.gps_fixed_rounded,
              haptic: true,
              onPressed: (!noPackAttack && _picks.isEmpty)
                  ? null
                  : () => _act({
                        'step': 'wolves',
                        if (!noPackAttack && _picks.isNotEmpty)
                          'target': _picks.first,
                        if (!noPackAttack && _second != null) 'second': _second,
                        if (_suspect != null) 'suspect': _suspect,
                      }),
            ),
          ],
        );
      case 'loneWolf':
        final wolfIds = {
          for (final e in (you['wolfIds'] as List?) ?? const []) '$e',
        };
        final wolves =
            players.where((p) => wolfIds.contains('${p['id']}')).toList();
        return _picker(
          players: wolves.where((p) => p['id'] != meId).toList(),
          selected: _picks,
          title:
              'محاولتك الوحيدة في اللعبة: تقتل ذيب (ولا كبير الذياب) وإلا تمرّر.',
          onTap: _togglePick,
          onConfirm: () => _act({
            'step': 'loneWolf',
            if (_picks.isNotEmpty) 'target': _picks.first,
          }),
          confirmLabel: _picks.isEmpty ? 'مرّر' : 'أكّد',
        );
      case 'curious':
        final seen = [
          for (final e in (you['spiedWolves'] as List?) ?? const [])
            if (e is Map) Map<String, dynamic>.from(e),
        ];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              seen.isEmpty
                  ? 'ما فماش ذياب أحياء توّا.'
                  : 'الذياب اللي أحياء توّا: ${seen.map((w) => w['name']).join('، ')}',
              style: const TextStyle(
                fontFamily: AppType.bodyFamily,
                fontSize: 15,
                height: 1.5,
                fontWeight: FontWeight.w800,
                color: LoupPalette.cream,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'ما تشوفش الضحية اللي اختاروها، وما تقول لحد.',
              style: TextStyle(
                fontFamily: AppType.bodyFamily,
                fontSize: 14,
                height: 1.5,
                fontWeight: FontWeight.w700,
                color: LoupPalette.creamMuted,
              ),
            ),
            const SizedBox(height: 12),
            LoupCta(
              label: 'شفت، نرقد',
              icon: Icons.bedtime_rounded,
              haptic: true,
              onPressed: () => _act({'step': 'curious'}),
            ),
          ],
        );
      case 'seer':
        final seen = (you['seerSeen'] as List?) ?? const [];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (seen.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: LoupChipLabel(
                  label:
                      '${(seen.last as Map)['name']}: ${_role('${(seen.last as Map)['role']}')?.title ?? ''}',
                  background: AppColors.primary,
                  foreground: Colors.white,
                  icon: Icons.visibility_rounded,
                ),
              ),
            _picker(
              players: players.where((p) => p['id'] != meId).toList(),
              selected: _picks,
              title: 'اختار لاعب تعرف دورو',
              onTap: _togglePick,
              onConfirm: _picks.isEmpty
                  ? null
                  : () => _act({'step': 'seer', 'target': _picks.first}),
            ),
          ],
        );
      case 'witch':
        final victimList = [
          for (final e in (you['witchVictims'] as List?) ?? const [])
            if (e is Map) Map<String, dynamic>.from(e),
        ];
        final victimIds = {for (final v in victimList) '${v['id']}'};
        final healLeft = you['healLeft'] == true;
        final killLeft = you['killLeft'] == true;
        final poisonTargets = players
            .where((p) =>
                '${p['id']}' != meId && !victimIds.contains('${p['id']}'))
            .toList();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              victimList.isEmpty
                  ? 'ما فماش ضحية من الذياب هالليلة.'
                  : 'ضحايا الذياب: ${victimList.map((v) => v['name']).join('، ')}',
              style: const TextStyle(
                fontFamily: AppType.bodyFamily,
                fontSize: 15,
                height: 1.5,
                fontWeight: FontWeight.w700,
                color: LoupPalette.cream,
              ),
            ),
            const SizedBox(height: 10),
            if (healLeft && victimList.isNotEmpty)
              for (final v in victimList)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: LoupCta(
                    label: 'نقّذ ${v['name']}',
                    icon: Icons.healing_rounded,
                    color: AppColors.success,
                    onPressed: () => _act({
                      'step': 'witch',
                      'heal': v['id'],
                    }),
                  ),
                ),
            if (killLeft) ...[
              const SizedBox(height: 10),
              const Text(
                'ولا قتل بدواء الموت:',
                style: TextStyle(
                  fontFamily: AppType.bodyFamily,
                  fontWeight: FontWeight.w800,
                  color: LoupPalette.cream,
                ),
              ),
              _chips(
                poisonTargets,
                _picks,
                (id) {
                  setState(() {
                    _picks
                      ..clear()
                      ..add(id);
                  });
                },
              ),
              const SizedBox(height: 8),
              LoupCta(
                label: 'أكّد القتل',
                icon: Icons.science_rounded,
                color: AppColors.danger,
                foreground: Colors.white,
                onPressed: _picks.isEmpty
                    ? null
                    : () => _act({'step': 'witch', 'kill': _picks.first}),
              ),
            ],
            const SizedBox(height: 10),
            LoupGhostButton(
              label: 'مرّر',
              icon: Icons.block_rounded,
              onPressed: () => _act({'step': 'witch'}),
            ),
          ],
        );
      default:
        return _waiting(you['acted'] == true);
    }
  }

  Widget _picker({
    required List<Map<String, dynamic>> players,
    required Set<String> selected,
    required String title,
    required void Function(String id) onTap,
    VoidCallback? onConfirm,
    int min = 1,
    int max = 1,
    String confirmLabel = 'أكّد',
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontFamily: AppType.bodyFamily,
            fontSize: 15,
            height: 1.5,
            fontWeight: FontWeight.w800,
            color: LoupPalette.cream,
          ),
        ),
        const SizedBox(height: 8),
        _chips(players, selected, (id) {
          if (max == 1) {
            onTap(id);
          } else {
            if (selected.contains(id)) {
              onTap(id);
            } else if (selected.length < max) {
              onTap(id);
            }
          }
        }),
        const SizedBox(height: 12),
        LoupCta(
          label: confirmLabel,
          icon: Icons.check_rounded,
          haptic: true,
          onPressed: onConfirm,
        ),
      ],
    );
  }

  void _togglePick(String id) {
    setState(() {
      if (_picks.contains(id)) {
        _picks.remove(id);
      } else {
        _picks.add(id);
      }
    });
  }

  Widget _chips(
    List<Map<String, dynamic>> players,
    Set<String> selected,
    void Function(String id) onTap,
  ) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final p in players)
          Builder(builder: (context) {
            final on = selected.contains('${p['id']}');
            return GestureDetector(
              onTap: () => onTap('${p['id']}'),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: on ? AppColors.accentGold : LoupPalette.nightCard,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: on ? AppColors.accentGold : LoupPalette.nightLine,
                  ),
                ),
                child: Text(
                  '${p['name']}',
                  style: TextStyle(
                    fontFamily: AppType.bodyFamily,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: on ? AppColors.onAccentGold : LoupPalette.cream,
                  ),
                ),
              ),
            );
          }),
      ],
    );
  }

  // ── Morning / discuss / vote / tally ─────────────────────────────
  Widget _morning(Map<String, dynamic> state, bool night) {
    final deaths = _list(state, 'deaths');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'صباح الخير',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: AppType.displayFamily,
            fontSize: 34,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(height: 10),
        if (deaths.isEmpty)
          const Text(
            'ما مات حد الليلة. ارتاحو… ولا يمكن الذياب ما لقاوش.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: AppType.bodyFamily,
              fontSize: 15,
              height: 1.5,
              color: AppColors.onSurfaceMuted,
            ),
          )
        else
          for (final d in deaths)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: LoupSectionCard(
                child: Row(
                  children: [
                    const Icon(Icons.bedtime_rounded, color: AppColors.danger),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '${d['name']} — ${d['cause']}'
                        '${_role('${d['role']}') != null ? '\n${_role('${d['role']}')!.title}' : ''}',
                        style: const TextStyle(
                          fontFamily: AppType.bodyFamily,
                          fontSize: 15,
                          height: 1.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        const SizedBox(height: 6),
        Text(
          'النقاش يبدا بعد ${_mmss(_left(state))}',
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontFamily: AppType.bodyFamily,
            fontSize: 13,
            color: AppColors.onSurfaceMuted,
          ),
        ),
      ],
    );
  }

  Widget _discuss(Map<String, dynamic> state, bool night) {
    final players = _list(state, 'players');
    final you = _you;
    final isHost = you != null && '${state['host']}' == '${you['id']}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const LoupChipLabel(
              label: 'نقاش',
              background: AppColors.primary,
              foreground: Colors.white,
              icon: Icons.forum_rounded,
            ),
            const Spacer(),
            LoupChipLabel(
              label: _mmss(_left(state)),
              background: AppColors.primary,
              foreground: Colors.white,
              icon: Icons.timer_outlined,
            ),
          ],
        ),
        const SizedBox(height: 12),
        const Text(
          'شكون الذيب في نظرك؟ هدر، دافع على روحك، وسمّع للباقي.',
          style: TextStyle(
            fontFamily: AppType.bodyFamily,
            fontSize: 16,
            height: 1.6,
            fontWeight: FontWeight.w700,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(height: 12),
        for (final p in players)
          if (p['alive'] != false)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _playerRow(
                p,
                false,
                isYou: '${you?['id']}' == '${p['id']}',
              ),
            ),
        const SizedBox(height: 12),
        if (isHost)
          LoupCta(
            label: 'خلّص النقاش وابدأ التصويت',
            icon: Icons.how_to_vote_rounded,
            haptic: true,
            onPressed: () => _client?.skip(),
          ),
      ],
    );
  }

  Widget _voteBody(Map<String, dynamic> state, bool night) {
    final you = _you;
    final hasVoted = you?['voted'] == true;
    final canVote = you?['canVote'] != false;
    final weight = (you?['voteWeight'] as num?)?.toInt() ?? 1;
    final players = _list(state, 'players')
        .where((p) => p['alive'] != false && '${p['id']}' != '${you?['id']}')
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            LoupChipLabel(
              label: state['tieIds'] != null ? 'تصويت ثاني' : 'تصويت',
              background: AppColors.primary,
              foreground: Colors.white,
              icon: Icons.how_to_vote_rounded,
            ),
            const Spacer(),
            LoupChipLabel(
              label: _mmss(_left(state)),
              background: AppColors.primary,
              foreground: Colors.white,
              icon: Icons.timer_outlined,
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          !canVote
              ? 'إنت الغشيم المنكشف: ما عادش عندك صوت في التصويت.'
              : (hasVoted
                  ? 'صوّتت. تسنّى الباقي.'
                  : (weight > 1
                      ? 'اختار. صوتك يتحسب بزوز (المختار).'
                      : 'اختار. الصوت ما يتبدّلش.')),
          style: const TextStyle(
            fontFamily: AppType.bodyFamily,
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(height: 12),
        for (final p in players)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: GestureDetector(
              onTap: hasVoted || !canVote ? null : () => _vote('${p['id']}'),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Row(
                  children: [
                    LoupAvatar(
                      name: '${p['name']}',
                      seed: '${p['id']}'.hashCode,
                      size: 38,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '${p['name']}',
                        style: const TextStyle(
                          fontFamily: AppType.bodyFamily,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    if ((p['votes'] as num? ?? 0) > 0)
                      LoupChipLabel(
                        label: '${p['votes']}',
                        background: AppColors.surfaceSunken,
                        foreground: AppColors.primary,
                      ),
                    if (p['voted'] == true)
                      const Padding(
                        padding: EdgeInsets.only(right: 6),
                        child: Icon(Icons.check_circle_rounded,
                            size: 18, color: AppColors.success),
                      ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _tally(Map<String, dynamic> state, bool night) {
    final tally = _list(state, 'lastTally');
    final deaths = _list(state, 'deaths');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'نتيجة التصويت',
          style: TextStyle(
            fontFamily: AppType.displayFamily,
            fontSize: 28,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(height: 10),
        for (final t in tally)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${t['name']}',
                    style: const TextStyle(
                      fontFamily: AppType.bodyFamily,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                LoupChipLabel(
                  label: '${t['votes']} صوت',
                  background: AppColors.primary,
                  foreground: Colors.white,
                ),
              ],
            ),
          ),
        if (tally.isEmpty)
          const Text(
            'ما تصوّت حد.',
            style: TextStyle(fontFamily: AppType.bodyFamily),
          ),
        if (deaths.isNotEmpty) ...[
          const SizedBox(height: 10),
          for (final d in deaths)
            Text(
              '${d['name']} خرج من الحومة.'
              '${_role('${d['role']}') != null ? ' (${_role('${d['role']}')!.title})' : ''}',
              style: const TextStyle(
                fontFamily: AppType.bodyFamily,
                fontSize: 15,
                height: 1.5,
                fontWeight: FontWeight.w700,
                color: AppColors.danger,
              ),
            ),
        ],
        if (state['exposedIdiot'] is Map) ...[
          const SizedBox(height: 10),
          Text(
            '${(state['exposedIdiot'] as Map)['name']} هو الغشيم! '
            'ما ماتش، أما ما عادش عندو صوت.',
            style: const TextStyle(
              fontFamily: AppType.bodyFamily,
              fontSize: 15,
              height: 1.5,
              fontWeight: FontWeight.w800,
              color: AppColors.primary,
            ),
          ),
        ],
        const SizedBox(height: 12),
        Text(
          'الليلة الجاية بعد ${_mmss(_left(state))}',
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontFamily: AppType.bodyFamily,
            fontSize: 13,
            color: AppColors.onSurfaceMuted,
          ),
        ),
      ],
    );
  }

  // ── Hunter / result ──────────────────────────────────────────────
  Widget _hunter(Map<String, dynamic> state, bool night) {
    final you = _you ?? const <String, dynamic>{};
    final shooter = you['isHunterShooter'] == true;
    final players = _list(state, 'players')
        .where((p) => p['alive'] != false && '${p['id']}' != '${you['id']}')
        .toList();
    if (!shooter) {
      return const Column(
        children: [
          Icon(Icons.gps_fixed_rounded, color: AppColors.accentGold, size: 36),
          SizedBox(height: 8),
          Text(
            'الصيّاد ياخذ آخر طلقة… تسنّى.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: AppType.bodyFamily,
              fontSize: 15,
              color: LoupPalette.creamMuted,
            ),
          ),
        ],
      );
    }
    return _picker(
      players: players,
      selected: _picks,
      title: 'آخر طلقة: اختار لاعب يموت معاك، ولا مرّر.',
      onTap: _togglePick,
      onConfirm: () => _client?.hunterShoot(
        _picks.isEmpty ? null : _picks.first,
      ),
      confirmLabel: _picks.isEmpty ? 'مرّر' : 'ضرب',
    );
  }

  Widget _result(Map<String, dynamic> state, bool night) {
    final you = _you;
    final isHost = you != null && '${state['host']}' == '${you['id']}';
    final result = state['result'];
    final resultMap = result is Map ? Map<String, dynamic>.from(result) : null;
    final all = resultMap == null
        ? const <Map<String, dynamic>>[]
        : _list(resultMap, 'allRoles');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          _winnerLabel(resultMap?['winner'] as String?),
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: AppType.displayFamily,
            fontSize: 38,
            height: 1.3,
            color: night ? AppColors.accentGold : AppColors.primary,
          ),
        ),
        const SizedBox(height: 12),
        for (final p in all)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _playerRow(p, night),
          ),
        const SizedBox(height: 12),
        ShareResultButton(
          game: 'ذيب في الحومة',
          teams: [_winnerLabel(resultMap?['winner'] as String?)],
          scores: [
            all.where((p) => p['alive'] != true).length,
          ],
          winner: _winnerLabel(resultMap?['winner'] as String?),
          extra: 'أونلاين · ${all.length} لاعبين',
          variant: BigButtonVariant.gold,
        ),
        const SizedBox(height: 8),
        if (isHost)
          LoupCta(
            label: 'لعبة جديدة',
            icon: Icons.refresh_rounded,
            haptic: true,
            onPressed: () => _client?.again(),
          ),
      ],
    );
  }
}
