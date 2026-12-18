part of 'game_screen.dart';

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
    required this.onRestart,
    required this.onHome,
    required this.hapticsEnabled,
    required this.shareData,
  });

  final GameController controller;
  final VoidCallback onRestart;
  final VoidCallback onHome;
  final bool hapticsEnabled;
  final ResultShareData shareData;

  @override
  State<_GameOverView> createState() => _GameOverViewState();
}

class _GameOverViewState extends State<_GameOverView> {
  Timer? _winHapticTimer;

  @override
  void initState() {
    super.initState();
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
            label: 'شارك النتيجة',
            variant: BigButtonVariant.secondary,
            icon: Icons.share_rounded,
            iconPosition: IconPosition.start,
            onPressed: () => shareResultWithFeedback(context, widget.shareData),
          ),
          const SizedBox(height: AppSpace.sm),
          BigButton(
            label: 'عاود العب',
            variant: BigButtonVariant.gold,
            icon: Icons.replay_rounded,
            iconPosition: IconPosition.start,
            onPressed: widget.onRestart,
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
