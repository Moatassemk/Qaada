part of 'game_screen.dart';

// ---------------------------------------------------------------------------
// الاستعداد: مين دورو ونوع التحدّي
// ---------------------------------------------------------------------------

class _ReadyView extends StatefulWidget {
  const _ReadyView({required this.controller, required this.onTick});

  final GameController controller;
  final VoidCallback onTick;

  @override
  State<_ReadyView> createState() => _ReadyViewState();
}

class _ReadyViewState extends State<_ReadyView> {
  int? _countdown;
  Timer? _countdownTimer;

  void _startCountdown() {
    if (_countdown != null) return;
    setState(() => _countdown = 3);
    _playTick();
    _countdownTimer = Timer.periodic(AppMotion.countdownStep, (timer) {
      final current = _countdown;
      if (current == null) {
        timer.cancel();
        return;
      }
      if (current == 1) {
        timer.cancel();
        setState(() => _countdown = null);
        widget.controller.startTurn();
        return;
      }
      setState(() => _countdown = current - 1);
      _playTick();
    });
  }

  void _playTick() {
    widget.onTick();
    playHaptic(HapticFeedback.selectionClick);
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    return Stack(
      children: [
        Padding(
          padding: _pagePadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ScoreBoard(
                teamNames: c.settings.teamNames,
                scores: c.scores,
                currentTeam: c.currentTeam,
                targetScore: c.settings.targetScore,
              ),
              const SizedBox(height: AppSpace.md),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) => SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints:
                          BoxConstraints(minHeight: constraints.maxHeight),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const QaadaChechiaCompanion(
                              size: 82,
                              mood: QaadaChechiaCompanionMood.cheer,
                              phrases: ['يلا نبداو!', 'شكون حاضر؟', 'ركّزوا!'],
                              showPhrase: true,
                            ),
                            const SizedBox(height: AppSpace.sm),
                            QaadaTurnBanner(
                              text:
                                  'الدور ${c.turnsPlayed + 1} — ${c.currentTeamName}',
                              icon: Icons.groups_rounded,
                              color: _teamColor(c.currentTeam),
                            ),
                            const SizedBox(height: AppSpace.sm),
                            Text(
                              'الدور ${c.turnsPlayed + 1}',
                              textAlign: TextAlign.center,
                              style: AppType.title.copyWith(
                                color: AppColors.onSurface,
                              ),
                            ),
                            const SizedBox(height: AppSpace.xs),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                TeamMark(teamIndex: c.currentTeam, size: 24),
                                const SizedBox(width: AppSpace.sm),
                                Flexible(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      c.currentTeamName,
                                      textAlign: TextAlign.center,
                                      style: AppType.teamName.copyWith(
                                        color: _teamColor(c.currentTeam),
                                        fontSize: 36,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpace.lg),
                            _ModeCard(
                              kind: c.turnKind,
                              pack: c.settings.packs.length == 1
                                  ? c.settings.packs.single
                                  : null,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              BigButton(
                label: _countdown == null ? 'يلا نبداو!' : 'استعدّو',
                variant: BigButtonVariant.primary,
                icon: directionalForwardIcon(Directionality.of(context)),
                iconTextDirection: TextDirection.ltr,
                iconPosition: IconPosition.end,
                onPressed: _countdown == null ? _startCountdown : null,
              ),
            ],
          ),
        ),
        if (_countdown case final countdown?)
          Positioned.fill(
            child: IgnorePointer(
              child: ColoredBox(
                color: AppColors.surface.withValues(alpha: 0.94),
                child: Center(
                  child: QaadaCountdownPhase(value: countdown),
                ),
              ),
            ),
          ),
      ],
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
    final accent = isTaboo ? AppColors.primary : AppColors.accentGold;
    final title = isTaboo ? 'ما تقولهاش!' : 'مثّل!';
    final body = pack?.instruction ??
        (isTaboo
            ? 'اشرح الكلمة من غير الكلمات الممنوعة.'
            : 'مثّل الموقف من غير ما تحكي.');
    final scale = MediaQuery.textScalerOf(context).scale(1);
    return QaadaEntrance(
      beginRotation: isTaboo ? -0.012 : 0.012,
      child: SizedBox(
        height: (224 + (scale - 1) * 56).clamp(224.0, 300.0),
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.35,
          child: ArchFrame(
            padding: const EdgeInsetsDirectional.fromSTEB(18, 14, 18, 14),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                QaadaPulse(
                  maxScale: 1.08,
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      isTaboo
                          ? Icons.record_voice_over_rounded
                          : Icons.theater_comedy_rounded,
                      color: accent,
                      size: 26,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpace.sm),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: AppType.sectionTitle.copyWith(
                    fontSize: 26,
                    color: AppColors.onSurface,
                  ),
                ),
                const SizedBox(height: AppSpace.xs),
                Text(
                  body,
                  textAlign: TextAlign.center,
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  style: AppType.bodySmall.copyWith(
                    color: AppColors.onSurfaceMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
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
          Center(
            child: Text(
              'استعدّو',
              style: AppType.title.copyWith(color: AppColors.onSurface),
            ),
          ),
          Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                c.currentTeamName,
                textAlign: TextAlign.center,
                style: AppType.teamName.copyWith(
                  color: _teamColor(c.currentTeam),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpace.lg),
          QaadaCountdownPhase(value: c.countdown),
          const SizedBox(height: AppSpace.sm),
          Text(
            'الدور يبدا توّة…',
            textAlign: TextAlign.center,
            style: AppType.body.copyWith(color: AppColors.onSurfaceMuted),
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

class _FlipCardWrapper extends StatelessWidget {
  final GameCard card;
  final CardPack? pack;
  final VoidCallback onFlip;
  const _FlipCardWrapper({
    super.key,
    required this.card,
    required this.pack,
    required this.onFlip,
  });

  @override
  Widget build(BuildContext context) {
    final isTaboo = card.kind == CardKind.taboo;
    return FlipCard(
      duration: AppMotion.cardSwap,
      curve: AppMotion.cardSwapCurve,
      front: CardFace(card: card, pack: pack),
      back: CardFace(card: card, pack: pack, showAnswer: !isTaboo),
    );
  }
}
