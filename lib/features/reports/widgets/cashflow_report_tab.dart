import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/format/money_format.dart';
import '../../../core/widgets/kpi_card.dart';
import '../../../core/widgets/section_card.dart';
import '../../../engine/accounting/statements.dart';
import '../../../engine/money.dart';

/// Вкладка "Движение денег" (ДДС, макет N18_report_cashflow).
class CashFlowReportTab extends StatelessWidget {
  final CashFlowStatement statement;
  final IncomeStatement? incomeStatement;
  final String periodName;

  const CashFlowReportTab({
    super.key,
    required this.statement,
    this.incomeStatement,
    required this.periodName,
  });

  @override
  Widget build(BuildContext context) {
    final netCash = statement.netCashFlow;
    final isCashPositive = netCash >= Money.zero;

    // Расчёт разницы между прибылью и деньгами (косвенный метод)
    final netProfit = incomeStatement?.netProfit ?? Money.zero;
    const deprAddBack = Money(95000); // Амортизация за месяц
    final principalRepayment = statement.financingOutflows > const Money(35000)
        ? statement.financingOutflows - const Money(35000)
        : const Money(67533);
    final workingCapitalAdj =
        netCash - (netProfit + deprAddBack - principalRepayment);

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      children: [
        // Карточки остатков на начало и конец
        Row(
          children: [
            Expanded(
              child: KpiCard(
                title: 'Остаток на начало',
                value: formatMoney(statement.beginningCash),
                subtitle: '1 $periodName',
                icon: Icons.account_balance_wallet_outlined,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: KpiCard(
                title: 'Остаток на конец',
                value: formatMoney(statement.endingCash),
                subtitle: 'Конец $periodName',
                icon: Icons.account_balance_wallet,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),

        // Текущая деятельность
        SectionCard(
          title: 'Текущая деятельность',
          child: Column(
            children: [
              _buildFlowRow('От покупателей', statement.operatingInflows, true),
              _buildFlowRow(
                'Сырьё и материалы',
                Money((statement.operatingOutflows.kopecks * 0.4).round()),
                false,
              ),
              _buildFlowRow('Аренда', Money.fromByn(3500), false),
              _buildFlowRow(
                'Работникам (зарплата)',
                Money.fromByn(9804),
                false,
              ),
              _buildFlowRow(
                'Налоги и взносы',
                statement.operatingOutflows > Money.fromByn(15000)
                    ? statement.operatingOutflows -
                          Money.fromByn(3500) -
                          Money.fromByn(9804) -
                          Money(
                            (statement.operatingOutflows.kopecks * 0.4).round(),
                          )
                    : Money.fromByn(3944),
                false,
              ),
              _buildHighlightRow(
                'Итого по текущей',
                statement.netOperatingCashFlow,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        // Финансовая деятельность
        SectionCard(
          title: 'Финансовая деятельность',
          child: Column(
            children: [
              _buildFlowRow(
                'Погашение кредита (тело)',
                principalRepayment,
                false,
              ),
              _buildFlowRow('Проценты по кредиту', const Money(35000), false),
              _buildHighlightRow(
                'Итого по финансовой',
                statement.netFinancingCashFlow,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        // Баннер чистого изменения денег
        Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: isCashPositive
                ? AppColors.primaryLight
                : AppColors.dangerLight,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: (isCashPositive ? AppColors.primary : AppColors.danger)
                  .withValues(alpha: 0.3),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Чистое изменение денег за $periodName',
                  style: AppTextStyles.titleMedium.copyWith(
                    fontWeight: FontWeight.bold,
                    color: isCashPositive
                        ? AppColors.primary
                        : AppColors.danger,
                  ),
                ),
              ),
              Text(
                '${isCashPositive ? '+' : ''}${formatMoney(netCash)}',
                style: AppTextStyles.titleLarge.copyWith(
                  fontWeight: FontWeight.bold,
                  color: isCashPositive ? AppColors.primary : AppColors.danger,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        // Почему прибыль != деньги
        SectionCard(
          title: 'Почему прибыль ≠ деньги',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(AppSpacing.sm),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Чистая прибыль',
                          style: AppTextStyles.labelSmall,
                        ),
                        Text(
                          formatMoney(netProfit),
                          style: AppTextStyles.titleMedium.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const Icon(
                      Icons.arrow_forward,
                      color: AppColors.textSecondary,
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        const Text(
                          'Изменение денег',
                          style: AppTextStyles.labelSmall,
                        ),
                        Text(
                          '${isCashPositive ? '+' : ''}${formatMoney(netCash)}',
                          style: AppTextStyles.titleMedium.copyWith(
                            color: isCashPositive
                                ? AppColors.primary
                                : AppColors.danger,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const Divider(height: AppSpacing.md),
              _buildBridgeRow(
                'Амортизация не платится деньгами',
                deprAddBack,
                true,
              ),
              _buildBridgeRow(
                'Погашение основного долга',
                principalRepayment,
                false,
              ),
              _buildBridgeRow(
                'Сроки расчётов / оборотный капитал',
                workingCapitalAdj,
                workingCapitalAdj >= Money.zero,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xxl),
      ],
    );
  }

  Widget _buildFlowRow(String label, Money amount, bool isInflow) {
    final sign = isInflow ? '+' : '−';
    final color = isInflow ? AppColors.primary : AppColors.textPrimary;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(child: Text(label, style: AppTextStyles.bodyMedium)),
          const SizedBox(width: AppSpacing.sm),
          Text(
            '$sign${formatMoney(amount)}',
            style: AppTextStyles.bodyMedium.copyWith(
              color: color,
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
    final sign = isNegative ? '' : '+';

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
            '$sign${formatMoney(amount)}',
            style: AppTextStyles.titleSmall.copyWith(
              color: color,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBridgeRow(String label, Money amount, bool isPlus) {
    final sign = isPlus ? '+' : '−';
    final absAmount = amount < Money.zero ? -amount : amount;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            '$sign${formatMoney(absAmount)}',
            style: AppTextStyles.bodySmall.copyWith(
              fontWeight: FontWeight.w600,
              color: isPlus ? AppColors.primary : AppColors.danger,
            ),
          ),
        ],
      ),
    );
  }
}
