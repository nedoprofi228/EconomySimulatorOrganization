import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_text_styles.dart';

/// Segmented pill tab switcher with equal-width options.
///
/// Follows Material 3 styling from mockups `03_business_dashboard.png`
/// and `N20_hire_sheet.png`.
class SegmentedTabs extends StatelessWidget {
  /// Creates a segmented tabs component.
  const SegmentedTabs({
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
    this.expanded = true,
    this.backgroundColor,
    this.selectedColor,
    this.height = 42.0,
    this.padding = const EdgeInsets.all(AppSpacing.xs),
    super.key,
  });

  /// List of segment titles.
  final List<String> items;

  /// Index of the currently selected segment.
  final int selectedIndex;

  /// Callback when a segment is selected.
  final ValueChanged<int> onSelected;

  /// Whether each segment expands equally to fill available width.
  final bool expanded;

  /// Background color for the outer track container.
  final Color? backgroundColor;

  /// Background color for the active segment pill.
  final Color? selectedColor;

  /// Total height of the segmented bar.
  final double height;

  /// Internal padding of the track around segments.
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const SizedBox.shrink();
    }

    final effectiveBg = backgroundColor ?? AppColors.surfaceSubtle;
    final effectiveSelected = selectedColor ?? AppColors.primary;

    final segmentWidgets = <Widget>[];
    for (var i = 0; i < items.length; i++) {
      final isSelected = i == selectedIndex;
      final segment = _SegmentItem(
        title: items[i],
        isSelected: isSelected,
        selectedColor: effectiveSelected,
        onTap: () => onSelected(i),
      );

      if (expanded) {
        segmentWidgets.add(Expanded(child: segment));
      } else {
        segmentWidgets.add(segment);
      }
    }

    return Container(
      height: height,
      padding: padding,
      decoration: BoxDecoration(
        color: effectiveBg,
        borderRadius: AppSpacing.borderRadiusMd,
        border: Border.all(color: AppColors.borderSubtle, width: 1.0),
      ),
      child: Row(
        mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
        children: segmentWidgets,
      ),
    );
  }
}

class _SegmentItem extends StatelessWidget {
  const _SegmentItem({
    required this.title,
    required this.isSelected,
    required this.selectedColor,
    required this.onTap,
  });

  final String title;
  final bool isSelected;
  final Color selectedColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppSpacing.borderRadiusSm,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 12.0),
          decoration: BoxDecoration(
            color: isSelected ? selectedColor : Colors.transparent,
            borderRadius: AppSpacing.borderRadiusSm,
          ),
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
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
