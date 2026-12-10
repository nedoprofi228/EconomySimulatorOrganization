import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/format/money_format.dart';
import '../../../core/widgets/forecast_badge.dart';
import '../../../core/widgets/section_card.dart';
import '../../../engine/money.dart';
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
    final hasOtherIncome =
        before.otherIncome > Money.zero ||
        withoutDec.otherIncome > Money.zero ||
        withDec.otherIncome > Money.zero;

    return SectionCard(
      title: 'Сравнение за 30 дней',
      trailing: const ForecastBadge.forecast(),
      child: Table(
        columnWidths: const {
          0: FlexColumnWidth(2.0),
          1: FlexColumnWidth(1.6),
          2: FlexColumnWidth(1.6),
          3: FlexColumnWidth(1.75),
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
              _buildHeaderCell('Ваше решение\n(прогноз)', isLast: true),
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

          if (hasOtherIncome)
            _buildRow(
              label: 'Прочие доходы',
              before: formatMoney(before.otherIncome),
              withoutDec: formatMoney(withoutDec.otherIncome),
              withDec: formatMoney(withDec.otherIncome),
            ),

          // Строка 4: Чистая прибыль (зелёный для прибыли, красный для убытка)
          _buildRow(
            label: 'Чистая прибыль',
            before: formatMoney(before.netProfit),
            withoutDec: formatMoney(withoutDec.netProfit),
            withDec: formatMoney(withDec.netProfit),
            isHighlighted: true,
            isBold: true,
            beforeColor: before.netProfit < Money.zero
                ? AppColors.danger
                : AppColors.primary,
            withoutColor: withoutDec.netProfit < Money.zero
                ? AppColors.danger
                : AppColors.primary,
            withColor: withDec.netProfit < Money.zero
                ? AppColors.danger
                : AppColors.primary,
          ),

          // Строка 5: Деньги на конец месяца
          _buildRow(
            label: 'Деньги на конец месяца',
            before: formatMoney(before.endCash),
            withoutDec: formatMoney(withoutDec.endCash),
            withDec: formatMoney(withDec.endCash),
            isBold: true,
            beforeColor: before.endCash < Money.zero ? AppColors.danger : null,
            withoutColor: withoutDec.endCash < Money.zero
                ? AppColors.danger
                : null,
            withColor: withDec.endCash < Money.zero ? AppColors.danger : null,
            hasBottomBorder: false,
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderCell(
    String text, {
    TextAlign align = TextAlign.right,
    bool isLast = false,
  }) {
    return Padding(
      padding: EdgeInsets.only(
        top: AppSpacing.xs,
        bottom: AppSpacing.xs,
        left: align == TextAlign.left ? 6.0 : 4.0,
        right: isLast ? 8.0 : (align == TextAlign.left ? 6.0 : 2.0),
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

  Widget _buildNumberCell(
    String value,
    TextStyle style, {
    bool isLast = false,
  }) {
    return Padding(
      padding: EdgeInsets.only(
        top: AppSpacing.sm,
        bottom: AppSpacing.sm,
        left: 4.0,
        right: isLast ? 8.0 : 2.0,
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerRight,
        child: Text(
          value,
          textAlign: TextAlign.right,
          maxLines: 1,
          softWrap: false,
          style: style,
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
    Color? beforeColor,
    Color? withoutColor,
    Color? withColor,
    bool hasBottomBorder = true,
  }) {
    final baseStyle = AppTextStyles.bodySmall.copyWith(
      color: AppColors.textPrimary,
      fontWeight: isBold ? FontWeight.w700 : FontWeight.w400,
      fontSize: 12,
    );

    return TableRow(
      decoration: BoxDecoration(
        color: isHighlighted ? AppColors.primarySurface : null,
        borderRadius: isHighlighted ? BorderRadius.circular(6) : null,
        border: hasBottomBorder
            ? const Border(
                bottom: BorderSide(color: AppColors.divider, width: 0.8),
              )
            : null,
      ),
      children: [
        Padding(
          padding: const EdgeInsets.only(
            top: AppSpacing.sm,
            bottom: AppSpacing.sm,
            left: 6.0,
            right: 6.0,
          ),
          child: Text(
            label,
            style: baseStyle.copyWith(
              color: isHighlighted ? AppColors.primary : AppColors.textPrimary,
            ),
          ),
        ),
        _buildNumberCell(
          before,
          beforeColor != null
              ? baseStyle.copyWith(color: beforeColor)
              : baseStyle,
        ),
        _buildNumberCell(
          withoutDec,
          withoutColor != null
              ? baseStyle.copyWith(color: withoutColor)
              : baseStyle,
        ),
        _buildNumberCell(
          withDec,
          withColor != null ? baseStyle.copyWith(color: withColor) : baseStyle,
          isLast: true,
        ),
      ],
    );
  }
}
