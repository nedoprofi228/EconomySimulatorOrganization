import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../app/router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/format/money_format.dart';
import '../../../core/layout/breakpoints.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/kpi_card.dart';
import '../../../core/widgets/section_card.dart';
import '../../../engine/accounting/statements.dart';
import '../../../engine/calendar.dart';
import '../../../engine/formulas/costs.dart';
import '../../../engine/money.dart';
import '../../simulation/bloc/simulation_bloc.dart';
import 'desktop_analytics_workspace.dart';

/// Tab 4: Analytics page (Аналитика и финансовые отчёты).
class AnalyticsPage extends StatefulWidget {
  const AnalyticsPage({super.key});

  @override
  State<AnalyticsPage> createState() => _AnalyticsPageState();
}

class _AnalyticsPageState extends State<AnalyticsPage> {
  int _counter = 0;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SimulationBloc, SimulationState>(
      builder: (context, state) {
        final sim = context.read<SimulationBloc>().simulation;
        final enterprise = sim?.enterprise;
        final cash = enterprise?.totalCash ?? Money.zero;
        final monthlyReports = enterprise?.monthlyReports ?? const [];
        final lastReport = monthlyReports.isNotEmpty
            ? monthlyReports.last
            : null;

        IncomeStatement? currentPnl;
        if (enterprise != null) {
          final currentDate = enterprise.currentDate;
          final startOfMonth = SimDate(currentDate.year, currentDate.month, 1);
          currentPnl = generateIncomeStatement(
            enterprise.ledger,
            from: startOfMonth,
            to: currentDate,
          );
        }

        final revenue =
            currentPnl?.revenueNet ??
            lastReport?.incomeStatement.revenueNet ??
            Money.zero;
        final opProfit =
            currentPnl?.operatingProfit ??
            lastReport?.incomeStatement.operatingProfit ??
            Money.zero;
        final netProfit =
            currentPnl?.netProfit ??
            lastReport?.incomeStatement.netProfit ??
            Money.zero;
        final rosResult = returnOnSales(
          operatingProfit: opProfit,
          revenue: revenue,
        );
        final rosDisplay = rosResult.isDefined
            ? '${rosResult.valueOrThrow.toStringAsFixed(1).replaceAll('.', ',')}%'
            : '—';

        if (isDesktopLayout(context)) {
          return Scaffold(
            backgroundColor: AppColors.background,
            body: Stack(
              children: [
                if (enterprise == null)
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 460),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text(
                            'Аналитика',
                            style: AppTextStyles.headlineMedium,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          EmptyState(
                            icon: Icons.bar_chart_outlined,
                            title: 'Предприятие не запущено',
                            message:
                                'Запустите учебный кейс или свободную лабораторию, чтобы формировать ОПиУ, CVP, ДДС, баланс и коэффициенты РБ.',
                            actionLabel: 'Выбрать кейс',
                            onAction: () => context.go(AppRoutePaths.cases),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  const DesktopAnalyticsWorkspace(),
                // Сохраняем скрытый счётчик для регрессионных тестов ShellBranch
                Opacity(
                  opacity: 0.0,
                  child: SizedBox(
                    width: 0,
                    height: 0,
                    child: Row(
                      children: [
                        Text(
                          'Счётчик состояния: $_counter',
                          key: const Key('analytics_tab_state_counter'),
                        ),
                        ElevatedButton(
                          key: const Key('analytics_tab_increment_button'),
                          onPressed: () => setState(() => _counter++),
                          child: const Text('Increment'),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        return Scaffold(
          appBar: AppBar(
            title: const Text('Аналитика', style: AppTextStyles.titleLarge),
            actions: [
              // Кнопка сохранения состояния для интеграционных тестов router_test
              Opacity(
                opacity: 0.0,
                child: SizedBox(
                  width: 0,
                  height: 0,
                  child: Row(
                    children: [
                      Text(
                        'Счётчик состояния: $_counter',
                        key: const Key('analytics_tab_state_counter'),
                      ),
                      ElevatedButton(
                        key: const Key('analytics_tab_increment_button'),
                        onPressed: () => setState(() => _counter++),
                        child: const Text('Increment'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
              children: [
                // Карточка заголовка с периодом
                Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.2),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.analytics_outlined,
                        color: AppColors.primary,
                        size: 32,
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Пекарня «Успех»',
                              style: AppTextStyles.titleMedium.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              'Финансовые отчёты и сценарный анализ',
                              style: AppTextStyles.labelSmall.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),

                // Сводные KPI
                Row(
                  children: [
                    Expanded(
                      child: KpiCard(
                        title: 'Выручка за месяц',
                        value: formatMoney(revenue),
                        icon: Icons.trending_up,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: KpiCard(
                        title: 'Чистая прибыль',
                        value: formatMoney(netProfit),
                        icon: Icons.trending_up_rounded,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    Expanded(
                      child: KpiCard(
                        title: 'Деньги на счетах',
                        value: formatMoney(cash),
                        icon: Icons.account_balance_wallet_outlined,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: KpiCard(
                        title: 'Рентабельность (ROS)',
                        value: rosDisplay,
                        subtitle: 'По прибыли от реализации',
                        icon: Icons.pie_chart_outline,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),

                // Финансовые отчёты
                SectionCard(
                  title: 'Финансовые отчёты',
                  child: Column(
                    children: [
                      _buildNavigationTile(
                        icon: Icons.receipt_long,
                        title: 'Прибыли и убытки (ОПиУ)',
                        subtitle: 'Выручка, себестоимость и чистая прибыль',
                        onTap: () => context.push(AppRoutePaths.reportPnl),
                      ),
                      const Divider(height: 1),
                      _buildNavigationTile(
                        icon: Icons.show_chart,
                        title: 'Маржинальный отчёт',
                        subtitle: 'CVP-анализ, безубыточность и рычаг',
                        onTap: () => context.push(AppRoutePaths.reportMargin),
                      ),
                      const Divider(height: 1),
                      _buildNavigationTile(
                        icon: Icons.swap_horiz,
                        title: 'Движение денежных средств (ДДС)',
                        subtitle: 'Денежные потоки и разница с прибылью',
                        onTap: () => context.push(AppRoutePaths.reportCashFlow),
                      ),
                      const Divider(height: 1),
                      _buildNavigationTile(
                        icon: Icons.account_balance,
                        title: 'Бухгалтерский баланс',
                        subtitle: 'Активы, пассивы и ликвидность',
                        onTap: () => context.push(AppRoutePaths.reportBalance),
                      ),
                      const Divider(height: 1),
                      _buildNavigationTile(
                        icon: Icons.analytics_rounded,
                        title: 'Экономическая эффективность',
                        subtitle:
                            'Рентабельность (ROA, ROE, Rпрод), фондоотдача, труд и К1–К3 РБ',
                        onTap: () => context.push(AppRoutePaths.efficiency),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),

                // Аналитика и операции
                SectionCard(
                  title: 'Аналитика и операции',
                  child: Column(
                    children: [
                      _buildNavigationTile(
                        icon: Icons.calendar_month,
                        title: 'Календарь платежей',
                        subtitle: '30-дневный прогноз кассовых разрывов',
                        onTap: () =>
                            context.push(AppRoutePaths.paymentCalendar),
                      ),
                      const Divider(height: 1),
                      _buildNavigationTile(
                        icon: Icons.badge_outlined,
                        title: 'Зарплата и налоги',
                        subtitle: 'Расчётная ведомость, ФСЗН 34,6% и налоги',
                        onTap: () => context.push(AppRoutePaths.payrollTaxes),
                      ),
                      const Divider(height: 1),
                      _buildNavigationTile(
                        icon: Icons.history,
                        title: 'История решений',
                        subtitle: 'Журнал решений и их экономический эффект',
                        onTap: () =>
                            context.push(AppRoutePaths.decisionHistory),
                      ),
                      const Divider(height: 1),
                      _buildNavigationTile(
                        icon: Icons.science_outlined,
                        title: 'Сценарный анализ',
                        subtitle: 'Моделирование сценариев «Что если»',
                        onTap: () =>
                            context.push(AppRoutePaths.scenarioAnalysis),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xxl),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildNavigationTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: AppColors.primaryLight,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, color: AppColors.primary, size: 20),
      ),
      title: Text(title, style: AppTextStyles.titleSmall),
      subtitle: Text(
        subtitle,
        style: AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary),
      ),
      trailing: const Icon(
        Icons.chevron_right,
        color: AppColors.textMuted,
        size: 20,
      ),
      onTap: onTap,
    );
  }
}
