import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart' hide Simulation;
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/format/date_format.dart';
import '../../../../core/format/money_format.dart';
import '../../../../engine/forecast.dart';
import '../../../../engine/formulas/costs.dart';
import '../../../../engine/model/enterprise.dart';
import '../../../../engine/money.dart';
import '../../../../engine/simulation.dart';
import '../../../simulation/bloc/simulation_bloc.dart';
import '../../cubit/management_cubit.dart';
import '../../cubit/management_state.dart';
import '../decision_preview_card.dart';

/// Десктопная 2-колоночная компоновка экрана «Управление предприятием»
/// по макету `mockups_desktop/desktop_02_management.jpg` (D08).
class DesktopManagementView extends StatelessWidget {
  const DesktopManagementView({
    required this.simulation,
    required this.state,
    required this.cubit,
    required this.tabContent,
    required this.screenId,
    this.autoOpenBadgeText,
    super.key,
  });

  final Simulation simulation;
  final ManagementState state;
  final ManagementCubit cubit;
  final Widget tabContent;
  final String screenId;
  final String? autoOpenBadgeText;

  static const List<String> tabTitles = [
    'Производство',
    'Цены и спрос',
    'Закупки и склад',
    'Персонал и смены',
    'Оборудование',
    'Финансы и кредиты',
    'Развитие и филиалы',
  ];

  @override
  Widget build(BuildContext context) {
    final enterprise = simulation.enterprise;

    return Padding(
      key: const Key('desktop_management_view'),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.lg,
        AppSpacing.xl,
        AppSpacing.lg,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1640),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Заголовок + скрытые маркеры screenId для маршрутных регрессий
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Управление предприятием',
                          style: AppTextStyles.headlineMedium,
                        ),
                        Text(
                          '${enterprise.preset.enterpriseName} · '
                          '${formatSimDate(enterprise.currentDate)}',
                          style: AppTextStyles.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  Opacity(
                    opacity: 0.0,
                    child: SizedBox(
                      width: 0,
                      height: 0,
                      child: Column(
                        children: [
                          Text(screenId),
                          if (autoOpenBadgeText != null)
                            Text(autoOpenBadgeText!),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),

              // Строка подвкладок сверху (перенос на 2 строки при узком окне без скрытых вкладок)
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                children: [
                  for (var i = 0; i < tabTitles.length; i++)
                    _DesktopManagementTabChip(
                      key: Key('mgmt_desktop_tab_$i'),
                      label: tabTitles[i],
                      selected: state.selectedTabIndex == i,
                      onTap: () => cubit.selectTab(i),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),

              // Split-View: слева ~58% контролы выбранной вкладки, справа ~42% закреплённый предпросмотр
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(flex: 58, child: tabContent),
                    const SizedBox(width: AppSpacing.lg),
                    Expanded(
                      flex: 42,
                      child: DesktopPreviewPanel(
                        simulation: simulation,
                        state: state,
                        cubit: cubit,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DesktopManagementTabChip extends StatelessWidget {
  const _DesktopManagementTabChip({
    required this.label,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppSpacing.borderRadiusSm,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : AppColors.surface,
            borderRadius: AppSpacing.borderRadiusSm,
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.cardBorder,
              width: 1,
            ),
          ),
          child: Text(
            label,
            style: AppTextStyles.labelMedium.copyWith(
              color: selected ? AppColors.textOnPrimary : AppColors.textPrimary,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

/// Правая закреплённая панель «Предпросмотр последствий» (D08).
class DesktopPreviewPanel extends StatelessWidget {
  const DesktopPreviewPanel({
    required this.simulation,
    required this.state,
    required this.cubit,
    super.key,
  });

  final Simulation simulation;
  final ManagementState state;
  final ManagementCubit cubit;

  @override
  Widget build(BuildContext context) {
    final comp = state.comparison;
    final simBloc = context.read<SimulationBloc>();

    return Card(
      key: const Key('desktop_preview_panel'),
      child: Padding(
        padding: AppSpacing.cardPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Предпросмотр последствий',
                    style: AppTextStyles.titleLarge,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: const BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: AppSpacing.borderRadiusPill,
                  ),
                  child: const Text(
                    '30 дней · Прогноз',
                    style: AppTextStyles.badge,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),

            // Скроллируемая середина (таблица + 2-линейный график + «Почему так»)
            Expanded(
              child: comp == null
                  ? const Center(
                      child: Text(
                        'Измените план, цены или вечернюю уценку слева для моделирования последствий.',
                        style: AppTextStyles.bodySmall,
                        textAlign: TextAlign.center,
                      ),
                    )
                  : SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _ComparisonTable(
                            enterprise: simulation.enterprise,
                            baseline: comp.baseline,
                            draft: comp.withDecisions,
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          _CumulativeProfitComparisonChart(
                            baseline: comp.baseline,
                            draft: comp.withDecisions,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          _InsightBanner(
                            insight:
                                state.selectedTabIndex >= 2 && !state.hasChanges
                                ? const (
                                    message:
                                        'Операции слева (закупки, найм, ремонт, кредиты) '
                                        'применяются сразу из своих окон. Эта панель '
                                        'моделирует изменения выпуска, цен, уценки и автозаказа.',
                                    isPositive: true,
                                  )
                                : buildDecisionPreviewInsight(
                                    comp.baseline,
                                    comp.withDecisions,
                                    isPricesTab: state.selectedTabIndex == 1,
                                  ),
                          ),
                        ],
                      ),
                    ),
            ),

            const Divider(height: AppSpacing.lg),
            FilledButton.icon(
              key: const Key('desktop_mgmt_apply_btn'),
              onPressed: state.hasChanges
                  ? () {
                      cubit.applyDecisions(simBloc);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Решения приняты и вступят в силу со следующего дня',
                          ),
                          duration: Duration(seconds: 2),
                        ),
                      );
                    }
                  : null,
              icon: const Icon(Icons.check_rounded, size: 18),
              label: const Text('Применить со следующего дня'),
            ),
            const SizedBox(height: AppSpacing.sm),
            OutlinedButton(
              key: const Key('desktop_mgmt_reset_btn'),
              onPressed: state.hasChanges ? cubit.resetChanges : null,
              child: const Text('Сбросить'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ComparisonTable extends StatelessWidget {
  const _ComparisonTable({
    required this.enterprise,
    required this.baseline,
    required this.draft,
  });

  final Enterprise enterprise;
  final ForecastReport baseline;
  final ForecastReport draft;

  Money _estimateFixedMonthCosts(Enterprise ent) {
    final fixedExpNet = ent.areFixedExpensesEnabled
        ? ent.preset.fixedExpenses.fold<Money>(
            Money.zero,
            (sum, exp) => sum + exp.amountGross.netFromGross(exp.vatRateBp),
          )
        : Money.zero;
    final payroll = ent.employees.fold<Money>(
      Money.zero,
      (sum, e) => sum + e.monthlySalary,
    );
    final contribBp =
        ent.settings.payroll.fsznEmployerPensionBp +
        ent.settings.payroll.fsznEmployerSocialBp +
        ent.settings.payroll.belgosstrakhBp;
    final depr = ent.equipment.fold<Money>(
      Money.zero,
      (sum, e) => sum + e.monthlyDepreciation,
    );
    return fixedExpNet + payroll + payroll.percentBp(contribBp) + depr;
  }

  Money _calcBreakEven(Money fixed, ForecastReport report) {
    final cm = calcDecisionContributionMargin(report);
    if (report.totalRevenueNet <= Money.zero || cm <= Money.zero) {
      return Money.zero;
    }
    final cmRatio = cm.kopecks / report.totalRevenueNet.kopecks;
    final res = breakEvenRevenueFromRatio(
      fixedCosts: fixed,
      contributionMarginRatio: cmRatio,
    );
    return res.isDefined ? res.valueOrThrow : Money.zero;
  }

  @override
  Widget build(BuildContext context) {
    final estFixed = _estimateFixedMonthCosts(enterprise);
    final baseCm = calcDecisionContributionMargin(baseline);
    final draftCm = calcDecisionContributionMargin(draft);
    final baseBep = _calcBreakEven(estFixed, baseline);
    final draftBep = _calcBreakEven(estFixed, draft);

    return Column(
      children: [
        const Padding(
          padding: EdgeInsets.only(bottom: 6),
          child: Row(
            children: [
              Expanded(
                flex: 4,
                child: Text('Показатель', style: AppTextStyles.labelSmall),
              ),
              Expanded(
                flex: 3,
                child: Text(
                  'Было',
                  textAlign: TextAlign.right,
                  style: AppTextStyles.labelSmall,
                ),
              ),
              Expanded(
                flex: 3,
                child: Text(
                  'Станет',
                  textAlign: TextAlign.right,
                  style: AppTextStyles.labelSmall,
                ),
              ),
              Expanded(
                flex: 3,
                child: Text(
                  'Дельта',
                  textAlign: TextAlign.right,
                  style: AppTextStyles.labelSmall,
                ),
              ),
            ],
          ),
        ),
        const Divider(),
        _TableRow(
          label: 'Выручка без НДС',
          before: baseline.totalRevenueNet,
          after: draft.totalRevenueNet,
          positiveIsGood: true,
        ),
        _TableRow(
          label: 'Маржинальный доход',
          before: baseCm,
          after: draftCm,
          positiveIsGood: true,
        ),
        _TableRow(
          label: 'Чистая прибыль',
          before: baseline.totalNetProfit,
          after: draft.totalNetProfit,
          positiveIsGood: true,
          bold: true,
        ),
        _TableRow(
          label: 'Деньги на конец',
          before: baseline.endCash,
          after: draft.endCash,
          positiveIsGood: true,
        ),
        if (baseBep > Money.zero && draftBep > Money.zero)
          _TableRow(
            label: 'Точка безубыточности',
            before: baseBep,
            after: draftBep,
            positiveIsGood: false, // снижение порога безубыточности выгодно
          ),
      ],
    );
  }
}

class _TableRow extends StatelessWidget {
  const _TableRow({
    required this.label,
    required this.before,
    required this.after,
    required this.positiveIsGood,
    this.bold = false,
  });

  final String label;
  final Money before;
  final Money after;
  final bool positiveIsGood;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final delta = after - before;
    final hasDelta = delta.kopecks.abs() >= 100;
    final isGood = positiveIsGood ? delta >= Money.zero : delta <= Money.zero;
    final deltaColor = !hasDelta
        ? AppColors.textMuted
        : isGood
        ? AppColors.primaryDark
        : AppColors.danger;
    final deltaText = !hasDelta
        ? '0 $defaultCurrencySymbol'
        : '${delta > Money.zero ? '+' : '−'}${formatMoney(delta.abs(), showKopecks: false)}';

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 7),
      decoration: const BoxDecoration(
        border: Border(
          bottom: BorderSide(color: AppColors.borderSubtle, width: 1),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 4,
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textPrimary,
                fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              _signedByn(before),
              textAlign: TextAlign.right,
              style: AppTextStyles.tabularSmall.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              _signedByn(after),
              textAlign: TextAlign.right,
              style: AppTextStyles.tabularSmall.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              deltaText,
              textAlign: TextAlign.right,
              style: AppTextStyles.tabularSmall.copyWith(
                color: deltaColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _signedByn(Money m) {
    final sign = m < Money.zero ? '−' : '';
    return '$sign${formatMoney(m.abs(), showKopecks: false)}';
  }
}

class _CumulativeProfitComparisonChart extends StatelessWidget {
  const _CumulativeProfitComparisonChart({
    required this.baseline,
    required this.draft,
  });

  final ForecastReport baseline;
  final ForecastReport draft;

  double _niceStep(double rawSpan) {
    final rough = math.max(100.0, rawSpan / 4.0);
    if (rough <= 250) return 250;
    if (rough <= 500) return 500;
    if (rough <= 1000) return 1000;
    if (rough <= 2000) return 2000;
    if (rough <= 2500) return 2500;
    if (rough <= 5000) return 5000;
    return 10000;
  }

  @override
  Widget build(BuildContext context) {
    final baseSpots = <FlSpot>[
      const FlSpot(0, 0),
      for (var i = 0; i < baseline.dailyTrajectory.length; i++)
        FlSpot(
          (i + 1).toDouble(),
          baseline.dailyTrajectory[i].netProfit.toByn(),
        ),
    ];
    final draftSpots = <FlSpot>[
      const FlSpot(0, 0),
      for (var i = 0; i < draft.dailyTrajectory.length; i++)
        FlSpot((i + 1).toDouble(), draft.dailyTrajectory[i].netProfit.toByn()),
    ];

    var rawMin = 0.0;
    var rawMax = 100.0;
    for (final s in [...baseSpots, ...draftSpots]) {
      if (s.y < rawMin) rawMin = s.y;
      if (s.y > rawMax) rawMax = s.y;
    }
    if (rawMax - rawMin < 200.0) {
      rawMax = rawMin + 200.0;
    }
    final pad = (rawMax - rawMin) * 0.12;
    final interval = _niceStep(
      (rawMax + pad) - (rawMin < 0 ? rawMin - pad : 0.0),
    );
    final minY = rawMin < 0
        ? ((rawMin - pad) / interval).floorToDouble() * interval
        : 0.0;
    final maxY = ((rawMax + pad) / interval).ceilToDouble() * interval;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Накопленная прибыль (30 дн.)',
                style: AppTextStyles.labelMedium,
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(width: 14, height: 2, color: AppColors.textMuted),
                const SizedBox(width: 4),
                const Text('Было', style: AppTextStyles.labelSmall),
                const SizedBox(width: AppSpacing.md),
                Container(width: 14, height: 2.5, color: AppColors.primaryDark),
                const SizedBox(width: 4),
                const Text('Станет', style: AppTextStyles.labelSmall),
              ],
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        SizedBox(
          height: 170,
          child: LineChart(
            duration: Duration.zero,
            LineChartData(
              minX: 0,
              maxX: math.max(1.0, baseline.forecastDays.toDouble()),
              minY: minY,
              maxY: maxY,
              gridData: FlGridData(
                show: true,
                drawVerticalLine: false,
                horizontalInterval: interval,
                getDrawingHorizontalLine: (_) => FlLine(
                  color: AppColors.cardBorder.withValues(alpha: 0.6),
                  strokeWidth: 1,
                ),
              ),
              titlesData: FlTitlesData(
                topTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                rightTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 48,
                    interval: interval,
                    getTitlesWidget: (value, meta) {
                      if (value != meta.max &&
                          (meta.max - value).abs() < interval * 0.25) {
                        return const SizedBox.shrink();
                      }
                      return Text(
                        value.round().toString(),
                        style: AppTextStyles.tabularSmall.copyWith(
                          fontSize: 10,
                        ),
                      );
                    },
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 18,
                    interval: 10,
                    getTitlesWidget: (value, _) => Text(
                      value.toInt().toString(),
                      style: AppTextStyles.labelSmall.copyWith(fontSize: 10),
                    ),
                  ),
                ),
              ),
              borderData: FlBorderData(show: false),
              lineBarsData: [
                LineChartBarData(
                  spots: baseSpots,
                  isCurved: true,
                  preventCurveOverShooting: true,
                  color: AppColors.textMuted,
                  barWidth: 2,
                  dashArray: [5, 4],
                  dotData: const FlDotData(show: false),
                ),
                LineChartBarData(
                  spots: draftSpots,
                  isCurved: true,
                  preventCurveOverShooting: true,
                  color: AppColors.primaryDark,
                  barWidth: 2.5,
                  dotData: const FlDotData(show: false),
                  belowBarData: BarAreaData(
                    show: true,
                    color: AppColors.primary.withValues(alpha: 0.08),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _InsightBanner extends StatelessWidget {
  const _InsightBanner({required this.insight});

  final ({String message, bool isPositive}) insight;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('desktop_preview_insight'),
      padding: AppSpacing.cardPaddingCompact,
      decoration: BoxDecoration(
        color: insight.isPositive
            ? AppColors.primarySurface
            : AppColors.warningLight,
        borderRadius: AppSpacing.borderRadiusSm,
      ),
      child: Text(
        insight.message,
        style: AppTextStyles.bodySmall.copyWith(
          color: AppColors.textPrimary,
          height: 1.35,
        ),
      ),
    );
  }
}
