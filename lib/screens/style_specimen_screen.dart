import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';

import '../theme.dart';
import '../widgets/fun_motion.dart';

/// Debug-only specimen: wordmark, type roles, button, card word and teams.
///
/// Reach it by long-pressing the wordmark on Home in a debug build.
class StyleSpecimenScreen extends StatelessWidget {
  const StyleSpecimenScreen({super.key});

  @override
  Widget build(BuildContext context) {
    assert(kDebugMode, 'StyleSpecimenScreen is a debug-only screen.');

    const swatches = <(String, Color)>[
      ('الخلفية', AppColors.surface),
      ('الحبر', AppColors.onSurface),
      ('البحر', AppColors.primary),
      ('الليل', AppColors.primaryDeep),
      ('الشمس', AppColors.accentGold),
      ('الحريقة', AppColors.danger),
      ('الزيتون', AppColors.success),
      ('كارت ما تقولهاش', AppColors.cardTaboo),
      ('كارت مثّل', AppColors.cardCharades),
      ('فريق 1', AppColors.team1),
      ('فريق 2', AppColors.team2),
      ('فريق 3', AppColors.team3),
      ('فريق 4', AppColors.team4),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('نموذج التصميم')),
      body: SafeArea(
        child: ListView(
          padding: AppSpace.page,
          children: [
            Text(
              'قعدة',
              style: AppType.display.copyWith(color: AppColors.primaryDeep),
            ),
            Text(
              'اللمّة التونسية على أصولها',
              style: AppType.title.copyWith(color: AppColors.onSurfaceMuted),
            ),
            const SizedBox(height: AppSpace.xl),
            _Block(
              title: 'العنوان والنص',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'كيفاش نلعبو؟',
                    style:
                        AppType.headline.copyWith(color: AppColors.onSurface),
                  ),
                  const SizedBox(height: AppSpace.sm),
                  Text(
                    'التليفون يدور بين الفرق. كل دور عندو وقت، وكل فريق يلعب '
                    'نفس عدد الأدوار. اشرح ولا مثّل، والباقي يخمّن.',
                    style:
                        AppType.body.copyWith(color: AppColors.onSurfaceMuted),
                  ),
                  const SizedBox(height: AppSpace.lg),
                  FilledButton(
                    onPressed: () {},
                    child: const Text('ابدا اللعب'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpace.lg),
            _Block(
              title: 'كارت الكلمة',
              child: Container(
                padding: AppSpace.card,
                decoration: BoxDecoration(
                  color: AppColors.cardFace,
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  border: Border.all(
                    color: AppColors.cardTaboo,
                    width: AppStroke.card,
                  ),
                  boxShadow: AppElevation.level3,
                ),
                child: Column(
                  children: [
                    Text(
                      'ما تقولهاش',
                      style: AppType.bodyStrong.copyWith(
                        color: AppColors.cardTaboo,
                      ),
                    ),
                    const SizedBox(height: AppSpace.sm),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        'الحمّام',
                        style: AppType.cardWord.copyWith(
                          color: AppColors.onSurface,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpace.sm),
                    Text(
                      'حمّام • قَهوة • شمّة',
                      textAlign: TextAlign.center,
                      style: AppType.body.copyWith(
                        color: AppColors.onSurfaceMuted,
                      ),
                    ),
                    Text(
                      'الشدّة والفتحة ما يتقصّوش.',
                      textAlign: TextAlign.center,
                      style: AppType.label.copyWith(
                        color: AppColors.onSurfaceMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpace.lg),
            _Block(
              title: 'الفرق: لون وشكل',
              child: Wrap(
                spacing: AppSpace.sm,
                runSpacing: AppSpace.sm,
                children: [
                  for (var i = 0; i < AppColors.teams.length; i++)
                    Container(
                      padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: AppSpace.md,
                        vertical: AppSpace.sm,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceRaised,
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                        border: Border.all(color: AppColors.teams[i]),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          TeamMark(teamIndex: i, size: AppIconSize.sm),
                          const SizedBox(width: AppSpace.sm),
                          Text(
                            'فريق ${i + 1}',
                            style: AppType.label.copyWith(
                              color: AppColors.onSurface,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: AppSpace.lg),
            _Block(
              title: 'ألوان الأدوار',
              child: Wrap(
                spacing: AppSpace.sm,
                runSpacing: AppSpace.md,
                children: [
                  for (final (label, color) in swatches)
                    _Swatch(label: label, color: color),
                ],
              ),
            ),
            const SizedBox(height: AppSpace.lg),
            _Block(
              title: 'الحركة والفازات',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Wrap(
                    alignment: WrapAlignment.spaceAround,
                    spacing: AppSpace.md,
                    runSpacing: AppSpace.md,
                    children: [
                      QaadaChechiaCompanion(
                        size: 72,
                        mood: QaadaChechiaCompanionMood.cheer,
                        phrases: ['يلا نلعبو؟'],
                        showPhrase: true,
                      ),
                      QaadaChechiaCompanion(
                        size: 72,
                        mood: QaadaChechiaCompanionMood.shh,
                        phrases: ['ششش…'],
                        showPhrase: true,
                      ),
                      QaadaChechiaCompanion(
                        size: 72,
                        mood: QaadaChechiaCompanionMood.celebrate,
                        phrases: ['مبروك!'],
                        showPhrase: true,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpace.md),
                  QaadaPressable(
                    haptic: true,
                    child: FilledButton(
                      onPressed: () {},
                      child: const Text('اضغطني'),
                    ),
                  ),
                  const SizedBox(height: AppSpace.md),
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      QaadaStreakBadge(streak: 4),
                      QaadaLoadingDots(),
                      QaadaCountdownPhase(value: 3, label: 'استعدّو'),
                    ],
                  ),
                  const SizedBox(height: AppSpace.md),
                  const QaadaStateCard(
                    title: 'تسنّى شوية…',
                    message: 'حالة انتظار/فراغ/خطأ بنفس الهوية.',
                    mood: QaadaChechiaCompanionMood.thinking,
                    loading: true,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpace.lg),
            Text(
              'شاشة للمطوّرين برك. ما تدخلش للتطبيق العادي.',
              textAlign: TextAlign.center,
              style: AppType.label.copyWith(color: AppColors.onSurfaceMuted),
            ),
          ],
        ),
      ),
    );
  }
}

class _Block extends StatelessWidget {
  const _Block({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: AppSpace.card,
      decoration: BoxDecoration(
        color: AppColors.surfaceRaised,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.outline),
        boxShadow: AppElevation.level1,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: AppType.bodyStrong.copyWith(color: AppColors.primary),
          ),
          const SizedBox(height: AppSpace.md),
          child,
        ],
      ),
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final hex = color
        .toARGB32()
        .toRadixString(16)
        .padLeft(8, '0')
        .substring(2)
        .toUpperCase();
    return SizedBox(
      width: 88,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 44,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(AppRadius.sm),
              border: Border.all(color: AppColors.outlineStrong),
            ),
          ),
          const SizedBox(height: AppSpace.xs),
          Text(label,
              style: AppType.label.copyWith(color: AppColors.onSurface)),
          Text(
            hex,
            style: AppType.label.copyWith(
              color: AppColors.onSurfaceMuted,
              fontWeight: FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}
