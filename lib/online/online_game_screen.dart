import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qaada_core/impostor_rules.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/game_results.dart';
import '../games/game_ui.dart';
import '../widgets/animated_background.dart';
import '../widgets/confetti_burst.dart';
import '../widgets/fun_motion.dart';
import '../widgets/game_rules_help.dart';
import '../widgets/share_result_button.dart';
import '../theme.dart';
import '../utils/feedback.dart';
import 'invite_card.dart';
import 'invite_link.dart';
import 'room_client.dart';
import 'room_input.dart';

const String defaultServer = String.fromEnvironment(
  'QAADA_SERVER',
  defaultValue: 'wss://qaada-online.onrender.com',
);

/// «شكون ما يعرفش؟» أونلاين: غرفة بكود، وكل لاعب على تليفونه.
class OnlineGameScreen extends StatefulWidget {
  const OnlineGameScreen({
    super.key,
    this.previewState,
    this.initialCode,
    this.initialError,
  });

  /// للاختبارات برك: تبدأ الشاشة بـ state جاهز بلا اتصال.
  final Map<String, dynamic>? previewState;

  /// كود جاي من رابط دعوة `qaada://join?code=123456`.
  final String? initialCode;

  /// خطأ رابط دعوة غير صالح، يظهر مع بقاء الإدخال اليدوي.
  final String? initialError;

  @override
  State<OnlineGameScreen> createState() => _OnlineGameScreenState();
}

class _OnlineGameScreenState extends State<OnlineGameScreen> {
  final _name = TextEditingController();
  final _server = TextEditingController(text: defaultServer);
  final _code = TextEditingController();
  final _guess = TextEditingController();
  final _nameFocus = FocusNode();

  RoomClient? _client;
  StreamSubscription<Map<String, dynamic>>? _stateSub;
  StreamSubscription<String>? _errorSub;
  Timer? _ticker;
  StreamSubscription<void>? _closedSub;
  Map<String, dynamic>? _state;
  String? _error;
  bool _busy = false;
  bool _revealed = false;
  int _errorSerial = 0;
  int _revealSerial = 0;
  int _copiedSerial = 0;
  bool _reconnecting = false;
  bool _userLeft = false;
  String? _token;
  String? _roomCode;
  String? _roomName;
  String? _url;
  Map<String, String>? _saved;

  static const _pCode = 'online_code';
  static const _pToken = 'online_token';
  static const _pName = 'online_name';
  static const _pServer = 'online_server';

  @override
  void initState() {
    super.initState();
    _state = widget.previewState;
    final initialCode = normalizeRoomCode(widget.initialCode ?? '');
    if (initialCode != null) {
      _code.text = initialCode;
    }
    _error = widget.initialError;
    _loadSaved();
    if (widget.initialCode != null) {
      Future<void>.delayed(const Duration(milliseconds: 350), () {
        if (mounted && _state == null) _nameFocus.requestFocus();
      });
    }
  }

  @override
  void dispose() {
    _userLeft = true;
    _ticker?.cancel();
    _stateSub?.cancel();
    _errorSub?.cancel();
    _closedSub?.cancel();
    _client?.close();
    _name.dispose();
    _server.dispose();
    _code.dispose();
    _guess.dispose();
    _nameFocus.dispose();
    super.dispose();
  }

  Future<void> _connect({required bool create}) async {
    if (_busy) return;
    final name = normalizeRoomName(_name.text);
    final code = normalizeRoomCode(_code.text) ?? '';
    if (name.isEmpty) {
      setState(() {
        _error = 'اكتب اسمك باش يعرفوك صحابك.';
        _errorSerial++;
      });
      return;
    }
    if (!create && code.isEmpty) {
      setState(() {
        _error = 'اكتب كود الغرفة (6 أرقام).';
        _errorSerial++;
      });
      return;
    }
    String url;
    try {
      url = serverUrl(_server.text);
    } on FormatException {
      setState(() {
        _error = 'عنوان السيرفر ما يتعرفش.';
        _errorSerial++;
      });
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final client = await RoomClient.connect(url);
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
          _errorSerial++;
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _attach(RoomClient client) {
    final previous = _client;
    _client = client;
    _stateSub?.cancel();
    _errorSub?.cancel();
    _closedSub?.cancel();
    // كان فمّا اتصال قديم مازال محلول: نسكّروه. بلا هذا كل رجوع
    // يخلّي سوكيت ومؤقّت وراه، والـping والرسائل يتبعثو من الزوز.
    if (previous != null && !identical(previous, client)) {
      previous.close().catchError((Object _) {});
    }
    _stateSub = client.states.listen(_onState);
    _errorSub = client.errors.listen(_onError);
    _closedSub = client.closed.listen((_) => _onClosed());
    _ticker ??= Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  void _onState(Map<String, dynamic> state) {
    final phase = state['phase'];
    final previousPhase = _state?['phase'];
    final you = state['you'] as Map<String, dynamic>?;
    final token = you?['token'];
    if (phase == 'result' && previousPhase != 'result') {
      _recordResult(state);
    }
    setState(() {
      if (_state != null && _state!['phase'] != phase) {
        _revealed = false;
      }
      _state = state;
      _error = null;
      _reconnecting = false;
      _roomCode = '${state['code'] ?? ''}';
      if (you != null) _roomName = '${you['name'] ?? _roomName}';
      if (token is String) _token = token;
    });
    _saveSession();
  }

  void _onError(String message) {
    if (mounted) {
      setState(() {
        _error = message;
        _errorSerial++;
      });
    }
  }

  void _onClosed() {
    if (_userLeft || !mounted || _state == null) return;
    _reconnect();
  }

  /// يرجع للغرفة وحدو كي الشبكة تقطع.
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
        final client = await RoomClient.connect(
          url,
          // Render المجاني يفيق في ~60 ثانية؛ مهلة 20 ثانية كانت
          // تخلّي أول محاولة تفشل ديما بعد نوم السيرفر.
          timeout: const Duration(seconds: 90),
        );
        if (!mounted || _userLeft) {
          await client.close();
          return;
        }
        // ما نقولوش «رجعت» غير كي يجي state فعلي: سوكيت محلول ما
        // يعنيش بلي البلاصة رجعت (كود غالط، غرفة تسكّرت، بروتوكول).
        final ready = client.states
            .firstWhere((_) => true)
            .then((_) => true)
            .timeout(const Duration(seconds: 20));
        _attach(client);
        client.rejoin(code, name, _token ?? '');
        final rejected = client.errors.first.then((message) => message);
        try {
          // نسابقو: إما state (نجحنا) ولا error (رفض بسرعة). بلا هذا
          // الرفض يستنّى 20 ثانية كاملة على الفارغ.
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
          // ما جاش state: نعلمو المحاولة فاشلة ونسكّرو الاتصال الخايب.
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
      _errorSerial++;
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
      // رابط دعوة + اسم محفوظ: دخول مباشر بلا خطوات زايدة.
      if (widget.previewState == null &&
          QaadaInviteLink.isValidCode(widget.initialCode) &&
          savedName.trim().isNotEmpty &&
          _state == null) {
        await _connect(create: false);
      }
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
      // بلا تخزين: ما يمنعش اللعب.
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
    final name = _name.text.trim().isEmpty ? saved['name']! : _name.text.trim();
    final server =
        _server.text.trim().isEmpty ? saved['server']! : _server.text.trim();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final url = serverUrl(server);
      final client = await RoomClient.connect(url);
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
      playHaptic(HapticFeedback.lightImpact);
    } on Object {
      if (mounted) {
        setState(() {
          _error =
              'ما نجّمناش نتصلو بالسيرفر. شوف الإنترنت، ولا تسنّى شوية: أول اتصال ينجّم ياخذ دقيقة.';
          _errorSerial++;
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _leave() async {
    _userLeft = true;
    _ticker?.cancel();
    await _stateSub?.cancel();
    await _errorSub?.cancel();
    await _closedSub?.cancel();
    await _client?.close();
    await _clearSession();
    if (!mounted) return;
    setState(() {
      _client = null;
      _state = null;
      _revealed = false;
      _reconnecting = false;
      _saved = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = _state;
    if (state == null) {
      return GamePage(
        title: 'اللعب أونلاين',
        child: _setup(context),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            QaadaChechiaCompanion(
              size: 38,
              mood: QaadaChechiaCompanionMood.shh,
              phrases: ['ششش…', 'شكون الغريب؟', 'ركّزوا!'],
            ),
            SizedBox(width: 8),
            Flexible(
              child: Text('شكون ما يعرفش؟ — أونلاين',
                  overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
        actions: [
          GameRulesHelpButton(
            title: 'شكون ما يعرفش؟',
            color: AppColors.surfaceRaised,
          ),
          QaadaPressable(
            haptic: true,
            child: IconButton(
              tooltip: 'اخرج من الغرفة',
              onPressed: _leave,
              icon: const Icon(Icons.logout_rounded),
            ),
          ),
        ],
      ),
      body: AnimatedBackground(
        gradient: AppGradients.surface,
        child: SafeArea(
          child: Padding(
            padding: AppSpace.densePage,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _reconnectBox(),
                _errorBox(),
                _codeBar(state),
                const SizedBox(height: AppSpace.sm),
                Expanded(
                    child: SingleChildScrollView(child: _phaseBody(state))),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // قبل الاتصال
  // ---------------------------------------------------------------------------

  Widget _setup(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Center(
            child: QaadaChechiaCompanion(
              size: 92,
              mood: QaadaChechiaCompanionMood.cheer,
              phrases: ['يلا نتصلو!', 'اعمل غرفة!', 'عطي الكود لصحابك!'],
              showPhrase: true,
            ),
          ),
          const QaadaPulse(
            maxScale: 1.12,
            child: Icon(Icons.wifi_rounded, size: 40, color: AppColors.primary),
          ),
          const SizedBox(height: AppSpace.sm),
          Text(
            'العبو «شكون ما يعرفش؟» كل واحد على تليفونه',
            textAlign: TextAlign.center,
            style: AppType.title.copyWith(color: AppColors.onSurface),
          ),
          const SizedBox(height: AppSpace.xs),
          Text(
            'واحد يعمل غرفة ويدعو صحابو بـQR ولا رابط ولا كود. بين 3 و8 لاعبين.',
            textAlign: TextAlign.center,
            style: AppType.bodySmall.copyWith(
              color: AppColors.onSurfaceMuted,
            ),
          ),
          const SizedBox(height: AppSpace.lg),
          QaadaEntrance(
              index: 1,
              child: _field('اسمك', _name,
                  hint: 'مثال: مهدي', focusNode: _nameFocus)),
          const SizedBox(height: AppSpace.sm),
          QaadaEntrance(
            index: 2,
            child: _field(
              'السيرفر',
              _server,
              hint: 'ws://192.168.1.5:8080',
              direction: TextDirection.ltr,
            ),
          ),
          const SizedBox(height: AppSpace.xs),
          Text(
            'العنوان الافتراضي هو السيرفر العمومي. بدّلو كان تحب تجرّب سيرفر محلي.',
            style: AppType.label.copyWith(color: AppColors.onSurfaceMuted),
          ),
          if (_saved != null) ...[
            const SizedBox(height: AppSpace.md),
            QaadaShimmer(
              child: PaperCard(
                borderColor: AppColors.accentGold,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'عندك غرفة محلولة',
                      style: AppType.label.copyWith(
                        color: AppColors.onSurfaceMuted,
                      ),
                    ),
                    Text(
                      'كود ${_saved!['code']}',
                      textDirection: TextDirection.ltr,
                      style: AppType.title.copyWith(color: AppColors.primary),
                    ),
                    const SizedBox(height: AppSpace.sm),
                    BigButton(
                      label: 'ارجع للغرفة',
                      icon: Icons.refresh_rounded,
                      isLoading: _busy,
                      onPressed: _busy ? null : _rejoinSaved,
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: AppSpace.lg),
          BigButton(
            label: 'اعمل غرفة',
            icon: Icons.add_rounded,
            isLoading: _busy,
            onPressed: _busy ? null : () => _connect(create: true),
          ),
          const SizedBox(height: AppSpace.md),
          Row(
            children: [
              Expanded(
                child: QaadaShake(
                  trigger: _errorSerial,
                  child: TextField(
                    controller: _code,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    textDirection: TextDirection.ltr,
                    textAlign: TextAlign.center,
                    style: AppType.title.copyWith(letterSpacing: 6),
                    decoration: const InputDecoration(
                      labelText: 'كود الغرفة',
                      hintText: '123456',
                      counterText: '',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpace.sm),
              Expanded(
                child: BigButton(
                  label: 'ادخل',
                  icon: Icons.login_rounded,
                  isLoading: _busy,
                  onPressed: _busy ? null : () => _connect(create: false),
                ),
              ),
            ],
          ),
          _errorBox(),
        ],
      ),
    );
  }

  Widget _field(
    String label,
    TextEditingController controller, {
    String? hint,
    TextDirection? direction,
    FocusNode? focusNode,
  }) {
    return TextField(
      controller: controller,
      focusNode: focusNode,
      textDirection: direction,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        border: const OutlineInputBorder(),
      ),
    );
  }

  Widget _reconnectBox() {
    if (!_reconnecting) return const SizedBox.shrink();
    return QaadaPhaseSwitcher(
      duration: AppMotion.phase,
      child: Container(
        key: const ValueKey<String>('reconnecting'),
        margin: const EdgeInsets.only(bottom: AppSpace.sm),
        padding: const EdgeInsets.all(AppSpace.sm),
        decoration: BoxDecoration(
          color: AppColors.accentGold.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
        child: Row(
          children: [
            const QaadaChechiaCompanion(
              size: 36,
              mood: QaadaChechiaCompanionMood.worried,
            ),
            const SizedBox(width: AppSpace.sm),
            Expanded(
              child: Text(
                'الاتصال انقطع… نحاولو نرجعو للغرفة',
                style: AppType.bodySmall.copyWith(color: AppColors.onSurface),
              ),
            ),
            const QaadaLoadingDots(),
          ],
        ),
      ),
    );
  }

  Widget _errorBox() {
    final error = _error;
    if (error == null) return const SizedBox.shrink();
    return QaadaShake(
      trigger: _errorSerial,
      child: Container(
        margin: const EdgeInsets.only(bottom: AppSpace.sm),
        padding: const EdgeInsets.all(AppSpace.sm),
        decoration: BoxDecoration(
          color: AppColors.danger.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
        child: Semantics(
          liveRegion: true,
          child: Row(
            children: [
              const Icon(Icons.error_outline_rounded, color: AppColors.danger),
              const SizedBox(width: AppSpace.sm),
              Expanded(
                child: Text(
                  error,
                  style: AppType.bodySmall.copyWith(color: AppColors.danger),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // داخل الغرفة
  // ---------------------------------------------------------------------------

  Widget _codeBar(Map<String, dynamic> state) {
    final code = '${state['code'] ?? ''}';
    final you = state['you'] as Map<String, dynamic>?;
    final host = state['host'] == you?['id'];
    return Row(
      children: [
        QaadaPressable(
          haptic: true,
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadius.sm),
            onTap: () async {
              await Clipboard.setData(ClipboardData(text: code));
              playHaptic(HapticFeedback.selectionClick);
              if (!mounted) return;
              setState(() => _copiedSerial++);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Row(
                    children: [
                      Icon(Icons.check_circle_rounded, color: Colors.white),
                      SizedBox(width: 8),
                      Text('تنسخ الكود'),
                    ],
                  ),
                ),
              );
            },
            child: Container(
              padding: const EdgeInsetsDirectional.fromSTEB(
                AppSpace.sm,
                4,
                AppSpace.sm,
                4,
              ),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        code,
                        textDirection: TextDirection.ltr,
                        style: AppType.title.copyWith(
                          color: AppColors.primary,
                          letterSpacing: 3,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(Icons.copy_rounded, size: 16),
                    ],
                  ),
                  Positioned(
                    top: -28,
                    child: IgnorePointer(
                      child: QaadaSparkleBurst(trigger: _copiedSerial),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpace.sm),
        Expanded(
          child: QaadaPhaseSwitcher(
            duration: AppMotion.fast,
            slide: const Offset(0, 5),
            child: Text(
              host ? 'انت صاحب الغرفة' : 'صاحب الغرفة: ${_hostName(state)}',
              key: ValueKey<String>(host ? 'host' : _hostName(state)),
              style: AppType.label.copyWith(color: AppColors.onSurfaceMuted),
            ),
          ),
        ),
      ],
    );
  }

  String _hostName(Map<String, dynamic> state) {
    final hostId = state['host'];
    for (final p in (state['players'] as List<dynamic>)) {
      final player = p as Map<String, dynamic>;
      if (player['id'] == hostId) return '${player['name']}';
    }
    return '—';
  }

  Widget _phaseBody(Map<String, dynamic> state) {
    return QaadaPhaseSwitcher(
      duration: AppMotion.phase,
      slide: const Offset(0, 18),
      child: KeyedSubtree(
        key: ValueKey<Object?>(state['phase']),
        child: switch (state['phase']) {
          'lobby' => _lobby(state),
          'reveal' => _reveal(state),
          'discuss' => _discuss(state),
          'vote' => _vote(state),
          'tally' => _tally(state),
          'lastChance' => _lastChance(state),
          'result' => _result(state),
          _ => const SizedBox.shrink(),
        },
      ),
    );
  }

  Widget _players(Map<String, dynamic> state, {bool showVotes = false}) {
    final players =
        (state['players'] as List<dynamic>).cast<Map<String, dynamic>>();
    final you = state['you'] as Map<String, dynamic>?;
    return Wrap(
      spacing: AppSpace.sm,
      runSpacing: AppSpace.sm,
      children: [
        for (final (index, player) in players.indexed)
          QaadaEntrance(
            key: ValueKey<Object?>(player['id']),
            index: index,
            offset: const Offset(0, 10),
            beginScale: 0.92,
            child: QaadaSelectionPop(
              selected: player['id'] == you?['id'] ||
                  player['ready'] == true ||
                  player['voted'] == true,
              child: Chip(
                backgroundColor: player['id'] == you?['id']
                    ? AppColors.accentGold.withValues(alpha: 0.18)
                    : AppColors.surfaceRaised,
                side: const BorderSide(color: AppColors.outline),
                labelStyle: AppType.label.copyWith(
                  color: AppColors.onSurface,
                  fontWeight: FontWeight.w700,
                ),
                avatar: QaadaPhaseSwitcher(
                  duration: AppMotion.fast,
                  slide: const Offset(0, 4),
                  child: Icon(
                    player['eliminated'] == true
                        ? Icons.visibility_rounded
                        : player['online'] == false
                            ? Icons.cloud_off_rounded
                            : player['ready'] == true || player['voted'] == true
                                ? Icons.check_circle_rounded
                                : Icons.person_rounded,
                    key: ValueKey<String>(
                      '${player['online']}-${player['ready']}-${player['voted']}',
                    ),
                    size: 18,
                    color: player['online'] == false
                        ? AppColors.onSurfaceMuted
                        : AppColors.success,
                  ),
                ),
                label: QaadaPhaseSwitcher(
                  duration: AppMotion.fast,
                  slide: const Offset(0, 4),
                  child: Text(
                    showVotes
                        ? '${player['name']} · ${player['votes']}'
                        : '${player['name']}${player['eliminated'] == true ? ' · برّا اللعبة' : player['online'] == false ? ' · غير متصل' : (player['ready'] == true ? ' · جاهز' : '')}',
                    key: ValueKey<String>(
                      '${player['name']}-${player['online']}-${player['ready']}-${player['votes']}',
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _lobby(Map<String, dynamic> state) {
    final you = state['you'] as Map<String, dynamic>?;
    final host = state['host'] == you?['id'];
    final count = (state['players'] as List<dynamic>).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: AppSpace.md),
        const Center(
          child: QaadaChechiaCompanion(
            size: 92,
            mood: QaadaChechiaCompanionMood.cheer,
            phrases: ['شكون جاي؟', 'عطي الكود لصحابك!', 'قريب نبداو!'],
            showPhrase: true,
          ),
        ),
        const SizedBox(height: AppSpace.sm),
        QaadaPhaseSwitcher(
          duration: AppMotion.fast,
          slide: const Offset(0, 6),
          child: Text(
            'اللاعبين ($count/8)',
            key: ValueKey<int>(count),
            style: AppType.sectionTitle.copyWith(color: AppColors.onSurface),
          ),
        ),
        const SizedBox(height: AppSpace.xs),
        QaadaAnimatedProgress(value: count / 8, color: AppColors.primary),
        const SizedBox(height: AppSpace.sm),
        _players(state),
        const SizedBox(height: AppSpace.lg),
        QaadaInviteCard(code: '${state['code'] ?? ''}'),
        const SizedBox(height: AppSpace.lg),
        _voteTimingSelector(state, host: host),
        const SizedBox(height: AppSpace.lg),
        if (host)
          BigButton(
            label: count < 3 ? 'تسنّى 3 لاعبين على الأقل' : 'ابدا اللعبة',
            icon: Icons.play_arrow_rounded,
            onPressed: count < 3 ? null : () => _client?.start(),
          )
        else
          const QaadaStateCard(
            title: 'تسنّى صاحب الغرفة يبدا…',
            message: 'اللمّة تتجمّع، حضّر روحك للسرّية!',
            mood: QaadaChechiaCompanionMood.thinking,
            loading: true,
          ),
      ],
    );
  }

  Widget _reveal(Map<String, dynamic> state) {
    final you = state['you'] as Map<String, dynamic>?;
    if (you == null) return const SizedBox.shrink();
    final impostor = you['role'] == 'impostor';
    final ready = you['ready'] == true;
    final word = '${you['word'] ?? ''}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: QaadaChechiaCompanion(
            size: 82,
            mood: _revealed
                ? QaadaChechiaCompanionMood.cheer
                : QaadaChechiaCompanionMood.shh,
            phrases: const ['ششش…', 'وحدك توّا؟', 'ما تورّي حدّ!'],
            showPhrase: true,
          ),
        ),
        Text(
          'شوف كلمتك بسرّية',
          textAlign: TextAlign.center,
          style: AppType.title.copyWith(color: AppColors.onSurface),
        ),
        const SizedBox(height: AppSpace.sm),
        Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            QaadaPhaseSwitcher(
              duration: AppMotion.cardSwap,
              slide: const Offset(0, 20),
              child: PaperCard(
                key: ValueKey<bool>(_revealed),
                animateEntrance: false,
                borderColor: impostor ? AppColors.danger : AppColors.primary,
                child: SizedBox(
                  height: 180,
                  child: Center(
                    child: !_revealed
                        ? Text(
                            'ما تخليش حدّ يشوف\nاضغط وقت تكون وحدك',
                            textAlign: TextAlign.center,
                            style: AppType.body.copyWith(
                              color: AppColors.onSurfaceMuted,
                            ),
                          )
                        : Text(
                            impostor ? 'إنت ما تعرفش!' : word,
                            textAlign: TextAlign.center,
                            style: AppType.headline.copyWith(
                              color:
                                  impostor ? AppColors.danger : AppColors.ink,
                            ),
                          ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: -30,
              child: IgnorePointer(
                child: QaadaSparkleBurst(trigger: _revealSerial),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.md),
        if (!_revealed)
          BigButton(
            label: 'ورّيني',
            icon: Icons.visibility_rounded,
            onPressed: () => setState(() {
              _revealed = true;
              _revealSerial++;
            }),
          )
        else if (!ready)
          BigButton(
            label: 'خبّي وشفت',
            color: AppColors.success,
            icon: Icons.check_rounded,
            onPressed: () => _client?.ready(),
          )
        else
          const QaadaStateCard(
            title: 'تسنّى الباقي…',
            message: 'كل واحد يشوف كلمتو بسرّية.',
            mood: QaadaChechiaCompanionMood.shh,
            loading: true,
          ),
        const SizedBox(height: AppSpace.md),
        _players(state),
        const SizedBox(height: AppSpace.sm),
        QaadaPulse(
          active: (_remainingSeconds(state) ?? 99) <= 10,
          maxScale: 1.12,
          child: QaadaPhaseSwitcher(
            duration: AppMotion.fast,
            slide: const Offset(0, 4),
            child: Text(
              _remainingText(state) ?? '',
              key: ValueKey<String>(_remainingText(state) ?? ''),
              textAlign: TextAlign.center,
              style: AppType.label.copyWith(color: AppColors.onSurfaceMuted),
            ),
          ),
        ),
      ],
    );
  }

  Widget _discuss(Map<String, dynamic> state) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: AppSpace.md),
        const Center(
          child: QaadaChechiaCompanion(
            size: 84,
            mood: QaadaChechiaCompanionMood.thinking,
            phrases: ['شكون الغريب؟', 'اسمع مليح!', 'صوّتو بسرّية!'],
            showPhrase: true,
          ),
        ),
        const QaadaPulse(
          maxScale: 1.1,
          child: Icon(Icons.forum_rounded, size: 44, color: AppColors.primary),
        ),
        const SizedBox(height: AppSpace.sm),
        Text(
          'ناقشو وسمّعو!',
          textAlign: TextAlign.center,
          style: AppType.headline.copyWith(color: AppColors.ink),
        ),
        const SizedBox(height: AppSpace.xs),
        Text(
          'كل واحد يوصف الكلمة بجملة قصيرة. الغريب يحاول يخبّي روحو.',
          textAlign: TextAlign.center,
          style: AppType.bodySmall.copyWith(color: AppColors.onSurfaceMuted),
        ),
        const SizedBox(height: AppSpace.lg),
        QaadaPulse(
          active: (_remainingSeconds(state) ?? 99) <= 10,
          maxScale: 1.12,
          child: QaadaPhaseSwitcher(
            duration: AppMotion.fast,
            slide: const Offset(0, 6),
            child: Text(
              _remainingText(state) ?? '',
              key: ValueKey<String>(_remainingText(state) ?? ''),
              textAlign: TextAlign.center,
              textDirection: TextDirection.ltr,
              style: AppType.timerLarge.copyWith(
                color: (_remainingSeconds(state) ?? 99) <= 10
                    ? AppColors.danger
                    : AppColors.primary,
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpace.lg),
        _players(state),
        const SizedBox(height: AppSpace.lg),
        if (state['host'] == (state['you'] as Map<String, dynamic>?)?['id'])
          BigButton(
            label: switch (VoteTiming.fromWire(state['voteTiming'])) {
              VoteTiming.manual => 'نصوّتو توّة',
              VoteTiming.none => 'اكشفو الغريب',
              VoteTiming.afterEachRound => 'خلّص النقاش وصوّتو',
            },
            icon: Icons.how_to_vote_rounded,
            onPressed: () => _client?.skip(),
          )
        else if (VoteTiming.fromWire(state['voteTiming']) == VoteTiming.manual)
          const QaadaStateCard(
            title: 'وقت ما نحبّو',
            message: 'صاحب الغرفة يفتح التصويت وقت الجماعة تجهز.',
            mood: QaadaChechiaCompanionMood.thinking,
          ),
      ],
    );
  }

  Widget _vote(Map<String, dynamic> state) {
    final you = state['you'] as Map<String, dynamic>?;
    final players =
        (state['players'] as List<dynamic>).cast<Map<String, dynamic>>();
    final voted = you?['voted'] == true;
    final spectator = you?['eliminated'] == true;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: QaadaChechiaCompanion(
            size: 82,
            mood: voted
                ? QaadaChechiaCompanionMood.cheer
                : QaadaChechiaCompanionMood.thinking,
            phrases: const ['شكون تشكّ فيه؟', 'صوّت بحكمة!', 'الغريب بيناتنا!'],
            showPhrase: true,
          ),
        ),
        Text(
          spectator
              ? 'إنت برّا اللعبة، تفرّج على التصويت'
              : voted
                  ? 'تسنّى الباقي يصوّتو…'
                  : 'شكون ما يعرفش؟',
          textAlign: TextAlign.center,
          style: AppType.title.copyWith(color: AppColors.ink),
        ),
        const SizedBox(height: AppSpace.xs),
        QaadaPulse(
          active: (_remainingSeconds(state) ?? 99) <= 10,
          maxScale: 1.14,
          child: QaadaPhaseSwitcher(
            duration: AppMotion.fast,
            slide: const Offset(0, 5),
            child: Text(
              _remainingText(state) ?? '',
              key: ValueKey<String>(_remainingText(state) ?? ''),
              textAlign: TextAlign.center,
              textDirection: TextDirection.ltr,
              style: AppType.timerMedium.copyWith(color: AppColors.danger),
            ),
          ),
        ),
        const SizedBox(height: AppSpace.md),
        for (final (index, player) in players.indexed)
          if (player['id'] != you?['id'] && player['eliminated'] != true)
            QaadaEntrance(
              key: ValueKey<Object?>(player['id']),
              index: index,
              offset: const Offset(0, 14),
              beginRotation: index.isEven ? -0.01 : 0.01,
              child: Padding(
                padding: const EdgeInsets.only(bottom: AppSpace.sm),
                child: QaadaSelectionPop(
                  selected: player['voted'] == true,
                  child: PaperCard(
                    onTap:
                        voted || spectator ? null : () => _confirmVote(player),
                    child: Row(
                      children: [
                        const Icon(Icons.person_rounded),
                        const SizedBox(width: AppSpace.sm),
                        Expanded(
                          child: Text(
                            '${player['name']}',
                            style: AppType.bodyStrong.copyWith(
                              color: AppColors.onSurface,
                            ),
                          ),
                        ),
                        QaadaPhaseSwitcher(
                          duration: AppMotion.fast,
                          slide: const Offset(0, 4),
                          child: Text(
                            player['voted'] == true ? 'صوّت ✓' : '',
                            key: ValueKey<bool>(player['voted'] == true),
                            style: AppType.label.copyWith(
                              color: AppColors.success,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        if (voted) ...[
          const SizedBox(height: AppSpace.sm),
          const QaadaStateCard(
            title: 'صوتك وصل!',
            message: 'تسنّى الباقي يصوّتو…',
            mood: QaadaChechiaCompanionMood.cheer,
            loading: true,
          ),
        ],
      ],
    );
  }

  Widget _voteTimingSelector(Map<String, dynamic> state, {required bool host}) {
    final timing = VoteTiming.fromWire(state['voteTiming']);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'التصويت',
          style: AppType.sectionTitle.copyWith(color: AppColors.onSurface),
        ),
        const SizedBox(height: AppSpace.xs),
        Wrap(
          spacing: AppSpace.sm,
          runSpacing: AppSpace.sm,
          children: [
            for (final option in VoteTiming.values)
              QaadaSelectionPop(
                selected: timing == option,
                child: QaadaChoiceChip(
                  label: option.label,
                  selected: timing == option,
                  onSelected: host
                      ? (_) async {
                          _client?.setVoteTiming(option);
                          try {
                            final prefs = await SharedPreferences.getInstance();
                            await prefs.setString(
                              'impostor_vote_timing',
                              option.wireName,
                            );
                          } on Object {
                            // الاختيار يوصل للسيرفر حتى بلا تخزين محلي.
                          }
                        }
                      : null,
                ),
              ),
          ],
        ),
        if (!host)
          Text(
            'صاحب الغرفة اختار: ${timing.label}',
            style: AppType.label.copyWith(color: AppColors.onSurfaceMuted),
          ),
      ],
    );
  }

  Widget _tally(Map<String, dynamic> state) {
    final tally = (state['lastTally'] as List<dynamic>? ?? [])
        .cast<Map<String, dynamic>>();
    final outcome = state['lastOutcome'];
    final message = switch (outcome) {
      'tie' => 'تعادل! حتى حد ما خرج',
      'caught' => 'انكشف الغريب!',
      'wrongElimination' =>
        '${state['lastEliminatedName'] ?? ''} خرج… وكان يعرف الكلمة!',
      _ => 'فرز الأصوات',
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Center(
          child: QaadaChechiaCompanion(
            size: 88,
            mood: QaadaChechiaCompanionMood.thinking,
            phrases: ['نفرزو الأصوات…', 'التشويق!'],
            showPhrase: true,
          ),
        ),
        Text(
          message,
          textAlign: TextAlign.center,
          style: AppType.title.copyWith(color: AppColors.ink),
        ),
        const SizedBox(height: AppSpace.md),
        for (final (index, row) in tally.indexed)
          QaadaEntrance(
            index: index,
            child: Padding(
              padding: const EdgeInsets.only(bottom: AppSpace.sm),
              child: PaperCard(
                child: Row(
                  children: [
                    Expanded(child: Text('${row['name']}')),
                    QaadaCountUp(
                      value: row['votes'] is int ? row['votes'] as int : 0,
                      fromZero: true,
                      semanticLabel:
                          '${row['name']} عندو ${row['votes']} أصوات',
                      style: AppType.title.copyWith(color: AppColors.danger),
                    ),
                  ],
                ),
              ),
            ),
          ),
        const QaadaStateCard(
          title: 'الجولة الجاية قريب…',
          message: 'حضّرو رواحكم للنقاش.',
          mood: QaadaChechiaCompanionMood.cheer,
          loading: true,
        ),
        Text(
          _remainingText(state) ?? '',
          textAlign: TextAlign.center,
          textDirection: TextDirection.ltr,
          style: AppType.label.copyWith(color: AppColors.onSurfaceMuted),
        ),
      ],
    );
  }

  Widget _lastChance(Map<String, dynamic> state) {
    final you = state['you'] as Map<String, dynamic>?;
    final impostor = you?['role'] == 'impostor';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Center(
          child: QaadaChechiaCompanion(
            size: 92,
            mood: QaadaChechiaCompanionMood.worried,
            phrases: ['الفرصة الأخيرة!', 'ركّز…'],
            showPhrase: true,
          ),
        ),
        Text(
          'الفرصة الأخيرة',
          textAlign: TextAlign.center,
          style: AppType.headline.copyWith(color: AppColors.danger),
        ),
        Text(
          _remainingText(state) ?? '',
          textAlign: TextAlign.center,
          textDirection: TextDirection.ltr,
          style: AppType.timerLarge.copyWith(color: AppColors.danger),
        ),
        const SizedBox(height: AppSpace.md),
        if (impostor) ...[
          const Text(
            'انكشفت! اكتب اسم الحاجة وكان تخمّن صحّ تسرق الربح.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpace.md),
          TextField(
            controller: _guess,
            autofocus: true,
            textAlign: TextAlign.center,
            textInputAction: TextInputAction.done,
            onSubmitted: (value) => _client?.guess(value),
            decoration: const InputDecoration(
              hintText: 'اسم الحاجة السرّية…',
              border: OutlineInputBorder(),
              filled: true,
              fillColor: AppColors.surfaceRaised,
            ),
          ),
          const SizedBox(height: AppSpace.md),
          BigButton(
            label: 'هذا تخميني',
            color: AppColors.danger,
            icon: Icons.check_rounded,
            onPressed: () => _client?.guess(_guess.text),
          ),
        ] else
          const QaadaStateCard(
            title: 'الغريب يخمّن توّة…',
            message: 'كان يخمّن الحاجة صحّ، يسرق الربح!',
            mood: QaadaChechiaCompanionMood.shh,
            loading: true,
          ),
      ],
    );
  }

  Future<void> _confirmVote(Map<String, dynamic> player) async {
    final ok = await showQaadaDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('متأكد؟'),
        content: Text('تصوّت لـ ${player['name']}؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('لا'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('اي'),
          ),
        ],
      ),
    );
    if (ok == true) _client?.vote('${player['id']}');
  }

  void _recordResult(Map<String, dynamic> state) {
    final result = state['result'] as Map<String, dynamic>? ?? {};
    if (result['winner'] == null) return;
    final caught = result['caught'] == true;
    final guessCorrect = result['guessCorrect'] == true;
    final impostorWon = result['winner'] == 'impostor' || !caught;
    final winner = impostorWon ? 'الغريب' : 'اللمّة';
    final round = state['round'] is num ? (state['round'] as num).toInt() : 1;
    unawaited(
      recordGameResult(
        game: 'شكون ما يعرفش؟',
        teams: const ['اللمّة', 'الغريب'],
        scores: [caught ? round : 0, caught ? 0 : round],
        winner: winner,
        score: round,
        won: winner == 'اللمّة',
        detail: 'أونلاين · الجولة $round'
            '${result['word'] != null ? ' · الكلمة: ${result['word']}' : ''}'
            '${guessCorrect ? ' · بالتخمين' : ''}',
      ),
    );
  }

  Widget _result(Map<String, dynamic> state) {
    final result = state['result'] as Map<String, dynamic>? ?? {};
    final caught = result['caught'] == true;
    final noWinner = result['winner'] == null;
    final impostorWon = !noWinner && result['winner'] == 'impostor';
    final you = state['you'] as Map<String, dynamic>?;
    final host = state['host'] == you?['id'];
    final tally =
        (result['tally'] as List<dynamic>? ?? []).cast<Map<String, dynamic>>();
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: QaadaChechiaCompanion(
                size: 96,
                mood: noWinner
                    ? QaadaChechiaCompanionMood.thinking
                    : caught
                        ? QaadaChechiaCompanionMood.celebrate
                        : QaadaChechiaCompanionMood.worried,
                phrases: noWinner
                    ? const ['الكشف!', 'شكون كان الغريب؟']
                    : caught
                        ? const ['لقيناه!', 'اللمّة ربحت!']
                        : const ['هرب!', 'الدور الجاي نلقاوه!'],
                showPhrase: true,
              ),
            ),
            Text(
              'الكلمة كانت',
              textAlign: TextAlign.center,
              style: AppType.body.copyWith(color: AppColors.onSurfaceMuted),
            ),
            QaadaPhaseSwitcher(
              duration: AppMotion.phase,
              slide: const Offset(0, 12),
              child: Text(
                '${result['word'] ?? ''}',
                key: ValueKey<String>('${result['word'] ?? ''}'),
                textAlign: TextAlign.center,
                style: AppType.headline.copyWith(color: AppColors.primary),
              ),
            ),
            const SizedBox(height: AppSpace.md),
            Text(
              'اللي ما كانش يعرف: ${result['impostorName'] ?? ''}',
              textAlign: TextAlign.center,
              style: AppType.title.copyWith(color: AppColors.danger),
            ),
            if (result['guess'] != null)
              Text(
                'تخمينو كان: ${'${result['guess']}'.isEmpty ? '—' : result['guess']}',
                textAlign: TextAlign.center,
                style: AppType.bodyStrong.copyWith(color: AppColors.onSurface),
              ),
            const SizedBox(height: AppSpace.xs),
            QaadaPulse(
              maxScale: 1.08,
              child: Text(
                result['guessCorrect'] == true
                    ? 'سرق الربح بالتخمين!'
                    : noWinner
                        ? 'انكشف الغريب!'
                        : impostorWon
                            ? 'الغريب ربح!'
                            : 'اللمّة ربحت!',
                textAlign: TextAlign.center,
                style: AppType.headline.copyWith(
                  color: noWinner
                      ? AppColors.primary
                      : caught
                          ? AppColors.success
                          : AppColors.accentGold,
                ),
              ),
            ),
            if (tally.isNotEmpty) ...[
              const SizedBox(height: AppSpace.md),
              for (final (index, row) in tally.indexed)
                QaadaEntrance(
                  index: index,
                  offset: const Offset(0, 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '${row['name']}: ',
                        style:
                            AppType.body.copyWith(color: AppColors.onSurface),
                      ),
                      QaadaCountUp(
                        value: row['votes'] is int ? row['votes'] as int : 0,
                        fromZero: true,
                        semanticLabel:
                            '${row['name']} عندو ${row['votes']} أصوات',
                        style: AppType.bodyStrong.copyWith(
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
            const SizedBox(height: AppSpace.lg),
            ShareResultButton(
              game: 'شكون ما يعرفش؟',
              teams: const ['اللمّة', 'الغريب'],
              scores: noWinner
                  ? const [0, 0]
                  : [caught ? 1 : 0, caught ? 0 : 1],
              winner: noWinner
                  ? null
                  : (impostorWon ? 'الغريب' : 'اللمّة'),
              extra: 'أونلاين · الكلمة: ${result['word'] ?? '—'}',
            ),
            const SizedBox(height: 8),
            if (host)
              BigButton(
                label: 'دور جديد',
                icon: Icons.refresh_rounded,
                onPressed: () => _client?.start(),
              )
            else
              const QaadaStateCard(
                title: 'تسنّى صاحب الغرفة يبدا دور جديد',
                message: 'اللمّة مازالت سخونة!',
                mood: QaadaChechiaCompanionMood.cheer,
                loading: true,
              ),
          ],
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: ConfettiBurst(
              trigger: true,
              burstId: noWinner ? 3 : (impostorWon ? 2 : 1),
            ),
          ),
        ),
      ],
    );
  }

  int? _remainingSeconds(Map<String, dynamic> state) {
    final endsAt = state['endsAt'];
    final now = state['now'];
    if (endsAt is! int || now is! int) return null;
    final elapsed = DateTime.now().millisecondsSinceEpoch - now;
    final left = endsAt - now - elapsed;
    return left <= 0 ? 0 : left ~/ 1000;
  }

  String? _remainingText(Map<String, dynamic> state) {
    final endsAt = state['endsAt'];
    final now = state['now'];
    if (endsAt is! int || now is! int) return null;
    final elapsed = DateTime.now().millisecondsSinceEpoch - now;
    final left = endsAt - now - elapsed;
    if (left <= 0) return '00:00';
    final seconds = left ~/ 1000;
    final m = '${seconds ~/ 60}'.padLeft(2, '0');
    final s = '${seconds % 60}'.padLeft(2, '0');
    return '$m:$s';
  }
}
