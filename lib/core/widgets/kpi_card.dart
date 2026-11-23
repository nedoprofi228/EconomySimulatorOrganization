import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_text_styles.dart';

/// Trend indicator direction for KPI values.
enum KpiTrend {
  /// Upward positive or growth trend.
  up,

  /// Downward negative or declining trend.
  down,

  /// Neutral / flat trend without change.
  neutral,

  /// No trend indicator.
  none,
}

/// Semantic status for KPI indicator.
enum KpiStatus {
  /// Standard / neutral status.
  normal,

  /// Explicitly positive performance.
  positive,

  /// Critical / danger status (loss, cash gap).
  negative,

  /// Warning / risk status.
  warning,
}

/// A reusable card component displaying a key performance indicator (KPI).
///
/// Follows design patterns from mockups `03_business_dashboard.png`,
/// `N14_business_dashboard_crisis.png`, and `N02_reports.png`.
class KpiCard extends StatelessWidget {
  /// Creates a KPI card.
  const KpiCard({
    required this.title,
    required this.value,
    this.subtitle,
    this.icon,
    this.iconWidget,
    this.trend = KpiTrend.none,
    this.trendLabel,
    this.isPositiveTrend,
    this.status = KpiStatus.normal,
    this.valueColor,
    this.badge,
    this.onTap,
    this.padding = AppSpacing.cardPaddingCompact,
    super.key,
  });

  /// Metric title (e.g. «Деньги на счёте», «Выручка»).
  final String title;

  /// Formatted metric value (e.g. «18 744 Br», «14%»).
  final String value;

  /// Optional subtitle or period description (e.g. «Текущий остаток», «Апрель 2026»).
  final String? subtitle;

  /// IconData to display inside the left icon container.
  final IconData? icon;

  /// Custom icon widget to display inside the left container.
  final Widget? iconWidget;

  /// Trend direction indicator.
  final KpiTrend trend;

  /// Optional label for trend percentage or difference (e.g. «+12,5%»).
  final String? trendLabel;

  /// Explicit override for whether the trend is positive (green) or negative (red).
  /// If null, defaults based on [trend] direction.
  final bool? isPositiveTrend;

  /// Semantic state of the indicator affecting icon and value colors.
  final KpiStatus status;

  /// Custom color override for the metric value.
  final Color? valueColor;

  /// Optional badge widget displayed in top right or next to value (e.g. `ForecastBadge`).
  final Widget? badge;

  /// Optional tap callback making the card interactive.
  final VoidCallback? onTap;

  /// Internal padding for the card.
  final EdgeInsetsGeometry padding;

  Color get _iconBackgroundColor {
    switch (status) {
      case KpiStatus.negative:
        return AppColors.dangerLight;
      case KpiStatus.warning:
        return AppColors.warningLight;
      case KpiStatus.positive:
      case KpiStatus.normal:
        return AppColors.primaryLight;
    }
  }

  Color get _iconForegroundColor {
    switch (status) {
      case KpiStatus.negative:
        return AppColors.danger;
      case KpiStatus.warning:
        return AppColors.warningDark;
      case KpiStatus.positive:
      case KpiStatus.normal:
        return AppColors.primaryDark;
    }
  }

  Color get _resolvedValueColor {
    if (valueColor != null) {
      return valueColor!;
    }
    switch (status) {
      case KpiStatus.negative:
        return AppColors.danger;
      case KpiStatus.warning:
        return AppColors.warningDark;
      case KpiStatus.positive:
        return AppColors.primaryDark;
      case KpiStatus.normal:
        return AppColors.textPrimary;
    }
  }

  bool get _isTrendPositive {
    if (isPositiveTrend != null) {
      return isPositiveTrend!;
    }
    return trend == KpiTrend.up;
  }

  @override
  Widget build(BuildContext context) {
    final cardContent = Padding(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    title,
                    style: AppTextStyles.metricLabel.copyWith(fontSize: 12),
                    maxLines: 1,
                  ),
                ),
              ),
              if (badge != null) ...[
                const SizedBox(width: AppSpacing.xs),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 55),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: badge!,
                  ),
                ),
              ] else if (trend != KpiTrend.none || trendLabel != null) ...[
                const SizedBox(width: AppSpacing.xs),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 55),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: _buildTrendIndicator(),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: [
              if (icon != null || iconWidget != null) ...[
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: _iconBackgroundColor,
                    borderRadius: AppSpacing.borderRadiusSm,
                  ),
                  alignment: Alignment.center,
                  child:
                      iconWidget ??
                      Icon(icon, size: 20, color: _iconForegroundColor),
                ),
                const SizedBox(width: AppSpacing.sm),
              ],
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    value,
                    style: AppTextStyles.metricLarge.copyWith(
                      color: _resolvedValueColor,
                    ),
                    maxLines: 1,
                  ),
                ),
              ),
              if (badge != null &&
                  (trend != KpiTrend.none || trendLabel != null)) ...[
                const SizedBox(width: AppSpacing.xs),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: _buildTrendIndicator(),
                  ),
                ),
              ],
            ],
          ),
          if (subtitle != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              subtitle!,
              style: AppTextStyles.labelSmall,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ],
      ),
    );

    const cardShape = RoundedRectangleBorder(
      borderRadius: AppSpacing.borderRadiusLg,
      side: BorderSide(color: AppColors.cardBorder, width: 1.0),
    );

    if (onTap != null) {
      return Card(
        color: AppColors.surface,
        elevation: 0,
        shape: cardShape,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppSpacing.borderRadiusLg,
          child: cardContent,
        ),
      );
    }

    return Card(
      color: AppColors.surface,
      elevation: 0,
      shape: cardShape,
      child: cardContent,
    );
  }

  Widget _buildTrendIndicator() {
    final isPos = _isTrendPositive;
    final isNeutral = trend == KpiTrend.neutral;

    final color = isNeutral
        ? AppColors.textMuted
        : (isPos ? AppColors.primary : AppColors.danger);

    IconData trendIcon;
    switch (trend) {
      case KpiTrend.up:
        trendIcon = Icons.trending_up_rounded;
      case KpiTrend.down:
        trendIcon = Icons.trending_down_rounded;
      case KpiTrend.neutral:
        trendIcon = Icons.trending_flat_rounded;
      case KpiTrend.none:
        trendIcon = isPos
            ? Icons.trending_up_rounded
            : Icons.trending_down_rounded;
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(trendIcon, size: 16, color: color),
        if (trendLabel != null) ...[
          const SizedBox(width: 2),
          Text(
            trendLabel!,
            style: AppTextStyles.labelSmall.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ],
    );
  }
}
