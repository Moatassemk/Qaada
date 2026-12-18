import 'package:flutter/material.dart';

import 'game_stats.dart';
import 'round_history.dart';

/// شارة/إنجاز مع تقدّم اللاعب.
class Achievement {
  const Achievement({
    required this.title,
    required this.description,
    required this.icon,
    required this.current,
    required this.target,
    required this.color,
  });

  final String title;
  final String description;
  final IconData icon;
  final int current;
  final int target;
  final Color color;

  bool get unlocked => current >= target;
  double get progress => target <= 0 ? 0 : (current / target).clamp(0.0, 1.0);
}

/// الإنجازات محسوبة من الإحصائيات وسجل الجولات.
List<Achievement> currentAchievements() {
  final stats = GameStats.notifier.value;
  final dailyPlayed = stats['تحدي اليوم']?.played ?? 0;
  return [
    Achievement(
      title: 'أول خطوة',
      description: 'العب أول لعبة.',
      icon: Icons.flag_rounded,
      current: GameStats.totalPlayed,
      target: 1,
      color: const Color(0xFF1B4DB1),
    ),
    Achievement(
      title: 'قعدة نشيطة',
      description: 'العب 10 ألعاب.',
      icon: Icons.local_fire_department_rounded,
      current: GameStats.totalPlayed,
      target: 10,
      color: const Color(0xFFC97E06),
    ),
    Achievement(
      title: 'رابح كبير',
      description: 'اربح 5 مرات.',
      icon: Icons.emoji_events_rounded,
      current: GameStats.totalWins,
      target: 5,
      color: const Color(0xFFC0341D),
    ),
    Achievement(
      title: 'مستكشف الألعاب',
      description: 'جرّب 5 ألعاب مختلفة.',
      icon: Icons.explore_rounded,
      current: GameStats.uniqueGames,
      target: 5,
      color: const Color(0xFF1F6F43),
    ),
    Achievement(
      title: 'حافظ الذكريات',
      description: 'خلّي 10 جولات في السجل.',
      icon: Icons.history_rounded,
      current: RoundHistory.notifier.value.length,
      target: 10,
      color: const Color(0xFF1B4DB1),
    ),
    Achievement(
      title: 'تحدي اليوم',
      description: 'العب التحدي اليومي مرة.',
      icon: Icons.today_rounded,
      current: dailyPlayed,
      target: 1,
      color: const Color(0xFFC97E06),
    ),
  ];
}
