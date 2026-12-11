import 'package:flutter/material.dart';

import '../data/cards.dart';
import '../models.dart';
import '../theme.dart';
import '../utils/animations.dart';
import '../widgets/animated_background.dart';
import '../widgets/staggered_list.dart';
import 'game_screen.dart';
import '../games/game_ui.dart';

class SetupScreen extends StatefulWidget {
  const SetupScreen({
    super.key,
    this.initialPackIds,
    this.initialMode,
    this.title,
  });

  /// باكات مختارة كي تدخل من شاشة الألعاب.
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
    _packIds = {...(widget.initialPackIds ?? [basicPack.id])};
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
    setState(() {
      _names.removeAt(index);
    });
    // نحبسو الـ controller بعد ما الـ TextField يتنحّى من الشاشة.
    WidgetsBinding.instance.addPostFrameCallback((_) => removed.dispose());
  }

  void _togglePack(String id, bool selected) {
    // لازم يبقى باك واحد على الأقل.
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
      MaterialPageRoute<void>(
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
      appBar: AppBar(
        title: Text(widget.title ?? 'جهّز اللعبة'),
        surfaceTintColor: Colors.transparent,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: AnimatedBackground(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.surface, Color(0xFFF5F0E8)],
        ),
        child: SafeArea(child: _SetupContent(
          names: _names,
          minTeams: _minTeams,
          maxTeams: _maxTeams,
          mode: _mode,
          onModeChanged: (m) => setState(() => _mode = m),
          packIds: _packIds,
          onPackToggled: _togglePack,
          seconds: _seconds,
          onSecondsChanged: (s) => setState(() => _seconds = s),
          target: _target,
          onTargetChanged: (t) => setState(() => _target = t),
          onAddTeam: _addTeam,
          onRemoveTeam: _removeTeam,
          onStart: _start,
        )),
      ),
    );
  }
}

class _SetupContent extends StatelessWidget {
  const _SetupContent({
    required this.names,
    required this.minTeams,
    required this.maxTeams,
    required this.mode,
    required this.onModeChanged,
    required this.packIds,
    required this.onPackToggled,
    required this.seconds,
    required this.onSecondsChanged,
    required this.target,
    required this.onTargetChanged,
    required this.onAddTeam,
    required this.onRemoveTeam,
    required this.onStart,
  });

  final List<TextEditingController> names;
  final int minTeams;
  final int maxTeams;
  final ChallengeMode mode;
  final ValueChanged<ChallengeMode> onModeChanged;
  final Set<String> packIds;
  final void Function(String, bool) onPackToggled;
  final int seconds;
  final ValueChanged<int> onSecondsChanged;
  final int target;
  final ValueChanged<int> onTargetChanged;
  final VoidCallback onAddTeam;
  final ValueChanged<int> onRemoveTeam;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      child: StaggeredColumn(
        itemDelay: AppMotion.staggerFast,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Teams section
          _SectionCard(
            title: 'الفرق',
            icon: Icons.groups_rounded,
            children: [
              for (var i = 0; i < names.length; i++)
                Padding(
                  key: ObjectKey(names[i]),
                  padding: const EdgeInsets.only(bottom: 12),
                  child: TextField(
                    controller: names[i],
                    maxLength: 14,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      counterText: '',
                      filled: true,
                      fillColor: AppColors.surfaceElevated,
                      hintText: 'اسم الفريق',
                      prefixIcon: Icon(
                        Icons.circle,
                        size: 18,
                        color: AppColors.teams[i],
                      ),
                      suffixIcon: names.length > minTeams
                          ? IconButton(
                              tooltip: 'نحّي الفريق',
                              icon: const Icon(
                                Icons.remove_circle_outline_rounded,
                              ),
                              onPressed: () => onRemoveTeam(i),
                            )
                          : null,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppRadii.md),
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppRadii.md),
                        borderSide: BorderSide.none,
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppRadii.md),
                        borderSide: const BorderSide(color: AppColors.primary, width: 2),
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                    ),
                  ),
                ),
              if (names.length < maxTeams)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    onPressed: onAddTeam,
                    icon: const Icon(Icons.add_rounded, size: 20),
                    label: const Text('زيد فريق'),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      textStyle: const TextStyle(
                        fontFamily: 'Tajawal',
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    ),
                  ),
                ),
            ],
          ),
          // Mode section
          _SectionCard(
            title: 'نوع التحدّي',
            icon: Icons.casino_rounded,
            children: [
              _EnhancedChoiceRow<ChallengeMode>(
                options: [for (final m in ChallengeMode.values) (m, m.label)],
                selected: mode,
                onSelected: onModeChanged,
              ),
            ],
          ),
          // Packs section
          _SectionCard(
            title: 'باكات الكلمات',
            icon: Icons.style_rounded,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final pack in allPacks)
                    _EnhancedFilterChip(
                      label: pack.name,
                      selected: packIds.contains(pack.id),
                      onSelected: (selected) => onPackToggled(pack.id, selected),
                    ),
                ],
              ),
            ],
          ),
          // Time section
          _SectionCard(
            title: 'وقت الدور',
            icon: Icons.timer_rounded,
            children: [
              _EnhancedChoiceRow<int>(
                options: const [
                  (45, '45 ثانية'),
                  (60, '60 ثانية'),
                  (90, '90 ثانية'),
                ],
                selected: seconds,
                onSelected: onSecondsChanged,
              ),
            ],
          ),
          // Target section
          _SectionCard(
            title: 'النقاط باش تربح',
            icon: Icons.emoji_events_rounded,
            children: [
              _EnhancedChoiceRow<int>(
                options: const [
                  (10, '10 نقاط'),
                  (15, '15 نقطة'),
                  (20, '20 نقطة'),
                ],
                selected: target,
                onSelected: onTargetChanged,
              ),
            ],
          ),
          const SizedBox(height: 8),
          // Start button
          BigButton(
            label: 'ابدا اللعب',
            variant: BigButtonVariant.gold,
            icon: Icons.play_arrow_rounded,
            iconPosition: IconPosition.start,
            onPressed: onStart,
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.icon,
    required this.children,
  });

  final String title;
  final IconData icon;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(AppRadii.md),
              ),
              child: Icon(icon, color: AppColors.primary, size: 22),
            ),
            const SizedBox(width: 10),
            Text(
              title,
              style: const TextStyle(
                fontFamily: 'Lalezar',
                fontSize: 24,
                color: AppColors.onSurface,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        PaperCard(
          variant: PaperCardVariant.standard,
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        ),
        const SizedBox(height: 18),
      ],
    );
  }
}

class _EnhancedChoiceRow<T> extends StatelessWidget {
  const _EnhancedChoiceRow({
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  final List<(T, String)> options;
  final T selected;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final (value, label) in options)
          ChoiceChip(
            label: Text(label),
            selected: value == selected,
            onSelected: (_) => onSelected(value),
            selectedColor: AppColors.primary.withValues(alpha: 0.18),
            checkmarkColor: AppColors.primary,
            labelStyle: TextStyle(
              fontFamily: 'Tajawal',
              fontWeight: FontWeight.w800,
              color: value == selected ? AppColors.primary : AppColors.onSurface,
            ),
            side: BorderSide(
              color: value == selected ? AppColors.primary : AppColors.outline,
              width: 1.5,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadii.pill),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            visualDensity: VisualDensity.compact,
          ),
      ],
    );
  }
}

class _EnhancedFilterChip extends StatelessWidget {
  const _EnhancedFilterChip({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final ValueChanged<bool> onSelected;

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      label: Text(label),
      selected: selected,
      onSelected: onSelected,
      selectedColor: AppColors.primary.withValues(alpha: 0.18),
      checkmarkColor: AppColors.primary,
      labelStyle: TextStyle(
        fontFamily: 'Tajawal',
        fontWeight: FontWeight.w700,
        color: selected ? AppColors.primary : AppColors.onSurface,
      ),
      side: BorderSide(
        color: selected ? AppColors.primary : AppColors.outline,
        width: 1.5,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      visualDensity: VisualDensity.compact,
      showCheckmark: true,
    );
  }
}