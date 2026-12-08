import 'package:economic_lab/app/theme/app_theme.dart';
import 'package:economic_lab/core/storage/save_storage.dart';
import 'package:economic_lab/engine/calendar.dart';
import 'package:economic_lab/engine/decisions/decision.dart';
import 'package:economic_lab/engine/forecast.dart';
import 'package:economic_lab/engine/model/game_event.dart';
import 'package:economic_lab/engine/money.dart';
import 'package:economic_lab/engine/presets/bakery_preset.dart';
import 'package:economic_lab/engine/reports/month_summary.dart';
import 'package:economic_lab/engine/simulation.dart';
import 'package:economic_lab/features/events/models/event_forecast.dart';
import 'package:economic_lab/features/events/view/decision_result_page.dart';
import 'package:economic_lab/features/management/widgets/decision_preview_card.dart';
import 'package:economic_lab/features/simulation/bloc/simulation_bloc.dart';
import 'package:economic_lab/features/simulation/widgets/overview_tab.dart';
import 'package:economic_lab/features/simulation/widgets/time_control_card.dart';
import 'package:flutter/material.dart' hide Simulation;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Stage 4 (Fix4): Explanations, Month Summary & Quick Speed Controls', () {
    test(
      'buildLastMonthSummary generates headline, profit-vs-cash note, factor note, and delta vs previous month',
      () {
        final sim = Simulation.fromPreset(seed: 42, registerEvents: false);
        expect(buildLastMonthSummary(sim.enterprise.monthlyReports), isNull);

        // Закрываем январь (31 день)
        sim.runDays(31);
        final janSummary = buildLastMonthSummary(sim.enterprise.monthlyReports);
        expect(janSummary, isNotNull);
        expect(janSummary!.month.month, equals(1));
        expect(janSummary.profitDeltaVsPrev, isNull);
        expect(janSummary.headline, isNotEmpty);
        expect(janSummary.mainFactorNote, isNotEmpty);
        expect(janSummary.profitVsCashNote, isNotEmpty);
        expect(janSummary.recommendation, isNotEmpty);

        // Закрываем февраль (+28 дней)
        sim.runDays(28);
        final febSummary = buildLastMonthSummary(sim.enterprise.monthlyReports);
        expect(febSummary, isNotNull);
        expect(febSummary!.month.month, equals(2));
        expect(febSummary.profitDeltaVsPrev, isNotNull);
      },
    );

    testWidgets(
      'OverviewTab shows MTD unaccrued fixed cost note mid-month and MonthSummaryCard after month close',
      (tester) async {
        final sim = Simulation.fromPreset(seed: 42, registerEvents: false);
        sim.runDays(14); // 15 января

        final midMonthView = SimView.fromSimulation(sim);
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: SingleChildScrollView(
                child: OverviewTab(view: midMonthView),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('overview_mtd_accrual_note')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('month_summary_card')), findsNothing);

        // Закрываем январь и проверяем появление карточки «Итоги месяца»
        sim.runDays(18); // 2 февраля
        final afterCloseView = SimView.fromSimulation(sim);
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: SingleChildScrollView(
                child: OverviewTab(view: afterCloseView),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('month_summary_card')), findsOneWidget);
        expect(find.textContaining('Итоги месяца'), findsOneWidget);
        expect(find.textContaining('Почему так вышло:'), findsOneWidget);
      },
    );

    testWidgets(
      'DecisionResultPage explains drivers and liquidity risk in plain Russian',
      (tester) async {
        final bloc = SimulationBloc(
          saveStorage: SaveStorage(useInMemoryOnly: true),
          tickerStream: const Stream.empty(),
          initialSimulation: Simulation.fromPreset(
            seed: 42,
            registerEvents: false,
          ),
        );
        addTearDown(bloc.close);

        const base = EventChoiceForecast(
          choiceId: 'B',
          revenueNet: Money(3500000),
          rawMaterialsCost: Money(1000000),
          otherExpenses: Money(2300000),
          incomeTax: Money(40000),
          netProfit: Money(160000),
          endCash: Money(2500000),
          bankruptcyOccurred: false,
        );
        const risky = EventChoiceForecast(
          choiceId: 'C',
          revenueNet: Money(3200000),
          rawMaterialsCost: Money(950000),
          otherExpenses: Money(5100000),
          otherIncome: Money(250000),
          incomeTax: Money.zero,
          netProfit: Money(-2600000),
          endCash: Money(-150000),
          bankruptcyOccurred: false,
        );
        const comparison = EventComparisonResult(
          event: GameEvent(
            id: 'E04_oven_breakdown',
            title: 'Поломка печи',
            description: 'Печь остановилась',
            defaultChoiceId: 'B',
            choices: [
              GameEventChoice(
                id: 'C',
                text: 'Купить новую печь',
                description: 'Новая печь за 32 000 Br',
                explanation: 'Новая печь экономичнее по энергии.',
              ),
            ],
          ),
          selectedChoiceId: 'C',
          beforeEvent: base,
          withoutDecision: base,
          withDecision: risky,
        );

        await tester.pumpWidget(
          BlocProvider<SimulationBloc>.value(
            value: bloc,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const DecisionResultPage(result: comparison),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Выводы и последствия'), findsOneWidget);
        expect(find.textContaining('кассового разрыва'), findsOneWidget);
        expect(
          find.textContaining('прочие расходы (ремонт/услуги/ФОТ)'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'DecisionPreviewCard shows textual takeaway insight for proposed decisions',
      (tester) async {
        final sim = Simulation.fromPreset(seed: 42, registerEvents: false);
        final comparison = compareForecast(
          simulation: sim,
          days: 30,
          proposedDecisions: [
            const SetPrice(
              date: SimDate(2026, 1, 1),
              productId: 'baton',
              price: Money(260),
            ),
          ],
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: SingleChildScrollView(
                child: DecisionPreviewCard(
                  comparison: comparison,
                  isPricesTab: true,
                  preset: BakeryPreset.defaultPreset(),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('decision_preview_insight')),
          findsOneWidget,
        );
        expect(find.textContaining('Вывод:'), findsOneWidget);
      },
    );

    testWidgets(
      'TimeControlCard quick speed chips change speed in one tap without showing hidden skip buttons',
      (tester) async {
        final bloc = SimulationBloc(
          saveStorage: SaveStorage(useInMemoryOnly: true),
          tickerStream: const Stream.empty(),
          initialSimulation: Simulation.fromPreset(
            seed: 42,
            registerEvents: false,
          ),
        );
        addTearDown(bloc.close);

        await tester.pumpWidget(
          BlocProvider<SimulationBloc>.value(
            value: bloc,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const Scaffold(body: TimeControlCard()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('До события'), findsNothing);
        expect(find.text('До конца месяца'), findsNothing);
        expect(find.byKey(const Key('quick_speed_chip_32')), findsOneWidget);

        await tester.tap(find.byKey(const Key('quick_speed_chip_32')));
        await tester.pumpAndSettle();

        expect(bloc.state.lastSpeed, equals(32));
        expect(find.text('На паузе · ×32'), findsOneWidget);
      },
    );
  });
}
