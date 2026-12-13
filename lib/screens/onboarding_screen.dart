import 'package:flutter/material.dart';

import '../design/brand/interactive_qaada_chechia.dart';
import '../design/brand/qaada_logo.dart';
import '../settings.dart';
import '../theme.dart';
import '../utils/animations.dart';
import '../widgets/animated_background.dart';
import '../games/game_ui.dart';
import 'home_screen.dart';

/// 3 شاشات قصيرة قبل ما يبدا اللاعب.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _controller = PageController();
  int _page = 0;

  static const _pages = [
    _OnboardingStep(
      icon: Icons.phone_android_rounded,
      title: 'تليفون واحد، لمّة كبيرة',
      body:
          'التليفون يدور بين الفرق. كل دور عندو وقت محدّد، والكل يلعب نفس عدد الأدوار.',
    ),
    _OnboardingStep(
      icon: Icons.style_rounded,
      title: 'اشرح ولا مثّل',
      body:
          '«ما تقولهاش»: اشرح الكلمة بلا الكلمات الممنوعة. «مثّل»: مثّل الموقف بلا كلام.',
    ),
    _OnboardingStep(
      icon: Icons.gavel_rounded,
      title: 'الحكم هو الفريق الخصم',
      body: 'كي تسمع كلمة ممنوعة، اضغط «قالها!». صحيح +1، فوّت −1، وقالها −1.',
    ),
  ];

  Future<void> _finish() async {
    await AppSettings.instance.markOnboarded();
    if (!mounted) return;
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
    } else {
      navigator.pushReplacement(
        QaadaPageRoute<void>(builder: (_) => const HomeScreen()),
      );
    }
  }

  void _next() {
    if (_page == _pages.length - 1) {
      _finish();
      return;
    }
    _controller.nextPage(
      duration: context.motionDuration(AppMotion.medium),
      curve: AppMotion.easeOut,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AnimatedBackground(
        gradient: AppGradients.primary,
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  AppSpace.lg,
                  AppSpace.sm,
                  AppSpace.lg,
                  0,
                ),
                child: Row(
                  children: [
                    const QaadaLogoMark(size: 52),
                    const Spacer(),
                    TextButton(
                      onPressed: _finish,
                      child: Text(
                        'تخطّي',
                        style: AppType.label.copyWith(
                          color: AppColors.onPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: PageView.builder(
                  controller: _controller,
                  itemCount: _pages.length,
                  onPageChanged: (page) => setState(() => _page = page),
                  itemBuilder: (context, index) {
                    final step = _pages[index];
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 32),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (index == 0)
                            const InteractiveQaadaChechia(
                              size: 168,
                              enableDrag: false,
                            )
                          else
                            Container(
                              width: 120,
                              height: 120,
                              decoration: BoxDecoration(
                                color: AppColors.accentGold,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: AppColors.cardFace.withValues(
                                    alpha: 0.65,
                                  ),
                                  width: 3,
                                ),
                              ),
                              child: Icon(
                                step.icon,
                                size: AppIconSize.xl,
                                color: AppColors.onPrimaryDeep,
                              ),
                            ),
                          const SizedBox(height: 28),
                          Text(
                            step.title,
                            textAlign: TextAlign.center,
                            style: AppType.headline.copyWith(
                              color: AppColors.onPrimary,
                            ),
                          ),
                          const SizedBox(height: AppSpace.md),
                          Text(
                            step.body,
                            textAlign: TextAlign.center,
                            style: AppType.body.copyWith(
                              color: AppColors.onPrimary,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < _pages.length; i++)
                    AnimatedContainer(
                      duration: AppDurations.short,
                      margin: const EdgeInsetsDirectional.symmetric(
                        horizontal: AppSpace.xs,
                      ),
                      width: i == _page ? 24 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: i == _page
                            ? AppColors.accentGold
                            : AppColors.onPrimary.withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                ],
              ),
              const Padding(
                padding: EdgeInsets.only(top: AppSpace.md),
                child: DeveloperCredit(compact: true),
              ),
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  AppSpace.xl,
                  AppSpace.md,
                  AppSpace.xl,
                  AppSpace.lg,
                ),
                child: SizedBox(
                  width: double.infinity,
                  child: BigButton(
                    variant: BigButtonVariant.gold,
                    label: _page == _pages.length - 1 ? 'ابدا اللعب' : 'التالي',
                    onPressed: _next,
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

class _OnboardingStep {
  final IconData icon;
  final String title;
  final String body;

  const _OnboardingStep({
    required this.icon,
    required this.title,
    required this.body,
  });
}
