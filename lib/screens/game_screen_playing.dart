part of 'game_screen.dart';

class _PlayingView extends StatefulWidget {
  const _PlayingView({
    required this.controller,
    required this.onExit,
    required this.onCorrect,
    required this.onSkipped,
  });

  final GameController controller;
  final VoidCallback onExit;
  final VoidCallback onCorrect;
  final VoidCallback onSkipped;

  @override
  State<_PlayingView> createState() => _PlayingViewState();
}

class _PlayingViewState extends State<_PlayingView> {
  double _cardExitOffset = -24;
  bool _cardSwitcherPrimed = false;
  int _scorePopSerial = 0;
  String _scorePopLabel = '+1';
  Color _scorePopColor = AppColors.success;
  Timer? _undoTimer;
  bool _undoVisible = false;
  String _undoLabel = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _cardSwitcherPrimed = true);
    });
  }

  void _markCorrect() {
    setState(() {
      _cardExitOffset = -AppMotion.cardSwapSlideDistance;
      _scorePopSerial++;
      _scorePopLabel = '+1';
      _scorePopColor = _checkLight;
    });
    widget.onCorrect();
    widget.controller.markCorrect();
    _showUndo('صحيح');
  }

  void _markSkipped() {
    setState(() {
      _cardExitOffset = AppMotion.cardSwapSlideDistance;
      _scorePopSerial++;
      _scorePopLabel = '−1';
      _scorePopColor = _skipLight;
    });
    widget.onSkipped();
    widget.controller.markSkipped();
    _showUndo('فوّت');
  }

  void _markFoul() {
    setState(() {
      _cardExitOffset = 24;
      _scorePopSerial++;
      _scorePopLabel = 'قالها! −1';
      _scorePopColor = _skipLight;
    });
    widget.controller.markFoul();
    _showUndo('قالها');
  }

  /// «تراجع» يبقى ظاهر 4 ثواني برك بعد كل ضغطة.
  void _showUndo(String label) {
    _undoTimer?.cancel();
    setState(() {
      _undoVisible = true;
      _undoLabel = label;
    });
    _undoTimer = Timer(const Duration(seconds: 4), () {
      if (mounted) setState(() => _undoVisible = false);
    });
  }

  void _undo() {
    _undoTimer?.cancel();
    if (!widget.controller.canUndo) {
      setState(() => _undoVisible = false);
      return;
    }
    widget.controller.undoLast();
    setState(() {
      _undoVisible = false;
      _cardExitOffset = 0;
    });
  }

  @override
  void dispose() {
    _undoTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final card = c.currentCard;
    final total = c.settings.turnSeconds;
    CardPack? cardPack;
    if (card != null) {
      for (final pack in c.settings.packs) {
        if (pack.taboo.contains(card) || pack.charades.contains(card)) {
          cardPack = pack;
          break;
        }
      }
    }
    final cardKey = ValueKey<int>(c.cardSerial);

    return Stack(
      children: [
        Padding(
          padding: _pagePadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              MediaQuery.withClampedTextScaling(
                maxScaleFactor: 1.2,
                child: Row(
                  children: [
                    Expanded(
                      child: Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: _TeamPill(
                          name: c.currentTeamName,
                          teamIndex: c.currentTeam,
                        ),
                      ),
                    ),
                    QaadaChechiaCompanion(
                      size: 40,
                      mood: c.secondsLeft <= 10
                          ? QaadaChechiaCompanionMood.worried
                          : QaadaChechiaCompanionMood.thinking,
                      phrases: const ['بسرعة!', 'ما تقولهاش!', 'ركّز!'],
                    ),
                    const SizedBox(width: AppSpace.xs),
                    _CountChip(
                      icon: Icons.check_rounded,
                      value: c.turnCorrect,
                      color: _checkLight,
                      semanticLabel: 'صحيح ${c.turnCorrect}',
                    ),
                    const SizedBox(width: AppSpace.xs),
                    _CountChip(
                      icon: Icons.close_rounded,
                      value: c.turnSkipped,
                      color: _skipLight,
                      semanticLabel: 'فوّت ${c.turnSkipped}',
                    ),
                    const SizedBox(width: AppSpace.sm),
                    _RoundOutlineButton(
                      icon: Icons.close_rounded,
                      tooltip: 'خروج',
                      onTap: widget.onExit,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpace.md),
              Row(
                children: [
                  MediaQuery.withClampedTextScaling(
                    maxScaleFactor: 1,
                    child: Semantics(
                      label: 'باقي ${c.secondsLeft} ثانية',
                      liveRegion: c.secondsLeft == 10 || c.secondsLeft == 5,
                      child: ExcludeSemantics(
                        child: PulsingTimer(
                          active: c.secondsLeft <= 10,
                          child: Text(
                            '${c.secondsLeft}',
                            style: AppType.countdown.copyWith(
                              fontSize: 44,
                              height: 1,
                              color: c.secondsLeft <= 10
                                  ? _skipLight
                                  : AppColors.cardFace,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpace.md),
                  Expanded(
                    child: QaadaAnimatedProgress(
                      value: total == 0 ? 0 : c.secondsLeft / total,
                      minHeight: 8,
                      urgent: c.secondsLeft <= 10,
                      color: c.secondsLeft <= 10
                          ? _skipLight
                          : AppColors.accentGold,
                      backgroundColor:
                          AppColors.cardFace.withValues(alpha: 0.18),
                    ),
                  ),
                  if (card != null)
                    ReportCardButton(
                      target: _reportTarget(c, card, cardPack),
                      color: AppColors.cardFace,
                      onSheetOpen: c.pauseTimer,
                      onSheetClose: c.resumeTimer,
                    ),
                  QaadaPressable(
                    haptic: true,
                    child: TextButton.icon(
                      onPressed: _markFoul,
                      style: TextButton.styleFrom(
                        foregroundColor: const Color(0xFFFFC2B5),
                        padding: const EdgeInsetsDirectional.symmetric(
                          horizontal: AppSpace.xs,
                        ),
                        minimumSize: const Size(0, 44),
                        textStyle: AppType.label.copyWith(
                          color: const Color(0xFFFFC2B5),
                          fontSize: 12,
                        ),
                      ),
                      icon: const Icon(Icons.gavel_rounded, size: 14),
                      label: const Text('قالها!'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.sm),
              Expanded(
                child: Column(
                  children: [
                    Expanded(
                      child: card == null || !_cardSwitcherPrimed
                          ? const SizedBox.shrink(key: ValueKey('empty'))
                          : AnimatedSwitcher(
                              duration: MediaQuery.disableAnimationsOf(context)
                                  ? AppMotion.instant
                                  : AppMotion.cardSwap,
                              switchInCurve: AppMotion.cardSwapCurve,
                              switchOutCurve: AppMotion.cardSwapCurve,
                              layoutBuilder: (currentChild, previousChildren) =>
                                  Stack(
                                alignment: Alignment.center,
                                children: [
                                  ...previousChildren,
                                  if (currentChild != null) currentChild,
                                ],
                              ),
                              transitionBuilder: (child, animation) {
                                return AnimatedBuilder(
                                  animation: animation,
                                  child: child,
                                  builder: (context, child) {
                                    final progress = animation.value;
                                    final isExiting = animation.status ==
                                        AnimationStatus.reverse;
                                    final offset = isExiting
                                        ? _cardExitOffset * (1 - progress)
                                        : AppMotion.cardSwapSlideDistance *
                                            (1 - progress);
                                    return Opacity(
                                      opacity: progress,
                                      child: Transform.translate(
                                        offset: Offset(0, offset),
                                        child: Transform.rotate(
                                          angle: (1 - progress) *
                                              (isExiting ? -0.018 : 0.018),
                                          child: Transform.scale(
                                            scale: 0.97 + 0.03 * progress,
                                            child: child,
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                );
                              },
                              child: _FlipCardWrapper(
                                key: cardKey,
                                card: card,
                                pack: cardPack,
                                onFlip: () {},
                              ),
                            ),
                    ),
                    SizedBox(
                      height: 44,
                      child: _UndoBar(
                        visible: _undoVisible,
                        label: _undoLabel,
                        onUndo: _undo,
                      ),
                    ),
                  ],
                ),
              ),
              if (c.streak >= 2 || c.isForehead) ...[
                const SizedBox(height: AppSpace.sm),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: AppSpace.sm,
                  children: [
                    if (c.streak >= 2)
                      QaadaStreakBadge(
                        streak: c.streak,
                        label: 'نار! سلسلة صحيحة',
                      ),
                    if (c.isForehead)
                      Chip(
                        label: Text('فوّت باقي: ${c.passesLeft}'),
                        avatar: const Icon(Icons.skip_next_rounded, size: 18),
                      ),
                    if (c.isForehead)
                      ChoiceChip(
                        label: const Text('تخمين أخير ×2'),
                        selected: c.doubleGuessArmed,
                        onSelected: (_) => c.armDoubleGuess(),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: AppSpace.md),
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: QaadaPressable(
                      haptic: true,
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _skipLight,
                          backgroundColor:
                              AppColors.danger.withValues(alpha: 0.20),
                          side: const BorderSide(
                            color: _skipLight,
                            width: 1.5,
                          ),
                          minimumSize: const Size(0, 64),
                          textStyle: AppType.button.copyWith(color: _skipLight),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadius.md),
                          ),
                        ),
                        onPressed: _markSkipped,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              directionalSkipIcon(Directionality.of(context)),
                              size: 20,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: const Text('فوّت \u200E−1'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpace.md),
                  Expanded(
                    flex: 3,
                    child: Stack(
                      clipBehavior: Clip.none,
                      alignment: Alignment.center,
                      children: [
                        BigButton(
                          label: 'صحيح',
                          variant: BigButtonVariant.success,
                          icon: Icons.check_rounded,
                          iconPosition: IconPosition.start,
                          onPressed: _markCorrect,
                        ),
                        if (_scorePopSerial > 0 && _scorePopLabel == '+1')
                          Positioned(
                            top: -54,
                            child: IgnorePointer(
                              child: QaadaSparkleBurst(
                                trigger: _scorePopSerial,
                                color: _checkLight,
                              ),
                            ),
                          ),
                        if (_scorePopSerial > 0)
                          PositionedDirectional(
                            start: 0,
                            end: 0,
                            top: -AppSpace.xl,
                            child: IgnorePointer(
                              child: ScorePop(
                                key: ValueKey<int>(_scorePopSerial),
                                label: _scorePopLabel,
                                color: _scorePopColor,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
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
                  color: AppColors.cardFace,
                ),
              ),
              const SizedBox(height: AppSpace.sm),
              Text(
                c.stealFromFoul
                    ? 'قالها! ${c.settings.teamNames[team]} ينجم يسرق نقطة بالتخمين الصحيح.'
                    : 'وفى الوقت! ${c.settings.teamNames[team]} ينجم يسرق نقطة بالتخمين الصحيح.',
                textAlign: TextAlign.center,
                style: AppType.body.copyWith(color: AppColors.cardFace),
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
                color: AppColors.cardFace.withValues(alpha: 0.24),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.undo_rounded,
                  size: 16,
                  color: AppColors.cardFace,
                ),
                const SizedBox(width: AppSpace.xs),
                Flexible(
                  child: Text(
                    'آخر ضغطة: $label',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppType.label.copyWith(color: AppColors.cardFace),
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
            color: AppColors.cardFace.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(AppRadius.pill),
            border: Border.all(
              color: AppColors.cardFace.withValues(alpha: 0.14),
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
                    color: AppColors.cardFace,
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
        horizontal: AppSpace.md,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(
          color: AppColors.cardFace.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          TeamMark(
            teamIndex: teamIndex,
            size: 10,
            color: AppColors.cardFace,
          ),
          const SizedBox(width: 6),
          Flexible(
            child: QaadaPhaseSwitcher(
              duration: AppMotion.fast,
              slide: const Offset(0, 5),
              child: Text(
                name,
                key: ValueKey<String>(name),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppType.label.copyWith(
                  color: AppColors.cardFace,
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
              color: AppColors.cardFace.withValues(alpha: 0.35),
            ),
          ),
          child: Icon(
            icon,
            color: AppColors.cardFace,
            size: AppIconSize.sm,
          ),
        ),
      ),
    );
  }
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
