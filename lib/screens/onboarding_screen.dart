import 'package:flutter/material.dart';

import '../settings.dart';
import '../theme.dart';
import '../utils/animations.dart';
import '../widgets/animated_background.dart';
import '../widgets/staggered_list.dart';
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
      body: 'التليفون يدور بين الفرق. كل دور عندو وقت محدّد، والكل يلعب نفس عدد الأدوار.',
    ),
    _OnboardingStep(
      icon: Icons.style_rounded,
      title: 'اشرح ولا مثّل',
      body: '«ما تقولهاش»: اشرح الكلمة بلا الكلمات الممنوعة. «مثّل»: مثّل الموقف بلا كلام.',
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
        MaterialPageRoute<void>(builder: (_) => const HomeScreen()),
      );
    }
  }

  void _next() {
    if (_page == _pages.length - 1) {
      _finish();
      return;
    }
    _controller.nextPage(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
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
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton(
                  onPressed: _finish,
                  child: const Text(
                    'تخطّي',
                    style: TextStyle(color: Colors.white70, fontFamily: 'Tajawal'),
                  ),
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
                          Container(
                            width: 120,
                            height: 120,
                            decoration: const BoxDecoration(
                              color: AppColors.gold,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              step.icon,
                              size: 64,
                              color: AppColors.deepBlue,
                            ),
                          ),
                          const SizedBox(height: 28),
                          Text(
                            step.title,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontFamily: 'Lalezar',
                              fontSize: 40,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            step.body,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 18,
                              height: 1.6,
                              color: Colors.white70,
                              fontFamily: 'Tajawal',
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
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: i == _page ? 24 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: i == _page ? AppColors.gold : Colors.white38,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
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