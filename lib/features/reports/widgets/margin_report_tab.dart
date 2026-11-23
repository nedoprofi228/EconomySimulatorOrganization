import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/format/money_format.dart';
import '../../../core/widgets/kpi_card.dart';
import '../../../core/widgets/section_card.dart';
import '../../../engine/accounting/statements.dart';
import '../../../engine/formulas/costs.dart';
import '../../../engine/money.dart';
import 'break_even_chart.dart';

/// Вкладка "Маржинальный отчёт" (макет N19_report_margin).
class MarginReportTab extends StatefulWidget {
  final MarginalStatement statement;
  final String periodName;

  const MarginReportTab({
    super.key,
    required this.statement,
    required this.periodName,
  });

  @override
  State<MarginReportTab> createState() => _MarginReportTabState();
}

class _MarginReportTabState extends State<MarginReportTab> {
  bool _isFixedCostsExpanded = true;

  @override
  Widget build(BuildContext context) {
    final stmt = widget.statement;
    final cmRatio = stmt.contributionMarginRatio;
    final breakEvenRev = (cmRatio > 0 && stmt.fixedCosts.isPositive)
        ? Money((stmt.fixedCosts.kopecks / cmRatio).round())
        : Money.zero;

    final safetyMarginPct =
        (stmt.revenueNet > breakEvenRev && stmt.revenueNet.isPositive)
        ? ((stmt.revenueNet.kopecks - breakEvenRev.kopecks) /
              stmt.revenueNet.kopecks *
              100)
        : 0.0;

    final dolResult = operatingLeverage(
      contributionMargin: stmt.contributionMargin,
      operatingProfit: stmt.operatingProfit,
    );
    final dolValue = dolResult.valueOrNull;

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      children: [
        // Карточка маржинального отчёта
        SectionCard(
          title: 'Маржинальный отчёт',
          trailing: IconButton(
            icon: const Icon(
              Icons.help_outline_rounded,
              size: 20,
              color: AppColors.primary,
            ),
            tooltip: 'Открыть урок',
            onPressed: () => context.push('/book/lesson?id=L02'),
          ),
          child: Column(
            children: [
              _buildRow('Выручка без НДС', stmt.revenueNet),
              _buildRow('Переменные затраты', stmt.variableCosts),
              _buildHighlightRow(
                'Маржинальный доход · ${(cmRatio * 100).toStringAsFixed(1)}%',
                stmt.contributionMargin,
              ),
              _buildFixedCostsSection(stmt.fixedCosts),
              _buildHighlightRow('Прибыль от реализации', stmt.operatingProfit),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        // Карточка графика безубыточности
        SectionCard(
          title: 'График безубыточности',
          child: BreakEvenChart(
            fixedCosts: stmt.fixedCosts,
            variableCosts: stmt.variableCosts,
            currentRevenue: stmt.revenueNet,
            breakEvenRevenue: breakEvenRev,
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        // Два KPI
        Row(
          children: [
            Expanded(
              child: KpiCard(
                title: 'Кмд · доля маржинального дохода',
                value: cmRatio.toStringAsFixed(2),
                subtitle: widget.periodName,
                icon: Icons.percent,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: KpiCard(
                title: 'Запас прочности',
                value: '${safetyMarginPct.toStringAsFixed(1)}%',
                subtitle: widget.periodName,
                icon: Icons.shield_outlined,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),

        // Операционный рычаг
        if (dolValue != null)
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.3),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.trending_up,
                  color: AppColors.primary,
                  size: 24,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Операционный рычаг · ${dolValue.toStringAsFixed(1)}',
                        style: AppTextStyles.titleSmall.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Выручка −1% → прибыль от реализации −${dolValue.toStringAsFixed(1)}%',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: AppSpacing.xxl),
      ],
    );
  }

  Widget _buildFixedCostsSection(Money totalFixed) {
    // Декомпозиция постоянных затрат по стандартной структуре пекарни
    // Амортизация: 950 Br, Аренда: 3 500 Br (или часть), ТО: 200 Br, Коммунальные ~1 100 Br, Услуги/маркетинг ~1 400 Br, ФОТ ~ остаток
    return Column(
      children: [
        InkWell(
          onTap: () => setState(() {
            _isFixedCostsExpanded = !_isFixedCostsExpanded;
          }),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          'Постоянные затраты',
                          style: AppTextStyles.bodyMedium.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        _isFixedCostsExpanded
                            ? Icons.keyboard_arrow_up
                            : Icons.keyboard_arrow_down,
                        size: 18,
                        color: AppColors.textSecondary,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  formatMoney(totalFixed),
                  style: AppTextStyles.bodyMedium.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_isFixedCostsExpanded)
          Padding(
            padding: const EdgeInsets.only(left: AppSpacing.md, bottom: 4),
            child: Column(
              children: [
                _buildSubRow('Аренда', Money.fromByn(3500)),
                _buildSubRow('Амортизация', Money.fromByn(950)),
                _buildSubRow('Коммунальные услуги', Money.fromByn(1320)),
                _buildSubRow('Услуги и маркетинг', Money.fromByn(1480)),
                _buildSubRow('Техническое обслуживание', Money.fromByn(200)),
                _buildSubRow(
                  'ФОТ административный с взносами',
                  totalFixed > Money.fromByn(7450)
                      ? totalFixed - Money.fromByn(7450)
                      : Money.zero,
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildSubRow(String label, Money amount) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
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
          Text(
            formatMoney(amount),
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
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
