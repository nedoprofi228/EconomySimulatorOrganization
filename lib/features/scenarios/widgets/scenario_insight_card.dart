import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/format/money_format.dart';
import '../../../engine/forecast.dart';
import '../../../engine/money.dart';
import '../models/scenario_definition.dart';

/// Карточка вывода и предупреждения для выбранного сценария (макет 10_scenario_analysis).
class ScenarioInsightCard extends StatelessWidget {
  final ScenarioDefinition definition;
  final ForecastReport? report;

  const ScenarioInsightCard({
    super.key,
    required this.definition,
    required this.report,
  });

  @override
  Widget build(BuildContext context) {
    if (report == null) return const SizedBox.shrink();

    final r = report!;
    final revFormatted = formatMoney(r.totalRevenueNet, showKopecks: false);
    final minCashFormatted = formatMoney(r.minCash, showKopecks: false);
    final isMinCashNegative = r.minCash < Money.zero;
    final isLoss = r.totalNetProfit < Money.zero;

    String insightText;
    if (isMinCashNegative) {
      insightText =
          'При выручке $revFormatted прогнозируемый минимум денег — $minCashFormatted. Возникает риск кассового разрыва.';
    } else if (isLoss) {
      final profitFormatted = formatMoney(r.totalNetProfit, showKopecks: false);
      insightText =
          'При выручке $revFormatted прогнозируется убыток $profitFormatted, однако остаток денег не опускается ниже нуля ($minCashFormatted).';
    } else {
      insightText =
          'При выручке $revFormatted чистая прибыль составит ${formatMoney(r.totalNetProfit, showKopecks: false)}, прогнозируемый минимум денег — $minCashFormatted. Финансовая устойчивость сохраняется.';
    }

    final hasRisk = isMinCashNegative || isLoss;

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: hasRisk
                ? AppColors.primary.withValues(alpha: 0.06)
                : AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: hasRisk
                  ? AppColors.primary.withValues(alpha: 0.3)
                  : AppColors.cardBorder,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: (hasRisk ? AppColors.warning : AppColors.primary)
                      .withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  hasRisk
                      ? Icons.warning_amber_rounded
                      : Icons.check_circle_outline_rounded,
                  color: hasRisk ? AppColors.warning : AppColors.primary,
                  size: 20,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${definition.name} сценарий',
                      style: AppTextStyles.titleMedium.copyWith(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      insightText,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.textPrimary,
                        fontSize: 13,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Center(
          child: Text(
            'Оценка модели, не гарантия',
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.textSecondary,
              fontStyle: FontStyle.italic,
            ),
          ),
        ),
      ],
    );
  }
}
