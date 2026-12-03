import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/format/money_format.dart';
import '../../../core/widgets/kpi_card.dart';
import '../../../core/widgets/section_card.dart';
import '../../../core/widgets/value_row.dart';
import '../../../engine/accounting/statements.dart';
import '../../../engine/formulas/liquidity.dart';
import '../../../engine/formulas/result.dart';
import '../../../engine/money.dart';

/// Вкладка "Бухгалтерский баланс" (макет N17_report_balance).
class BalanceReportTab extends StatelessWidget {
  final BalanceSheet statement;
  final String asOfLabel;

  const BalanceReportTab({
    super.key,
    required this.statement,
    required this.asOfLabel,
  });

  @override
  Widget build(BuildContext context) {
    final s = statement;

    // Расчёт коэффициентов ликвидности и автономии
    final currentLiabilities = s.currentLiabilities.isPositive
        ? s.currentLiabilities
        : const Money(10000); // Защита от деления на ноль
    final liqResult = currentLiquidityRatio(
      currentAssets: s.currentAssets,
      shortTermLiabilities: currentLiabilities,
    );
    final liqRatio = liqResult.valueOrNull ?? 2.0;

    final autoResult = autonomyRatio(
      equity: s.totalEquity,
      totalAssets: s.totalAssets,
    );
    final autoRatio = autoResult.valueOrNull ?? 0.6;
    final quickResult = quickLiquidityRatio(
      currentAssets: s.currentAssets,
      inventory: s.totalInventories,
      shortTermLiabilities: s.currentLiabilities,
    );
    final absResult = absoluteLiquidityRatio(
      cashAndEquivalents: s.totalCash,
      shortTermLiabilities: s.currentLiabilities,
    );
    final k2Result = ownWorkingCapitalRatio(
      equity: s.totalEquity,
      nonCurrentAssets: s.nonCurrentAssets,
      currentAssets: s.currentAssets,
    );
    final deResult = debtToEquityRatio(
      totalDebt: s.longTermLiabilities + s.shortTermLoans,
      equity: s.totalEquity,
    );

    String fmtRatio(FormulaResult<double> r) {
      if (!r.isDefined) return '—';
      return r.valueOrThrow.toStringAsFixed(2).replaceAll('.', ',');
    }

    final isBalanced = s.isBalanced;

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      children: [
        // АКТИВ
        SectionCard(
          title: 'АКТИВ',
          trailing: IconButton(
            icon: const Icon(
              Icons.help_outline_rounded,
              size: 20,
              color: AppColors.primary,
            ),
            tooltip: 'Открыть урок',
            onPressed: () => context.push('/book/lesson?id=L08'),
          ),
          child: Column(
            children: [
              _buildAssetRow(
                'Основные средства (остаточная)',
                s.fixedAssetsNet,
                subtitle:
                    '${formatMoney(s.fixedAssetsGross)} − амортизация ${formatMoney(s.accumulatedDepreciation)}',
              ),
              _buildRow('Запасы', s.totalInventories),
              if (s.cashInTransit.isPositive)
                _buildRow(
                  'Денежные средства в пути (эквайринг)',
                  s.cashInTransit,
                ),
              _buildRow('Денежные средства на счетах', s.totalCash),
              _buildHighlightRow('Итого АКТИВЫ', s.totalAssets),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        // ПАССИВ
        SectionCard(
          title: 'ПАССИВ',
          child: Column(
            children: [
              _buildRow('Уставный капитал', s.charterCapital),
              _buildRow(
                'Нераспределённая прибыль',
                s.retainedEarnings + s.currentYearProfit,
              ),
              _buildAssetRow(
                'Кредит',
                s.longTermLiabilities + s.shortTermLoans,
                subtitle:
                    'В т.ч. краткосрочная часть ${formatMoney(s.shortTermLoans)}',
              ),
              _buildRow(
                'Задолженность поставщикам',
                s.accountsPayableSuppliers,
              ),
              _buildRow(
                'Налоги и взносы (68, 69)',
                s.taxesPayable + s.socialInsurancePayable,
              ),
              _buildRow('Оплата труда (70)', s.payrollPayable),
              _buildHighlightRow('Итого ПАССИВЫ', s.totalLiabilitiesAndEquity),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        // Статус-баннер сходимости баланса
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          decoration: BoxDecoration(
            color: isBalanced ? AppColors.primaryLight : AppColors.dangerLight,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: (isBalanced ? AppColors.primary : AppColors.danger)
                  .withValues(alpha: 0.3),
            ),
          ),
          child: Row(
            children: [
              Icon(
                isBalanced ? Icons.check_circle_outline : Icons.error_outline,
                color: isBalanced ? AppColors.primary : AppColors.danger,
                size: 22,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  isBalanced
                      ? 'Актив = Пассив · баланс сходится'
                      : 'Внимание: разбалансировка ${formatMoney(s.imbalance)}',
                  style: AppTextStyles.titleSmall.copyWith(
                    color: isBalanced ? AppColors.primary : AppColors.danger,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        // KPI ликвидности и автономии
        Row(
          children: [
            Expanded(
              child: KpiCard(
                title: 'Текущая ликвидность',
                value: liqRatio.toStringAsFixed(2).replaceAll('.', ','),
                subtitle: asOfLabel,
                icon: Icons.account_balance,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: KpiCard(
                title: 'Автономия',
                value: autoRatio.toStringAsFixed(2).replaceAll('.', ','),
                subtitle: asOfLabel,
                icon: Icons.verified_user_outlined,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        SectionCard(
          title: 'Дополнительные показатели устойчивости',
          child: Column(
            children: [
              ValueRow(
                label: 'Быстрая ликвидность',
                value: fmtRatio(quickResult),
                subtitle: switch (quickResult) {
                  FormulaValue() => '(Оборотные активы − Запасы) / КО',
                  FormulaUndefined(:final reason) => reason,
                },
              ),
              ValueRow(
                label: 'Абсолютная ликвидность',
                value: fmtRatio(absResult),
                subtitle: switch (absResult) {
                  FormulaValue() => 'Денежные средства / КО',
                  FormulaUndefined(:final reason) => reason,
                },
              ),
              ValueRow(
                label: 'Обеспеченность СОС (К2 РБ)',
                value: fmtRatio(k2Result),
                subtitle: switch (k2Result) {
                  FormulaValue() => 'Ориентир ≥ 0,20 · (СК − ДА) / ОА',
                  FormulaUndefined(:final reason) => reason,
                },
              ),
              ValueRow(
                label: 'Долговая нагрузка (D/E)',
                value: fmtRatio(deResult),
                subtitle: switch (deResult) {
                  FormulaValue() => 'Общий долг / Собственный капитал',
                  FormulaUndefined(:final reason) => reason,
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xxl),
      ],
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

  Widget _buildAssetRow(
    String label,
    Money amount, {
    required String subtitle,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: AppTextStyles.bodyMedium),
                Text(
                  subtitle,
                  style: AppTextStyles.labelSmall.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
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
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 8,
      ),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              style: AppTextStyles.titleSmall.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            formatMoney(amount),
            style: AppTextStyles.titleSmall.copyWith(
              color: AppColors.primary,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
