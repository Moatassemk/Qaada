import 'package:flutter/material.dart';

import '../data/cards.dart';
import '../models.dart';
import '../theme.dart';
import 'game_screen.dart';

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
      appBar: AppBar(title: Text(widget.title ?? 'جهّز اللعبة')),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                children: [
                  const _SectionTitle('الفرق'),
                  for (var i = 0; i < _names.length; i++)
                    Padding(
                      key: ObjectKey(_names[i]),
                      padding: const EdgeInsets.only(bottom: 10),
                      child: TextField(
                        controller: _names[i],
                        maxLength: 14,
                        textInputAction: TextInputAction.next,
                        decoration: InputDecoration(
                          counterText: '',
                          filled: true,
                          fillColor: Colors.white,
                          hintText: 'اسم الفريق',
                          prefixIcon: Icon(
                            Icons.circle,
                            size: 18,
                            color: AppColors.teams[i],
                          ),
                          suffixIcon: _names.length > _minTeams
                              ? IconButton(
                                  tooltip: 'نحّي الفريق',
                                  icon: const Icon(
                                    Icons.remove_circle_outline_rounded,
                                  ),
                                  onPressed: () => _removeTeam(i),
                                )
                              : null,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide.none,
                          ),
                        ),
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
                  const SizedBox(height: 16),
                  const _SectionTitle('نوع التحدّي'),
                  _ChoiceRow<ChallengeMode>(
                    options: [for (final m in ChallengeMode.values) (m, m.label)],
                    selected: _mode,
                    onSelected: (m) => setState(() => _mode = m),
                  ),
                  const SizedBox(height: 20),
                  const _SectionTitle('باكات الكلمات'),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final pack in allPacks)
                        FilterChip(
                          label: Text(pack.name),
                          selected: _packIds.contains(pack.id),
                          onSelected: (on) => _togglePack(pack.id, on),
                        ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  const _SectionTitle('وقت الدور'),
                  _ChoiceRow<int>(
                    options: const [
                      (45, '45 ثانية'),
                      (60, '60 ثانية'),
                      (90, '90 ثانية'),
                    ],
                    selected: _seconds,
                    onSelected: (s) => setState(() => _seconds = s),
                  ),
                  const SizedBox(height: 20),
                  const _SectionTitle('النقاط باش تربح'),
                  _ChoiceRow<int>(
                    options: const [
                      (10, '10 نقاط'),
                      (15, '15 نقطة'),
                      (20, '20 نقطة'),
                    ],
                    selected: _target,
                    onSelected: (t) => setState(() => _target = t),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _start,
                  child: const Text('ابدا اللعب'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        text,
        style: const TextStyle(
          fontFamily: 'Lalezar',
          fontSize: 24,
          color: AppColors.ink,
        ),
      ),
    );
  }
}

class _ChoiceRow<T> extends StatelessWidget {
  const _ChoiceRow({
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
          ),
      ],
    );
  }
}
