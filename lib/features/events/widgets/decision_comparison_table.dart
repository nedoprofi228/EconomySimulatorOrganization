import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/format/money_format.dart';
import '../../../core/widgets/forecast_badge.dart';
import '../../../core/widgets/section_card.dart';
import '../models/event_forecast.dart';

/// Таблица сравнительного анализа за 30 дней (макет 05_decision_result).
class DecisionComparisonTable extends StatelessWidget {
  final EventComparisonResult comparison;

  const DecisionComparisonTable({required this.comparison, super.key});

  @override
  Widget build(BuildContext context) {
    final before = comparison.beforeEvent;
    final withoutDec = comparison.withoutDecision;
    final withDec = comparison.withDecision;

    return SectionCard(
      title: 'Сравнение за 30 дней',
      trailing: const ForecastBadge.forecast(),
      child: Table(
        columnWidths: const {
          0: FlexColumnWidth(2.2),
          1: FlexColumnWidth(1.6),
          2: FlexColumnWidth(1.7),
          3: FlexColumnWidth(1.7),
        },
        defaultVerticalAlignment: TableCellVerticalAlignment.middle,
        children: [
          // Заголовок таблицы
          TableRow(
            decoration: const BoxDecoration(
              border: Border(
                bottom: BorderSide(color: AppColors.divider, width: 1),
              ),
            ),
            children: [
              _buildHeaderCell('Показатель', align: TextAlign.left),
              _buildHeaderCell('До события'),
              _buildHeaderCell('Без решения\n(прогноз)'),
              _buildHeaderCell('Ваше решение\n(прогноз)'),
            ],
          ),

          // Строка 1: Выручка без НДС
          _buildRow(
            label: 'Выручка без НДС',
            before: formatMoney(before.revenueNet),
            withoutDec: formatMoney(withoutDec.revenueNet),
            withDec: formatMoney(withDec.revenueNet),
          ),

          // Строка 2: Затраты на сырьё
          _buildRow(
            label: 'Затраты на сырьё',
            before: formatMoney(before.rawMaterialsCost),
            withoutDec: formatMoney(withoutDec.rawMaterialsCost),
            withDec: formatMoney(withDec.rawMaterialsCost),
          ),

          // Строка 3: Прочие расходы
          _buildRow(
            label: 'Прочие расходы',
            before: formatMoney(before.otherExpenses),
            withoutDec: formatMoney(withoutDec.otherExpenses),
            withDec: formatMoney(withDec.otherExpenses),
          ),

          // Строка 4: Чистая прибыль (выделена зелёным фоном как на макете 05)
          _buildRow(
            label: 'Чистая прибыль',
            before: formatMoney(before.netProfit),
            withoutDec: formatMoney(withoutDec.netProfit),
            withDec: formatMoney(withDec.netProfit),
            isHighlighted: true,
            isBold: true,
            textColor: AppColors.primary,
          ),

          // Строка 5: Деньги на конец месяца
          _buildRow(
            label: 'Деньги на конец месяца',
            before: formatMoney(before.endCash),
            withoutDec: formatMoney(withoutDec.endCash),
            withDec: formatMoney(withDec.endCash),
            isBold: true,
            hasBottomBorder: false,
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderCell(String text, {TextAlign align = TextAlign.right}) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: AppSpacing.xs,
        horizontal: 2.0,
      ),
      child: Text(
        text,
        textAlign: align,
        style: AppTextStyles.bodySmall.copyWith(
          color: AppColors.textSecondary,
          fontWeight: FontWeight.w600,
          fontSize: 11,
        ),
      ),
    );
  }

  TableRow _buildRow({
    required String label,
    required String before,
    required String withoutDec,
    required String withDec,
    bool isHighlighted = false,
    bool isBold = false,
    Color? textColor,
    bool hasBottomBorder = true,
  }) {
    final textStyle = AppTextStyles.bodySmall.copyWith(
      color: textColor ?? AppColors.textPrimary,
      fontWeight: isBold ? FontWeight.w700 : FontWeight.w400,
      fontSize: 12,
    );

    return TableRow(
      decoration: BoxDecoration(
        color: isHighlighted ? AppColors.primarySurface : null,
        border: hasBottomBorder
            ? const Border(
                bottom: BorderSide(color: AppColors.divider, width: 0.8),
              )
            : null,
      ),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
          child: Text(
            label,
            style: textStyle.copyWith(
              color: isHighlighted ? AppColors.primary : AppColors.textPrimary,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
          child: Text(before, textAlign: TextAlign.right, style: textStyle),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
          child: Text(withoutDec, textAlign: TextAlign.right, style: textStyle),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
          child: Text(withDec, textAlign: TextAlign.right, style: textStyle),
        ),
      ],
    );
  }
}
