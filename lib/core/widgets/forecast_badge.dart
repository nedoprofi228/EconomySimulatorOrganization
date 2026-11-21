import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_text_styles.dart';

/// Semantic types for [ForecastBadge].
enum ForecastBadgeType {
  /// Forecast metric calculated by simulation model.
  forecast,

  /// Historical / actual fact data.
  fact,
}

/// A standardized badge to distinguish forecast data from factual accounting data.
///
/// Mandated by `AGENTS.md §5` and `SCREENS.md §53`:
/// «Прогнозы — чип «Прогноз» и подпись «Оценка модели, не гарантия».
/// Фактические данные — чип «Факт».»
class ForecastBadge extends StatelessWidget {
  /// Base constructor.
  const ForecastBadge({
    this.type = ForecastBadgeType.forecast,
    this.customLabel,
    this.showDisclaimer = false,
    this.disclaimerText = 'Оценка модели, не гарантия',
    this.isCompact = false,
    super.key,
  });

  /// Convenience constructor for forecast metrics.
  const ForecastBadge.forecast({
    Key? key,
    String? customLabel,
    bool showDisclaimer = false,
    String disclaimerText = 'Оценка модели, не гарантия',
    bool isCompact = false,
  }) : this(
         key: key,
         type: ForecastBadgeType.forecast,
         customLabel: customLabel,
         showDisclaimer: showDisclaimer,
         disclaimerText: disclaimerText,
         isCompact: isCompact,
       );

  /// Convenience constructor for factual accounting data.
  const ForecastBadge.fact({
    Key? key,
    String? customLabel,
    bool isCompact = false,
  }) : this(
         key: key,
         type: ForecastBadgeType.fact,
         customLabel: customLabel,
         showDisclaimer: false,
         isCompact: isCompact,
       );

  /// Semantic badge type (forecast or fact).
  final ForecastBadgeType type;

  /// Custom label text overriding the default «Прогноз» or «Факт».
  final String? customLabel;

  /// Whether to display the disclaimer caption «Оценка модели, не гарантия».
  final bool showDisclaimer;

  /// Text for the disclaimer caption.
  final String disclaimerText;

  /// Compact mode for tight tables and dense layouts.
  final bool isCompact;

  bool get isForecast => type == ForecastBadgeType.forecast;

  Color get _badgeBackgroundColor {
    return isForecast ? AppColors.warningLight : AppColors.primaryLight;
  }

  Color get _badgeTextColor {
    return isForecast ? AppColors.warningDark : AppColors.primaryDark;
  }

  String get _label {
    if (customLabel != null) {
      return customLabel!;
    }
    return isForecast ? 'Прогноз' : 'Факт';
  }

  @override
  Widget build(BuildContext context) {
    final chip = Container(
      padding: EdgeInsets.symmetric(
        horizontal: isCompact ? 8.0 : 10.0,
        vertical: isCompact ? 2.0 : 4.0,
      ),
      decoration: BoxDecoration(
        color: _badgeBackgroundColor,
        borderRadius: AppSpacing.borderRadiusPill,
        border: Border.all(color: _badgeTextColor.withAlpha(40), width: 1.0),
      ),
      child: Text(
        _label,
        style: AppTextStyles.badge.copyWith(
          color: _badgeTextColor,
          fontSize: isCompact ? 11.0 : 12.0,
          fontWeight: FontWeight.w600,
        ),
      ),
    );

    if (showDisclaimer && isForecast) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: [
          chip,
          const SizedBox(height: 2),
          Text(
            disclaimerText,
            style: AppTextStyles.labelSmall.copyWith(
              color: AppColors.textMuted,
            ),
          ),
        ],
      );
    }

    return chip;
  }
}
