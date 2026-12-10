import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../game_controller.dart';
import '../models.dart';
import '../theme.dart';
import '../utils.dart';
import '../widgets/scoreboard.dart';
import '../widgets/zellij_pattern.dart';

const EdgeInsets _pagePadding = EdgeInsets.fromLTRB(20, 8, 20, 20);

Color _teamColor(int index) =>
    AppColors.teams[index % AppColors.teams.length];

class GameScreen extends StatefulWidget {
  const GameScreen({super.key, required this.settings});

  final GameSettings settings;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late GameController _controller;

  @override
  void initState() {
    super.initState();
    _controller = GameController(widget.settings);
    WakelockPlus.enable().catchError((Object _) {});
  }

  @override
  void dispose() {
    _controller.dispose();
    WakelockPlus.disable().catchError((Object _) {});
    super.dispose();
  }

  void _restart() {
    final old = _controller;
    setState(() {
      _controller = GameController(widget.settings);
    });
    old.dispose();
  }

  Future<void> _confirmExit() async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('نخرجو من اللعبة؟'),
        content: const Text('النقاط الحالية باش تضيع.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('لا، نكمّلو'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('إيه، نخرج'),
          ),
        ],
      ),
    );
    if (leave == true && mounted) {
      Navigator.of(context).pop();
    }
  }

  Widget _buildPhase(GameController c) {
    return switch (c.phase) {
      GamePhase.ready => _ReadyView(controller: c),
      GamePhase.countdown => _CountdownView(controller: c),
      GamePhase.playing => _PlayingView(controller: c),
      GamePhase.turnEnd => _TurnEndView(controller: c),
      GamePhase.gameOver => _GameOverView(
          controller: c,
          onRestart: _restart,
          onHome: () => Navigator.of(context).popUntil((r) => r.isFirst),
        ),
    };
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _confirmExit();
      },
      child: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          final c = _controller;
          return Scaffold(
            appBar: AppBar(
              automaticallyImplyLeading: false,
              leading: IconButton(
                tooltip: 'خروج',
                icon: const Icon(Icons.close_rounded),
                onPressed: _confirmExit,
              ),
              title: Text('الهدف: ${c.settings.targetScore} نقطة'),
            ),
            body: SafeArea(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: KeyedSubtree(
                  key: ValueKey<GamePhase>(c.phase),
                  child: _buildPhase(c),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// الاستعداد: مين دورو ونوع التحدّي
// ---------------------------------------------------------------------------

class _ReadyView extends StatelessWidget {
  const _ReadyView({required this.controller});

  final GameController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Padding(
      padding: _pagePadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ScoreBoard(
            teamNames: c.settings.teamNames,
            scores: c.scores,
            currentTeam: c.currentTeam,
          ),
          const Spacer(),
          const Text(
            'دور',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
          Text(
            c.currentTeamName,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 44,
              fontWeight: FontWeight.w900,
              color: _teamColor(c.currentTeam),
            ),
          ),
          const SizedBox(height: 24),
          _ModeCard(
            kind: c.turnKind,
            pack: c.settings.packs.length == 1
                ? c.settings.packs.single
                : null,
          ),
          const Spacer(),
          const Text(
            'عدّي التليفون للّي باش يشرح، والباقي يخمّنو.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, color: AppColors.ink),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: c.startCountdown,
            child: const Text('يلّا نبداو!'),
          ),
        ],
      ),
    );
  }
}

class _ModeCard extends StatelessWidget {
  const _ModeCard({required this.kind, this.pack});

  final CardKind kind;
  final CardPack? pack;

  @override
  Widget build(BuildContext context) {
    final isTaboo = kind == CardKind.taboo;
    final color = pack != null
        ? AppColors.gold
        : (isTaboo ? AppColors.blue : AppColors.gold);
    final title = pack?.name ?? (isTaboo ? 'ما تقولهاش!' : 'مثّل!');
    final body = pack?.instruction ??
        (isTaboo
            ? 'اشرح الكلمة من غير الكلمات الممنوعة.'
            : 'مثّل الموقف من غير ما تحكي.');
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: color, width: 2),
      ),
      child: Row(
        children: [
          Icon(
            pack != null
                ? Icons.local_activity_rounded
                : (isTaboo
                    ? Icons.block_rounded
                    : Icons.theater_comedy_rounded),
            size: 40,
            color: isTaboo || pack != null
                ? AppColors.deepBlue
                : AppColors.deepBlue,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  body,
                  style: const TextStyle(fontSize: 16, color: AppColors.ink),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// العد التنازلي 3-2-1
// ---------------------------------------------------------------------------

class _CountdownView extends StatelessWidget {
  const _CountdownView({required this.controller});

  final GameController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Padding(
      padding: _pagePadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ScoreBoard(
            teamNames: c.settings.teamNames,
            scores: c.scores,
            currentTeam: c.currentTeam,
          ),
          const Spacer(),
          const Text(
            'استعدّو',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
          Text(
            c.currentTeamName,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 40,
              fontWeight: FontWeight.w900,
              color: _teamColor(c.currentTeam),
            ),
          ),
          const SizedBox(height: 24),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            transitionBuilder: (child, animation) => ScaleTransition(
              scale: Tween<double>(begin: 0.7, end: 1).animate(animation),
              child: FadeTransition(opacity: animation, child: child),
            ),
            child: Text(
              '${c.countdown}',
              key: ValueKey<int>(c.countdown),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 120,
                fontWeight: FontWeight.w900,
                color: AppColors.blue,
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'الدور يبدا توّا…',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, color: Colors.black54),
          ),
          const Spacer(),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// الدور: المؤقّت والكارت وأزرار صحيح/فوّت/قالها
// ---------------------------------------------------------------------------

Widget _flipTransition(Widget child, Animation<double> animation) {
  return AnimatedBuilder(
    animation: animation,
    builder: (context, child) {
      final angle = (1 - animation.value) * math.pi / 2;
      return Transform(
        alignment: Alignment.center,
        transform: Matrix4.identity()
          ..setEntry(3, 2, 0.001)
          ..rotateY(angle),
        child: child,
      );
    },
    child: child,
  );
}

class _PlayingView extends StatelessWidget {
  const _PlayingView({required this.controller});

  final GameController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final card = c.currentCard;
    final total = c.settings.turnSeconds;
    final timerColor = c.secondsLeft <= 10 ? AppColors.red : AppColors.blue;

    return Padding(
      padding: _pagePadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.timer_rounded, color: timerColor),
              const SizedBox(width: 8),
              Text(
                '${c.secondsLeft}',
                style: TextStyle(
                  fontSize: 36,
                  fontWeight: FontWeight.w900,
                  color: timerColor,
                ),
              ),
              const Spacer(),
              _Tally(
                icon: Icons.check_rounded,
                value: c.turnCorrect,
                color: AppColors.green,
              ),
              const SizedBox(width: 12),
              _Tally(
                icon: Icons.close_rounded,
                value: c.turnSkipped,
                color: AppColors.red,
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: c.secondsLeft / total,
              minHeight: 10,
              color: timerColor,
              backgroundColor: timerColor.withValues(alpha: 0.15),
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 240),
              transitionBuilder: _flipTransition,
              child: card == null
                  ? const SizedBox.shrink()
                  : _CardFace(
                      key: ValueKey<int>(c.cardSerial),
                      card: card,
                    ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.red,
                foregroundColor: Colors.white,
                textStyle: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                ),
              ),
              onPressed: c.markFoul,
              icon: const Icon(Icons.gavel_rounded),
              label: Text(
                c.turnFouls == 0
                    ? 'قالها! (ناقص نقطة)'
                    : 'قالها! (ناقص نقطة) • ${c.turnFouls}',
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.red,
                    side: const BorderSide(color: AppColors.red, width: 2),
                    minimumSize: const Size(0, 64),
                  ),
                  onPressed: c.markSkipped,
                  icon: const Icon(Icons.skip_next_rounded),
                  label: const Text('فوّت'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 3,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.green,
                    minimumSize: const Size(0, 64),
                  ),
                  onPressed: c.markCorrect,
                  icon: const Icon(Icons.check_rounded),
                  label: const Text('صحيح'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Tally extends StatelessWidget {
  const _Tally({
    required this.icon,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: color, size: 22),
        const SizedBox(width: 4),
        Text(
          '$value',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
      ],
    );
  }
}

class _CardFace extends StatefulWidget {
  const _CardFace({super.key, required this.card});

  final GameCard card;

  @override
  State<_CardFace> createState() => _CardFaceState();
}

class _CardFaceState extends State<_CardFace> {
  bool _showAnswer = false;

  @override
  Widget build(BuildContext context) {
    final card = widget.card;
    final isTaboo = card.kind == CardKind.taboo;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: isTaboo ? AppColors.blue : AppColors.gold,
          width: 4,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        children: [
          const Positioned.fill(
            child: ZellijPattern(color: AppColors.gold, opacity: 0.07),
          ),
          Center(
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
              Text(
                card.instruction ??
                    (isTaboo ? 'اشرح الكلمة' : 'مثّل بلا كلام'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  height: 1.35,
                  color: Colors.black54,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                card.text,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: isTaboo ? 46 : 36,
                  fontWeight: FontWeight.w900,
                  height: 1.25,
                  color: AppColors.ink,
                ),
              ),
              if (isTaboo && card.forbidden.isNotEmpty) ...[
                const SizedBox(height: 28),
                const Text(
                  'ممنوع تقول:',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.red,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final word in card.forbidden) _ForbiddenChip(word),
                  ],
                ),
              ],
              if (card.answer != null) ...[
                const SizedBox(height: 20),
                TextButton.icon(
                  onPressed: () =>
                      setState(() => _showAnswer = !_showAnswer),
                  icon: Icon(
                    _showAnswer
                        ? Icons.visibility_off_rounded
                        : Icons.visibility_rounded,
                  ),
                  label: Text(_showAnswer ? 'خبّي الجواب' : 'شوف الجواب'),
                ),
                if (_showAnswer) ...[
                  const SizedBox(height: 8),
                  Text(
                    card.answer!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      height: 1.4,
                      color: AppColors.green,
                    ),
                  ),
                ],
              ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ForbiddenChip extends StatelessWidget {
  const _ForbiddenChip(this.word);

  final String word;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.red.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.red, width: 1.5),
      ),
      child: Text(
        word,
        style: const TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w800,
          color: AppColors.red,
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// نهاية الدور
// ---------------------------------------------------------------------------

class _TurnEndView extends StatelessWidget {
  const _TurnEndView({required this.controller});

  final GameController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Padding(
      padding: _pagePadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ScoreBoard(
            teamNames: c.settings.teamNames,
            scores: c.scores,
            currentTeam: c.currentTeam,
          ),
          const Spacer(),
          Text(
            c.reachedTarget ? 'وصل للهدف!' : 'وقت خلص!',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 40,
              fontWeight: FontWeight.w900,
              color: c.reachedTarget ? AppColors.green : AppColors.ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            c.currentTeamName,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: _teamColor(c.currentTeam),
            ),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              children: [
                _StatRow(
                  label: 'صحيح',
                  value: '${c.turnCorrect}',
                  color: AppColors.green,
                ),
                const SizedBox(height: 10),
                _StatRow(
                  label: 'فوّت',
                  value: '${c.turnSkipped}',
                  color: AppColors.red,
                ),
                if (c.turnFouls > 0) ...[
                  const SizedBox(height: 10),
                  _StatRow(
                    label: 'قالها الخصم',
                    value: '${c.turnFouls}',
                    color: AppColors.red,
                  ),
                ],
                const Divider(height: 28),
                _StatRow(
                  label: 'هذا الدور',
                  value: signedNumber(c.turnNet),
                  color: AppColors.ink,
                  bold: true,
                ),
                const SizedBox(height: 10),
                _StatRow(
                  label: 'نقاط الفريق توّا',
                  value: '${c.scores[c.currentTeam]}',
                  color: _teamColor(c.currentTeam),
                  bold: true,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            c.reachedTarget
                ? 'النتيجة تتقرّر كي تكمّل الفرق الكل أدوارها.'
                : 'كل فريق يلعب نفس عدد الأدوار. الأعلى نقاط يربح.',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 14, color: Colors.black54),
          ),
          const Spacer(),
          FilledButton(
            onPressed: c.continueAfterTurn,
            child: const Text('الدور الجاي'),
          ),
        ],
      ),
    );
  }
}

class _StatRow extends StatelessWidget {
  const _StatRow({
    required this.label,
    required this.value,
    required this.color,
    this.bold = false,
  });

  final String label;
  final String value;
  final Color color;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontSize: bold ? 24 : 20,
      fontWeight: bold ? FontWeight.w900 : FontWeight.w700,
      color: color,
    );
    return Row(
      children: [
        Text(label, style: style),
        const Spacer(),
        Text(value, style: style),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// نهاية اللعبة: الرابح + تحدّي للخاسرين
// ---------------------------------------------------------------------------

class _GameOverView extends StatelessWidget {
  const _GameOverView({
    required this.controller,
    required this.onRestart,
    required this.onHome,
  });

  final GameController controller;
  final VoidCallback onRestart;
  final VoidCallback onHome;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final winner = c.winner ?? 0;
    final losers = <String>[
      for (var i = 0; i < c.teamCount; i++)
        if (i != winner) c.settings.teamNames[i],
    ];

    return Padding(
      padding: _pagePadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 8),
                  Center(
                    child: TweenAnimationBuilder<double>(
                      tween: Tween<double>(begin: 0.6, end: 1),
                      duration: const Duration(milliseconds: 280),
                      curve: Curves.easeOutBack,
                      builder: (context, value, child) =>
                          Transform.scale(scale: value, child: child),
                      child: Container(
                        width: 96,
                        height: 96,
                        decoration: const BoxDecoration(
                          color: AppColors.gold,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.emoji_events_rounded,
                          size: 56,
                          color: AppColors.deepBlue,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'مبروك للفريق',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                  Text(
                    c.settings.teamNames[winner],
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 40,
                      fontWeight: FontWeight.w900,
                      color: _teamColor(winner),
                    ),
                  ),
                  const SizedBox(height: 20),
                  ScoreBoard(
                    teamNames: c.settings.teamNames,
                    scores: c.scores,
                    currentTeam: winner,
                  ),
                  const SizedBox(height: 24),
                  _DareCard(
                    losers: losers.join(' و '),
                    dare: c.dare,
                    onReroll: c.rerollDare,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: onRestart,
            child: const Text('العب مرّة أخرى'),
          ),
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: onHome,
            child: const Text('القائمة الرئيسية'),
          ),
        ],
      ),
    );
  }
}

class _DareCard extends StatelessWidget {
  const _DareCard({
    required this.losers,
    required this.dare,
    required this.onReroll,
  });

  final String losers;
  final String dare;
  final VoidCallback onReroll;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.gold.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.gold, width: 2),
      ),
      child: Column(
        children: [
          Text(
            'تحدّي للخاسرين: $losers',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppColors.deepBlue,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            dare,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              height: 1.4,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 6),
          TextButton.icon(
            onPressed: onReroll,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('تحدّي آخر'),
          ),
        ],
      ),
    );
  }
}
