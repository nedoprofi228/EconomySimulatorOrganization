import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/format/money_format.dart';
import '../../../engine/model/game_event.dart';
import '../models/event_forecast.dart';

/// Интерактивная карточка варианта управленческого решения (макет 04_economic_event).
class EventChoiceCard extends StatelessWidget {
  final GameEventChoice choice;
  final bool isSelected;
  final EventChoiceForecast? forecast;
  final VoidCallback onTap;

  const EventChoiceCard({
    required this.choice,
    required this.isSelected,
    this.forecast,
    required this.onTap,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final borderColor = isSelected ? AppColors.primary : AppColors.cardBorder;
    final backgroundColor = isSelected
        ? AppColors.primarySurface
        : AppColors.surface;

    return Semantics(
      selected: isSelected,
      button: true,
      label: choice.title,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeInOut,
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            border: Border.all(
              color: borderColor,
              width: isSelected ? 1.5 : 1.0,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Радио-индикатор
              Padding(
                padding: const EdgeInsets.only(top: 2.0, right: AppSpacing.sm),
                child: Icon(
                  isSelected
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                  color: isSelected ? AppColors.primary : AppColors.textMuted,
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
                        color: AppColors.textPrimary,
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

                    // Прогноз на 30 дней
                    if (forecast != null) ...[
                      Text(
                        'Прибыль ≈ ${formatMoney(forecast!.netProfit)} · Деньги ≈ ${formatMoney(forecast!.endCash)}',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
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
    );
  }
}
