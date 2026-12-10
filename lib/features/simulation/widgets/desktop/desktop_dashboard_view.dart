import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../app/widgets/top_command_bar.dart';
import '../../../../core/format/date_format.dart';
import '../../../../core/format/money_format.dart';
import '../../../../core/widgets/status_banner.dart';
import '../../../../engine/money.dart';
import '../../../../engine/reports/bakery_pipeline.dart';
import '../../bloc/simulation_bloc.dart';
import '../month_summary_card.dart';
import 'bakery_pipeline_card.dart';
import 'desktop_cashflow_chart_card.dart';
import 'desktop_inspector_column.dart';

/// Десктопный «Пульт предприятия» по макету `mockups_desktop/desktop_01_dashboard.jpg`.
/// Верхний ряд 4 равных KPI + рабочая сетка 68% слева / 32% инспектор справа.
class DesktopDashboardView extends StatelessWidget {
  const DesktopDashboardView({
    required this.state,
    required this.view,
    super.key,
  });

  final SimulationState state;
  final SimView view;

  @override
  Widget build(BuildContext context) {
    final isCrisis = view.crisisLevel.index >= 2;

    return SingleChildScrollView(
      key: const Key('desktop_dashboard_view'),
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1640),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (state.status == SimulationStatus.awaitingDecision &&
                  view.activeEvent != null) ...[
                StatusBanner(
                  type: StatusBannerType.warning,
                  title: 'Событие: ${view.activeEvent!.title}',
                  message:
                      'Требуется управленческое решение для продолжения работы.',
                  actionLabel: 'Открыть событие',
                  onAction: () => context.push(
                    AppRoutePaths.economicEvent,
                    extra: view.activeEvent,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
              ] else if (isCrisis) ...[
                StatusBanner(
                  type: StatusBannerType.danger,
                  title: view.warnings.isNotEmpty
                      ? view.warnings.first
                      : 'Критическое состояние предприятия!',
                  message:
                      'Просрочены обязательные платежи. Начисляется ежедневная пеня.',
                  actionLabel: 'Антикризис',
                  onAction: () =>
                      context.push(AppRoutePaths.anticrisisMeasures),
                ),
                const SizedBox(height: AppSpacing.md),
              ],

              // Заголовок рабочей области и быстрый переход в управление
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Панель предприятия',
                      style: AppTextStyles.headlineMedium,
                    ),
                  ),
                  OutlinedButton.icon(
                    key: const Key('desktop_dashboard_management_btn'),
                    onPressed: () => context.go(AppRoutePaths.management),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 36),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                    ),
                    icon: const Icon(Icons.tune_outlined, size: 17),
                    label: const Text('Управление предприятием'),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),

              // Верхний ряд: 4 равные KPI-карточки
              _DesktopKpiRow(view: view),
              const SizedBox(height: AppSpacing.lg),

              // Основная 2-колоночная область (68% слева / 32% справа)
              LayoutBuilder(
                builder: (context, constraints) {
                  final stackColumns = constraints.maxWidth < 860;
                  final leftColumn = Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (view.pipelineSnapshot != null) ...[
                        BakeryPipelineCard(pipeline: view.pipelineSnapshot!),
                        const SizedBox(height: AppSpacing.lg),
                      ] else ...[
                        const _EmptyPipelinePlaceholder(),
                        const SizedBox(height: AppSpacing.lg),
                      ],
                      DesktopCashflowChartCard(view: view),
                      if (view.lastClosedMonthSummary != null) ...[
                        const SizedBox(height: AppSpacing.lg),
                        MonthSummaryCard(summary: view.lastClosedMonthSummary!),
                      ],
                    ],
                  );

                  if (stackColumns) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        leftColumn,
                        const SizedBox(height: AppSpacing.lg),
                        DesktopInspectorColumn(view: view),
                      ],
                    );
                  }

                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 68, child: leftColumn),
                      const SizedBox(width: AppSpacing.lg),
                      Expanded(
                        flex: 32,
                        child: DesktopInspectorColumn(view: view),
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DesktopKpiRow extends StatelessWidget {
  const _DesktopKpiRow({required this.view});

  final SimView view;

  @override
  Widget build(BuildContext context) {
    final reserved = view.cashReserve?.reservedTotal ?? Money.zero;
    final isFreeNegative = view.freeCash < Money.zero;

    final revDelta = view.revenueDeltaPercent;
    final revDeltaBadge = revDelta != null
        ? _DeltaBadge(
            text:
                '${revDelta >= 0 ? '+' : ''}${revDelta.toStringAsFixed(1).replaceAll('.', ',')}%',
            isPositive: revDelta >= 0,
          )
        : null;

    final profitPositive = view.estimatedFullMonthProfit >= Money.zero;
    final safetyPct = view.safetyMarginPercent;
    final safetyText = safetyPct != null
        ? '${safetyPct.toStringAsFixed(1).replaceAll('.', ',')}%'
        : '—';
    final safetyColor = safetyPct == null
        ? AppColors.textPrimary
        : safetyPct >= 15.0
        ? AppColors.primaryDark
        : safetyPct >= 5.0
        ? AppColors.warningDark
        : AppColors.danger;

    return Row(
      children: [
        Expanded(
          child: _DesktopKpiCard(
            key: const Key('desktop_kpi_free_cash'),
            title: 'Свободные деньги',
            value:
                '${isFreeNegative ? '−' : ''}${formatMoney(view.freeCash.abs(), showKopecks: false)}',
            valueColor: isFreeNegative
                ? AppColors.danger
                : AppColors.textPrimary,
            subtitle:
                'На счёте ${formatMoney(view.cash, showKopecks: false)} · '
                'резерв ${formatMoney(reserved, showKopecks: false)}',
            onTap: () => showCashReserveBreakdownDialog(context, view),
          ),
        ),
        const SizedBox(width: AppSpacing.lg),
        Expanded(
          child: _DesktopKpiCard(
            key: const Key('desktop_kpi_revenue'),
            title: 'Выручка без НДС',
            value: formatMoney(view.monthRevenueNet, showKopecks: false),
            badge: revDeltaBadge,
            subtitle: formatSimMonthYear(view.date),
          ),
        ),
        const SizedBox(width: AppSpacing.lg),
        Expanded(
          child: Tooltip(
            message:
                'Факт с начала месяца до начисления ФОТ и амортизации: '
                '${view.netProfitMonth < Money.zero ? '−' : ''}'
                '${formatMoney(view.netProfitMonth.abs(), showKopecks: false)}',
            child: _DesktopKpiCard(
              key: const Key('desktop_kpi_expected_profit'),
              title: 'Ожидаемая прибыль',
              value:
                  '${profitPositive ? '' : '−'}${formatMoney(view.estimatedFullMonthProfit.abs(), showKopecks: false)}',
              valueColor: profitPositive
                  ? AppColors.textPrimary
                  : AppColors.danger,
              subtitle: 'С учётом ФОТ и амортизации',
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.lg),
        Expanded(
          child: _DesktopKpiCard(
            key: const Key('desktop_kpi_safety_margin'),
            title: 'Запас прочности',
            value: safetyText,
            valueColor: safetyColor,
            subtitle: view.breakEvenRevenue > Money.zero
                ? 'Безубыточность ${formatMoney(view.breakEvenRevenue, showKopecks: false)}'
                : 'Накапливаем данные месяца',
          ),
        ),
      ],
    );
  }
}

class _DesktopKpiCard extends StatefulWidget {
  const _DesktopKpiCard({
    required this.title,
    required this.value,
    required this.subtitle,
    this.valueColor,
    this.badge,
    this.onTap,
    super.key,
  });

  final String title;
  final String value;
  final String subtitle;
  final Color? valueColor;
  final Widget? badge;
  final VoidCallback? onTap;

  @override
  State<_DesktopKpiCard> createState() => _DesktopKpiCardState();
}

class _DesktopKpiCardState extends State<_DesktopKpiCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final borderColor = (widget.onTap != null && _hovered)
        ? AppColors.primary
        : AppColors.cardBorder;

    final inner = Container(
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppSpacing.borderRadiusLg,
        border: Border.all(color: borderColor, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.title,
            style: AppTextStyles.titleSmall,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  widget.value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.metricLarge.copyWith(
                    color: widget.valueColor ?? AppColors.textPrimary,
                  ),
                ),
              ),
              if (widget.badge != null) ...[
                const SizedBox(width: AppSpacing.sm),
                widget.badge!,
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            widget.subtitle,
            style: AppTextStyles.bodySmall,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );

    if (widget.onTap == null) return inner;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: InkWell(
        onTap: widget.onTap,
        borderRadius: AppSpacing.borderRadiusLg,
        child: inner,
      ),
    );
  }
}

class _DeltaBadge extends StatelessWidget {
  const _DeltaBadge({required this.text, required this.isPositive});

  final String text;
  final bool isPositive;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: isPositive ? AppColors.primaryLight : AppColors.dangerLight,
        borderRadius: AppSpacing.borderRadiusPill,
      ),
      child: Text(
        text,
        style: AppTextStyles.labelSmall.copyWith(
          color: isPositive ? AppColors.primaryDark : AppColors.dangerDark,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _EmptyPipelinePlaceholder extends StatelessWidget {
  const _EmptyPipelinePlaceholder();

  @override
  Widget build(BuildContext context) {
    return const BakeryPipelineCard(
      pipeline: BakeryPipelineSnapshot(
        supply: PipelineStageSnapshot(
          id: 'supply',
          title: 'Сырьё',
          status: PipelineStageStatus.ok,
          statusLabel: 'Готово',
          headline: 'Склад готов к работе',
          detail: '',
          route: AppRoutePaths.managementPurchases,
        ),
        capacity: PipelineStageSnapshot(
          id: 'capacity',
          title: 'Мощности',
          status: PipelineStageStatus.ok,
          statusLabel: 'Готово',
          headline: 'Печь 100%',
          detail: '',
          route: AppRoutePaths.equipment,
        ),
        production: PipelineStageSnapshot(
          id: 'production',
          title: 'Выпечка',
          status: PipelineStageStatus.ok,
          statusLabel: 'План готов',
          headline: '0 шт./день',
          detail: '',
          route: AppRoutePaths.management,
        ),
        sales: PipelineStageSnapshot(
          id: 'sales',
          title: 'Продажи и порча',
          status: PipelineStageStatus.ok,
          statusLabel: 'Порча 0%',
          headline: 'Продажи еще не начаты',
          detail: '',
          route: AppRoutePaths.managementPrices,
        ),
        ovenUtilization: 0,
        ovenCondition: 1.0,
        laborUtilization: 0,
        activeCashiers: 2,
        totalCashiers: 2,
        hasCleaner: true,
        totalProducedToday: 0,
        totalPlannedToday: 0,
        totalSoldToday: 0,
        totalSpoiledToday: 0,
        totalDemandToday: 0,
        totalUnmetDemandToday: 0,
        spoilageRatePercent: 0,
        bottleneckHint: 'Запустите первый день симуляции',
      ),
    );
  }
}
