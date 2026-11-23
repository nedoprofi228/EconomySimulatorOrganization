import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../app/router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/format/date_format.dart';
import '../../../core/widgets/chip_tabs.dart';
import '../../../engine/accounting/statements.dart';
import '../../../engine/calendar.dart';
import '../../../engine/money.dart';
import '../../simulation/bloc/simulation_bloc.dart';
import '../widgets/balance_report_tab.dart';
import '../widgets/cashflow_report_tab.dart';
import '../widgets/margin_report_tab.dart';
import '../widgets/period_selector_card.dart';
import '../widgets/pnl_report_tab.dart';

/// Экран финансовых отчётов (макеты N02, N19, N18, N17).
class ReportsPage extends StatefulWidget {
  final int initialTab;

  const ReportsPage({super.key, this.initialTab = 0});

  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> {
  late int _selectedTab;
  int _selectedMonthOffset =
      0; // 0 = текущий/последний месяц, отрицательные = предыдущие

  @override
  void initState() {
    super.initState();
    _selectedTab = widget.initialTab.clamp(0, 3);
  }

  @override
  void didUpdateWidget(covariant ReportsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialTab != widget.initialTab) {
      _selectedTab = widget.initialTab.clamp(0, 3);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SimulationBloc, SimulationState>(
      builder: (context, state) {
        final sim = context.read<SimulationBloc>().simulation;
        final enterprise = sim?.enterprise;
        final currentDate =
            enterprise?.currentDate ?? const SimDate(2026, 4, 30);
        final businessName = 'Пекарня «Успех»';

        // Получаем отчёты
        final monthlyReports = enterprise?.monthlyReports ?? const [];
        final totalPeriods =
            monthlyReports.length +
            1; // история закрытых месяцев + текущий месяц
        final currentPeriodIndex = (totalPeriods - 1 + _selectedMonthOffset)
            .clamp(0, totalPeriods - 1);

        // Формируем финансовые отчёты для выбранного периода
        IncomeStatement pnl;
        MarginalStatement margin;
        CashFlowStatement cashFlow;
        BalanceSheet balance;
        String periodLabel;
        String asOfLabel;

        if (currentPeriodIndex < monthlyReports.length) {
          // Исторический закрытый месяц
          final mr = monthlyReports[currentPeriodIndex];
          pnl = mr.incomeStatement;
          margin = mr.marginalStatement;
          cashFlow = mr.cashFlowStatement;
          balance = mr.balanceSheet;
          periodLabel = formatSimMonthYear(mr.month);
          asOfLabel = 'На ${formatSimDate(mr.month)}';
        } else {
          // Текущий месяц (рассчитывается на лету из книги проводок)
          final ledger = enterprise?.ledger;
          final startOfMonth = SimDate(currentDate.year, currentDate.month, 1);

          if (ledger != null) {
            pnl = generateIncomeStatement(
              ledger,
              from: startOfMonth,
              to: currentDate,
            );
            margin = generateMarginalStatement(
              ledger,
              from: startOfMonth,
              to: currentDate,
            );
            cashFlow = generateCashFlowStatement(
              ledger,
              from: startOfMonth,
              to: currentDate,
            );
            balance = generateBalanceSheet(ledger, asOf: currentDate);
          } else {
            // Заглушка на случай запуска вне активной симуляции
            pnl = const IncomeStatement(
              from: SimDate(2026, 4, 1),
              to: SimDate(2026, 4, 30),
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
            );
            margin = const MarginalStatement(
              from: SimDate(2026, 4, 1),
              to: SimDate(2026, 4, 30),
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
            );
            cashFlow = const CashFlowStatement(
              from: SimDate(2026, 4, 1),
              to: SimDate(2026, 4, 30),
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
            );
            balance = const BalanceSheet(
              asOf: SimDate(2026, 4, 30),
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
            );
          }
          periodLabel = formatSimMonthYear(currentDate);
          asOfLabel = 'На ${formatSimDate(currentDate)}';
        }

        // Screen identification string for smoke tests
        final screenId = switch (_selectedTab) {
          0 => 'N02_reports',
          1 => 'N19_report_margin',
          2 => 'N18_report_cashflow',
          3 => 'N17_report_balance',
          _ => 'N02_reports',
        };

        final tabTitle = switch (_selectedTab) {
          0 => 'Прибыли и убытки',
          1 => 'Маржинальный отчёт',
          2 => 'Движение денег',
          3 => 'Бухгалтерский баланс',
          _ => 'Прибыли и убытки',
        };

        return Scaffold(
          appBar: AppBar(
            leading: IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () => _handleBack(context),
            ),
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Отчёты: $tabTitle', style: AppTextStyles.titleMedium),
                Text(
                  businessName,
                  style: AppTextStyles.labelSmall.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
            actions: [
              Opacity(
                opacity: 0.0,
                child: SizedBox(width: 0, height: 0, child: Text(screenId)),
              ),
            ],
          ),
          body: SafeArea(
            child: Column(
              children: [
                // Вкладки отчётов
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                    vertical: AppSpacing.xs,
                  ),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: ChipTabs(
                      items: const [
                        'Прибыли и убытки',
                        'Маржинальный',
                        'Движение денег',
                        'Баланс',
                      ],
                      selectedIndex: _selectedTab,
                      onSelected: (idx) {
                        setState(() {
                          _selectedTab = idx;
                        });
                      },
                    ),
                  ),
                ),

                // Селектор отчётного периода
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                    vertical: AppSpacing.xs,
                  ),
                  child: PeriodSelectorCard(
                    title: _selectedTab == 3
                        ? 'Срез баланса'
                        : 'Отчётный период',
                    periodLabel: _selectedTab == 3 ? asOfLabel : periodLabel,
                    onPrevious: currentPeriodIndex > 0
                        ? () {
                            setState(() {
                              _selectedMonthOffset--;
                            });
                          }
                        : null,
                    onNext: currentPeriodIndex < totalPeriods - 1
                        ? () {
                            setState(() {
                              _selectedMonthOffset++;
                            });
                          }
                        : null,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),

                // Тело выбранного отчёта
                Expanded(
                  child: switch (_selectedTab) {
                    0 => PnlReportTab(
                      statement: pnl,
                      marginStatement: margin,
                      periodName: periodLabel,
                    ),
                    1 => MarginReportTab(
                      statement: margin,
                      periodName: periodLabel,
                      ledger: enterprise?.ledger,
                      incomeStatement: pnl,
                    ),
                    2 => CashFlowReportTab(
                      statement: cashFlow,
                      incomeStatement: pnl,
                      periodName: periodLabel,
                    ),
                    3 => BalanceReportTab(
                      statement: balance,
                      asOfLabel: asOfLabel,
                    ),
                    _ => PnlReportTab(
                      statement: pnl,
                      marginStatement: margin,
                      periodName: periodLabel,
                    ),
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _handleBack(BuildContext context) {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      try {
        context.go(AppRoutePaths.analytics);
      } catch (_) {}
    }
  }
}
