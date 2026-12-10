import 'package:flutter/material.dart';

import '../games/games_hub_screen.dart';
import '../theme.dart';
import '../widgets/zellij_pattern.dart';
import 'settings_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  void _showRules(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.sand,
      builder: (_) => const _RulesSheet(),
    );
  }

  void _openSettings(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.deepBlue, AppColors.blue],
          ),
        ),
        child: Stack(
          children: [
            const Positioned.fill(child: ZellijPattern(opacity: 0.055)),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: IconButton(
                        tooltip: 'الإعدادات',
                        onPressed: () => _openSettings(context),
                        icon: const Icon(
                          Icons.settings_rounded,
                          color: Colors.white70,
                        ),
                      ),
                    ),
                    const Spacer(flex: 2),
                    Center(
                      child: Container(
                        width: 112,
                        height: 112,
                        decoration: const BoxDecoration(
                          color: AppColors.gold,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.groups_rounded,
                          size: 64,
                          color: AppColors.deepBlue,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'قعدة',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Lalezar',
                        fontSize: 82,
                        color: Colors.white,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'لعبة اللمّة بالدارجة',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        color: Colors.white70,
                      ),
                    ),
                    const Spacer(flex: 3),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.gold,
                        foregroundColor: AppColors.ink,
                      ),
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const GamesHubScreen(),
                        ),
                      ),
                      child: const Text('ابدا اللعب'),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Colors.white54, width: 2),
                      ),
                      onPressed: () => _showRules(context),
                      child: const Text('كيفاش نلعبو؟'),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RulesSheet extends StatelessWidget {
  const _RulesSheet();

  static const List<(String, String)> _rules = [
    ('التليفون', 'تليفون واحد يدور بين الفرق. كل فريق يلعب دورو.'),
    (
      'ما تقولهاش!',
      'اشرح الكلمة لفريقك من غير ما تقول الكلمات الممنوعة، '
          'ولا الكلمة نفسها ولا جزء منها.',
    ),
    ('مثّل', 'مثّل الموقف من غير ما تحكي حتّى كلمة، وفريقك يخمّن.'),
    (
      'الحكم',
      'الفريق الخصم يسمع. كي تقول كلمة ممنوعة، يرن «قالها!»: '
          'ناقص نقطة وكارت جديد.',
    ),
    (
      'النقاط',
      'صحيح يزيد نقطة. فوّت ينقّص نقطة. قالها ينقّص نقطة. '
          'النقاط ما تنزلش تحت 0.',
    ),
    (
      'الربح',
      'كل الفرق تلعب نفس عدد الأدوار. الفريق اللي عندو أكثر نقاط '
          'في الآخر يربح. كان التعادل، نزيدو لفة.',
    ),
    ('الاستعداد', 'نعدّو 3 ثم 2 ثم 1 قبل كل دور باش الشارح يستعدّ.'),
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        children: [
          const Text(
            'كيفاش نلعبو؟',
            style: TextStyle(
              fontFamily: 'Lalezar',
              fontSize: 30,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 16),
          for (final (title, body) in _rules) ...[
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.blue,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              body,
              style: const TextStyle(
                fontSize: 16,
                height: 1.5,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 14),
          ],
        ],
      ),
    );
  }
}
