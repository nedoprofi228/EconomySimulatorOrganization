import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/format/money_format.dart';
import '../../../core/widgets/section_card.dart';
import '../../../core/widgets/value_row.dart';
import '../../../engine/formulas/result.dart';
import '../../../engine/money.dart';
import '../../../engine/reports/efficiency_report.dart';

/// Карточка ассортиментной эффективности по видам выпечки.
class ProductEfficiencyCard extends StatelessWidget {
  final List<ProductEfficiencyItem> products;
  final VoidCallback? onHelpTap;

  const ProductEfficiencyCard({
    super.key,
    required this.products,
    this.onHelpTap,
  });

  String _fmtPct(FormulaResult<double> result) {
    if (!result.isDefined) return '—';
    return '${result.valueOrThrow.toStringAsFixed(1).replaceAll('.', ',')}%';
  }

  String _fmtMarginPerUnit(FormulaResult<Money> result, String unitSuffix) {
    if (!result.isDefined) return '—';
    return '${formatMoney(result.valueOrThrow, symbol: '')} $unitSuffix';
  }

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: 'Эффективность по видам продукции',
      subtitle: 'Вклад каждого изделия в выручку, маржу и загрузку узких мест',
      trailing: onHelpTap != null
          ? IconButton(
              icon: const Icon(
                Icons.help_outline_rounded,
                size: 20,
                color: AppColors.primary,
              ),
              tooltip: 'Открыть урок',
              onPressed: onHelpTap,
            )
          : null,
      child: products.isEmpty
          ? Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
              child: Text(
                'Нет данных по изделиям за выбранный период',
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            )
          : Column(
              children: [
                for (var i = 0; i < products.length; i++) ...[
                  if (i > 0) const SizedBox(height: AppSpacing.md),
                  _buildProductBlock(products[i]),
                ],
              ],
            ),
    );
  }

  Widget _buildProductBlock(ProductEfficiencyItem item) {
    final shareText = item.revenueSharePercent.isDefined
        ? 'Доля ${_fmtPct(item.revenueSharePercent)}'
        : 'Доля —';

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surfaceSubtle,
        borderRadius: AppSpacing.borderRadiusMd,
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  item.productName,
                  style: AppTextStyles.titleMedium.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: 2,
                ),
                decoration: const BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: AppSpacing.borderRadiusSm,
                ),
                child: Text(
                  shareText,
                  style: AppTextStyles.labelSmall.copyWith(
                    color: AppColors.primaryDark,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          ValueRow(label: 'Продано', value: '${item.soldQty} шт.'),
          ValueRow(
            label: 'Выручка без НДС',
            value: formatMoney(item.revenueNet),
          ),
          ValueRow(
            label: 'Маржинальный доход',
            value: formatMoney(item.contributionMargin),
            subtitle:
                'Прямые переменные затраты: ${formatMoney(item.variableCosts)}',
          ),
          ValueRow(
            label: 'Маржинальность (МД / В)',
            value: _fmtPct(item.marginPercent),
            subtitle: item.marginPercent is FormulaUndefined<double>
                ? (item.marginPercent as FormulaUndefined<double>).reason
                : null,
          ),
          ValueRow(
            label: 'Наценка к переменным затратам',
            value: _fmtPct(item.directMarkupPercent),
            subtitle: item.directMarkupPercent is FormulaUndefined<double>
                ? (item.directMarkupPercent as FormulaUndefined<double>).reason
                : null,
          ),
          ValueRow(
            label: 'Вклад на 1 мин пекаря',
            value: _fmtMarginPerUnit(item.marginPerBakerMinute, 'Br/мин'),
            subtitle: item.marginPerBakerMinute is FormulaUndefined<Money>
                ? (item.marginPerBakerMinute as FormulaUndefined<Money>).reason
                : null,
          ),
          ValueRow(
            label: 'Вклад на 1 ед. печи',
            value: _fmtMarginPerUnit(item.marginPerOvenUnit, 'Br/ед.'),
            subtitle: item.marginPerOvenUnit is FormulaUndefined<Money>
                ? (item.marginPerOvenUnit as FormulaUndefined<Money>).reason
                : null,
          ),
        ],
      ),
    );
  }
}
