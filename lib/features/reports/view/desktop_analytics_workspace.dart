import 'dart:io';
import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/export/report_exporter.dart';
import '../../../core/format/date_format.dart';
import '../../../core/format/money_format.dart';
import '../../../engine/accounting/statements.dart';
import '../../../engine/calendar.dart';
import '../../../engine/formulas/result.dart';
import '../../../engine/model/enterprise.dart';
import '../../../engine/money.dart';
import '../../../engine/reports/efficiency_report.dart';
import '../../../engine/reports/monthly_report.dart';
import '../../scenarios/view/scenario_analysis_page.dart';
import '../../simulation/bloc/simulation_bloc.dart';
import '../widgets/break_even_chart.dart';
import 'decision_history_page.dart';
import 'efficiency_page.dart';
import 'payment_calendar_page.dart';
import 'payroll_taxes_page.dart';

/// Единое десктопное рабочее пространство «Аналитика и отчёты» (`mockups_desktop/desktop_04_analytics.jpg`).
///
/// Объединяет 9 подвкладок, переключатель периода, сравнение с прошлым месяцем,
/// экспорт отчёта в `.md` и `.csv`, кликабельную расшифровку проводок и сетку нормативов РБ.
class DesktopAnalyticsWorkspace extends StatefulWidget {
  final int initialTab;
  final Directory? exportDirectoryOverride;

  const DesktopAnalyticsWorkspace({
    super.key,
    this.initialTab = 0,
    this.exportDirectoryOverride,
  });

  @override
  State<DesktopAnalyticsWorkspace> createState() =>
      _DesktopAnalyticsWorkspaceState();
}

class _DesktopAnalyticsWorkspaceState extends State<DesktopAnalyticsWorkspace> {
  static const List<String> _tabs = [
    'ОПиУ',
    'Маржинальный (CVP)',
    'ДДС',
    'Баланс',
    'Эффективность',
    'Зарплата и налоги',
    'Календарь платежей',
    'Сценарии',
    'История',
  ];

  late int _selectedTab;
  int _selectedMonthOffset = 0;
  bool _compareWithPrevious = true;

  @override
  void initState() {
    super.initState();
    _selectedTab = widget.initialTab.clamp(0, _tabs.length - 1);
  }

  @override
  void didUpdateWidget(covariant DesktopAnalyticsWorkspace oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialTab != widget.initialTab) {
      _selectedTab = widget.initialTab.clamp(0, _tabs.length - 1);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SimulationBloc, SimulationState>(
      builder: (context, state) {
        final sim = context.read<SimulationBloc>().simulation;
        final enterprise = sim?.enterprise;
        final currentDate =
            enterprise?.currentDate ?? const SimDate(2026, 3, 1);
        final enterpriseName =
            enterprise?.preset.enterpriseName ?? 'Пекарня «Успех»';

        final monthlyReports = enterprise?.monthlyReports ?? const [];
        final totalPeriods = monthlyReports.length + 1;
        final currentPeriodIndex = (totalPeriods - 1 + _selectedMonthOffset)
            .clamp(0, totalPeriods - 1);
        final int? monthlyReportIndex =
            currentPeriodIndex < monthlyReports.length
            ? currentPeriodIndex
            : null;

        final curData = _resolvePeriodData(
          enterprise: enterprise,
          monthlyReports: monthlyReports,
          periodIndex: currentPeriodIndex,
          currentDate: currentDate,
        );
        final prevData = currentPeriodIndex > 0
            ? _resolvePeriodData(
                enterprise: enterprise,
                monthlyReports: monthlyReports,
                periodIndex: currentPeriodIndex - 1,
                currentDate: currentDate,
              )
            : null;
        final efficiency = enterprise != null
            ? buildEfficiencyReport(
                enterprise: enterprise,
                monthlyReportIndex: monthlyReportIndex,
              )
            : null;

        return Column(
          key: const Key('desktop_analytics_workspace'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildToolbar(
              context: context,
              enterpriseName: enterpriseName,
              curData: curData,
              prevData: prevData,
              efficiency: efficiency,
              currentPeriodIndex: currentPeriodIndex,
              totalPeriods: totalPeriods,
            ),
            Expanded(
              child: switch (_selectedTab) {
                0 || 1 || 2 || 3 => _buildTwoColumnStatementView(
                  context: context,
                  curData: curData,
                  prevData: prevData,
                  efficiency: efficiency,
                ),
                4 => const EfficiencyPage(embedded: true),
                5 => const PayrollTaxesPage(embedded: true),
                6 => const PaymentCalendarPage(embedded: true),
                7 => const ScenarioAnalysisPage(embedded: true),
                8 => const DecisionHistoryPage(embedded: true),
                _ => const SizedBox.shrink(),
              },
            ),
          ],
        );
      },
    );
  }

  Widget _buildToolbar({
    required BuildContext context,
    required String enterpriseName,
    required _PeriodStatements curData,
    required _PeriodStatements? prevData,
    required EfficiencyReport? efficiency,
    required int currentPeriodIndex,
    required int totalPeriods,
  }) {
    final showPeriodControls = _selectedTab <= 3;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.sm,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.cardBorder)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              // Заголовочный бейдж раздела
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: 6,
                ),
                decoration: const BoxDecoration(
                  color: AppColors.primarySurface,
                  borderRadius: AppSpacing.borderRadiusSm,
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.trending_up_rounded,
                      size: 16,
                      color: AppColors.primaryDark,
                    ),
                    SizedBox(width: 6),
                    Text('Аналитика', style: AppTextStyles.labelLarge),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              // 9 подвкладок (без горизонтальной обрезки на ПК)
              Expanded(
                child: Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: [
                    for (var i = 0; i < _tabs.length; i++)
                      ChoiceChip(
                        key: Key('analytics_desktop_tab_$i'),
                        label: Text(_tabs[i]),
                        selected: _selectedTab == i,
                        onSelected: (_) => setState(() => _selectedTab = i),
                      ),
                  ],
                ),
              ),
              if (showPeriodControls) ...[
                const SizedBox(width: AppSpacing.sm),
                // Кнопка экспорта (.md / .csv / .pdf)
                PopupMenuButton<ReportExportFormat>(
                  key: const Key('analytics_export_btn'),
                  tooltip: 'Экспорт отчёта (.md / .csv / .pdf)',
                  onSelected: (fmt) => _handleExport(
                    context: context,
                    format: fmt,
                    enterpriseName: enterpriseName,
                    curData: curData,
                    prevData: prevData,
                    efficiency: efficiency,
                  ),
                  itemBuilder: (_) => const [
                    PopupMenuItem(
                      value: ReportExportFormat.markdown,
                      child: Row(
                        children: [
                          Icon(Icons.description_outlined, size: 18),
                          SizedBox(width: 8),
                          Expanded(child: Text('Экспорт в Markdown (.md)')),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: ReportExportFormat.csv,
                      child: Row(
                        children: [
                          Icon(Icons.table_chart_outlined, size: 18),
                          SizedBox(width: 8),
                          Expanded(child: Text('Экспорт в таблицу CSV (.csv)')),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: ReportExportFormat.pdf,
                      child: Row(
                        children: [
                          Icon(Icons.picture_as_pdf_outlined, size: 18),
                          SizedBox(width: 8),
                          Expanded(child: Text('Экспорт в PDF (.pdf)')),
                        ],
                      ),
                    ),
                  ],
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: AppSpacing.borderRadiusSm,
                      border: Border.all(color: AppColors.cardBorder),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.file_download_outlined,
                          size: 16,
                          color: AppColors.primaryDark,
                        ),
                        SizedBox(width: 6),
                        Text('Экспорт', style: AppTextStyles.labelMedium),
                        SizedBox(width: 4),
                        Icon(Icons.arrow_drop_down, size: 16),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
          if (showPeriodControls) ...[
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.lg,
              runSpacing: AppSpacing.xs,
              crossAxisAlignment: WrapCrossAlignment.center,
              alignment: WrapAlignment.spaceBetween,
              children: [
                // Селектор периода < Апрель 2026 (Закрыт) >
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceSubtle,
                    borderRadius: AppSpacing.borderRadiusSm,
                    border: Border.all(color: AppColors.cardBorder),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        key: const Key('analytics_prev_period_btn'),
                        visualDensity: VisualDensity.compact,
                        tooltip: 'Предыдущий месяц',
                        onPressed: currentPeriodIndex > 0
                            ? () => setState(() => _selectedMonthOffset--)
                            : null,
                        icon: const Icon(Icons.chevron_left_rounded, size: 18),
                      ),
                      Text(
                        '${curData.periodLabel} (${curData.isClosed ? 'Закрыт' : 'MTD'})',
                        style: AppTextStyles.labelMedium.copyWith(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      IconButton(
                        key: const Key('analytics_next_period_btn'),
                        visualDensity: VisualDensity.compact,
                        tooltip: 'Следующий месяц',
                        onPressed: currentPeriodIndex < totalPeriods - 1
                            ? () => setState(() => _selectedMonthOffset++)
                            : null,
                        icon: const Icon(Icons.chevron_right_rounded, size: 18),
                      ),
                    ],
                  ),
                ),

                // Тумблер «Сравнить с прошлым месяцем»
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Switch(
                      key: const Key('analytics_compare_toggle'),
                      value: _compareWithPrevious && prevData != null,
                      onChanged: prevData != null
                          ? (v) => setState(() => _compareWithPrevious = v)
                          : null,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      prevData != null
                          ? 'Сравнение с ${prevData.shortLabel}'
                          : 'Нет предыдущего периода для сравнения',
                      style: AppTextStyles.labelMedium.copyWith(
                        color: prevData != null
                            ? AppColors.textPrimary
                            : AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTwoColumnStatementView({
    required BuildContext context,
    required _PeriodStatements curData,
    required _PeriodStatements? prevData,
    required EfficiencyReport? efficiency,
  }) {
    final comparing = _compareWithPrevious && prevData != null;
    final rows = _buildRowsForTab(_selectedTab, curData, prevData);

    final statementTitle = switch (_selectedTab) {
      0 => 'Отчёт о прибылях и убытках (форма РБ) · ${curData.periodLabel}',
      1 => 'Маржинальный анализ (CVP) · ${curData.periodLabel}',
      2 => 'Отчёт о движении денежных средств (ДДС) · ${curData.periodLabel}',
      3 => 'Бухгалтерский баланс · ${curData.asOfLabel}',
      _ => curData.periodLabel,
    };

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Левая колонка (52%): кликабельная таблица отчёта
          Expanded(
            flex: 52,
            child: SingleChildScrollView(
              child: Container(
                padding: const EdgeInsets.all(AppSpacing.lg),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: AppSpacing.borderRadiusLg,
                  border: Border.all(color: AppColors.cardBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(statementTitle, style: AppTextStyles.titleMedium),
                    const SizedBox(height: AppSpacing.md),

                    // Заголовок таблицы
                    Container(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.xs,
                        horizontal: AppSpacing.sm,
                      ),
                      decoration: const BoxDecoration(
                        border: Border(
                          bottom: BorderSide(
                            color: AppColors.divider,
                            width: 1.5,
                          ),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Expanded(
                            flex: 5,
                            child: Text(
                              'Статья',
                              style: AppTextStyles.labelSmall,
                            ),
                          ),
                          Expanded(
                            flex: 3,
                            child: Text(
                              '${curData.shortLabel}, Br',
                              textAlign: TextAlign.right,
                              style: AppTextStyles.labelSmall,
                            ),
                          ),
                          if (comparing) ...[
                            Expanded(
                              flex: 3,
                              child: Text(
                                '${prevData.shortLabel}, Br',
                                textAlign: TextAlign.right,
                                style: AppTextStyles.labelSmall,
                              ),
                            ),
                            const Expanded(
                              flex: 2,
                              child: Text(
                                'Δ %',
                                textAlign: TextAlign.right,
                                style: AppTextStyles.labelSmall,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),

                    // Строки таблицы
                    for (final row in rows)
                      _buildStatementRow(
                        context: context,
                        row: row,
                        comparing: comparing,
                      ),

                    const SizedBox(height: AppSpacing.md),
                    const Row(
                      children: [
                        Icon(
                          Icons.help_outline_rounded,
                          size: 16,
                          color: AppColors.textMuted,
                        ),
                        SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Нажмите на любую строку, чтобы открыть проводки и формулу в книге',
                            style: AppTextStyles.bodySmall,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.lg),

          // Правая колонка (48%): график (CVP / ДДС / Баланс) + 6 нормативов РБ
          Expanded(
            flex: 48,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildRightChartCard(curData),
                  const SizedBox(height: AppSpacing.lg),
                  _buildRbBenchmarksCard(efficiency),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatementRow({
    required BuildContext context,
    required _StatementLineItem row,
    required bool comparing,
  }) {
    final prevVal = row.prevAmount;
    final deltaPct = (comparing && prevVal != null && prevVal.kopecks != 0)
        ? ((row.amount.kopecks - prevVal.kopecks) / prevVal.kopecks.abs()) *
              100.0
        : null;

    Color deltaColor = AppColors.textSecondary;
    String deltaText = '—';
    if (deltaPct != null) {
      if (deltaPct.abs() < 0.05) {
        deltaText = '0,0%';
      } else {
        final sign = deltaPct > 0 ? '+' : '−';
        deltaText =
            '$sign${deltaPct.abs().toStringAsFixed(1).replaceAll('.', ',')}%';
        final good = row.higherIsGood ? deltaPct > 0 : deltaPct < 0;
        deltaColor = good ? AppColors.primaryDark : AppColors.danger;
      }
    }

    return InkWell(
      key: Key('analytics_row_${row.id}'),
      onTap: () => _showRowDetailsDialog(context, row),
      borderRadius: AppSpacing.borderRadiusSm,
      child: Container(
        padding: const EdgeInsets.symmetric(
          vertical: 9,
          horizontal: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: row.isTotal
              ? AppColors.primaryLight.withValues(alpha: 0.45)
              : row.isHighlight
              ? AppColors.primarySurface
              : null,
          border: const Border(
            bottom: BorderSide(color: AppColors.borderSubtle),
          ),
        ),
        child: Row(
          children: [
            Expanded(
              flex: 5,
              child: Text(
                row.label,
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: (row.isHighlight || row.isTotal)
                      ? FontWeight.w700
                      : FontWeight.w400,
                ),
              ),
            ),
            Expanded(
              flex: 3,
              child: Text(
                _fmtSignedMoney(row.amount),
                textAlign: TextAlign.right,
                style: AppTextStyles.tabularSmall.copyWith(
                  color: row.amount < Money.zero && row.isTotal
                      ? AppColors.danger
                      : AppColors.textPrimary,
                  fontWeight: (row.isHighlight || row.isTotal)
                      ? FontWeight.w700
                      : FontWeight.w500,
                ),
              ),
            ),
            if (comparing) ...[
              Expanded(
                flex: 3,
                child: Text(
                  prevVal != null ? _fmtSignedMoney(prevVal) : '—',
                  textAlign: TextAlign.right,
                  style: AppTextStyles.tabularSmall.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              Expanded(
                flex: 2,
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
          ],
        ),
      ),
    );
  }

  Widget _buildRightChartCard(_PeriodStatements curData) {
    final margin = curData.margin;
    final bep =
        (margin.contributionMarginRatio > 0 && margin.fixedCosts.isPositive)
        ? Money(
            (margin.fixedCosts.kopecks / margin.contributionMarginRatio)
                .round(),
          )
        : Money.zero;

    if (_selectedTab == 2) {
      // ДДС: диаграмма денежных потоков
      return _buildCashFlowChartCard(curData.cashFlow, curData.periodLabel);
    }
    if (_selectedTab == 3) {
      // Баланс: диаграмма активов и пассивов
      return _buildBalanceStructureCard(curData.balance, curData.asOfLabel);
    }

    // ОПиУ и Маржинальный (CVP): живой график безубыточности BreakEvenChart
    final safetyPct = (margin.revenueNet.isPositive && bep.isPositive)
        ? ((margin.revenueNet.kopecks - bep.kopecks) /
                  margin.revenueNet.kopecks) *
              100.0
        : 0.0;

    return Container(
      key: const Key('analytics_cvp_card'),
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppSpacing.borderRadiusLg,
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Анализ безубыточности (CVP) · ${curData.periodLabel}',
                  style: AppTextStyles.titleMedium,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: safetyPct >= 0
                      ? AppColors.primaryLight
                      : AppColors.dangerLight,
                  borderRadius: AppSpacing.borderRadiusPill,
                ),
                child: Text(
                  'Запас ${safetyPct.toStringAsFixed(1).replaceAll('.', ',')}%',
                  style: AppTextStyles.labelSmall.copyWith(
                    color: safetyPct >= 0
                        ? AppColors.primaryDark
                        : AppColors.dangerDark,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          BreakEvenChart(
            fixedCosts: margin.fixedCosts,
            variableCosts: margin.variableCosts,
            currentRevenue: margin.revenueNet,
            breakEvenRevenue: bep,
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.xs,
            children: [
              Text(
                'Точка безубыточности: ${formatMoney(bep, showKopecks: false)}',
                style: AppTextStyles.labelMedium.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                'Постоянные: ${formatMoney(margin.fixedCosts, showKopecks: false)}',
                style: AppTextStyles.labelMedium.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCashFlowChartCard(CashFlowStatement cf, String periodLabel) {
    final values = [
      cf.beginningCash.toByn(),
      cf.netOperatingCashFlow.toByn(),
      cf.netInvestingCashFlow.toByn(),
      cf.netFinancingCashFlow.toByn(),
      cf.endingCash.toByn(),
    ];
    final labels = ['Начало', 'Операц.', 'Инвест.', 'Финанс.', 'Конец'];
    var minY = 0.0;
    var maxY = 100.0;
    for (final v in values) {
      if (v < minY) minY = v;
      if (v > maxY) maxY = v;
    }
    if (maxY - minY < 100) maxY = minY + 100;

    return Container(
      key: const Key('analytics_cf_chart_card'),
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppSpacing.borderRadiusLg,
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Потоки денежных средств · $periodLabel',
            style: AppTextStyles.titleMedium,
          ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            height: 210,
            child: BarChart(
              BarChartData(
                minY: minY * 1.15,
                maxY: maxY * 1.15,
                borderData: FlBorderData(show: false),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (_) =>
                      const FlLine(color: AppColors.borderSubtle),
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
                      reservedSize: 44,
                      getTitlesWidget: (val, _) => Text(
                        val.round().toString(),
                        style: AppTextStyles.labelSmall.copyWith(
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (val, _) {
                        final idx = val.toInt();
                        if (idx < 0 || idx >= labels.length) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            labels[idx],
                            style: AppTextStyles.labelSmall,
                          ),
                        );
                      },
                    ),
                  ),
                ),
                barGroups: [
                  for (var i = 0; i < values.length; i++)
                    BarChartGroupData(
                      x: i,
                      barRods: [
                        BarChartRodData(
                          toY: values[i],
                          width: 24,
                          borderRadius: AppSpacing.borderRadiusSm,
                          color: i == 0 || i == 4
                              ? AppColors.info
                              : (values[i] >= 0
                                    ? AppColors.primary
                                    : AppColors.danger),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBalanceStructureCard(BalanceSheet b, String asOfLabel) {
    final totalA = math.max(1, b.totalAssets.kopecks);
    final totalP = math.max(1, b.totalLiabilitiesAndEquity.kopecks);

    return Container(
      key: const Key('analytics_balance_chart_card'),
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppSpacing.borderRadiusLg,
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Структура баланса · $asOfLabel',
                  style: AppTextStyles.titleMedium,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: b.isBalanced
                      ? AppColors.primaryLight
                      : AppColors.dangerLight,
                  borderRadius: AppSpacing.borderRadiusPill,
                ),
                child: Text(
                  b.isBalanced ? 'Активы = Пассивы ✓' : 'Дисбаланс',
                  style: AppTextStyles.labelSmall.copyWith(
                    color: b.isBalanced
                        ? AppColors.primaryDark
                        : AppColors.dangerDark,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          _buildStructureBar(
            title: 'АКТИВЫ (${formatMoney(b.totalAssets, showKopecks: false)})',
            segments: [
              _BarSegment(
                'ОС (ост.)',
                b.fixedAssetsNet.kopecks / totalA,
                AppColors.info,
              ),
              _BarSegment(
                'Запасы',
                b.totalInventories.kopecks / totalA,
                AppColors.warning,
              ),
              _BarSegment(
                'Деньги',
                (b.totalCash + b.cashInTransit).kopecks / totalA,
                AppColors.primary,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          _buildStructureBar(
            title:
                'ПАССИВЫ (${formatMoney(b.totalLiabilitiesAndEquity, showKopecks: false)})',
            segments: [
              _BarSegment(
                'Капитал',
                b.totalEquity.kopecks / totalP,
                AppColors.primary,
              ),
              _BarSegment(
                'Долгосрочн.',
                b.longTermLiabilities.kopecks / totalP,
                AppColors.scenarioCustom,
              ),
              _BarSegment(
                'Краткосрочн.',
                b.currentLiabilities.kopecks / totalP,
                AppColors.danger,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStructureBar({
    required String title,
    required List<_BarSegment> segments,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title, style: AppTextStyles.labelMedium),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: AppSpacing.borderRadiusSm,
          child: SizedBox(
            height: 16,
            child: Row(
              children: [
                for (final seg in segments)
                  if (seg.share > 0.01)
                    Expanded(
                      flex: math.max(1, (seg.share * 1000).round()),
                      child: Container(color: seg.color),
                    ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: AppSpacing.md,
          runSpacing: 4,
          children: [
            for (final seg in segments)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(width: 8, height: 8, color: seg.color),
                  const SizedBox(width: 4),
                  Text(
                    '${seg.label} ${(seg.share * 100).clamp(0, 100).round()}%',
                    style: AppTextStyles.labelSmall,
                  ),
                ],
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildRbBenchmarksCard(EfficiencyReport? efficiency) {
    final ros = efficiency?.profitability.rosOperating;
    final roe = efficiency?.profitability.roeAnnualized;
    final fo = efficiency?.resources.capitalProductivityAnnual;
    final k1 = efficiency?.solvency.k1CurrentLiquidity;
    final k2 = efficiency?.solvency.k2OwnWorkingCapital;
    final k3 = efficiency?.solvency.k3LiabilitiesToAssets;

    return Container(
      key: const Key('analytics_rb_benchmarks_card'),
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppSpacing.borderRadiusLg,
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Эффективность и платёжеспособность (ориентиры РБ)',
            style: AppTextStyles.titleMedium,
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: _BenchmarkTile(
                  label: 'ROS (продажи)',
                  value: _fmtResultPct(ros),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _BenchmarkTile(
                  label: 'ROE (Дюпон)',
                  value: _fmtResultPct(roe),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _BenchmarkTile(
                  label: 'Фондоотдача',
                  value: _fmtResultRatio(fo),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: _BenchmarkTile(
                  label: 'К1 (тек. ликв.)',
                  value: _fmtResultRatio(k1),
                  normLabel: '≥ 1,50',
                  normMet: k1 != null && k1.isDefined
                      ? k1.valueOrThrow >= 1.50
                      : null,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _BenchmarkTile(
                  label: 'К2 (СОС)',
                  value: _fmtResultRatio(k2),
                  normLabel: '≥ 0,20',
                  normMet: k2 != null && k2.isDefined
                      ? k2.valueOrThrow >= 0.20
                      : null,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _BenchmarkTile(
                  label: 'К3 (обязат.)',
                  value: _fmtResultRatio(k3),
                  normLabel: '≤ 0,85',
                  normMet: k3 != null && k3.isDefined
                      ? k3.valueOrThrow <= 0.85
                      : null,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _handleExport({
    required BuildContext context,
    required ReportExportFormat format,
    required String enterpriseName,
    required _PeriodStatements curData,
    required _PeriodStatements? prevData,
    required EfficiencyReport? efficiency,
  }) async {
    try {
      final file = await ReportExporter.exportToFile(
        format: format,
        enterpriseName: enterpriseName,
        periodLabel: curData.periodLabel,
        asOfLabel: curData.asOfLabel,
        pnl: curData.pnl,
        margin: curData.margin,
        cashFlow: curData.cashFlow,
        balance: curData.balance,
        efficiency: efficiency,
        prevPeriodLabel: prevData?.periodLabel,
        prevPnl: prevData?.pnl,
        prevMargin: prevData?.margin,
        prevCashFlow: prevData?.cashFlow,
        prevBalance: prevData?.balance,
        directoryOverride: widget.exportDirectoryOverride,
      );
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Отчёт сохранён: ${file.path}'),
          duration: const Duration(seconds: 4),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Ошибка экспорта: $e'),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  void _showRowDetailsDialog(BuildContext context, _StatementLineItem row) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        key: const Key('analytics_row_detail_dialog'),
        title: Text(row.label),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Сумма: ${_fmtSignedMoney(row.amount)}',
              style: AppTextStyles.titleMedium.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.primaryDark,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Container(
              padding: const EdgeInsets.all(AppSpacing.sm),
              decoration: const BoxDecoration(
                color: AppColors.surfaceSubtle,
                borderRadius: AppSpacing.borderRadiusSm,
              ),
              child: Text(
                row.accountingNote,
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            if (row.prevAmount != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Прошлый период: ${_fmtSignedMoney(row.prevAmount!)}',
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Закрыть'),
          ),
          FilledButton.icon(
            onPressed: () {
              Navigator.of(ctx).pop();
              context.go('/book/lesson?id=${row.lessonId}');
            },
            icon: const Icon(Icons.menu_book_outlined, size: 16),
            label: const Text('Урок в книге'),
          ),
        ],
      ),
    );
  }

  List<_StatementLineItem> _buildRowsForTab(
    int tab,
    _PeriodStatements cur,
    _PeriodStatements? prev,
  ) {
    switch (tab) {
      case 0:
        final p = cur.pnl;
        final pp = prev?.pnl;
        return [
          _StatementLineItem(
            id: 'pnl_rev',
            label: 'Выручка без НДС',
            amount: p.revenueNet,
            prevAmount: pp?.revenueNet,
            higherIsGood: true,
            accountingNote:
                'Дт 50, 51, 57 — Кт 90.Выручка за вычетом НДС реализации (Дт 90.НДС — Кт 68.НДС).',
            lessonId: 'L07',
          ),
          _StatementLineItem(
            id: 'pnl_cogs',
            label: 'Себестоимость реализации',
            amount: -p.costOfGoodsSold,
            prevAmount: pp != null ? -pp.costOfGoodsSold : null,
            higherIsGood: false,
            accountingNote:
                'Дт 90.Себестоимость — Кт 43 (списание прямого сырья, энергии и порчи продукции).',
            lessonId: 'L01',
          ),
          _StatementLineItem(
            id: 'pnl_gross',
            label: 'Валовая прибыль',
            amount: p.grossProfit,
            prevAmount: pp?.grossProfit,
            isHighlight: true,
            higherIsGood: true,
            accountingNote:
                'Выручка без НДС − Себестоимость реализации (F151).',
            lessonId: 'L07',
          ),
          _StatementLineItem(
            id: 'pnl_admin',
            label: 'Управленческие расходы',
            amount: -p.administrativeExpenses,
            prevAmount: pp != null ? -pp.administrativeExpenses : null,
            higherIsGood: false,
            accountingNote:
                'Дт 90.5 — Кт 26 (аренда, коммунальные, ФОТ управления, амортизация).',
            lessonId: '6.1',
          ),
          _StatementLineItem(
            id: 'pnl_sell',
            label: 'Расходы на реализацию',
            amount: -p.sellingExpenses,
            prevAmount: pp != null ? -pp.sellingExpenses : null,
            higherIsGood: false,
            accountingNote:
                'Дт 90.6 — Кт 44 (ФОТ кассиров, эквайринг, реклама и упаковка).',
            lessonId: '6.1',
          ),
          _StatementLineItem(
            id: 'pnl_op',
            label: 'Прибыль от реализации',
            amount: p.operatingProfit,
            prevAmount: pp?.operatingProfit,
            isHighlight: true,
            higherIsGood: true,
            accountingNote:
                'Валовая прибыль − Управленческие − Расходы на реализацию (операционная прибыль, Преал).',
            lessonId: 'L07',
          ),
          _StatementLineItem(
            id: 'pnl_int',
            label: 'Проценты по кредиту',
            amount: -p.interestExpense,
            prevAmount: pp != null ? -pp.interestExpense : null,
            higherIsGood: false,
            accountingNote:
                'Дт 91 — Кт 66/67 (начисленные проценты по ставке за месяц).',
            lessonId: '10.2',
          ),
          _StatementLineItem(
            id: 'pnl_tax',
            label: 'Налог на прибыль (20%)',
            amount: -p.incomeTax,
            prevAmount: pp != null ? -pp.incomeTax : null,
            higherIsGood: false,
            accountingNote:
                'Дт 99 — Кт 68.Прибыль (20% от положительной налоговой базы по законодательству РБ).',
            lessonId: '8.3',
          ),
          _StatementLineItem(
            id: 'pnl_net',
            label: 'Чистая прибыль',
            amount: p.netProfit,
            prevAmount: pp?.netProfit,
            isTotal: true,
            higherIsGood: true,
            accountingNote:
                'Конечный финансовый результат периода (Дт/Кт сч. 99 → сч. 84).',
            lessonId: 'L07',
          ),
        ];
      case 1:
        final m = cur.margin;
        final pm = prev?.margin;
        return [
          _StatementLineItem(
            id: 'cvp_rev',
            label: 'Выручка без НДС',
            amount: m.revenueNet,
            prevAmount: pm?.revenueNet,
            higherIsGood: true,
            accountingNote:
                'Совокупная выручка без НДС по всем проданным изделиям.',
            lessonId: 'L02',
          ),
          _StatementLineItem(
            id: 'cvp_var',
            label: 'Переменные затраты',
            amount: -m.variableCosts,
            prevAmount: pm != null ? -pm.variableCosts : null,
            higherIsGood: false,
            accountingNote:
                'Затраты, меняющиеся пропорционально выпуску: сырьё, упаковка, энергия, эквайринг.',
            lessonId: 'L01',
          ),
          _StatementLineItem(
            id: 'cvp_cm',
            label:
                'Маржинальный доход (${(m.contributionMarginRatio * 100).toStringAsFixed(1).replaceAll('.', ',')}%)',
            amount: m.contributionMargin,
            prevAmount: pm?.contributionMargin,
            isHighlight: true,
            higherIsGood: true,
            accountingNote:
                'МД = Выручка без НДС − Переменные затраты (F155). Покрывает постоянные расходы и формирует прибыль.',
            lessonId: 'L02',
          ),
          _StatementLineItem(
            id: 'cvp_fix',
            label: 'Постоянные затраты',
            amount: -m.fixedCosts,
            prevAmount: pm != null ? -pm.fixedCosts : null,
            higherIsGood: false,
            accountingNote:
                'Аренда, оклады с взносами 34,6%, коммунальные базовые, амортизация ОС.',
            lessonId: '6.1',
          ),
          _StatementLineItem(
            id: 'cvp_op',
            label: 'Прибыль от реализации',
            amount: m.operatingProfit,
            prevAmount: pm?.operatingProfit,
            isTotal: true,
            higherIsGood: true,
            accountingNote: 'Преал = Маржинальный доход − Постоянные затраты.',
            lessonId: 'L02',
          ),
        ];
      case 2:
        final cf = cur.cashFlow;
        final pcf = prev?.cashFlow;
        return [
          _StatementLineItem(
            id: 'cf_beg',
            label: 'Остаток на начало',
            amount: cf.beginningCash,
            prevAmount: pcf?.beginningCash,
            higherIsGood: true,
            accountingNote:
                'Сальдо денежных средств на сч. 50 (касса) + сч. 51 (р/с) на начало месяца.',
            lessonId: 'L08',
          ),
          _StatementLineItem(
            id: 'cf_op_in',
            label: 'Поступления от текущей деятельности',
            amount: cf.operatingInflows,
            prevAmount: pcf?.operatingInflows,
            higherIsGood: true,
            accountingNote:
                'Дт 50, 51 — Кт 90, 57, 62 (выручка от продаж и возвраты).',
            lessonId: 'L08',
          ),
          _StatementLineItem(
            id: 'cf_op_out',
            label: 'Платежи по текущей деятельности',
            amount: -cf.operatingOutflows,
            prevAmount: pcf != null ? -pcf.operatingOutflows : null,
            higherIsGood: false,
            accountingNote:
                'Оплата поставщикам (сч. 60), зарплаты (сч. 70), налоги и взносы (сч. 68, 69), аренда.',
            lessonId: 'L08',
          ),
          _StatementLineItem(
            id: 'cf_op_net',
            label: 'Чистый операционный поток',
            amount: cf.netOperatingCashFlow,
            prevAmount: pcf?.netOperatingCashFlow,
            isHighlight: true,
            higherIsGood: true,
            accountingNote: 'Разница операционных поступлений и выплат.',
            lessonId: 'L08',
          ),
          _StatementLineItem(
            id: 'cf_inv',
            label: 'Инвестиционная деятельность',
            amount: cf.netInvestingCashFlow,
            prevAmount: pcf?.netInvestingCashFlow,
            higherIsGood: true,
            accountingNote:
                'Покупка и продажа оборудования (Дт/Кт сч. 08, 01, 51).',
            lessonId: 'L09',
          ),
          _StatementLineItem(
            id: 'cf_fin',
            label: 'Финансовая деятельность',
            amount: cf.netFinancingCashFlow,
            prevAmount: pcf?.netFinancingCashFlow,
            higherIsGood: true,
            accountingNote:
                'Получение и погашение тела кредита и овердрафта (сч. 66, 67).',
            lessonId: '10.2',
          ),
          _StatementLineItem(
            id: 'cf_end',
            label: 'Остаток на конец периода',
            amount: cf.endingCash,
            prevAmount: pcf?.endingCash,
            isTotal: true,
            higherIsGood: true,
            accountingNote:
                'Начало + чистый денежный поток за период (сч. 50 + сч. 51).',
            lessonId: 'L08',
          ),
        ];
      case 3:
      default:
        final b = cur.balance;
        final pb = prev?.balance;
        return [
          _StatementLineItem(
            id: 'bal_fa',
            label: 'Основные средства (остаточная)',
            amount: b.fixedAssetsNet,
            prevAmount: pb?.fixedAssetsNet,
            higherIsGood: true,
            accountingNote:
                'Сальдо сч. 01 − амортизация сч. 02 (остаточная стоимость оборудования пекарни).',
            lessonId: 'L04',
          ),
          _StatementLineItem(
            id: 'bal_inv',
            label: 'Запасы сырья и готовой продукции',
            amount: b.totalInventories,
            prevAmount: pb?.totalInventories,
            higherIsGood: true,
            accountingNote:
                'Сальдо сч. 10 (сырьё) + сч. 43 (готовая продукция).',
            lessonId: 'L05',
          ),
          _StatementLineItem(
            id: 'bal_cash',
            label: 'Денежные средства и в пути',
            amount: b.totalCash + b.cashInTransit,
            prevAmount: pb != null ? pb.totalCash + pb.cashInTransit : null,
            higherIsGood: true,
            accountingNote:
                'Сальдо сч. 50 (касса) + сч. 51 (р/с) + сч. 57 (эквайринг в пути).',
            lessonId: 'L08',
          ),
          _StatementLineItem(
            id: 'bal_assets',
            label: 'ИТОГО АКТИВЫ',
            amount: b.totalAssets,
            prevAmount: pb?.totalAssets,
            isTotal: true,
            higherIsGood: true,
            accountingNote: 'Внеоборотные + оборотные активы предприятия.',
            lessonId: '9.2',
          ),
          _StatementLineItem(
            id: 'bal_eq',
            label: 'Собственный капитал',
            amount: b.totalEquity,
            prevAmount: pb?.totalEquity,
            isHighlight: true,
            higherIsGood: true,
            accountingNote:
                'Уставный капитал (сч. 80) + нераспределённая прибыль прошлых и текущего периода (сч. 84, 99).',
            lessonId: '9.2',
          ),
          _StatementLineItem(
            id: 'bal_lt',
            label: 'Долгосрочные обязательства',
            amount: b.longTermLiabilities,
            prevAmount: pb?.longTermLiabilities,
            higherIsGood: false,
            accountingNote: 'Долгосрочная часть банковского кредита (сч. 67).',
            lessonId: '10.2',
          ),
          _StatementLineItem(
            id: 'bal_st',
            label: 'Краткосрочные обязательства',
            amount: b.currentLiabilities,
            prevAmount: pb?.currentLiabilities,
            higherIsGood: false,
            accountingNote:
                'Поставщики (60), ФОТ (70), налоги (68, 69), краткосрочный кредит/овердрафт (66).',
            lessonId: 'L08',
          ),
          _StatementLineItem(
            id: 'bal_pas',
            label: 'ИТОГО ПАССИВЫ',
            amount: b.totalLiabilitiesAndEquity,
            prevAmount: pb?.totalLiabilitiesAndEquity,
            isTotal: true,
            higherIsGood: true,
            accountingNote:
                'Собственный капитал + обязательства. Всегда равно ИТОГО АКТИВЫ.',
            lessonId: '9.2',
          ),
        ];
    }
  }

  _PeriodStatements _resolvePeriodData({
    required Enterprise? enterprise,
    required List<MonthlyReport> monthlyReports,
    required int periodIndex,
    required SimDate currentDate,
  }) {
    if (periodIndex < monthlyReports.length) {
      final mr = monthlyReports[periodIndex];
      final label = formatSimMonthYear(mr.month);
      return _PeriodStatements(
        pnl: mr.incomeStatement,
        margin: mr.marginalStatement,
        cashFlow: mr.cashFlowStatement,
        balance: mr.balanceSheet,
        periodLabel: label,
        shortLabel: _shortMonth(mr.month),
        asOfLabel: 'На ${formatSimDate(mr.month)}',
        isClosed: true,
      );
    }

    final ledger = enterprise?.ledger;
    final startOfMonth = SimDate(currentDate.year, currentDate.month, 1);
    final label = formatSimMonthYear(currentDate);
    if (ledger != null) {
      return _PeriodStatements(
        pnl: generateIncomeStatement(
          ledger,
          from: startOfMonth,
          to: currentDate,
        ),
        margin: generateMarginalStatement(
          ledger,
          from: startOfMonth,
          to: currentDate,
        ),
        cashFlow: generateCashFlowStatement(
          ledger,
          from: startOfMonth,
          to: currentDate,
        ),
        balance: generateBalanceSheet(ledger, asOf: currentDate),
        periodLabel: label,
        shortLabel: _shortMonth(currentDate),
        asOfLabel: 'На ${formatSimDate(currentDate)}',
        isClosed: false,
      );
    }

    return _PeriodStatements.empty(currentDate);
  }

  static String _shortMonth(SimDate d) {
    const names = [
      '',
      'Янв',
      'Фев',
      'Мар',
      'Апр',
      'Май',
      'Июн',
      'Июл',
      'Авг',
      'Сен',
      'Окт',
      'Ноя',
      'Дек',
    ];
    return '${names[d.month.clamp(1, 12)]} ${d.year}';
  }

  static String _fmtSignedMoney(Money m) {
    final sign = m < Money.zero ? '−' : '';
    return '$sign${formatMoney(m.abs(), showKopecks: false, symbol: '')}';
  }

  static String _fmtResultPct(FormulaResult<double>? r) {
    if (r == null || !r.isDefined) return '—';
    return '${r.valueOrThrow.toStringAsFixed(1).replaceAll('.', ',')}%';
  }

  static String _fmtResultRatio(FormulaResult<double>? r) {
    if (r == null || !r.isDefined) return '—';
    return r.valueOrThrow.toStringAsFixed(2).replaceAll('.', ',');
  }
}

class _PeriodStatements {
  final IncomeStatement pnl;
  final MarginalStatement margin;
  final CashFlowStatement cashFlow;
  final BalanceSheet balance;
  final String periodLabel;
  final String shortLabel;
  final String asOfLabel;
  final bool isClosed;

  const _PeriodStatements({
    required this.pnl,
    required this.margin,
    required this.cashFlow,
    required this.balance,
    required this.periodLabel,
    required this.shortLabel,
    required this.asOfLabel,
    required this.isClosed,
  });

  factory _PeriodStatements.empty(SimDate d) => _PeriodStatements(
    pnl: IncomeStatement(
      from: d,
      to: d,
      revenueGross: Money.zero,
      vatOnSales: Money.zero,
      revenueNet: Money.zero,
      costOfGoodsSold: Money.zero,
      grossProfit: Money.zero,
      administrativeExpenses: Money.zero,
      sellingExpenses: Money.zero,
      operatingProfit: Money.zero,
      otherIncome: Money.zero,
      otherExpenses: Money.zero,
      interestExpense: Money.zero,
      profitBeforeTax: Money.zero,
      incomeTax: Money.zero,
      netProfit: Money.zero,
    ),
    margin: MarginalStatement(
      from: d,
      to: d,
      revenueNet: Money.zero,
      variableCosts: Money.zero,
      contributionMargin: Money.zero,
      contributionMarginRatio: 0.0,
      fixedCosts: Money.zero,
      operatingProfit: Money.zero,
      interestExpense: Money.zero,
      profitBeforeTax: Money.zero,
      incomeTax: Money.zero,
      netProfit: Money.zero,
    ),
    cashFlow: CashFlowStatement(
      from: d,
      to: d,
      operatingInflows: Money.zero,
      operatingOutflows: Money.zero,
      netOperatingCashFlow: Money.zero,
      investingInflows: Money.zero,
      investingOutflows: Money.zero,
      netInvestingCashFlow: Money.zero,
      financingInflows: Money.zero,
      financingOutflows: Money.zero,
      netFinancingCashFlow: Money.zero,
      netCashFlow: Money.zero,
      beginningCash: Money.zero,
      endingCash: Money.zero,
    ),
    balance: BalanceSheet(
      asOf: d,
      fixedAssetsGross: Money.zero,
      accumulatedDepreciation: Money.zero,
      fixedAssetsNet: Money.zero,
      constructionInProgress: Money.zero,
      nonCurrentAssets: Money.zero,
      materials: Money.zero,
      workInProgress: Money.zero,
      finishedGoods: Money.zero,
      totalInventories: Money.zero,
      vatReceivable: Money.zero,
      accountsReceivable: Money.zero,
      cashRegister: Money.zero,
      bankAccount: Money.zero,
      cashInTransit: Money.zero,
      totalCash: Money.zero,
      currentAssets: Money.zero,
      totalAssets: Money.zero,
      charterCapital: Money.zero,
      retainedEarnings: Money.zero,
      currentYearProfit: Money.zero,
      totalEquity: Money.zero,
      longTermLoans: Money.zero,
      longTermLiabilities: Money.zero,
      shortTermLoans: Money.zero,
      accountsPayableSuppliers: Money.zero,
      taxesPayable: Money.zero,
      socialInsurancePayable: Money.zero,
      payrollPayable: Money.zero,
      otherPayables: Money.zero,
      currentLiabilities: Money.zero,
      totalLiabilitiesAndEquity: Money.zero,
    ),
    periodLabel: formatSimMonthYear(d),
    shortLabel: _DesktopAnalyticsWorkspaceState._shortMonth(d),
    asOfLabel: 'На ${formatSimDate(d)}',
    isClosed: false,
  );
}

class _StatementLineItem {
  final String id;
  final String label;
  final Money amount;
  final Money? prevAmount;
  final bool isHighlight;
  final bool isTotal;
  final bool higherIsGood;
  final String accountingNote;
  final String lessonId;

  const _StatementLineItem({
    required this.id,
    required this.label,
    required this.amount,
    required this.prevAmount,
    this.isHighlight = false,
    this.isTotal = false,
    required this.higherIsGood,
    required this.accountingNote,
    required this.lessonId,
  });
}

class _BarSegment {
  final String label;
  final double share;
  final Color color;

  const _BarSegment(this.label, this.share, this.color);
}

class _BenchmarkTile extends StatelessWidget {
  final String label;
  final String value;
  final String? normLabel;
  final bool? normMet;

  const _BenchmarkTile({
    required this.label,
    required this.value,
    this.normLabel,
    this.normMet,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surfaceSubtle,
        borderRadius: AppSpacing.borderRadiusMd,
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.labelSmall.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          SizedBox(
            width: double.infinity,
            child: Wrap(
              spacing: 6,
              runSpacing: 4,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  value,
                  style: AppTextStyles.tabularMedium.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (normLabel != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: normMet == true
                          ? AppColors.primaryLight
                          : (normMet == false
                                ? AppColors.dangerLight
                                : AppColors.surfaceMuted),
                      borderRadius: AppSpacing.borderRadiusPill,
                    ),
                    child: Text(
                      normMet == true
                          ? '$normLabel ✓'
                          : (normMet == false ? '$normLabel !' : normLabel!),
                      style: AppTextStyles.labelSmall.copyWith(
                        color: normMet == true
                            ? AppColors.primaryDark
                            : (normMet == false
                                  ? AppColors.dangerDark
                                  : AppColors.textSecondary),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
