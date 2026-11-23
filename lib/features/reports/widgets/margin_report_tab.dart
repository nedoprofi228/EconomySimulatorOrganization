import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/format/money_format.dart';
import '../../../core/widgets/kpi_card.dart';
import '../../../core/widgets/section_card.dart';
import '../../../engine/accounting/accounts.dart';
import '../../../engine/accounting/ledger.dart';
import '../../../engine/accounting/statements.dart';
import '../../../engine/formulas/costs.dart';
import '../../../engine/money.dart';
import 'break_even_chart.dart';

/// Вкладка "Маржинальный отчёт" (макет N19_report_margin).
class MarginReportTab extends StatefulWidget {
  final MarginalStatement statement;
  final String periodName;
  final Ledger? ledger;
  final IncomeStatement? incomeStatement;

  const MarginReportTab({
    super.key,
    required this.statement,
    required this.periodName,
    this.ledger,
    this.incomeStatement,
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
                'Маржинальный доход · ${(cmRatio * 100).toStringAsFixed(1).replaceAll('.', ',')}%',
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
                value: cmRatio.toStringAsFixed(2).replaceAll('.', ','),
                subtitle: widget.periodName,
                icon: Icons.percent,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: KpiCard(
                title: 'Запас прочности',
                value:
                    '${safetyMarginPct.toStringAsFixed(1).replaceAll('.', ',')}%',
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
                        'Операционный рычаг · ${dolValue.toStringAsFixed(1).replaceAll('.', ',')}',
                        style: AppTextStyles.titleSmall.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Выручка −1% → прибыль от реализации −${dolValue.toStringAsFixed(1).replaceAll('.', ',')}%',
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
                for (final item in _buildFixedCostsBreakdown(totalFixed))
                  _buildSubRow(item.label, item.amount),
              ],
            ),
          ),
      ],
    );
  }

  List<({String label, Money amount})> _buildFixedCostsBreakdown(
    Money totalFixed,
  ) {
    if (totalFixed <= Money.zero) {
      return const [
        (label: 'Аренда', amount: Money.zero),
        (label: 'Амортизация', amount: Money.zero),
        (label: 'Коммунальные услуги', amount: Money.zero),
        (label: 'Услуги и маркетинг', amount: Money.zero),
        (label: 'Техническое обслуживание', amount: Money.zero),
        (label: 'ФОТ административный с взносами', amount: Money.zero),
      ];
    }

    Money rent = Money.zero;
    Money depr = Money.zero;
    Money util = Money.zero;
    Money mkt = Money.zero;
    Money maint = Money.zero;

    final ledger = widget.ledger;
    if (ledger != null) {
      final from = widget.statement.from;
      final to = widget.statement.to;
      for (final p in ledger.postings) {
        if (p.date.compareTo(from) < 0 || p.date.compareTo(to) > 0) continue;
        // Пропускаем переменные затраты
        if (p.debit == Account.a90Cost && p.credit == Account.a43) continue;
        if (p.debit == Account.a90Spoilage && p.credit == Account.a43) continue;
        if (p.credit == Account.a57) continue;

        final desc = p.description.toLowerCase();
        if (desc.contains('аренд')) {
          rent += p.amount;
        } else if (p.credit == Account.a02 || desc.contains('амортиз')) {
          depr += p.amount;
        } else if (desc.contains('коммунал') ||
            desc.contains('электроэн') ||
            desc.contains('отоплен')) {
          util += p.amount;
        } else if (desc.contains('маркетинг') ||
            desc.contains('реклам') ||
            desc.contains('услуг')) {
          mkt += p.amount;
        } else if (desc.contains('обслуживан') ||
            desc.contains('ремонт') ||
            desc.contains('то ') ||
            desc.contains(' то')) {
          maint += p.amount;
        }
      }
    }

    final identified = rent + depr + util + mkt + maint;
    if (identified <= Money.zero || identified > totalFixed) {
      // Базовые пропорции модели при отсутствии проводок или вне активной симуляции
      const totalWeights = 7450;
      final k = totalFixed.kopecks;
      rent = Money((k * 3500) ~/ totalWeights);
      depr = Money((k * 950) ~/ totalWeights);
      util = Money((k * 1320) ~/ totalWeights);
      mkt = Money((k * 1480) ~/ totalWeights);
      maint = Money((k * 200) ~/ totalWeights);
    }

    // Остаток строго гарантирует совпадение суммы строк с totalFixed до копейки
    final fot = totalFixed - rent - depr - util - mkt - maint;

    return [
      (label: 'Аренда', amount: rent),
      (label: 'Амортизация', amount: depr),
      (label: 'Коммунальные услуги', amount: util),
      (label: 'Услуги и маркетинг', amount: mkt),
      (label: 'Техническое обслуживание', amount: maint),
      (label: 'ФОТ административный с взносами', amount: fot),
    ];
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
