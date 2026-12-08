import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/format/money_format.dart';
import '../../../core/widgets/forecast_badge.dart';
import '../../../core/widgets/section_card.dart';
import '../../../core/widgets/value_row.dart';
import '../../../engine/forecast.dart';
import '../../../engine/money.dart';
import '../../../engine/presets/bakery_preset.dart';

/// Карточка 30-дневного предпросмотра управленческих решений (макеты 06 и N15).
class DecisionPreviewCard extends StatelessWidget {
  final DecisionComparison? comparison;
  final bool isPricesTab;
  final BakeryPreset preset;
  final Map<String, int> draftPlans;
  final Map<String, Money> draftPrices;
  final Map<String, Money> currentPrices;

  const DecisionPreviewCard({
    super.key,
    required this.comparison,
    required this.isPricesTab,
    required this.preset,
    this.draftPlans = const {},
    this.draftPrices = const {},
    this.currentPrices = const {},
  });

  @override
  Widget build(BuildContext context) {
    if (comparison == null) {
      return const SizedBox.shrink();
    }

    final base = comparison!.baseline;
    final draft = comparison!.withDecisions;

    final profitDeltaPositive = draft.totalNetProfit >= base.totalNetProfit;
    final cashDeltaPositive = draft.endCash >= base.endCash;

    return SectionCard(
      title: isPricesTab
          ? 'Предпросмотр · 30 дней'
          : 'Предпросмотр последствий',
      trailing: isPricesTab
          ? const ForecastBadge()
          : Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '30 дней',
                style: AppTextStyles.labelSmall.copyWith(
                  color: AppColors.primaryDark,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isPricesTab) ...[
            const Text('Маржа на единицу', style: AppTextStyles.labelMedium),
            const SizedBox(height: AppSpacing.xs),
            for (final p in preset.products) ...[_buildUnitMarginRow(p)],
            const Divider(height: AppSpacing.lg),
          ],
          if (isPricesTab) ...[
            ValueRow(
              label: 'Выручка без НДС',
              previousValue: formatMoney(base.totalRevenue.netFromGross(1000)),
              newValue: formatMoney(draft.totalRevenue.netFromGross(1000)),
              isPositiveDelta: draft.totalRevenue >= base.totalRevenue,
            ),
            ValueRow(
              label: 'Маржинальный доход',
              previousValue: formatMoney(_calcGrossMargin(base)),
              newValue: formatMoney(_calcGrossMargin(draft)),
              isPositiveDelta:
                  _calcGrossMargin(draft) >= _calcGrossMargin(base),
            ),
          ],
          ValueRow(
            label: 'Чистая прибыль',
            previousValue: formatMoney(base.totalNetProfit),
            newValue: formatMoney(draft.totalNetProfit),
            isPositiveDelta: profitDeltaPositive,
            isEmphasized: true,
          ),
          ValueRow(
            label: isPricesTab ? 'Деньги на конец' : 'Деньги на конец периода',
            previousValue: formatMoney(base.endCash),
            newValue: formatMoney(draft.endCash),
            isPositiveDelta: cashDeltaPositive,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            isPricesTab
                ? 'Оценка модели, не гарантия'
                : 'При неизменном спросе и действующих ценах.',
            style: AppTextStyles.labelSmall.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUnitMarginRow(ProductConfig product) {
    final directCost = Money((preset.directCostPerUnit(product) * 100).round());
    final oldPrice = currentPrices[product.id] ?? product.retailPriceWithVat;
    final newPrice = draftPrices[product.id] ?? oldPrice;
    final oldMargin = oldPrice.netFromGross(1000) - directCost;
    final newMargin = newPrice.netFromGross(1000) - directCost;

    return ValueRow(
      label: product.name,
      previousValue: formatMoney(oldMargin),
      newValue: formatMoney(newMargin),
      isPositiveDelta: newMargin >= oldMargin,
      padding: const EdgeInsets.symmetric(vertical: 2),
    );
  }

  Money _calcGrossMargin(ForecastReport report) {
    if (report.contributionMargin != null) {
      return report.contributionMargin!;
    }
    return report.totalRevenueNet;
  }
}
