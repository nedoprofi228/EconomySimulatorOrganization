import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/format/money_format.dart';
import '../../../core/widgets/kpi_card.dart';
import '../../../core/widgets/section_card.dart';
import '../../../engine/accounting/statements.dart';
import '../../../engine/money.dart';

/// Вкладка "Прибыли и убытки" (макет N02_reports).
class PnlReportTab extends StatelessWidget {
  final IncomeStatement statement;
  final MarginalStatement? marginStatement;
  final String periodName;

  const PnlReportTab({
    super.key,
    required this.statement,
    this.marginStatement,
    required this.periodName,
  });

  @override
  Widget build(BuildContext context) {
    // Расчёт безубыточности и запаса прочности
    final fixedCosts =
        marginStatement?.fixedCosts ??
        (statement.administrativeExpenses + statement.sellingExpenses);
    final revenue = statement.revenueNet;
    final variableCosts =
        marginStatement?.variableCosts ?? statement.costOfGoodsSold;
    final cm = revenue > variableCosts ? revenue - variableCosts : Money.zero;
    final cmRatio = revenue.isPositive ? cm.kopecks / revenue.kopecks : 0.0;

    final breakEvenRev = (cmRatio > 0 && fixedCosts.isPositive)
        ? Money((fixedCosts.kopecks / cmRatio).round())
        : Money.zero;

    final safetyMarginPct = (revenue > breakEvenRev && revenue.isPositive)
        ? ((revenue.kopecks - breakEvenRev.kopecks) / revenue.kopecks * 100)
        : 0.0;

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      children: [
        SectionCard(
          title: 'Отчёт о прибылях и убытках',
          trailing: IconButton(
            icon: const Icon(
              Icons.help_outline_rounded,
              size: 20,
              color: AppColors.primary,
            ),
            tooltip: 'Открыть урок',
            onPressed: () => context.push('/book/lesson?id=L07'),
          ),
          child: Column(
            children: [
              _buildTableHeader(),
              const Divider(height: AppSpacing.sm),
              _buildRow('Выручка без НДС', statement.revenueNet),
              _buildRow('Себестоимость реализации', statement.costOfGoodsSold),
              _buildHighlightRow('Валовая прибыль', statement.grossProfit),
              _buildRow(
                'Управленческие расходы',
                statement.administrativeExpenses,
              ),
              _buildRow('Расходы на реализацию', statement.sellingExpenses),
              _buildHighlightRow(
                'Прибыль от реализации',
                statement.operatingProfit,
              ),
              _buildRow('Проценты по кредиту', statement.interestExpense),
              _buildRow(
                'Прибыль до налогообложения',
                statement.profitBeforeTax,
              ),
              _buildRow('Налог на прибыль (20%)', statement.incomeTax),
              _buildHighlightRow('Чистая прибыль', statement.netProfit),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Expanded(
              child: KpiCard(
                title: 'Точка безубыточности',
                value: formatMoney(breakEvenRev),
                subtitle: periodName,
                icon: Icons.track_changes,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: KpiCard(
                title: 'Запас прочности',
                value:
                    '${safetyMarginPct.toStringAsFixed(1).replaceAll('.', ',')}%',
                subtitle: periodName,
                icon: Icons.shield_outlined,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xxl),
      ],
    );
  }

  Widget _buildTableHeader() {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(child: Text('Статья', style: AppTextStyles.labelMedium)),
          Text('Сумма, Br', style: AppTextStyles.labelMedium),
        ],
      ),
    );
  }

  Widget _buildRow(String label, Money amount) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(child: Text(label, style: AppTextStyles.bodyMedium)),
          const SizedBox(width: AppSpacing.sm),
          Text(
            formatMoney(amount),
            style: AppTextStyles.bodyMedium.copyWith(
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHighlightRow(String label, Money amount) {
    final isNegative = amount < Money.zero;
    final color = isNegative ? AppColors.danger : AppColors.primary;
    final bgColor = isNegative ? AppColors.dangerLight : AppColors.primaryLight;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 8,
      ),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              style: AppTextStyles.titleSmall.copyWith(
                color: color,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            formatMoney(amount),
            style: AppTextStyles.titleSmall.copyWith(
              color: color,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
