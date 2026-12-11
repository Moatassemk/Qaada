import 'package:flutter/material.dart';

import '../data/cards.dart';
import '../models.dart';
import '../theme.dart';
import '../utils/animations.dart';
import '../widgets/animated_background.dart';
import '../games/game_ui.dart';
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

  final List<TextEditingController> _names = [
    TextEditingController(text: 'الفريق 1'),
    TextEditingController(text: 'الفريق 2'),
  ];
  late ChallengeMode _mode;
  late final Set<String> _packIds;
  int _seconds = 60;
  int _target = 15;

  @override
  void initState() {
    super.initState();
    _mode = widget.initialMode ?? ChallengeMode.mixed;
    _packIds = {
      ...(widget.initialPackIds ?? [basicPack.id])
    };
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
    setState(() {
      _names.add(TextEditingController(text: 'الفريق ${_names.length + 1}'));
    });
  }

  void _removeTeam(int index) {
    if (_names.length <= _minTeams) return;
    final removed = _names[index];
    setState(() => _names.removeAt(index));
    Future<void>.delayed(AppMotion.cardSwap, removed.dispose);
  }

  void _togglePack(String id, bool selected) {
    if (!selected && _packIds.length == 1) return;
    setState(() {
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
    Navigator.of(context).push(
      QaadaPageRoute<void>(
        builder: (_) => GameScreen(
          settings: GameSettings(
            teamNames: names,
            mode: _mode,
            turnSeconds: _seconds,
            targetScore: _target,
            packs: [
              for (final pack in allPacks)
                if (_packIds.contains(pack.id)) pack,
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.title ?? 'جهّز اللعبة')),
      body: AnimatedBackground(
        gradient: AppGradients.surface,
        patternOpacity: 0.035,
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsetsDirectional.fromSTEB(
                    AppSpace.lg,
                    AppSpace.sm,
                    AppSpace.lg,
                    AppSpace.md,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _SetupGroup(
                        title: 'الفرق',
                        icon: Icons.groups_rounded,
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
                                axisAlignment: -1,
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
                              Align(
                                alignment: AlignmentDirectional.centerStart,
                                child: TextButton.icon(
                                  onPressed: _addTeam,
                                  icon: const Icon(Icons.add_rounded),
                                  label: const Text('زيد فريق'),
                                ),
                              ),
                          ],
                        ),
                      ),
                      _SetupGroup(
                        title: 'اللعبة',
                        icon: Icons.casino_rounded,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'نوع التحدّي',
                              style: AppType.bodyStrong.copyWith(
                                color: AppColors.onSurface,
                              ),
                            ),
                            const SizedBox(height: AppSpace.sm),
                            Row(
                              children: [
                                for (final mode in ChallengeMode.values)
                                  Expanded(
                                    child: Padding(
                                      padding: const EdgeInsetsDirectional.only(
                                        end: AppSpace.sm,
                                      ),
                                      child: _ModeTile(
                                        mode: mode,
                                        selected: _mode == mode,
                                        onTap: () =>
                                            setState(() => _mode = mode),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: AppSpace.lg),
                            _SegmentedValues<int>(
                              title: 'وقت الدور · ثانية',
                              values: const [45, 60, 90],
                              selected: _seconds,
                              labelFor: (value) => '$value',
                              onSelected: (value) =>
                                  setState(() => _seconds = value),
                            ),
                            const SizedBox(height: AppSpace.lg),
                            _SegmentedValues<int>(
                              title: 'النقاط باش تربح',
                              values: const [10, 15, 20],
                              selected: _target,
                              labelFor: (value) => '$value',
                              onSelected: (value) =>
                                  setState(() => _target = value),
                            ),
                          ],
                        ),
                      ),
                      _SetupGroup(
                        title: 'الباكات',
                        icon: Icons.style_rounded,
                        child: Column(
                          children: [
                            for (final pack in allPacks)
                              _PackTile(
                                pack: pack,
                                selected: _packIds.contains(pack.id),
                                onTap: () => _togglePack(
                                  pack.id,
                                  !_packIds.contains(pack.id),
                                ),
                              ),
                          ],
                        ),
                      ),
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

class _SetupGroup extends StatelessWidget {
  const _SetupGroup({
    required this.title,
    required this.icon,
    required this.child,
  });

  final String title;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: Icon(icon, color: AppColors.primary),
              ),
              const SizedBox(width: AppSpace.sm),
              Text(
                title,
                style: AppType.sectionTitle.copyWith(
                  color: AppColors.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.sm),
          PaperCard(
            padding: const EdgeInsets.all(AppSpace.md),
            child: child,
          ),
        ],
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
    final inputRadius = const BorderRadiusDirectional.only(
      topEnd: Radius.circular(AppRadius.sm),
      bottomEnd: Radius.circular(AppRadius.sm),
    ).resolve(Directionality.of(context));
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.sm),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 52,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.10),
              borderRadius: BorderRadiusDirectional.only(
                topStart: Radius.circular(AppRadius.sm),
                bottomStart: Radius.circular(AppRadius.sm),
              ),
            ),
            child: TeamMark(teamIndex: index, size: 18),
          ),
          Expanded(
            child: TextField(
              controller: controller,
              maxLength: 14,
              textInputAction: TextInputAction.next,
              style: AppType.body.copyWith(
                color: AppColors.onSurface,
                fontSize: 16,
              ),
              decoration: InputDecoration(
                counterText: '',
                hintText: 'اسم الفريق',
                contentPadding: const EdgeInsetsDirectional.symmetric(
                  horizontal: AppSpace.md,
                  vertical: AppSpace.sm,
                ),
                border: OutlineInputBorder(
                  borderRadius: inputRadius,
                  borderSide: BorderSide(color: color.withValues(alpha: 0.25)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: inputRadius,
                  borderSide: BorderSide(color: color.withValues(alpha: 0.25)),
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
              color: AppColors.danger,
              constraints: const BoxConstraints(
                minWidth: 48,
                minHeight: 48,
              ),
            ),
          ),
        ],
      ),
    );
  }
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
    final color = selected ? AppColors.primary : AppColors.outlineStrong;
    return Semantics(
      button: true,
      selected: selected,
      label: mode.label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        child: AnimatedContainer(
          duration: context.motionDuration(AppMotion.short),
          constraints: const BoxConstraints(minHeight: 92),
          padding: const EdgeInsets.all(AppSpace.xs),
          decoration: BoxDecoration(
            color: selected
                ? AppColors.primary.withValues(alpha: 0.10)
                : AppColors.surfaceRaised,
            borderRadius: BorderRadius.circular(AppRadius.sm),
            border: Border.all(
              color: color,
              width: selected ? AppStroke.md : AppStroke.hairline,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(_icon, color: color, size: AppIconSize.md),
              const SizedBox(height: AppSpace.xs),
              Text(
                mode.label,
                textAlign: TextAlign.center,
                style: AppType.label.copyWith(
                  color: selected ? AppColors.primaryDeep : AppColors.onSurface,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SegmentedValues<T> extends StatelessWidget {
  const _SegmentedValues({
    required this.title,
    required this.values,
    required this.selected,
    required this.labelFor,
    required this.onSelected,
  });

  final String title;
  final List<T> values;
  final T selected;
  final String Function(T value) labelFor;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title, style: AppType.label.copyWith(color: AppColors.onSurface)),
        const SizedBox(height: AppSpace.xs),
        SegmentedButton<T>(
          showSelectedIcon: false,
          segments: [
            for (final value in values)
              ButtonSegment<T>(
                value: value,
                label: Text(labelFor(value)),
              ),
          ],
          selected: {selected},
          onSelectionChanged: (selection) => onSelected(selection.first),
          style: ButtonStyle(
            textStyle: WidgetStatePropertyAll(
              AppType.bodyStrong.copyWith(fontSize: 16),
            ),
            padding: const WidgetStatePropertyAll(
              EdgeInsetsDirectional.symmetric(horizontal: 8, vertical: 8),
            ),
            visualDensity: VisualDensity.compact,
          ),
        ),
      ],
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
    final color = selected ? AppColors.primary : AppColors.outlineStrong;
    final cardsCount = pack.taboo.length + pack.charades.length;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.xs),
      child: Material(
        color: selected
            ? AppColors.primary.withValues(alpha: 0.08)
            : AppColors.surfaceRaised,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        child: Semantics(
          button: true,
          selected: selected,
          label: '${pack.name}، $cardsCount كارت',
          onTap: onTap,
          child: ExcludeSemantics(
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(AppRadius.sm),
              child: Container(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: AppSpace.md,
                  vertical: AppSpace.sm,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  border: Border.all(
                    color: color.withValues(alpha: selected ? 0.8 : 0.35),
                    width: selected ? AppStroke.md : AppStroke.hairline,
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            pack.name,
                            style: AppType.bodyStrong.copyWith(
                              color: AppColors.onSurface,
                            ),
                          ),
                          Text(
                            '$cardsCount كارت',
                            style: AppType.label.copyWith(
                              color: AppColors.onSurfaceMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (selected)
                      const Icon(Icons.check_circle_rounded,
                          color: AppColors.primary)
                    else
                      Icon(
                        Icons.circle_outlined,
                        color: AppColors.outlineStrong,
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
        color: AppColors.surface.withValues(alpha: 0.97),
        border: Border(
          top: BorderSide(color: AppColors.outline.withValues(alpha: 0.8)),
        ),
        boxShadow: AppElevation.level1,
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: 28,
              child: Center(
                child: MediaQuery.withClampedTextScaling(
                  maxScaleFactor: 1,
                  child: Text(
                    summary,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppType.label.copyWith(color: AppColors.onSurface),
                  ),
                ),
              ),
            ),
            BigButton(
              label: 'ابدا اللعب',
              variant: BigButtonVariant.gold,
              icon: Icons.play_arrow_rounded,
              onPressed: onStart,
            ),
          ],
        ),
      ),
    );
  }
}
