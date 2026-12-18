part of 'game_screen.dart';

class _PauseOverlay extends StatelessWidget {
  const _PauseOverlay({required this.onResume, required this.onExit});

  final VoidCallback onResume;
  final VoidCallback onExit;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
            child: ModalBarrier(
              dismissible: false,
              color: AppColors.primaryDeep.withValues(alpha: 0.72),
            ),
          ),
        ),
        Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpace.xl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 340),
              child: PaperCard(
                variant: PaperCardVariant.elevated,
                animateEntrance: false,
                padding: const EdgeInsets.all(22),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.10),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.pause_rounded,
                        color: AppColors.primary,
                        size: 32,
                      ),
                    ),
                    const SizedBox(height: AppSpace.md),
                    Text(
                      'استراحة قصيرة',
                      textAlign: TextAlign.center,
                      style: AppType.headline.copyWith(
                        color: AppColors.primaryDeep,
                        fontSize: 26,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'الوقت واقف. ارتاحو شوية، وكي تكونو جاهزين كمّلو من نفس البلاصة.',
                      textAlign: TextAlign.center,
                      style: AppType.bodySmall.copyWith(
                        color: AppColors.onSurfaceMuted,
                      ),
                    ),
                    const SizedBox(height: AppSpace.lg),
                    BigButton(
                      label: 'كمّل اللعب',
                      icon: Icons.play_arrow_rounded,
                      onPressed: onResume,
                    ),
                    const SizedBox(height: AppSpace.xs),
                    TextButton(
                      onPressed: onExit,
                      child: const Text('اخرج من اللعبة'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _StealView extends StatelessWidget {
  const _StealView({required this.controller});

  final GameController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final team = c.stealTeam ?? 0;
    return Padding(
      padding: _pagePadding,
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.3,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const QaadaChechiaCompanion(
                size: 72,
                mood: QaadaChechiaCompanionMood.worried,
                phrases: ['فرصة السرقة!', 'خمّنو بسرعة!'],
                showPhrase: true,
              ),
              const Text(
                'فرصة السرقة!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 34,
                  fontWeight: FontWeight.w900,
                  color: AppColors.primaryDeep,
                ),
              ),
              const SizedBox(height: AppSpace.sm),
              Text(
                c.stealFromFoul
                    ? 'قالها! ${c.settings.teamNames[team]} ينجم يسرق نقطة بالتخمين الصحيح.'
                    : 'وفى الوقت! ${c.settings.teamNames[team]} ينجم يسرق نقطة بالتخمين الصحيح.',
                textAlign: TextAlign.center,
                style: AppType.body.copyWith(color: AppColors.primaryDeep),
              ),
              const SizedBox(height: AppSpace.lg),
              QaadaPulse(
                active: c.stealSecondsLeft <= 3,
                maxScale: 1.12,
                child: Text(
                  '${c.stealSecondsLeft}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 56,
                    fontWeight: FontWeight.w900,
                    color: AppColors.accentGold,
                  ),
                ),
              ),
              QaadaAnimatedProgress(
                value: c.stealSecondsLeft / 10,
                urgent: c.stealSecondsLeft <= 3,
                color: AppColors.accentGold,
              ),
              const SizedBox(height: AppSpace.lg),
              BigButton(
                label: 'سرقوها! +1',
                variant: BigButtonVariant.gold,
                icon: Icons.emoji_events_rounded,
                onPressed: () => c.resolveSteal(true),
              ),
              const SizedBox(height: AppSpace.md),
              BigButton(
                label: 'ما سرقوهاش',
                variant: BigButtonVariant.ghost,
                onPressed: () => c.resolveSteal(false),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// شريط صغير فوق الكارت: يبيّن آخر ضغطة ويسمح بالتراجع لثواني.
class _UndoBar extends StatelessWidget {
  const _UndoBar({
    required this.visible,
    required this.label,
    required this.onUndo,
  });

  final bool visible;
  final String label;
  final VoidCallback onUndo;

  @override
  Widget build(BuildContext context) {
    final duration = MediaQuery.disableAnimationsOf(context)
        ? AppMotion.instant
        : AppMotion.short;
    return IgnorePointer(
      ignoring: !visible,
      child: AnimatedSlide(
        offset: visible ? Offset.zero : const Offset(0, 0.4),
        duration: duration,
        curve: AppMotion.expressive,
        child: AnimatedOpacity(
          opacity: visible ? 1 : 0,
          duration: duration,
          child: Container(
            padding: const EdgeInsetsDirectional.only(start: 14, end: 2),
            constraints: const BoxConstraints(minHeight: 44),
            decoration: BoxDecoration(
              color: AppColors.primaryDeep.withValues(alpha: 0.94),
              borderRadius: BorderRadius.circular(AppRadius.pill),
              border: Border.all(
                color: AppColors.primaryDeep.withValues(alpha: 0.24),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.undo_rounded,
                  size: 16,
                  color: AppColors.primaryDeep,
                ),
                const SizedBox(width: AppSpace.xs),
                Flexible(
                  child: Text(
                    'آخر ضغطة: $label',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppType.label.copyWith(color: AppColors.primaryDeep),
                  ),
                ),
                TextButton(
                  onPressed: onUndo,
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.accentGold,
                    minimumSize: const Size(0, 44),
                    textStyle: AppType.button.copyWith(
                      color: AppColors.accentGold,
                    ),
                  ),
                  child: const Text('تراجع'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CountChip extends StatelessWidget {
  const _CountChip({
    required this.icon,
    required this.value,
    required this.color,
    required this.semanticLabel,
  });

  final IconData icon;
  final int value;
  final Color color;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel,
      child: ExcludeSemantics(
        child: Container(
          height: 34,
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: AppSpace.md,
          ),
          decoration: BoxDecoration(
            color: AppColors.primaryDeep.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(AppRadius.pill),
            border: Border.all(
              color: AppColors.primaryDeep.withValues(alpha: 0.14),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: color, size: 14),
              const SizedBox(width: 3),
              QaadaPhaseSwitcher(
                duration: AppMotion.fast,
                slide: const Offset(0, 5),
                child: Text(
                  '$value',
                  key: ValueKey<int>(value),
                  style: AppType.tally.copyWith(
                    color: AppColors.primaryDeep,
                    fontSize: 15,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TeamPill extends StatelessWidget {
  const _TeamPill({required this.name, required this.teamIndex});

  final String name;
  final int teamIndex;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 150),
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: 8,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(
          color: AppColors.primaryDeep.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          TeamMark(
            teamIndex: teamIndex,
            size: 8,
            color: AppColors.primaryDeep,
          ),
          const SizedBox(width: 4),
          Flexible(
            fit: FlexFit.tight,
            child: QaadaPhaseSwitcher(
              duration: AppMotion.fast,
              slide: const Offset(0, 5),
              child: Text(
                name,
                key: ValueKey<String>(name),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppType.label.copyWith(
                  color: AppColors.primaryDeep,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RoundOutlineButton extends StatelessWidget {
  const _RoundOutlineButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return QaadaPressable(
      haptic: true,
      child: IconButton(
        tooltip: tooltip,
        onPressed: onTap,
        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
        icon: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.sm),
            border: Border.all(
              color: AppColors.primaryDeep.withValues(alpha: 0.35),
            ),
          ),
          child: Icon(
            icon,
            color: AppColors.primaryDeep,
            size: AppIconSize.sm,
          ),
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
            targetScore: c.settings.targetScore,
          ),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: AppSpace.md),
                  QaadaChechiaCompanion(
                    size: 86,
                    mood: c.reachedTarget || c.turnNet >= 0
                        ? QaadaChechiaCompanionMood.celebrate
                        : QaadaChechiaCompanionMood.worried,
                    phrases: const ['نتيجة الدور!', 'يلا اللي بعدو!'],
                    showPhrase: true,
                  ),
                  Text(
                    c.reachedTarget ? 'وصلتو للهدف!' : 'نتيجة الدور',
                    textAlign: TextAlign.center,
                    style: AppType.headline.copyWith(
                      color: c.reachedTarget
                          ? AppColors.success
                          : AppColors.onSurface,
                    ),
                  ),
                  const SizedBox(height: AppSpace.xs),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      c.currentTeamName,
                      textAlign: TextAlign.center,
                      style: AppType.title.copyWith(
                        color: _teamColor(c.currentTeam),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpace.md),
                  Container(
                    padding: AppSpace.card,
                    decoration: BoxDecoration(
                      color: c.reachedTarget
                          ? AppColors.accentGold.withValues(alpha: 0.15)
                          : AppColors.surfaceRaised,
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                      border: Border.all(
                        color: c.reachedTarget
                            ? AppColors.accentGold
                            : AppColors.outline,
                        width:
                            c.reachedTarget ? AppStroke.md : AppStroke.hairline,
                      ),
                      boxShadow: c.reachedTarget
                          ? AppShadows.glowGold
                          : AppElevation.level2,
                    ),
                    child: Column(
                      children: [
                        Text(
                          'هذا الدور',
                          style: AppType.label.copyWith(
                            color: AppColors.onSurfaceMuted,
                          ),
                        ),
                        QaadaCountUp(
                          value: c.turnNet,
                          fromZero: true,
                          signed: true,
                          semanticLabel:
                              'نتيجة الدور ${signedNumber(c.turnNet)}',
                          style: AppType.score.copyWith(
                            color: c.turnNet >= 0
                                ? AppColors.success
                                : AppColors.danger,
                          ),
                        ),
                        const Divider(height: AppSpace.lg),
                        _StatRow(
                          label: 'صحيح',
                          value: '${c.turnCorrect}',
                          color: AppColors.success,
                        ),
                        const SizedBox(height: AppSpace.xs),
                        _StatRow(
                          label: 'فوّت',
                          value: '${c.turnSkipped}',
                          color: AppColors.danger,
                        ),
                        if (c.turnFouls > 0) ...[
                          const SizedBox(height: AppSpace.xs),
                          _StatRow(
                            label: 'قالها الفريق الآخر',
                            value: '${c.turnFouls}',
                            color: AppColors.danger,
                          ),
                        ],
                        const Divider(height: AppSpace.lg),
                        _StatRow(
                          label: 'مجموع الفريق',
                          value: '${c.scores[c.currentTeam]}',
                          color: _teamColor(c.currentTeam),
                          bold: true,
                        ),
                      ],
                    ),
                  ),
                  if (c.reachedTarget) ...[
                    const SizedBox(height: AppSpace.md),
                    Container(
                      padding: const EdgeInsets.all(AppSpace.sm),
                      decoration: BoxDecoration(
                        color: AppColors.success.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        border: Border.all(color: AppColors.success),
                      ),
                      child: Text(
                        'الفريق وصل للهدف! شوفو النتيجة النهائية.',
                        textAlign: TextAlign.center,
                        style: AppType.bodyStrong.copyWith(
                          color: AppColors.success,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpace.md),
          BigButton(
            label: c.reachedTarget ? 'شوف النتيجة' : 'الدور الجاي',
            variant: BigButtonVariant.primary,
            icon: directionalForwardIcon(Directionality.of(context)),
            iconTextDirection: TextDirection.ltr,
            iconPosition: IconPosition.end,
            onPressed: c.continueAfterTurn,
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
    final style = (bold ? AppType.title : AppType.bodyStrong).copyWith(
      color: color,
    );
    return QaadaEntrance(
      index: label.length % 4,
      offset: const Offset(0, 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: style,
            ),
          ),
          const SizedBox(width: AppSpace.sm),
          Flexible(
            child: QaadaPhaseSwitcher(
              duration: AppMotion.fast,
              slide: const Offset(0, 5),
              child: Text(
                value,
                key: ValueKey<String>(value),
                textAlign: TextAlign.end,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: style,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// نهاية اللعبة: الرابح + تحدّي للخاسرين
// ---------------------------------------------------------------------------

class _GameOverView extends StatefulWidget {
  const _GameOverView({
    required this.controller,
    required this.gameTitle,
    required this.onRestart,
    required this.onHome,
    required this.hapticsEnabled,
  });

  final GameController controller;
  final String gameTitle;
  final VoidCallback onRestart;
  final VoidCallback onHome;
  final bool hapticsEnabled;

  @override
  State<_GameOverView> createState() => _GameOverViewState();
}

class _GameOverViewState extends State<_GameOverView> {
  Timer? _winHapticTimer;

  @override
  void initState() {
    super.initState();
    final c = widget.controller;
    final winnerIndex = c.winner;
    unawaited(
      recordGameResult(
        game: widget.gameTitle,
        teams: List<String>.of(c.settings.teamNames),
        scores: List<int>.of(c.scores),
        winner: winnerIndex == null
            ? null
            : c.settings.teamNames[winnerIndex],
      ),
    );
    if (widget.hapticsEnabled) {
      HapticFeedback.mediumImpact().catchError((Object _) {});
      _winHapticTimer = Timer(AppMotion.winHapticSpacing, () {
        if (mounted && widget.hapticsEnabled) {
          HapticFeedback.mediumImpact().catchError((Object _) {});
        }
      });
    }
  }

  @override
  void dispose() {
    _winHapticTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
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
                  const SizedBox(height: AppSpace.sm),
                  const Center(
                    child: QaadaChechiaCompanion(
                      size: 150,
                      mood: QaadaChechiaCompanionMood.celebrate,
                      phrases: ['مبروك!', 'اللمّة ربحت!', 'دور آخر؟'],
                      showPhrase: true,
                    ),
                  ),
                  const SizedBox(height: AppSpace.md),
                  Text(
                    'مبروك للفريق',
                    textAlign: TextAlign.center,
                    style: AppType.title.copyWith(
                      color: AppColors.onSurface,
                    ),
                  ),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      c.settings.teamNames[winner],
                      textAlign: TextAlign.center,
                      style: AppType.teamName.copyWith(
                        color: _teamColor(winner),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpace.xl),
                  ScoreBoard(
                    teamNames: c.settings.teamNames,
                    scores: c.scores,
                    currentTeam: winner,
                    targetScore: c.settings.targetScore,
                  ),
                  const SizedBox(height: AppSpace.xl),
                  QaadaPhaseSwitcher(
                    duration: AppMotion.phase,
                    slide: const Offset(0, 16),
                    child: _DareCard(
                      key: ValueKey<String>(c.dare),
                      losers: losers.join(' و '),
                      dare: c.dare,
                      onReroll: c.rerollDare,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpace.md),
          BigButton(
            label: 'عاود العب',
            variant: BigButtonVariant.gold,
            icon: Icons.replay_rounded,
            iconPosition: IconPosition.start,
            onPressed: widget.onRestart,
          ),
          const SizedBox(height: AppSpace.sm),
          ShareResultButton(
            game: widget.gameTitle,
            teams: List<String>.of(c.settings.teamNames),
            scores: List<int>.of(c.scores),
            winner: c.winner == null
                ? null
                : c.settings.teamNames[c.winner!],
          ),
          const SizedBox(height: AppSpace.sm),
          BigButton(
            label: 'ارجع للرئيسية',
            variant: BigButtonVariant.ghost,
            icon: Icons.home_rounded,
            iconPosition: IconPosition.start,
            onPressed: widget.onHome,
          ),
        ],
      ),
    );
  }
}

class _DareCard extends StatelessWidget {
  const _DareCard({
    super.key,
    required this.losers,
    required this.dare,
    required this.onReroll,
  });

  final String losers;
  final String dare;
  final VoidCallback onReroll;

  @override
  Widget build(BuildContext context) {
    return ClipPath(
      clipper: _TicketClipper(),
      child: Container(
        padding: AppSpace.card,
        decoration: BoxDecoration(
          color: AppColors.accentGold.withValues(alpha: 0.18),
          border: Border.all(color: AppColors.accentGold, width: AppStroke.md),
        ),
        child: Column(
          children: [
            Text(
              'تحدّي للخاسرين: $losers',
              textAlign: TextAlign.center,
              style: AppType.bodyStrong.copyWith(
                color: AppColors.primaryDeep,
              ),
            ),
            const SizedBox(height: AppSpace.md),
            Text(
              dare,
              textAlign: TextAlign.center,
              style: AppType.title.copyWith(color: AppColors.onSurface),
            ),
            const SizedBox(height: AppSpace.xs),
            QaadaPressable(
              haptic: true,
              child: TextButton.icon(
                onPressed: onReroll,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('تحدّي آخر'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TicketClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    const tooth = 8.0;
    final path = Path()..moveTo(0, tooth);
    for (var x = tooth; x < size.width; x += tooth * 2) {
      path.lineTo(x, 0);
      path.lineTo(x + tooth, tooth);
    }
    path.lineTo(size.width, tooth);
    path.lineTo(size.width, size.height - tooth);
    for (var x = size.width - tooth; x > 0; x -= tooth * 2) {
      path.lineTo(x, size.height);
      path.lineTo(x - tooth, size.height - tooth);
    }
    path
      ..lineTo(0, size.height - tooth)
      ..close();
    return path;
  }

  @override
  bool shouldReclip(covariant _TicketClipper oldClipper) => false;
}

/// هدف البلاغ للكارت الحالي. «على جبينك» سرّي: النص ما يتخزّنش
/// وما يظهرش في الورقة، كان معرّف الكارت. في الباقي، النص المتخزّن
/// يشمل الممنوعات/الجواب، أما المعروض في الورقة هو الكارت برك.
CardReportTarget _reportTarget(
  GameController c,
  GameCard card,
  CardPack? pack,
) {
  final gameId = pack?.id ?? c.settings.mode.name;
  final gameTitle = pack?.name ?? c.settings.mode.label;
  final context = [
    c.settings.mode.label,
    if (card.instruction != null) card.instruction!,
  ].join(' · ');
  if (c.isForehead) {
    return CardReportTarget.secret(
      gameId: gameId,
      gameTitle: gameTitle,
      cardText: card.text,
      context: context,
    );
  }
  final stored = [
    card.text,
    if (card.forbidden.isNotEmpty) 'ممنوع: ${card.forbidden.join('، ')}',
    if (card.answer != null) 'الجواب: ${card.answer}',
  ].join('\n');
  return CardReportTarget.public(
    gameId: gameId,
    gameTitle: gameTitle,
    cardText: stored,
    previewText: card.text,
    context: context,
  );
}
