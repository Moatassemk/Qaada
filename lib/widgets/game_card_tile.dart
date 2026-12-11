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
            padding: EdgeInsets.all(AppSpace.lg),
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
                const SizedBox(width: AppSpace.md),
                // Content
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entry.title,
                        style: AppType.title.copyWith(
                          fontWeight: FontWeight.w900,
                          color: AppColors.onSurface,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        entry.subtitle,
                        style: AppType.bodySmall.copyWith(
                          color: AppColors.onSurfaceMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                // Chevron or coming soon
                if (entry.comingSoon)
                  Container(
                    padding: EdgeInsets.symmetric(
                        horizontal: AppSpace.md, vertical: AppSpace.xs),
                    decoration: BoxDecoration(
                      color: AppColors.outline,
                      borderRadius: BorderRadius.circular(AppRadii.pill),
                    ),
                    child: Text(
                      'قريباً',
                      style: AppType.label.copyWith(
                        fontSize: 11,
                        color: AppColors.onSurface.withValues(alpha: 0.6),
                      ),
                    ),
                  )
                else if (enabled)
                  Container(
                    padding: EdgeInsets.all(AppSpace.sm),
                    decoration: BoxDecoration(
                      color: entry.accentColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(AppRadii.md),
                    ),
                    child: Icon(
                      directionalBackIcon(Directionality.of(context)),
                      color: entry.accentColor,
                      size: AppIconSize.md,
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
              margin: EdgeInsetsDirectional.fromSTEB(AppSpace.lg, AppSpace.xl, AppSpace.lg, AppSpace.md),
              padding: EdgeInsets.symmetric(horizontal: AppSpace.lg, vertical: AppSpace.md),
              decoration: BoxDecoration(
                gradient: category.gradient,
                borderRadius: BorderRadius.circular(AppRadii.lg),
              ),
              child: Row(
                children: [
                  Icon(category.icon, color: Colors.white, size: AppIconSize.lg),
                  const SizedBox(width: AppSpace.md),
                  Text(
                    category.title,
                    style: AppType.headline.copyWith(
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: AppSpace.lg),
              child: Text(
                category.note,
                style: AppType.bodySmall.copyWith(
                  color: AppColors.onSurfaceMuted,
                ),
              ),
            ),
            const SizedBox(height: AppSpace.sm),
            // Game tiles
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: EdgeInsets.symmetric(horizontal: AppSpace.lg),
              itemCount: category.games.length,
              itemBuilder: (context, i) => Padding(
                padding: EdgeInsets.only(bottom: AppSpace.md),
                child: GameCardTile(
                  entry: category.games[i],
                  category: category,
                  index: i,
                ),
              ),
            ),
            const SizedBox(height: AppSpace.md),
          ],
        ),
      ),
    );
  }
}
