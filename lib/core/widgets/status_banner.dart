import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_text_styles.dart';

/// Semantic types for [StatusBanner].
enum StatusBannerType {
  /// Information or hint (blue).
  info,

  /// Warning or risk alert (amber).
  warning,

  /// Critical danger, cash gap, or error (red).
  danger,

  /// Positive confirmation or success (green).
  success,
}

/// A themed banner used for contextual notifications, warnings, and messages.
///
/// Follows design specs from mockups `05_decision_result.png`, `N15_management_prices.png`,
/// `N20_hire_sheet.png`, and `N14_business_dashboard_crisis.png`.
class StatusBanner extends StatelessWidget {
  /// Creates a status banner.
  const StatusBanner({
    required this.message,
    this.type = StatusBannerType.info,
    this.title,
    this.icon,
    this.actionLabel,
    this.onAction,
    this.action,
    this.onClose,
    this.margin,
    this.padding = const EdgeInsets.all(AppSpacing.md),
    super.key,
  });

  /// Primary message text.
  final String message;

  /// Semantic category determining color palette and icon.
  final StatusBannerType type;

  /// Optional bold title for the banner.
  final String? title;

  /// Custom icon overriding the type's default icon.
  final IconData? icon;

  /// Text for inline action button/link (e.g. «Подробнее», «Заказать»).
  final String? actionLabel;

  /// Callback when [actionLabel] is tapped.
  final VoidCallback? onAction;

  /// Custom action widget (alternative to [actionLabel] + [onAction]).
  final Widget? action;

  /// Optional close callback; if provided, displays a close icon button.
  final VoidCallback? onClose;

  /// Outer margin around the banner.
  final EdgeInsetsGeometry? margin;

  /// Internal padding for the banner container.
  final EdgeInsetsGeometry padding;

  Color get _backgroundColor {
    switch (type) {
      case StatusBannerType.info:
        return AppColors.infoLight;
      case StatusBannerType.warning:
        return AppColors.warningLight;
      case StatusBannerType.danger:
        return AppColors.dangerLight;
      case StatusBannerType.success:
        return AppColors.primaryLight;
    }
  }

  Color get _accentColor {
    switch (type) {
      case StatusBannerType.info:
        return AppColors.infoDark;
      case StatusBannerType.warning:
        return AppColors.warningDark;
      case StatusBannerType.danger:
        return AppColors.dangerDark;
      case StatusBannerType.success:
        return AppColors.primaryDark;
    }
  }

  IconData get _defaultIcon {
    switch (type) {
      case StatusBannerType.info:
        return Icons.info_outline_rounded;
      case StatusBannerType.warning:
        return Icons.warning_amber_rounded;
      case StatusBannerType.danger:
        return Icons.error_outline_rounded;
      case StatusBannerType.success:
        return Icons.check_circle_outline_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final effectiveAccent = _accentColor;
    final effectiveIcon = icon ?? _defaultIcon;

    return Container(
      margin: margin,
      padding: padding,
      decoration: BoxDecoration(
        color: _backgroundColor,
        borderRadius: AppSpacing.borderRadiusMd,
        border: Border.all(color: effectiveAccent.withAlpha(50), width: 1.0),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(effectiveIcon, color: effectiveAccent, size: 22),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (title != null) ...[
                  Text(
                    title!,
                    style: AppTextStyles.labelLarge.copyWith(
                      color: effectiveAccent,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                ],
                Text(
                  message,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: effectiveAccent,
                  ),
                ),
                if (action != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  action!,
                ] else if (actionLabel != null && onAction != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  InkWell(
                    onTap: onAction,
                    child: Text(
                      actionLabel!,
                      style: AppTextStyles.labelMedium.copyWith(
                        color: effectiveAccent,
                        fontWeight: FontWeight.w700,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (onClose != null) ...[
            const SizedBox(width: AppSpacing.xs),
            IconButton(
              icon: Icon(Icons.close_rounded, size: 18, color: effectiveAccent),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
              onPressed: onClose,
            ),
          ],
        ],
      ),
    );
  }
}
