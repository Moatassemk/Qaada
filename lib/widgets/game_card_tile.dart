import 'package:flutter/material.dart';
import '../design/app_colors.dart';
import '../design/app_tokens.dart';
import '../design/app_type.dart';
import '../design/motion.dart';
import '../design/directional_icons.dart';
import '../models.dart';
import 'fun_motion.dart';
import 'staggered_list.dart';

/// A distinctive game tile with personality — icon badge, gradient border, accent chevron.
class GameCardTile extends StatelessWidget {
  const GameCardTile({
    super.key,
    required this.entry,
    required this.category,
    required this.index,
  });

  final GameEntry entry;
  final GameCategory category;
  final int index;

  @override
  Widget build(BuildContext context) {
    final enabled = entry.onTap != null && !entry.comingSoon;

    return StaggeredItem(
      index: index,
      delayPerIndex: AppMotion.cardGridStagger,
      child: QaadaPressable(
        enabled: enabled,
        haptic: enabled,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadii.xl),
            onTap: enabled ? entry.onTap : null,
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
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.onSurface.withValues(alpha: 0.6),
                        ),
                      ),
                    )
                  else if (entry.onTap != null)
                    Container(
                      padding: EdgeInsets.all(AppSpace.sm),
                      decoration: BoxDecoration(
                        color: entry.accentColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(AppRadii.md),
                      ),
                      child: Icon(
                        directionalBackIcon(Directionality.of(context)),
                        textDirection: TextDirection.ltr,
                        color: entry.accentColor,
                        size: AppIconSize.md,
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

/// A category section sliver with colored header and staggered game tiles.
class CategorySliver extends StatelessWidget {
  const CategorySliver(
      {required this.category, required this.catIndex, super.key});

  final GameCategory category;
  final int catIndex;

  @override
  Widget build(BuildContext context) {
    return SliverToBoxAdapter(
      child: StaggeredItem(
        index: catIndex,
        delayPerIndex: AppMotion.stagger,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Category header
            Container(
              margin: EdgeInsetsDirectional.fromSTEB(
                  AppSpace.lg, AppSpace.xl, AppSpace.lg, AppSpace.md),
              padding: EdgeInsets.symmetric(
                  horizontal: AppSpace.lg, vertical: AppSpace.md),
              decoration: BoxDecoration(
                gradient: category.gradient,
                borderRadius: BorderRadius.circular(AppRadii.lg),
              ),
              child: Row(
                children: [
                  Icon(category.icon,
                      color: Colors.white, size: AppIconSize.lg),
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
              padding: EdgeInsetsDirectional.symmetric(horizontal: AppSpace.lg),
              child: Text(
                category.note,
                style: AppType.bodySmall.copyWith(
                  color: AppColors.onSurfaceMuted,
                ),
              ),
            ),
            const SizedBox(height: AppSpace.sm),
            // Game tiles
            Padding(
              padding: EdgeInsetsDirectional.symmetric(horizontal: AppSpace.lg),
              child: Column(
                children: [
                  for (int i = 0; i < category.games.length; i++)
                    Padding(
                      padding: EdgeInsets.only(bottom: AppSpace.md),
                      child: GameCardTile(
                        entry: category.games[i],
                        category: category,
                        index: i,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: AppSpace.lg),
          ],
        ),
      ),
    );
  }
}
