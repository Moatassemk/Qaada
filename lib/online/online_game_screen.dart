import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../games/game_ui.dart';
import '../theme.dart';
import '../utils/feedback.dart';
import 'room_client.dart';

const String defaultServer = String.fromEnvironment(
  'QAADA_SERVER',
  defaultValue: 'wss://qaada-online.onrender.com',
);

/// «برّا السالفة» أونلاين: غرفة بكود، وكل لاعب على تليفونه.
class OnlineGameScreen extends StatefulWidget {
  const OnlineGameScreen({super.key, this.previewState});

  /// للاختبارات برك: تبدأ الشاشة بـ state جاهز بلا اتصال.
  final Map<String, dynamic>? previewState;

  @override
  State<OnlineGameScreen> createState() => _OnlineGameScreenState();
}

class _OnlineGameScreenState extends State<OnlineGameScreen> {
  final _name = TextEditingController();
  final _server = TextEditingController(text: defaultServer);
  final _code = TextEditingController();

  RoomClient? _client;
  StreamSubscription<Map<String, dynamic>>? _stateSub;
  StreamSubscription<String>? _errorSub;
  Timer? _ticker;
  Map<String, dynamic>? _state;
  String? _error;
  bool _busy = false;
  bool _revealed = false;

  @override
  void initState() {
    super.initState();
    _state = widget.previewState;
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _stateSub?.cancel();
    _errorSub?.cancel();
    _client?.close();
    _name.dispose();
    _server.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _connect({required bool create}) async {
    if (_busy) return;
    final name = _name.text.trim();
    final code = _code.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'اكتب اسمك باش يعرفوك صحابك.');
      return;
    }
    if (!create && code.length != 4) {
      setState(() => _error = 'اكتب كود الغرفة (4 أرقام).');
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
      final client = await RoomClient.connect(url);
      if (!mounted) {
        await client.close();
        return;
      }
      _client = client;
      _stateSub = client.states.listen(_onState);
      _errorSub = client.errors.listen(_onError);
      _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() {});
      });
      if (create) {
        client.create(name);
      } else {
        client.join(code, name);
      }
      playHaptic(HapticFeedback.lightImpact);
    } on Object {
      if (mounted) {
        setState(() => _error =
            'ما نجّمناش نتصلو بالسيرفر. شوف الإنترنت، ولا تسنّى شوية: أول اتصال ينجّم ياخذ دقيقة.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _onState(Map<String, dynamic> state) {
    final phase = state['phase'];
    setState(() {
      if (_state != null && _state!['phase'] != phase) {
        _revealed = false;
      }
      _state = state;
      _error = null;
    });
  }

  void _onError(String message) {
    if (mounted) setState(() => _error = message);
  }

  Future<void> _leave() async {
    _ticker?.cancel();
    await _stateSub?.cancel();
    await _errorSub?.cancel();
    await _client?.close();
    if (!mounted) return;
    setState(() {
      _client = null;
      _state = null;
      _revealed = false;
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
        title: const Text('برّا السالفة أونلاين'),
        actions: [
          IconButton(
            tooltip: 'اخرج من الغرفة',
            onPressed: _leave,
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: AppSpace.densePage,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _errorBox(),
              _codeBar(state),
              const SizedBox(height: AppSpace.sm),
              Expanded(child: SingleChildScrollView(child: _phaseBody(state))),
            ],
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
          const Icon(Icons.wifi_rounded, size: 56, color: AppColors.primary),
          const SizedBox(height: AppSpace.sm),
          Text(
            'العبو برّا السالفة كل واحد على تليفونه',
            textAlign: TextAlign.center,
            style: AppType.title.copyWith(color: AppColors.onSurface),
          ),
          const SizedBox(height: AppSpace.xs),
          Text(
            'واحد يعمل غرفة ويعطي الكود لصحابو. بين 3 و8 لاعبين.',
            textAlign: TextAlign.center,
            style: AppType.bodySmall.copyWith(
              color: AppColors.onSurfaceMuted,
            ),
          ),
          const SizedBox(height: AppSpace.lg),
          _field('اسمك', _name, hint: 'مثال: مهدي'),
          const SizedBox(height: AppSpace.sm),
          _field(
            'السيرفر',
            _server,
            hint: 'ws://192.168.1.5:8080',
            direction: TextDirection.ltr,
          ),
          const SizedBox(height: AppSpace.xs),
          Text(
            'العنوان الافتراضي هو السيرفر العمومي. بدّلو كان تحب تجرّب سيرفر محلي.',
            style: AppType.label.copyWith(color: AppColors.onSurfaceMuted),
          ),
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
                child: TextField(
                  controller: _code,
                  keyboardType: TextInputType.number,
                  maxLength: 4,
                  textDirection: TextDirection.ltr,
                  textAlign: TextAlign.center,
                  style: AppType.title.copyWith(letterSpacing: 6),
                  decoration: const InputDecoration(
                    labelText: 'كود الغرفة',
                    hintText: '1234',
                    counterText: '',
                    border: OutlineInputBorder(),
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
  }) {
    return TextField(
      controller: controller,
      textDirection: direction,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        border: const OutlineInputBorder(),
      ),
    );
  }

  Widget _errorBox() {
    final error = _error;
    if (error == null) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpace.sm),
      padding: const EdgeInsets.all(AppSpace.sm),
      decoration: BoxDecoration(
        color: AppColors.danger.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Text(
        error,
        style: AppType.bodySmall.copyWith(color: AppColors.danger),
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
        InkWell(
          borderRadius: BorderRadius.circular(AppRadius.sm),
          onTap: () async {
            await Clipboard.setData(ClipboardData(text: code));
            playHaptic(HapticFeedback.selectionClick);
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('تنسخ الكود')),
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
            child: Row(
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
          ),
        ),
        const SizedBox(width: AppSpace.sm),
        Expanded(
          child: Text(
            host ? 'انت صاحب الغرفة' : 'صاحب الغرفة: ${_hostName(state)}',
            style: AppType.label.copyWith(color: AppColors.onSurfaceMuted),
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
    return switch (state['phase']) {
      'lobby' => _lobby(state),
      'reveal' => _reveal(state),
      'discuss' => _discuss(state),
      'vote' => _vote(state),
      'result' => _result(state),
      _ => const SizedBox.shrink(),
    };
  }

  Widget _players(Map<String, dynamic> state, {bool showVotes = false}) {
    final players =
        (state['players'] as List<dynamic>).cast<Map<String, dynamic>>();
    final you = state['you'] as Map<String, dynamic>?;
    return Wrap(
      spacing: AppSpace.sm,
      runSpacing: AppSpace.sm,
      children: [
        for (final player in players)
          Chip(
            backgroundColor: AppColors.surfaceRaised,
            side: const BorderSide(color: AppColors.outline),
            labelStyle: AppType.label.copyWith(
              color: AppColors.onSurface,
              fontWeight: FontWeight.w700,
            ),
            avatar: player['id'] == you?['id']
                ? const Icon(Icons.person_rounded, size: 18)
                : null,
            label: Text(
              showVotes
                  ? '${player['name']} · ${player['votes']}'
                  : '${player['name']}${player['ready'] == true ? ' · جاهز' : ''}',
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
        Text(
          'اللاعبين ($count/8)',
          style: AppType.sectionTitle.copyWith(color: AppColors.onSurface),
        ),
        const SizedBox(height: AppSpace.sm),
        _players(state),
        const SizedBox(height: AppSpace.lg),
        if (host)
          BigButton(
            label: count < 3 ? 'تسنّى 3 لاعبين على الأقل' : 'ابدا اللعبة',
            icon: Icons.play_arrow_rounded,
            onPressed: count < 3 ? null : () => _client?.start(),
          )
        else
          Text(
            'تسنّى صاحب الغرفة يبدا…',
            textAlign: TextAlign.center,
            style: AppType.body.copyWith(color: AppColors.onSurfaceMuted),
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
        Text(
          'شوف كلمتك بسرّية',
          textAlign: TextAlign.center,
          style: AppType.title.copyWith(color: AppColors.onSurface),
        ),
        const SizedBox(height: AppSpace.sm),
        PaperCard(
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
                      impostor ? 'برّا السالفة!' : word,
                      textAlign: TextAlign.center,
                      style: AppType.headline.copyWith(
                        color: impostor ? AppColors.danger : AppColors.ink,
                      ),
                    ),
            ),
          ),
        ),
        const SizedBox(height: AppSpace.md),
        if (!_revealed)
          BigButton(
            label: 'ورّيني',
            icon: Icons.visibility_rounded,
            onPressed: () => setState(() => _revealed = true),
          )
        else if (!ready)
          BigButton(
            label: 'خبّي وشفت',
            color: AppColors.success,
            icon: Icons.check_rounded,
            onPressed: () => _client?.ready(),
          )
        else
          Text(
            'تسنّى الباقي…',
            textAlign: TextAlign.center,
            style: AppType.body.copyWith(color: AppColors.onSurfaceMuted),
          ),
        const SizedBox(height: AppSpace.md),
        _players(state),
        const SizedBox(height: AppSpace.sm),
        Text(
          _remainingText(state) ?? '',
          textAlign: TextAlign.center,
          style: AppType.label.copyWith(color: AppColors.onSurfaceMuted),
        ),
      ],
    );
  }

  Widget _discuss(Map<String, dynamic> state) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: AppSpace.lg),
        const Icon(Icons.forum_rounded, size: 56, color: AppColors.primary),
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
        Text(
          _remainingText(state) ?? '',
          textAlign: TextAlign.center,
          textDirection: TextDirection.ltr,
          style: AppType.timerLarge.copyWith(color: AppColors.primary),
        ),
        const SizedBox(height: AppSpace.lg),
        _players(state),
        const SizedBox(height: AppSpace.lg),
        if (state['host'] == (state['you'] as Map<String, dynamic>?)?['id'])
          BigButton(
            label: 'خلّص النقاش',
            icon: Icons.how_to_vote_rounded,
            onPressed: () => _client?.skip(),
          ),
      ],
    );
  }

  Widget _vote(Map<String, dynamic> state) {
    final you = state['you'] as Map<String, dynamic>?;
    final players =
        (state['players'] as List<dynamic>).cast<Map<String, dynamic>>();
    final voted = you?['voted'] == true;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          voted ? 'تسنّى الباقي يصوّتو…' : 'شكون برّا السالفة؟',
          textAlign: TextAlign.center,
          style: AppType.title.copyWith(color: AppColors.ink),
        ),
        const SizedBox(height: AppSpace.xs),
        Text(
          _remainingText(state) ?? '',
          textAlign: TextAlign.center,
          textDirection: TextDirection.ltr,
          style: AppType.timerMedium.copyWith(color: AppColors.danger),
        ),
        const SizedBox(height: AppSpace.md),
        for (final player in players)
          if (player['id'] != you?['id'])
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpace.sm),
              child: PaperCard(
                onTap: voted ? null : () => _confirmVote(player),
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
                    Text(
                      player['voted'] == true ? 'صوّت' : '',
                      style: AppType.label.copyWith(
                        color: AppColors.onSurfaceMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
      ],
    );
  }

  Future<void> _confirmVote(Map<String, dynamic> player) async {
    final ok = await showDialog<bool>(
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

  Widget _result(Map<String, dynamic> state) {
    final result = state['result'] as Map<String, dynamic>? ?? {};
    final caught = result['caught'] == true;
    final you = state['you'] as Map<String, dynamic>?;
    final host = state['host'] == you?['id'];
    final tally =
        (result['tally'] as List<dynamic>? ?? []).cast<Map<String, dynamic>>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'الكلمة كانت',
          textAlign: TextAlign.center,
          style: AppType.body.copyWith(color: AppColors.onSurfaceMuted),
        ),
        Text(
          '${result['word'] ?? ''}',
          textAlign: TextAlign.center,
          style: AppType.headline.copyWith(color: AppColors.primary),
        ),
        const SizedBox(height: AppSpace.md),
        Text(
          'برّا السالفة: ${result['impostorName'] ?? ''}',
          textAlign: TextAlign.center,
          style: AppType.title.copyWith(color: AppColors.danger),
        ),
        const SizedBox(height: AppSpace.xs),
        Text(
          caught ? 'لقاوه!' : 'هرب!',
          textAlign: TextAlign.center,
          style: AppType.headline.copyWith(
            color: caught ? AppColors.success : AppColors.accentGold,
          ),
        ),
        if (tally.isNotEmpty) ...[
          const SizedBox(height: AppSpace.md),
          for (final row in tally)
            Text(
              '${row['name']}: ${row['votes']}',
              textAlign: TextAlign.center,
              style: AppType.body.copyWith(color: AppColors.onSurface),
            ),
        ],
        const SizedBox(height: AppSpace.lg),
        if (host)
          BigButton(
            label: 'دور جديد',
            icon: Icons.refresh_rounded,
            onPressed: () => _client?.start(),
          )
        else
          Text(
            'تسنّى صاحب الغرفة يبدا دور جديد',
            textAlign: TextAlign.center,
            style: AppType.bodySmall.copyWith(
              color: AppColors.onSurfaceMuted,
            ),
          ),
      ],
    );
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
