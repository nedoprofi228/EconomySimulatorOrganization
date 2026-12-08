import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/format/money_format.dart';
import '../../../engine/model/game_event.dart';
import '../../../engine/money.dart';
import '../models/event_forecast.dart';

/// Интерактивная карточка варианта управленческого решения (макет 04_economic_event).
class EventChoiceCard extends StatelessWidget {
  final GameEventChoice choice;
  final bool isSelected;
  final EventChoiceForecast? forecast;
  final EventChoiceForecast? defaultForecast;
  final VoidCallback onTap;

  const EventChoiceCard({
    required this.choice,
    required this.isSelected,
    this.forecast,
    this.defaultForecast,
    required this.onTap,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = choice.isEnabled;
    final effectiveSelected = enabled && isSelected;
    final borderColor = !enabled
        ? AppColors.cardBorder
        : (effectiveSelected ? AppColors.primary : AppColors.cardBorder);
    final backgroundColor = !enabled
        ? AppColors.surfaceSubtle
        : (effectiveSelected ? AppColors.primarySurface : AppColors.surface);

    return Semantics(
      selected: effectiveSelected,
      enabled: enabled,
      button: true,
      label: choice.title,
      child: Opacity(
        opacity: enabled ? 1.0 : 0.6,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeInOut,
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            border: Border.all(
              color: borderColor,
              width: effectiveSelected ? 1.5 : 1.0,
            ),
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: enabled ? onTap : null,
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Радио-индикатор
                    Padding(
                      padding: const EdgeInsets.only(
                        top: 2.0,
                        right: AppSpacing.sm,
                      ),
                      child: Icon(
                        !enabled
                            ? Icons.block_outlined
                            : (effectiveSelected
                                  ? Icons.radio_button_checked
                                  : Icons.radio_button_unchecked),
                        color: !enabled
                            ? AppColors.textMuted
                            : (effectiveSelected
                                  ? AppColors.primary
                                  : AppColors.textMuted),
                        size: 22,
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            choice.title,
                            style: AppTextStyles.titleSmall.copyWith(
                              color: enabled
                                  ? AppColors.textPrimary
                                  : AppColors.textSecondary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (choice.description != null &&
                              choice.description!.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              choice.description!,
                              style: AppTextStyles.bodySmall.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                          const SizedBox(height: AppSpacing.xs),

                          // Прогноз на 30 дней или причина недоступности
                          if (!enabled) ...[
                            Text(
                              'Недоступно при текущем остатке средств',
                              style: AppTextStyles.bodySmall.copyWith(
                                color: AppColors.danger,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ] else if (forecast != null) ...[
                            _buildForecastSummary(forecast!, defaultForecast),
                          ] else if (choice.costHint != null &&
                              choice.costHint!.isNotEmpty) ...[
                            Text(
                              choice.costHint!,
                              style: AppTextStyles.bodySmall.copyWith(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildForecastSummary(
    EventChoiceForecast forecast,
    EventChoiceForecast? baseline,
  ) {
    final profitNegative = forecast.netProfit < Money.zero;
    final cashNegative = forecast.endCash < Money.zero;
    final delta = baseline != null
        ? forecast.netProfit - baseline.netProfit
        : null;
    final probPct = forecast.successProbability != null
        ? (forecast.successProbability! * 100).round()
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (probPct != null) ...[
          Text(
            'Прогноз при успехе (шанс $probPct%):',
            style: AppTextStyles.labelSmall.copyWith(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 1),
        ],
        Text.rich(
          TextSpan(
            style: AppTextStyles.bodySmall.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
            children: [
              TextSpan(
                text: 'Прибыль ≈ ${formatMoney(forecast.netProfit)}',
                style: TextStyle(
                  color: profitNegative ? AppColors.danger : AppColors.primary,
                ),
              ),
              const TextSpan(
                text: ' · ',
                style: TextStyle(color: AppColors.textMuted),
              ),
              TextSpan(
                text: 'Деньги ≈ ${formatMoney(forecast.endCash)}',
                style: TextStyle(
                  color: cashNegative
                      ? AppColors.danger
                      : AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
        if (delta != null && delta != Money.zero) ...[
          const SizedBox(height: 2),
          Text(
            delta > Money.zero
                ? 'Выгоднее на +${formatMoney(delta)} к варианту по умолчанию'
                : 'Хуже на ${formatMoney(-delta)} к варианту по умолчанию',
            style: AppTextStyles.labelSmall.copyWith(
              color: delta > Money.zero
                  ? AppColors.primaryDark
                  : AppColors.danger,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ],
    );
  }
}
