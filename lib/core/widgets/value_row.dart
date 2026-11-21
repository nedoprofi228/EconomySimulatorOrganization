import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_text_styles.dart';

/// A parameter-value row used across management forms, reports, and detail sheets.
///
/// Supports decision preview mode «было → станет» with arrow `→`
/// and color-coded delta indicators according to `SCREENS.md §56`.
class ValueRow extends StatelessWidget {
  /// Creates a value row.
  const ValueRow({
    required this.label,
    this.value,
    this.valueWidget,
    this.previousValue,
    this.newValue,
    this.delta,
    this.isDeltaPositive,
    this.isPositiveDelta,
    this.subtitle,
    this.leading,
    this.trailing,
    this.isEmphasized = false,
    this.isHighlighted = false,
    this.onTap,
    this.padding = const EdgeInsets.symmetric(vertical: AppSpacing.xs),
    super.key,
  });

  /// Name of the parameter (e.g. «Выручка без НДС», «Цена батона»).
  final String label;

  /// Primary current or new value string (e.g. «3 140 Br», «63%»).
  final String? value;

  /// Custom widget for the value (e.g. [MoneyText]).
  final Widget? valueWidget;

  /// Previous value for «было → станет» preview mode (e.g. «2 500 Br»).
  final String? previousValue;

  /// Explicit new value for «было → станет» preview mode (falls back to [value]).
  final String? newValue;

  /// Text representation of difference/delta (e.g. «+250 Br», «-12%»).
  final String? delta;

  /// Whether the delta is positive (green) or negative (red).
  final bool? isDeltaPositive;

  /// Alias for [isDeltaPositive].
  final bool? isPositiveDelta;

  /// Optional subtitle or hint beneath the parameter label.
  final String? subtitle;

  /// Optional widget on the far left (e.g. bullet or icon).
  final Widget? leading;

  /// Custom trailing widget completely replacing the right-side values.
  final Widget? trailing;

  /// Whether to emphasize the row with bold typography (e.g. for totals).
  final bool isEmphasized;

  /// Whether to highlight the row with a soft surface tint.
  final bool isHighlighted;

  /// Optional tap callback.
  final VoidCallback? onTap;

  /// Row padding.
  final EdgeInsetsGeometry padding;

  bool? get _resolvedIsPositive => isDeltaPositive ?? isPositiveDelta;

  @override
  Widget build(BuildContext context) {
    final effectiveNewValue = newValue ?? value;
    final isPreview = previousValue != null && effectiveNewValue != null;

    final rowContent = Padding(
      padding: isHighlighted
          ? const EdgeInsets.symmetric(horizontal: 8.0, vertical: 6.0)
          : padding,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (leading != null) ...[
                      leading!,
                      const SizedBox(width: 6),
                    ],
                    Flexible(
                      child: Text(
                        label,
                        style: isEmphasized
                            ? AppTextStyles.labelLarge
                            : AppTextStyles.bodyMedium,
                      ),
                    ),
                  ],
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          if (trailing != null)
            trailing!
          else ...[
            if (isPreview) ...[
              Text(
                previousValue!,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 4.0),
                child: Icon(
                  Icons.arrow_forward_rounded,
                  size: 14,
                  color: AppColors.textMuted,
                ),
              ),
              Text(
                effectiveNewValue,
                style: AppTextStyles.labelLarge.copyWith(
                  fontWeight: FontWeight.w700,
                  color: _resolvedIsPositive == true
                      ? AppColors.primary
                      : (_resolvedIsPositive == false
                            ? AppColors.danger
                            : AppColors.textPrimary),
                ),
              ),
            ] else if (valueWidget != null)
              valueWidget!
            else if (value != null)
              Text(
                value!,
                style: isEmphasized
                    ? AppTextStyles.metricSmall.copyWith(
                        fontWeight: FontWeight.w700,
                      )
                    : AppTextStyles.bodyMedium.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
              ),
            if (delta != null) ...[
              const SizedBox(width: AppSpacing.xs),
              _buildDeltaBadge(),
            ],
          ],
        ],
      ),
    );

    if (isHighlighted) {
      return Container(
        decoration: const BoxDecoration(
          color: AppColors.primarySurface,
          borderRadius: AppSpacing.borderRadiusSm,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: AppSpacing.borderRadiusSm,
            child: rowContent,
          ),
        ),
      );
    }

    if (onTap != null) {
      return InkWell(onTap: onTap, child: rowContent);
    }

    return rowContent;
  }

  Widget _buildDeltaBadge() {
    final isPos = _resolvedIsPositive;
    Color deltaColor;
    if (isPos == true) {
      deltaColor = AppColors.primary;
    } else if (isPos == false) {
      deltaColor = AppColors.danger;
    } else {
      deltaColor = AppColors.textSecondary;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6.0, vertical: 2.0),
      decoration: BoxDecoration(
        color: deltaColor.withAlpha(25),
        borderRadius: AppSpacing.borderRadiusSm,
      ),
      child: Text(
        delta!,
        style: AppTextStyles.labelSmall.copyWith(
          color: deltaColor,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
