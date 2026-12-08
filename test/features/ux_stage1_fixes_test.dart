import 'package:economic_lab/app/theme/app_theme.dart';
import 'package:economic_lab/content/book/mini_sims_catalog.dart';
import 'package:economic_lab/engine/decisions/decision.dart';
import 'package:economic_lab/engine/forecast.dart';
import 'package:economic_lab/engine/money.dart';
import 'package:economic_lab/engine/simulation.dart';
import 'package:economic_lab/engine/systems/obligations_calendar.dart';
import 'package:economic_lab/features/book/widgets/mini_sim_widget.dart';
import 'package:economic_lab/features/home/widgets/home_profit_chart.dart';
import 'package:economic_lab/features/management/widgets/decision_preview_card.dart';
import 'package:economic_lab/features/simulation/bloc/simulation_state.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart' hide Simulation;
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Stage 1 Fixes: Calculations, Stubs & Charts', () {
    testWidgets(
      'MiniSimWidget formats integer units without dividing by 100 as kopecks',
      (tester) async {
        final beSim = kMiniSimsCatalog.firstWhere(
          (s) => s.id == 'ms_break_even',
        );
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: SingleChildScrollView(
                child: MiniSimWidget(definition: beSim),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('16 103 шт'), findsOneWidget);
        expect(find.textContaining('161,03'), findsNothing);

        final elSim = kMiniSimsCatalog.firstWhere(
          (s) => s.id == 'ms_price_elasticity',
        );
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: SingleChildScrollView(
                child: MiniSimWidget(definition: elSim),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('259 шт/день'), findsOneWidget);
        expect(find.textContaining('2,59'), findsNothing);
      },
    );

    testWidgets(
      'HomeProfitChart scales maxY dynamically above 7.62k and supports negative bars',
      (tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: HomeProfitChart(
                year: 2026,
                monthlyProfits: [
                  MonthlyProfitPoint(label: 'Янв', profitThousands: 0.57),
                  MonthlyProfitPoint(label: 'Фев', profitThousands: -3.66),
                  MonthlyProfitPoint(
                    label: 'Мар',
                    profitThousands: 7.62,
                    isCurrent: true,
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final barChart = tester.widget<BarChart>(find.byType(BarChart));
        expect(barChart.data.maxY, greaterThanOrEqualTo(8.0));
        expect(barChart.data.minY, lessThanOrEqualTo(-4.0));
        expect(find.text('Янв'), findsOneWidget);
        expect(find.text('Фев'), findsOneWidget);
        expect(find.text('Мар'), findsOneWidget);
        expect(find.text('Апр'), findsNothing);
        expect(find.text('За январь–март данных нет'), findsNothing);
      },
    );

    test(
      'SimView uses real headcount, loan, 7-day payments, cash forecast and Russian equipment name',
      () {
        final sim = Simulation.fromPreset(
          seed: 20260101,
          registerEvents: false,
        );
        sim.enterprise.brokenEquipment.add('oven');
        final view = SimView.fromSimulation(sim);

        expect(view.headcount, equals(8));
        expect(view.loanPrincipal, equals(const Money(3000000)));
        expect(view.loanMonthlyAnnuity, equals(const Money(102533)));
        expect(view.cashForecast16Days.length, equals(17));
        expect(view.monthlyProfits.length, equals(1));
        expect(view.monthlyProfits.first.label, equals('Янв'));
        expect(
          view.warnings.any((w) => w.contains('Печь конвекционная')),
          isTrue,
        );
        expect(view.warnings.any((w) => w.contains(': oven')), isFalse);
      },
    );

    test(
      'ObligationsCalendar cash forecast excludes phantom Jan 5 payroll in start month',
      () {
        final sim = Simulation.fromPreset(seed: 42, registerEvents: false);
        final jan5 = sim.currentDate.addDays(4); // 2026-01-05
        final forecastObs = ObligationsCalendar.getScheduledObligationsForDate(
          sim.enterprise,
          jan5,
          forCashForecast: true,
        );
        final hasPayroll = forecastObs.any(
          (o) =>
              o.id.startsWith('payroll_salary_') ||
              o.id.startsWith('payroll_pit_') ||
              o.id.startsWith('payroll_fszn_'),
        );
        expect(hasPayroll, isFalse);

        // Календарь платежей по умолчанию (шаблон месяца) сохраняет совместимость
        final templateObs = ObligationsCalendar.getScheduledObligationsForDate(
          sim.enterprise,
          jan5,
        );
        expect(
          templateObs.any((o) => o.id.startsWith('payroll_salary_')),
          isTrue,
        );
      },
    );

    testWidgets(
      'DecisionPreviewCard uses real ForecastReport.contributionMargin instead of hardcoded 70%',
      (tester) async {
        final sim = Simulation.fromPreset(seed: 42, registerEvents: false);
        // Резко снижаем цену батона ниже себестоимости, чтобы реальная маржа упала
        final comp = compareForecast(
          simulation: sim,
          days: 10,
          proposedDecisions: [
            SetPrice(
              date: sim.currentDate,
              productId: 'baton',
              price: const Money(50),
            ),
          ],
        );

        expect(comp.baseline.contributionMargin, isNotNull);
        expect(comp.withDecisions.contributionMargin, isNotNull);
        final hardcoded70 = Money(
          (comp.withDecisions.totalRevenue.netFromGross(1000).kopecks * 0.70)
              .round(),
        );
        expect(
          comp.withDecisions.contributionMargin,
          isNot(equals(hardcoded70)),
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: SingleChildScrollView(
                child: DecisionPreviewCard(
                  comparison: comp,
                  isPricesTab: true,
                  preset: sim.enterprise.preset,
                  currentPrices: sim.enterprise.retailPrices,
                  draftPrices: const {'baton': Money(50)},
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Маржинальный доход'), findsOneWidget);
      },
    );
  });
}
