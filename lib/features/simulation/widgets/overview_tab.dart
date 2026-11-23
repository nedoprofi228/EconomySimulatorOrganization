import 'package:flutter/material.dart';

import '../../../app/theme/app_spacing.dart';
import '../../../core/format/money_format.dart';
import '../../../core/widgets/kpi_card.dart';
import '../../../engine/money.dart';
import '../bloc/simulation_bloc.dart';
import 'cash_chart_card.dart';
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
                      value: isCrisis ? '—' : '3 100 Br',
                      subtitle: isCrisis ? '18–24 мая' : 'Подтверждённые счета',
                      icon: Icons.calendar_today_outlined,
                      status: isCrisis ? KpiStatus.warning : KpiStatus.normal,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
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
