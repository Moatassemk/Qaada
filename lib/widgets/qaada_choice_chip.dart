import 'package:flutter/material.dart';

import '../theme.dart';

/// Chip اختيار موحّد: النص واضح في الحالتين (مختار / موش مختار).
class QaadaChoiceChip extends StatelessWidget {
  const QaadaChoiceChip({
    super.key,
    required this.label,
    required this.selected,
    this.onSelected,
  });

  final String label;
  final bool selected;
  final ValueChanged<bool>? onSelected;

  @override
  Widget build(BuildContext context) {
    final enabled = onSelected != null;
    final foreground = !enabled
        ? AppColors.onSurfaceMuted
        : selected
            ? AppColors.onPrimary
            : AppColors.onSurface;
    return ChoiceChip(
      label: Text(
        label,
        style: AppType.label.copyWith(
          color: foreground,
          fontWeight: FontWeight.w800,
          fontSize: 14,
        ),
      ),
      selected: selected,
      selectedColor: AppColors.primary,
      backgroundColor: AppColors.surfaceRaised,
      checkmarkColor: AppColors.onPrimary,
      side: BorderSide(
        color: selected ? AppColors.primary : AppColors.outline,
      ),
      onSelected: onSelected,
    );
  }
}
