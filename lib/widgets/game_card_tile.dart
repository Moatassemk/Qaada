import 'package:flutter/material.dart';
import '../theme.dart';
import 'staggered_list.dart';

/// Data model for a game entry.
class GameEntry {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color accentColor;
  final VoidCallback? onTap;
  final bool comingSoon;

  const GameEntry({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accentColor,
    this.onTap,
    this.comingSoon = false,
  });
}

/// Data model for a game category.
class GameCategory {
  final String title;
  final String note;
  final Color color;
  final Color colorLight;
  final Gradient gradient;
  final IconData icon;
  final List<GameEntry> games;

  const GameCategory({
    required this.title,
    required this.note,
    required this.color,
    required this.colorLight,
    required this.gradient,
    required this.icon,
    required this.games,
  });
}

/// A distinctive game tile with personality — icon badge, gradient border, accent chevron.
class GameCardTile extends StatelessWidget {
  final GameEntry entry;
  final GameCategory category;
  final int index;

  const GameCardTile({
    super.key,
    required this.entry,
    required this.category,
    required this.index,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = entry.onTap != null && !entry.comingSoon;

    return StaggeredItem(
      index: index,
      delayPerIndex: AppMotion.cardGridStagger,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadii.xl),
          onTap: entry.onTap,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: AppGradients.surface,
              borderRadius: BorderRadius.circular(AppRadii.xl),
              border: Border.all(
                color: entry.accentColor.withValues(alpha: 0.3),
                width: 1.5,
              ),
              boxShadow: AppShadows.level2,
            ),
            child: Row(
              children: [
                // Icon badge with category gradient
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    gradient: category.gradient,
                    borderRadius: BorderRadius.circular(AppRadii.lg),
                    boxShadow: [
                      BoxShadow(
                        color: category.color.withValues(alpha: 0.3),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Icon(entry.icon, color: Colors.white, size: 28),
                ),
                const SizedBox(width: 14),
                // Content
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entry.title,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          color: AppColors.onSurface,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        entry.subtitle,
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.3,
                          color: AppColors.onSurfaceMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                // Chevron or coming soon
                if (entry.comingSoon)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.outline,
                      borderRadius: BorderRadius.circular(AppRadii.pill),
                    ),
                    child: Text(
                      'قريباً',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.onSurface.withValues(alpha: 0.6),
                      ),
                    ),
                  )
                else if (enabled)
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: entry.accentColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(AppRadii.md),
                    ),
                    child: Icon(
                      directionalBackIcon(Directionality.of(context)),
                      color: entry.accentColor,
                      size: 22,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A category section sliver with colored header and staggered game tiles.
class CategorySliver extends StatelessWidget {
  final GameCategory category;
  final int catIndex;

  const CategorySliver(
      {required this.category, required this.catIndex, super.key});

  @override
  Widget build(BuildContext context) {
    return SliverToBoxAdapter(
      child: StaggeredItem(
        index: catIndex,
        delayPerIndex: AppMotion.medium,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Category header
            Container(
              margin: const EdgeInsetsDirectional.fromSTEB(16, 20, 16, 12),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                gradient: category.gradient,
                borderRadius: BorderRadius.circular(AppRadii.lg),
              ),
              child: Row(
                children: [
                  Icon(category.icon, color: Colors.white, size: 24),
                  const SizedBox(width: 10),
                  Text(
                    category.title,
                    style: const TextStyle(
                      fontFamily: 'Lalezar',
                      fontSize: 26,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                category.note,
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.onSurfaceMuted,
                ),
              ),
            ),
            const SizedBox(height: 8),
            // Game tiles
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: category.games.length,
              itemBuilder: (context, i) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: GameCardTile(
                  entry: category.games[i],
                  category: category,
                  index: i,
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}
