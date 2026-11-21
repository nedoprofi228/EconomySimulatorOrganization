import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_text_styles.dart';

/// Horizontal list of chip tabs for filtering and tab selection.
///
/// Supports scrollable and fixed modes with M3-inspired styling.
class ChipTabs extends StatelessWidget {
  /// Creates a chip tabs bar.
  const ChipTabs({
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
    this.isScrollable = true,
    this.padding = const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
    this.itemSpacing = AppSpacing.sm,
    this.labelBuilder,
    super.key,
  });

  /// List of tab titles.
  final List<String> items;

  /// Index of the currently selected tab.
  final int selectedIndex;

  /// Callback when a tab is tapped.
  final ValueChanged<int> onSelected;

  /// Whether the chips scroll horizontally.
  final bool isScrollable;

  /// Outer padding around the chip tabs container.
  final EdgeInsetsGeometry padding;

  /// Spacing between consecutive chips.
  final double itemSpacing;

  /// Optional function to customize how each item string is formatted.
  final String Function(String item)? labelBuilder;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const SizedBox.shrink();
    }

    final children = <Widget>[];
    for (var i = 0; i < items.length; i++) {
      if (i > 0) {
        children.add(SizedBox(width: itemSpacing));
      }
      final isSelected = i == selectedIndex;
      final label = labelBuilder != null ? labelBuilder!(items[i]) : items[i];

      children.add(
        _ChipTabItem(
          label: label,
          isSelected: isSelected,
          onTap: () => onSelected(i),
        ),
      );
    }

    if (isScrollable) {
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: padding,
        child: Row(mainAxisSize: MainAxisSize.min, children: children),
      );
    }

    return Padding(
      padding: padding,
      child: Row(mainAxisSize: MainAxisSize.max, children: children),
    );
  }
}

class _ChipTabItem extends StatelessWidget {
  const _ChipTabItem({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppSpacing.borderRadiusPill,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 8.0),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primary : AppColors.surfaceSubtle,
            borderRadius: AppSpacing.borderRadiusPill,
            border: Border.all(
              color: isSelected ? AppColors.primary : AppColors.cardBorder,
              width: 1.0,
            ),
          ),
          child: Text(
            label,
            style: AppTextStyles.labelMedium.copyWith(
              color: isSelected
                  ? AppColors.textOnPrimary
                  : AppColors.textSecondary,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}
