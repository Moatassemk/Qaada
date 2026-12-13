import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/party_content.dart';
import '../theme.dart';
import 'game_ui.dart';
import '../utils/feedback.dart';
import '../widgets/fun_motion.dart';

final Random _random = Random();

/// شكون أنا؟: واحد يخمّن الهوية بأسئلة جوابها نعم أو لا.
class WhoAmIScreen extends StatefulWidget {
  const WhoAmIScreen({super.key});

  @override
  State<WhoAmIScreen> createState() => _WhoAmIScreenState();
}

class _WhoAmIScreenState extends State<WhoAmIScreen> {
  late (String, String) _item;
  bool _revealed = false;
  int _revealSerial = 0;

  @override
  void initState() {
    super.initState();
    _next();
  }

  void _next() {
    _item = expandedWhoAmI[_random.nextInt(expandedWhoAmI.length)];
    _revealed = false;
  }

  @override
  Widget build(BuildContext context) {
    return GamePage(
      title: 'شكون أنا؟',
      companionMood: _revealed
          ? QaadaChechiaCompanionMood.cheer
          : QaadaChechiaCompanionMood.shh,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const GameHint(
            'واحد من الجماعة يشوف الجواب، والباقي يسألو أسئلة جوابها '
            '«إيه» ولا «لا» حتى يلقاو شكون هو.',
          ),
          const Spacer(),
          Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              QaadaPhaseSwitcher(
                duration: AppMotion.cardSwap,
                slide: const Offset(0, 18),
                child: PaperCard(
                  key: ValueKey<bool>(_revealed),
                  animateEntrance: false,
                  borderColor:
                      _revealed ? AppColors.accentGold : AppColors.primary,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'الصنف: ${_item.$2}',
                        style: AppType.label.copyWith(
                          color: AppColors.onSurfaceMuted,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        _revealed ? _item.$1 : '؟؟؟',
                        textAlign: TextAlign.center,
                        style: AppType.headline.copyWith(
                          color: AppColors.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                top: -34,
                child: QaadaSparkleBurst(trigger: _revealSerial),
              ),
            ],
          ),
          const Spacer(),
          if (!_revealed)
            BigButton(
              label: 'ورّي الجواب للي باش يجاوب',
              icon: Icons.visibility_rounded,
              onPressed: () {
                playHaptic(HapticFeedback.selectionClick);
                setState(() {
                  _revealed = true;
                  _revealSerial++;
                });
              },
            )
          else
            BigButton(
              label: 'شخصية جديدة',
              icon: Icons.refresh_rounded,
              onPressed: () => setState(_next),
            ),
        ],
      ),
    );
  }
}
