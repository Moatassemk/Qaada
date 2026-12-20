import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/party_content.dart';
import '../theme.dart';
import 'game_ui.dart';
import '../utils/feedback.dart';
import '../widgets/fun_motion.dart';
import '../reporting/card_report.dart';
import '../widgets/report_card_button.dart';

final Random _random = Random();

/// حقيقة ولا تحدّي: لعبة واحدة، والاختيار بين عايلة وصحاب داخل الشاشة.
class TruthDareScreen extends StatefulWidget {
  const TruthDareScreen({super.key, this.friends = true});

  /// الوضع الابتدائي برك؛ المستخدم ينجم يبدّل في أي وقت.
  final bool friends;

  @override
  State<TruthDareScreen> createState() => _TruthDareScreenState();
}

class _TruthDareScreenState extends State<TruthDareScreen> {
  late bool _friends;
  bool _isTruth = true;
  String _text = '';
  String? _last;
  int _serial = 0;
  bool _penalty = false;
  int _refusals = 0;

  @override
  void initState() {
    super.initState();
    _friends = widget.friends;
    _pick(true);
  }

  void _pick(bool isTruth) {
    final pool = isTruth
        ? (_friends ? truthFriends : truthFamily)
        : (_friends ? dareFriends : dareFamily);
    var text = pool[_random.nextInt(pool.length)];
    var guard = 0;
    while (text == _last && guard++ < 10) {
      text = pool[_random.nextInt(pool.length)];
    }
    playHaptic(HapticFeedback.selectionClick);
    setState(() {
      _serial++;
      _penalty = false;
      _isTruth = isTruth;
      _text = text;
      _last = text;
    });
  }

  void _refuse() {
    final pool = _friends ? dareFriends : dareFamily;
    setState(() {
      _refusals++;
      _penalty = true;
      _isTruth = false;
      _text = 'كان رفضت: ${pool[_random.nextInt(pool.length)]}';
      _serial++;
    });
  }

  void _setFriends(bool friends) {
    if (_friends == friends) return;
    _friends = friends;
    _last = null;
    _pick(_isTruth);
  }

  @override
  Widget build(BuildContext context) {
    final color = _isTruth ? AppColors.blue : AppColors.red;
    return GamePage(
      companionMood: _isTruth
          ? QaadaChechiaCompanionMood.thinking
          : QaadaChechiaCompanionMood.cheer,
      title: 'حقيقة ولا تحدّي',
      actions: [
        if (_text.isNotEmpty)
          ReportCardButton(
            target: CardReportTarget.public(
              gameId: 'truth_dare',
              gameTitle: 'حقيقة ولا تحدّي',
              cardText: _text,
              context:
                  '${_friends ? 'صحاب' : 'عايلة'} · ${_penalty ? 'عقوبة' : (_isTruth ? 'حقيقة' : 'تحدّي')}',
            ),
          ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _TruthDareModeSelector(
            friends: _friends,
            onChanged: _setFriends,
          ),
          const Spacer(),
          QaadaPhaseSwitcher(
            duration: AppMotion.phase,
            slide: const Offset(0, -12),
            child: Text(
              _penalty ? 'نرفض؟ العقوبة!' : (_isTruth ? 'حقيقة' : 'تحدّي'),
              key: ValueKey<bool>(_isTruth),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 40,
                fontWeight: FontWeight.w900,
                color: color,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              QaadaPhaseSwitcher(
                duration: AppMotion.cardSwap,
                slide: const Offset(0, 22),
                child: PaperCard(
                  key: ValueKey<int>(_serial),
                  borderColor: color,
                  child: SizedBox(
                    height: 260,
                    child: Center(
                      child: SingleChildScrollView(
                        child: Text(
                          _text,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            height: 1.4,
                            color: AppColors.ink,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                top: -30,
                child: QaadaSparkleBurst(trigger: _serial, color: color),
              ),
            ],
          ),
          const Spacer(),
          Row(
            children: [
              Expanded(
                child: BigButton(
                  label: 'حقيقة',
                  onPressed: () => _pick(true),
                  color: AppColors.blue,
                  icon: Icons.help_rounded,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: BigButton(
                  label: 'تحدّي',
                  onPressed: () => _pick(false),
                  color: AppColors.red,
                  icon: Icons.bolt_rounded,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _penalty ? null : _refuse,
                  icon: const Icon(Icons.block_rounded),
                  label: Text('نرفض ($_refusals)'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _friends
                ? 'وضع الصحاب فيه أسئلة محرجة شوية — والرفض ديما مسموح، بلا ضغط.'
                : 'كل دور اللاعب يختار: «حقيقة» ولا «تحدّي».',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: AppColors.onSurfaceMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _TruthDareModeSelector extends StatelessWidget {
  const _TruthDareModeSelector({
    required this.friends,
    required this.onChanged,
  });

  final bool friends;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surfaceSunken,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.outline),
      ),
      child: Row(
        children: [
          _modeButton(
            label: 'عايلة',
            icon: Icons.family_restroom_rounded,
            selected: !friends,
            onTap: () => onChanged(false),
          ),
          _modeButton(
            label: 'صحاب',
            icon: Icons.celebration_rounded,
            selected: friends,
            onTap: () => onChanged(true),
          ),
        ],
      ),
    );
  }

  Widget _modeButton({
    required String label,
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: QaadaSelectionPop(
        selected: selected,
        child: Semantics(
          button: true,
          selected: selected,
          label: 'وضع $label',
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppRadius.sm),
            child: AnimatedContainer(
              duration: AppMotion.short,
              height: 48,
              decoration: BoxDecoration(
                color: selected ? AppColors.primary : AppColors.transparent,
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    icon,
                    size: 20,
                    color: selected
                        ? AppColors.onPrimary
                        : AppColors.onSurfaceMuted,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    label,
                    style: AppType.bodyStrong.copyWith(
                      color:
                          selected ? AppColors.onPrimary : AppColors.onSurface,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
