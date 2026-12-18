import 'package:flutter/material.dart';

import '../theme.dart';
import 'fun_motion.dart';

class QaadaCategoryTab {
  const QaadaCategoryTab({
    required this.title,
    required this.icon,
    required this.color,
  });

  final String title;
  final IconData icon;
  final Color color;
}

/// شريط أصناف مشترك بين الهب وصفحة القواعد.
class QaadaCategoryTabs extends StatelessWidget {
  const QaadaCategoryTabs({
    super.key,
    required this.tabs,
    required this.selected,
    required this.onSelected,
  });

  final List<QaadaCategoryTab> tabs;
  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 42,
      child: Row(
        children: [
          for (var index = 0; index < tabs.length; index++) ...[
            if (index > 0) const SizedBox(width: AppSpace.sm),
            Expanded(
              child: _Tab(
                tab: tabs[index],
                active: index == selected,
                onTap: () => onSelected(index),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({required this.tab, required this.active, required this.onTap});

  final QaadaCategoryTab tab;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(14);
    final fg = active
        ? (tab.color == AppColors.accentGold
            ? AppColors.primaryDeep
            : AppColors.onPrimary)
        : AppColors.jasmine;
    return QaadaSelectionPop(
      selected: active,
      child: Material(
        color: active ? tab.color : AppColors.jasmine.withValues(alpha: 0.08),
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Container(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: 7,
              vertical: 8,
            ),
            decoration: BoxDecoration(
              borderRadius: radius,
              border: Border.all(
                color: active
                    ? tab.color
                    : AppColors.jasmine.withValues(alpha: 0.16),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(tab.icon, size: 15, color: fg),
                const SizedBox(width: 5),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      tab.title,
                      maxLines: 1,
                      style: AppType.label.copyWith(
                        color: fg,
                        fontWeight: FontWeight.w800,
                        fontSize: 12.5,
                      ),
                    ),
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
