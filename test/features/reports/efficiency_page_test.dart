import 'package:economic_lab/app/theme/app_theme.dart';
import 'package:economic_lab/engine/accounting/statements.dart';
import 'package:economic_lab/engine/calendar.dart';
import 'package:economic_lab/engine/formulas/costs.dart';
import 'package:economic_lab/engine/settings/sim_settings.dart';
import 'package:economic_lab/engine/simulation.dart';
import 'package:economic_lab/features/reports/view/analytics_page.dart';
import 'package:economic_lab/features/reports/view/efficiency_page.dart';
import 'package:economic_lab/features/reports/widgets/balance_report_tab.dart';
import 'package:economic_lab/features/reports/widgets/dupont_card.dart';
import 'package:economic_lab/features/reports/widgets/pnl_report_tab.dart';
import 'package:economic_lab/features/reports/widgets/product_efficiency_card.dart';
import 'package:economic_lab/features/simulation/bloc/simulation_bloc.dart';
import 'package:flutter/material.dart' hide Simulation;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('E03: EfficiencyPage & Report Enhancements', () {
    Simulation buildSim(int days) {
      final defaults = SimSettings.defaults();
      final sim = Simulation.fromPreset(
        settings: defaults.copyWith(
          simulation: defaults.simulation.copyWith(
            demandNoise: 0.0,
            purchaseInflationYearly: 0.0,
          ),
        ),
        seed: 42,
        registerEvents: false,
      );
      if (days > 0) {
        sim.runDays(days);
      }
      return sim;
    }

    testWidgets(
      'AnalyticsPage shows Efficiency tile and operating ROS subtitle',
      (tester) async {
        final sim = buildSim(35);
        final bloc = SimulationBloc(
          initialSimulation: sim,
          tickerStream: const Stream<Duration>.empty(),
        );
        addTearDown(bloc.close);

        final e = sim.enterprise;
        final pnl = generateIncomeStatement(
          e.ledger,
          from: SimDate(e.currentDate.year, e.currentDate.month, 1),
          to: e.currentDate,
        );
        final expectedRos = returnOnSales(
          operatingProfit: pnl.operatingProfit,
          revenue: pnl.revenueNet,
        );
        final expectedRosStr =
            '${expectedRos.valueOrThrow.toStringAsFixed(1).replaceAll('.', ',')}%';

        tester.view.physicalSize = const Size(1080, 2340);
        tester.view.devicePixelRatio = 3.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          BlocProvider<SimulationBloc>.value(
            value: bloc,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const AnalyticsPage(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Экономическая эффективность'), findsOneWidget);
        expect(find.text('По прибыли от реализации'), findsOneWidget);
        expect(find.text(expectedRosStr), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'EfficiencyPage renders without overflow on 1080x2340@3x, switches all 6 tabs and periods',
      (tester) async {
        final sim = buildSim(65);
        final bloc = SimulationBloc(
          initialSimulation: sim,
          tickerStream: const Stream<Duration>.empty(),
        );
        addTearDown(bloc.close);

        tester.view.physicalSize = const Size(1080, 2340);
        tester.view.devicePixelRatio = 3.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          BlocProvider<SimulationBloc>.value(
            value: bloc,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const EfficiencyPage(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Tab 0: Рентабельность + DupontCard
        expect(find.text('Экономическая эффективность'), findsOneWidget);
        expect(find.byType(DupontCard), findsOneWidget);
        expect(
          find.text('Модель Дюпона (факторное разложение ROE)'),
          findsOneWidget,
        );
        expect(find.text('Показатели рентабельности'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Switch period backward to closed February & January, check PeriodSelector
        await tester.tap(find.byTooltip('Предыдущий период'));
        await tester.pumpAndSettle();
        expect(find.text('Февраль 2026 · Закрыт'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Switch through remaining 5 tabs (scroll horizontally inside ChipTabs on narrow 360px viewport)
        Future<void> selectTab(String label) async {
          final finder = find.text(label);
          await tester.ensureVisible(finder);
          await tester.pumpAndSettle();
          await tester.tap(finder);
          await tester.pumpAndSettle();
        }

        await selectTab('Отдача ресурсов');
        expect(find.text('Основные средства и амортизация'), findsOneWidget);
        expect(find.text('Фондоотдача (Фо · год. экв.)'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await selectTab('Оборотные');
        expect(find.text('Оборачиваемость оборотных средств'), findsOneWidget);
        expect(find.text('Финансовый цикл (CCC)'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await selectTab('Труд');
        expect(find.text('Производительность и оплата труда'), findsOneWidget);
        expect(find.text('Коэффициент опережения (Iпт / Iзп)'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await selectTab('Устойчивость РБ');
        expect(find.text('Платёжеспособность по методике РБ'), findsOneWidget);
        expect(find.text('≥ 1,50'), findsOneWidget);
        expect(find.text('≥ 0,20'), findsOneWidget);
        expect(find.text('≤ 0,85'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.textContaining('Ориентиры по методике РБ'),
          250,
          scrollable: find.descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.textContaining('Ориентиры по методике РБ для пищевой'),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);

        await selectTab('Продукты');
        expect(find.byType(ProductEfficiencyCard), findsOneWidget);
        expect(find.text('Эффективность по видам продукции'), findsOneWidget);
        expect(find.text('Батон нарезной 400 г'), findsOneWidget);
        expect(find.text('Булочка с маком 100 г'), findsOneWidget);
        expect(find.text('Круассан 70 г'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'EfficiencyPage on Day 0 (zero sales) renders safely without NaN or exceptions',
      (tester) async {
        final sim = buildSim(0);
        final bloc = SimulationBloc(
          initialSimulation: sim,
          tickerStream: const Stream<Duration>.empty(),
        );
        addTearDown(bloc.close);

        tester.view.physicalSize = const Size(1080, 2340);
        tester.view.devicePixelRatio = 3.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          BlocProvider<SimulationBloc>.value(
            value: bloc,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const EfficiencyPage(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('ROE = —'), findsOneWidget);
        expect(find.text('—'), findsWidgets);
        expect(find.textContaining('NaN'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'PnlReportTab shows Rprod & Z1r; BalanceReportTab shows quick/abs liquidity, K2 and D/E',
      (tester) async {
        final sim = buildSim(31);
        final e = sim.enterprise;
        final mr = e.monthlyReports.first;

        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: PnlReportTab(
                statement: mr.incomeStatement,
                marginStatement: mr.marginalStatement,
                periodName: 'Январь 2026',
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Коэффициенты отчёта (ОПиУ)'), findsOneWidget);
        expect(find.text('Рентабельность продаж (ROS, опер.)'), findsOneWidget);
        expect(find.text('Рентабельность продукции (Rпрод)'), findsOneWidget);
        expect(find.text('Затраты на 1 рубль выручки (З₁р)'), findsOneWidget);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: BalanceReportTab(
                statement: mr.balanceSheet,
                asOfLabel: '31 января 2026',
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text('Дополнительные показатели устойчивости'),
          findsOneWidget,
        );
        expect(find.text('Быстрая ликвидность'), findsOneWidget);
        expect(find.text('Абсолютная ликвидность'), findsOneWidget);
        expect(find.text('Обеспеченность СОС (К2 РБ)'), findsOneWidget);
        expect(find.text('Долговая нагрузка (D/E)'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
