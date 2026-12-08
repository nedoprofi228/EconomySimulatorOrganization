import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/format/money_format.dart';
import '../../../core/widgets/kpi_card.dart';
import '../../../engine/money.dart';
import '../bloc/simulation_bloc.dart';
import 'cash_chart_card.dart';
import 'month_summary_card.dart';
import 'operation_feed_card.dart';

/// Вкладка «Обзор» панели предприятия (макет 03_business_dashboard).
class OverviewTab extends StatelessWidget {
  final SimView view;

  const OverviewTab({super.key, required this.view});

  @override
  Widget build(BuildContext context) {
    final isCrisis = view.crisisLevel.index >= 2;

    return Column(
      children: [
        // 4 KPI карточки (2x2 grid)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: KpiCard(
                      title: 'Деньги на счёте',
                      value: formatMoney(view.cash),
                      subtitle: 'Текущий остаток',
                      icon: Icons.account_balance_wallet_outlined,
                      status: view.cash <= Money.zero
                          ? KpiStatus.negative
                          : KpiStatus.normal,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: KpiCard(
                      title: 'Выручка без НДС',
                      value: formatMoney(view.monthRevenueNet),
                      subtitle:
                          '${_monthName(view.date.month)} ${view.date.year}',
                      icon: Icons.payments_outlined,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: KpiCard(
                      title: 'Чистая прибыль',
                      value:
                          '${view.netProfitMonth < Money.zero ? "−" : ""}${formatMoney(view.netProfitMonth.abs())}',
                      subtitle:
                          '${_monthName(view.date.month)} ${view.date.year}',
                      icon: Icons.trending_up,
                      status: view.netProfitMonth < Money.zero
                          ? KpiStatus.negative
                          : KpiStatus.positive,
                      trend: view.netProfitMonth < Money.zero
                          ? KpiTrend.down
                          : KpiTrend.up,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: KpiCard(
                      title: 'Платежи на 7 дней',
                      value: formatMoney(
                        view.upcomingPayments7Days,
                        kopecks: false,
                      ),
                      subtitle: _next7DaysLabel(),
                      icon: Icons.calendar_today_outlined,
                      status: isCrisis
                          ? KpiStatus.warning
                          : (view.upcomingPayments7Days > view.cash
                                ? KpiStatus.warning
                                : KpiStatus.normal),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (view.estimatedUnaccruedMonthlyFixed > Money.zero) ...[
          const SizedBox(height: AppSpacing.sm),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Container(
              key: const Key('overview_mtd_accrual_note'),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              decoration: BoxDecoration(
                color: AppColors.surfaceSubtle,
                borderRadius: AppSpacing.borderRadiusSm,
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 1),
                    child: Icon(
                      Icons.info_outline_rounded,
                      size: 16,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      'Промежуточный итог с 1-го числа: ФОТ с взносами и амортизация '
                      '(~${formatMoney(view.estimatedUnaccruedMonthlyFixed, kopecks: false)}) '
                      'начисляются в последний день месяца, после чего прибыль за месяц становится итоговой, а 1-го числа отсчёт начинается заново.',
                      style: AppTextStyles.labelSmall.copyWith(
                        color: AppColors.textSecondary,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
        if (view.lastClosedMonthSummary != null) ...[
          const SizedBox(height: AppSpacing.md),
          MonthSummaryCard(summary: view.lastClosedMonthSummary!),
        ],
        const SizedBox(height: AppSpacing.lg),

        // График денег
        CashChartCard(view: view),
        const SizedBox(height: AppSpacing.lg),

        // Лента операций
        OperationFeedCard(items: view.recentFeed),
        const SizedBox(height: AppSpacing.xxl),
      ],
    );
  }

  String _next7DaysLabel() {
    final start = view.date;
    final end = view.date.addDays(6);
    if (start.month == end.month) {
      return '${start.day}–${end.day} ${_monthNameGenitive(start.month)}';
    }
    return '${start.day} ${_monthNameShort(start.month)} – ${end.day} ${_monthNameShort(end.month)}';
  }

  String _monthNameGenitive(int month) {
    return switch (month) {
      1 => 'января',
      2 => 'февраля',
      3 => 'марта',
      4 => 'апреля',
      5 => 'мая',
      6 => 'июня',
      7 => 'июля',
      8 => 'августа',
      9 => 'сентября',
      10 => 'октября',
      11 => 'ноября',
      12 => 'декабря',
      _ => '',
    };
  }

  String _monthNameShort(int month) {
    return switch (month) {
      1 => 'янв.',
      2 => 'февр.',
      3 => 'мар.',
      4 => 'апр.',
      5 => 'мая',
      6 => 'июн.',
      7 => 'июл.',
      8 => 'авг.',
      9 => 'сент.',
      10 => 'окт.',
      11 => 'нояб.',
      12 => 'дек.',
      _ => '',
    };
  }

  String _monthName(int month) {
    return switch (month) {
      1 => 'Январь',
      2 => 'Февраль',
      3 => 'Март',
      4 => 'Апрель',
      5 => 'Май',
      6 => 'Июнь',
      7 => 'Июль',
      8 => 'Август',
      9 => 'Сентябрь',
      10 => 'Октябрь',
      11 => 'Ноябрь',
      12 => 'Декабрь',
      _ => '',
    };
  }
}
