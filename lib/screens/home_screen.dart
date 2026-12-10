import 'package:flutter/material.dart';

import '../games/game_ui.dart';
import '../games/games_hub_screen.dart';
import '../theme.dart';
import '../widgets/animated_background.dart';
import '../widgets/hero_badge.dart';
import '../widgets/staggered_list.dart';
import 'settings_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: AnimatedBackground(
        gradient: AppGradients.primary,
        child: SafeArea(
          child: _HomeContent(),
        ),
      ),
    );
  }
}

class _HomeContent extends StatelessWidget {
  const _HomeContent();

  void _openSettings(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
    );
  }

  void _showRules(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _RulesSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Settings button
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: StaggeredItem(
              index: 0,
              child: IconButton(
                tooltip: 'الإعدادات',
                onPressed: () => _openSettings(context),
                icon: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(AppRadii.md),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
                  ),
                  child: const Icon(Icons.settings_rounded, color: Colors.white, size: 24),
                ),
              ),
            ),
          ),
          const Spacer(flex: 2),

          // Hero badge
          const StaggeredItem(
            index: 1,
            child: Center(child: HeroBadge(size: 128)),
          ),
          const SizedBox(height: 20),

          // Title
          const StaggeredItem(
            index: 2,
            child: Center(
              child: Text(
                'قعدة',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Lalezar',
                  fontSize: 88,
                  color: Colors.white,
                  height: 1.05,
                  letterSpacing: -1,
                  shadows: [
                    Shadow(color: Color(0x40000000), blurRadius: 20, offset: Offset(0, 4)),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),

          // Subtitle
          const StaggeredItem(
            index: 3,
            child: Center(
              child: Text(
                'لعبة اللمّة بالدارجة',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ),

          const Spacer(flex: 3),

          // Primary button
          StaggeredItem(
            index: 4,
            child: BigButton(
              label: 'ابدا اللعب',
              variant: BigButtonVariant.gold,
              icon: Icons.arrow_forward_rounded,
              iconPosition: IconPosition.end,
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const GamesHubScreen()),
              ),
            ),
          ),

          const SizedBox(height: 14),

          // Secondary button
          StaggeredItem(
            index: 5,
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: const BorderSide(color: Colors.white, width: 2),
                minimumSize: const Size(double.infinity, 56),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadii.lg)),
                textStyle: const TextStyle(fontFamily: 'Tajawal', fontSize: 20, fontWeight: FontWeight.w800),
              ),
              onPressed: () => _showRules(context),
              child: const Text('كيفاش نلعبو؟'),
            ),
          ),

          const SizedBox(height: 28),
        ],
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
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(AppRadii.xl)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Drag handle
            Container(
              margin: const EdgeInsets.only(top: 12),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.outline,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      gradient: AppGradients.gold,
                      borderRadius: BorderRadius.circular(AppRadii.md),
                    ),
                    child: const Icon(Icons.menu_book_rounded, color: AppColors.deepBlue, size: 24),
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    'كيفاش نلعبو؟',
                    style: TextStyle(fontFamily: 'Lalezar', fontSize: 30, color: AppColors.onSurface),
                  ),
                ],
              ),
            ),
            // Rules list with stagger
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                itemCount: _rules.length,
                itemBuilder: (context, index) => StaggeredItem(
                  index: index,
                  delayPerIndex: const Duration(milliseconds: 40),
                  child: _RuleTile(title: _rules[index].$1, body: _rules[index].$2),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RuleTile extends StatelessWidget {
  final String title, body;
  const _RuleTile({required this.title, required this.body});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(4)),
              ),
              const SizedBox(width: 10),
              Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.primary)),
            ],
          ),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.only(left: 18),
            child: Text(body, style: const TextStyle(fontSize: 16, height: 1.6, color: AppColors.onSurface)),
          ),
        ],
      ),
    );
  }
}
