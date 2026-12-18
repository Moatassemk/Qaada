import 'dart:math' as math;

import '../flutter_material.dart';
import 'package:flutter/services.dart';

import '../data/cards.dart';
import '../data/game_rules.dart';
import '../models.dart';
import '../settings.dart';
import '../settings_controller.dart';
import '../theme.dart';
import '../utils/animations.dart';
import '../widgets/animated_background.dart';
import '../widgets/fun_motion.dart';
import '../widgets/qaada_band.dart';
import '../games/game_ui.dart';
import '../utils/feedback.dart';
import 'game_screen.dart';

class SetupScreen extends StatefulWidget {
  const SetupScreen({
    super.key,
    this.initialPackIds,
    this.initialMode,
    this.title,
  });

  final List<String>? initialPackIds;
  final ChallengeMode? initialMode;
  final String? title;

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  static const int _minTeams = 2;
  static const int _maxTeams = 4;

  late final List<TextEditingController> _names;
  late ChallengeMode _mode;
  late final Set<String> _packIds;
  late int _seconds;
  late int _target;
  int _packShake = 0;
  String? _packHint;

  @override
  void initState() {
    super.initState();
    _mode = widget.initialMode ?? ChallengeMode.mixed;
    _packIds = {
      ...(widget.initialPackIds ?? [basicPack.id])
    };
    // نبداو من إعدادات اللعب الافتراضية اللي يختارها اللاعب في الإعدادات.
    final defaults = SettingsController.instance;
    _seconds = AppSettings.turnSecondsOptions.contains(defaults.turnSeconds)
        ? defaults.turnSeconds
        : 60;
    _target = AppSettings.targetScoreOptions.contains(defaults.targetScore)
        ? defaults.targetScore
        : 15;
    final teamCount = defaults.teamCount.clamp(_minTeams, _maxTeams).toInt();
    _names = [
      for (var i = 0; i < teamCount; i++)
        TextEditingController(text: 'الفريق ${i + 1}'),
    ];
  }

  @override
  void dispose() {
    for (final controller in _names) {
      controller.dispose();
    }
    super.dispose();
  }

  void _addTeam() {
    if (_names.length >= _maxTeams) return;
    playHaptic(HapticFeedback.selectionClick);
    setState(() {
      _names.add(TextEditingController(text: 'الفريق ${_names.length + 1}'));
    });
  }

  void _removeTeam(int index) {
    if (_names.length <= _minTeams) return;
    playHaptic(HapticFeedback.selectionClick);
    final removed = _names[index];
    setState(() => _names.removeAt(index));
    Future<void>.delayed(AppMotion.cardSwap, removed.dispose);
  }

  void _togglePack(String id, bool selected) {
    if (!selected && _packIds.length == 1) {
      playHaptic(HapticFeedback.heavyImpact);
      setState(() {
        _packShake++;
        _packHint = 'لازم تخلّي باك واحد على الأقل.';
      });
      return;
    }
    playHaptic(HapticFeedback.selectionClick);
    setState(() {
      _packHint = null;
      if (selected) {
        _packIds.add(id);
      } else {
        _packIds.remove(id);
      }
    });
  }

  void _start() {
    final names = <String>[
      for (var i = 0; i < _names.length; i++)
        _names[i].text.trim().isEmpty
            ? 'الفريق ${i + 1}'
            : _names[i].text.trim(),
    ];
    final fallbackId = switch (_mode) {
      ChallengeMode.taboo => 'taboo',
      ChallengeMode.charades => 'charades',
      ChallengeMode.mixed => 'taboo',
    };
    final title = widget.title ??
        (_mode == ChallengeMode.charades ? 'مثّل' : 'ما تقولهاش');
    final packIds = widget.initialPackIds;
    final gameId = gameRuleByTitle(widget.title)?.id ??
        (packIds != null && packIds.isNotEmpty && packIds.first == 'forehead'
            ? 'forehead'
            : fallbackId);
    Navigator.of(context).push(
      QaadaPageRoute<void>(
        builder: (_) => GameScreen(
          settings: GameSettings(
            teamNames: names,
            mode: _mode,
            turnSeconds: _seconds,
            targetScore: _target,
            packs: [
              for (final pack in curatedSetupPacks)
                if (_packIds.contains(pack.id)) pack,
            ],
            gameId: gameId,
            gameTitle: title,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: AnimatedBackground(
        gradient: AppGradients.surface,
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              _SetupHeader(
                title: widget.title ?? 'جهّز القعدة',
                onBack: () => Navigator.of(context).maybePop(),
              ),
              const QaadaBand(
                height: 12,
                blockWidth: 18,
                gap: 6,
                background: AppColors.surface,
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsetsDirectional.fromSTEB(
                    AppSpace.lg,
                    AppSpace.lg,
                    AppSpace.lg,
                    AppSpace.lg,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _SetupGroup(
                        index: 0,
                        title: 'الفرق',
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            AnimatedSwitcher(
                              duration:
                                  context.motionDuration(AppMotion.cardSwap),
                              switchInCurve: AppMotion.cardSwapCurve,
                              switchOutCurve: AppMotion.cardExitCurve,
                              transitionBuilder: (child, animation) =>
                                  SizeTransition(
                                sizeFactor: animation,
                                alignment: AlignmentDirectional.topCenter,
                                child: FadeTransition(
                                  opacity: animation,
                                  child: child,
                                ),
                              ),
                              child: Column(
                                key: ValueKey<int>(_names.length),
                                children: [
                                  for (var i = 0; i < _names.length; i++)
                                    _TeamNameRow(
                                      key: ObjectKey(_names[i]),
                                      index: i,
                                      controller: _names[i],
                                      canRemove: _names.length > _minTeams,
                                      onRemove: () => _removeTeam(i),
                                    ),
                                ],
                              ),
                            ),
                            if (_names.length < _maxTeams)
                              Padding(
                                padding: const EdgeInsets.only(
                                  top: AppSpace.sm,
                                ),
                                child: _AddTeamButton(onTap: _addTeam),
                              ),
                          ],
                        ),
                      ),
                      _SetupGroup(
                        index: 1,
                        title: 'نوع التحدّي',
                        child: Row(
                          children: [
                            for (final mode in const [
                              ChallengeMode.mixed,
                              ChallengeMode.charades,
                              ChallengeMode.taboo,
                            ])
                              Expanded(
                                child: Padding(
                                  padding: EdgeInsetsDirectional.only(
                                    end: mode == ChallengeMode.taboo
                                        ? 0
                                        : AppSpace.sm,
                                  ),
                                  child: _ModeTile(
                                    mode: mode,
                                    selected: _mode == mode,
                                    onTap: () => setState(() => _mode = mode),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      _SetupGroup(
                        index: 2,
                        title: 'وقت الدور',
                        child: _PillSegments<int>(
                          values: const [45, 60, 90],
                          selected: _seconds,
                          labelFor: (value) => '$value ثانية',
                          onSelected: (value) =>
                              setState(() => _seconds = value),
                        ),
                      ),
                      _SetupGroup(
                        index: 3,
                        title: 'النقاط باش تربح',
                        child: _PillSegments<int>(
                          values: const [10, 15, 20],
                          selected: _target,
                          labelFor: (value) => '$value نقطة',
                          onSelected: (value) =>
                              setState(() => _target = value),
                        ),
                      ),
                      _SetupGroup(
                        index: 4,
                        title: 'باكات الكلمات',
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            QaadaShake(
                              trigger: _packShake,
                              child: LayoutBuilder(
                                builder: (context, constraints) {
                                  final tileWidth =
                                      (constraints.maxWidth - AppSpace.sm) / 2;
                                  return Wrap(
                                    spacing: AppSpace.sm,
                                    runSpacing: AppSpace.sm,
                                    children: [
                                      for (final pack in curatedSetupPacks)
                                        SizedBox(
                                          width: tileWidth,
                                          child: _PackTile(
                                            pack: pack,
                                            selected:
                                                _packIds.contains(pack.id),
                                            onTap: () => _togglePack(
                                              pack.id,
                                              !_packIds.contains(pack.id),
                                            ),
                                          ),
                                        ),
                                    ],
                                  );
                                },
                              ),
                            ),
                            if (_packHint != null) ...[
                              const SizedBox(height: AppSpace.sm),
                              Semantics(
                                liveRegion: true,
                                child: Text(
                                  _packHint!,
                                  textAlign: TextAlign.center,
                                  style: AppType.label.copyWith(
                                    color: AppColors.danger,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpace.sm),
                    ],
                  ),
                ),
              ),
              _SetupBottomBar(
                summary:
                    '${_names.length} فرق · $_seconds ثانية · $_target نقطة',
                onStart: _start,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SetupHeader extends StatelessWidget {
  const _SetupHeader({required this.title, required this.onBack});

  final String title;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpace.lg,
        AppSpace.sm,
        AppSpace.lg,
        AppSpace.sm,
      ),
      child: Row(
        children: [
          const QaadaChechiaCompanion(
            size: 52,
            mood: QaadaChechiaCompanionMood.thinking,
            phrases: ['جهّز اللمّة!', 'شكون الفرق؟', 'اختار الباكات!'],
          ),
          const SizedBox(width: AppSpace.sm),
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppType.headline.copyWith(
                color: AppColors.primary,
                fontSize: 32,
              ),
            ),
          ),
          const SizedBox(width: AppSpace.md),
          QaadaPressable(
            haptic: true,
            child: IconButton(
              tooltip: 'رجوع',
              onPressed: onBack,
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              icon: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.surfaceRaised,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(color: AppColors.outline),
                  boxShadow: AppElevation.level1,
                ),
                child: Icon(
                  directionalBackIcon(Directionality.of(context)),
                  textDirection: TextDirection.ltr,
                  color: AppColors.primary,
                  size: AppIconSize.md,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SetupGroup extends StatelessWidget {
  const _SetupGroup({required this.title, required this.child, this.index = 0});

  final String title;
  final Widget child;
  final int index;

  @override
  Widget build(BuildContext context) {
    return QaadaEntrance(
      index: index,
      child: Padding(
        padding: const EdgeInsets.only(bottom: AppSpace.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.only(
                start: AppSpace.xs,
                bottom: AppSpace.sm,
              ),
              child: Text(
                title,
                textAlign: TextAlign.start,
                style: AppType.sectionTitle.copyWith(
                  color: AppColors.onSurface,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.all(AppSpace.md),
              decoration: BoxDecoration(
                color: AppColors.surfaceRaised,
                borderRadius: BorderRadius.circular(AppRadius.lg),
                border: Border.all(color: AppColors.outline),
                boxShadow: AppElevation.level1,
              ),
              child: child,
            ),
          ],
        ),
      ),
    );
  }
}

class _TeamNameRow extends StatelessWidget {
  const _TeamNameRow({
    super.key,
    required this.index,
    required this.controller,
    required this.canRemove,
    required this.onRemove,
  });

  final int index;
  final TextEditingController controller;
  final bool canRemove;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final color = AppTeams.color(index);
    return QaadaEntrance(
      index: index,
      offset: const Offset(0, 10),
      child: Padding(
        padding: const EdgeInsets.only(bottom: AppSpace.sm),
        child: Row(
          children: [
            QaadaPulse(
              active: canRemove,
              maxScale: 1.06,
              child: TeamMark(teamIndex: index, size: 22, color: color),
            ),
            const SizedBox(width: AppSpace.md),
            Expanded(
              child: TextField(
                controller: controller,
                maxLength: 14,
                textAlign: TextAlign.center,
                textInputAction: TextInputAction.next,
                style: AppType.bodyStrong.copyWith(
                  color: AppColors.onSurface,
                  fontSize: 15,
                ),
                decoration: InputDecoration(
                  counterText: '',
                  hintText: 'اسم الفريق',
                  fillColor: AppColors.surfaceSunken,
                  contentPadding: const EdgeInsetsDirectional.symmetric(
                    horizontal: AppSpace.md,
                    vertical: AppSpace.md,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                    borderSide: const BorderSide(
                      color: AppColors.primary,
                      width: 1.5,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpace.xs),
            SizedBox(
              width: 48,
              child: IconButton(
                tooltip: 'نحّي الفريق',
                onPressed: canRemove ? onRemove : null,
                icon: const Icon(Icons.remove_circle_outline_rounded),
                color: AppColors.onSurfaceMuted,
                disabledColor: AppColors.outline,
                iconSize: 26,
                constraints: const BoxConstraints(
                  minWidth: 48,
                  minHeight: 48,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddTeamButton extends StatelessWidget {
  const _AddTeamButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return QaadaPressable(
      haptic: true,
      child: Material(
        color: AppColors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.sm),
          child: CustomPaint(
            painter: const _DashedBorderPainter(),
            child: SizedBox(
              height: 48,
              child: Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.add_rounded,
                      size: AppIconSize.sm,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: AppSpace.xs),
                    Text(
                      'زيد فريق',
                      style: AppType.bodyStrong.copyWith(
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  const _DashedBorderPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(AppRadius.sm),
    );
    final path = Path()..addRRect(rrect);
    final paint = Paint()
      ..color = AppColors.primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    for (final metric in path.computeMetrics()) {
      for (var distance = 0.0; distance < metric.length; distance += 9) {
        canvas.drawPath(
          metric.extractPath(distance, distance + 5),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorderPainter oldDelegate) => false;
}

class _ModeTile extends StatelessWidget {
  const _ModeTile({
    required this.mode,
    required this.selected,
    required this.onTap,
  });

  final ChallengeMode mode;
  final bool selected;
  final VoidCallback onTap;

  IconData get _icon => switch (mode) {
        ChallengeMode.taboo => Icons.record_voice_over_rounded,
        ChallengeMode.charades => Icons.theater_comedy_rounded,
        ChallengeMode.mixed => Icons.shuffle_rounded,
      };

  @override
  Widget build(BuildContext context) {
    final foreground = selected ? AppColors.onPrimary : AppColors.primaryDeep;
    return QaadaSelectionPop(
      selected: selected,
      child: Semantics(
        button: true,
        selected: selected,
        label: mode.label,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: AnimatedContainer(
            duration: context.motionDuration(AppMotion.short),
            height: 88,
            padding: const EdgeInsets.symmetric(vertical: AppSpace.sm),
            decoration: BoxDecoration(
              color: selected ? AppColors.primary : AppColors.surfaceSunken,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(
                color: selected ? AppColors.primary : AppColors.outline,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(_icon, color: foreground, size: AppIconSize.md),
                const SizedBox(height: AppSpace.xs),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    mode.label,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    style: AppType.label.copyWith(
                      color: foreground,
                      fontWeight: FontWeight.w700,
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
}

class _PillSegments<T> extends StatelessWidget {
  const _PillSegments({
    required this.values,
    required this.selected,
    required this.labelFor,
    required this.onSelected,
  });

  final List<T> values;
  final T selected;
  final String Function(T value) labelFor;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surfaceSunken,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Row(
        children: [
          for (final value in values)
            Expanded(
              child: QaadaSelectionPop(
                selected: value == selected,
                child: Semantics(
                  button: true,
                  selected: value == selected,
                  label: labelFor(value),
                  child: InkWell(
                    onTap: () => onSelected(value),
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                    child: AnimatedContainer(
                      duration: context.motionDuration(AppMotion.short),
                      height: 42,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: value == selected
                            ? AppColors.primary
                            : AppColors.transparent,
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          labelFor(value),
                          style: AppType.bodyStrong.copyWith(
                            fontSize: 14,
                            color: value == selected
                                ? AppColors.onPrimary
                                : AppColors.onSurface,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _PackTile extends StatelessWidget {
  const _PackTile({
    required this.pack,
    required this.selected,
    required this.onTap,
  });

  final CardPack pack;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cardsCount = pack.taboo.length + pack.charades.length;
    final starColor =
        pack.id == 'ramadan' ? AppColors.accentGold : AppColors.primary;
    final scale = MediaQuery.textScalerOf(context).scale(1);
    return Semantics(
      button: true,
      selected: selected,
      label: pack.id == 'ramadan'
          ? 'رمضان، باك موسمي، $cardsCount كارت'
          : '${pack.name}، $cardsCount كارت',
      onTap: onTap,
      child: ExcludeSemantics(
        child: QaadaSelectionPop(
          selected: selected,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Material(
                color: selected
                    ? const Color(0xFFEAF0FC)
                    : AppColors.surfaceSunken,
                borderRadius: BorderRadius.circular(AppRadius.md),
                child: InkWell(
                  onTap: onTap,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  child: Container(
                    height: (76 + (scale - 1) * 34).clamp(76.0, 116.0),
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      AppSpace.md,
                      AppSpace.sm,
                      AppSpace.md,
                      AppSpace.sm,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      border: Border.all(
                        color: selected ? AppColors.primary : AppColors.outline,
                        width: selected ? 2 : 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: AlignmentDirectional.centerStart,
                                child: Text(
                                  pack.name,
                                  maxLines: 1,
                                  style: AppType.bodyStrong.copyWith(
                                    color: AppColors.onSurface,
                                    fontSize: 15,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 2),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: AlignmentDirectional.centerStart,
                                child: Text(
                                  pack.id == 'ramadan'
                                      ? '$cardsCount كارت • باك موسمي'
                                      : '$cardsCount كارت',
                                  maxLines: 1,
                                  style: AppType.label.copyWith(
                                    color: AppColors.onSurfaceMuted,
                                    fontSize: 11,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: AppSpace.xs),
                        CustomPaint(
                          size: const Size.square(26),
                          painter: _StarPainter(starColor),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (selected)
                PositionedDirectional(
                  end: -6,
                  top: -6,
                  child: Container(
                    width: 22,
                    height: 22,
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                      border: Border.fromBorderSide(
                        BorderSide(color: AppColors.surfaceRaised, width: 2),
                      ),
                    ),
                    child: const Icon(
                      Icons.check_rounded,
                      size: 13,
                      color: AppColors.onPrimary,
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

class _StarPainter extends CustomPainter {
  const _StarPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = size.center(Offset.zero);
    final outer = size.shortestSide / 2;
    final inner = outer * 0.42;
    final path = Path();
    for (var i = 0; i < 16; i++) {
      final radius = i.isEven ? outer : inner;
      final angle = -1.5707963267948966 + i * 0.39269908169872414;
      final point = Offset(
        centre.dx + radius * math.cos(angle),
        centre.dy + radius * math.sin(angle),
      );
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    canvas.drawPath(path..close(), Paint()..color = color);
  }

  @override
  bool shouldRepaint(_StarPainter oldDelegate) => oldDelegate.color != color;
}

class _SetupBottomBar extends StatelessWidget {
  const _SetupBottomBar({required this.summary, required this.onStart});

  final String summary;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpace.lg,
        AppSpace.sm,
        AppSpace.lg,
        AppSpace.sm,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.98),
        border: const Border(
          top: BorderSide(color: AppColors.outline),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: 24,
              child: Center(
                child: MediaQuery.withClampedTextScaling(
                  maxScaleFactor: 1.2,
                  child: QaadaPhaseSwitcher(
                    duration: AppMotion.fast,
                    slide: const Offset(0, 6),
                    child: Text(
                      summary,
                      key: ValueKey<String>(summary),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppType.label.copyWith(
                        color: AppColors.onSurfaceMuted,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            BigButton(
              label: 'يلا نبداو',
              icon: directionalForwardIcon(Directionality.of(context)),
              iconTextDirection: TextDirection.ltr,
              iconPosition: IconPosition.end,
              onPressed: onStart,
            ),
          ],
        ),
      ),
    );
  }
}
