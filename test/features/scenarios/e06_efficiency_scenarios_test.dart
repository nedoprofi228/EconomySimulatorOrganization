import 'package:economic_lab/app/theme/app_theme.dart';
import 'package:economic_lab/engine/forecast.dart';
import 'package:economic_lab/engine/money.dart';
import 'package:economic_lab/engine/simulation.dart';
import 'package:economic_lab/features/scenarios/models/scenario_definition.dart';
import 'package:economic_lab/features/scenarios/view/scenario_analysis_page.dart';
import 'package:economic_lab/features/simulation/bloc/simulation_bloc.dart';
import 'package:flutter/material.dart' hide Simulation;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('E06: Efficiency Scenario Modifiers & Educational Presets', () {
    test(
      'All 3 educational ScenarioModifiers work accurately and preserve simulation stateHash',
      () {
        // Прогоним 5 дней, чтобы 30-дневный горизонт прогноза гарантированно охватывал
        // конец месяца (31 января — начисление ФОТ) и 5-е число (аннуитет и расчёты).
        final sim = Simulation.fromPreset(seed: 42, registerEvents: false);
        sim.runDays(5);
        final hashBefore = sim.stateHash();

        final baseline = runForecast(simulation: sim, days: 30);
        expect(sim.stateHash(), equals(hashBefore));
        expect(baseline.operatingRosPct, isNotNull);
        expect(baseline.productProfitabilityPct, isNotNull);
        expect(baseline.roaAnnualizedPct, isNotNull);
        expect(baseline.roeAnnualizedPct, isNotNull);
        expect(baseline.capitalProductivityAnnual, isNotNull);
        expect(baseline.wageProductivityTotal, isNotNull);

        // Кейс 1: Зарплаты +15% без роста выработки
        final payrollReport = runForecast(
          simulation: sim,
          days: 30,
          modifiers: ScenarioDefinition.eduPayrollPlus15.modifiers,
        );
        expect(sim.stateHash(), equals(hashBefore));
        expect(payrollReport.totalNetProfit < baseline.totalNetProfit, isTrue);
        expect(
          payrollReport.productProfitabilityPct!,
          lessThan(baseline.productProfitabilityPct!),
        );
        expect(
          payrollReport.wageProductivityTotal!,
          lessThan(baseline.wageProductivityTotal!),
        );

        // Кейс 2: Отсрочка поставщиков ×0,5
        final deferralReport = runForecast(
          simulation: sim,
          days: 30,
          modifiers: ScenarioDefinition.eduSupplierDeferralHalf.modifiers,
        );
        expect(sim.stateHash(), equals(hashBefore));
        expect(
          deferralReport.minCash <= baseline.minCash &&
              deferralReport.endCash <= baseline.endCash &&
              (deferralReport.minCash < baseline.minCash ||
                  deferralReport.endCash < baseline.endCash ||
                  deferralReport.dailyTrajectory.any(
                    (p) =>
                        p.cash <
                        baseline.dailyTrajectory
                            .firstWhere((b) => b.date == p.date)
                            .cash,
                  )),
          isTrue,
          reason:
              'Сокращение отсрочки должно ухудшить денежную позицию в течение горизонта: '
              'minCash ${deferralReport.minCash} vs ${baseline.minCash}, '
              'endCash ${deferralReport.endCash} vs ${baseline.endCash}',
        );

        // Кейс 3: Кредит 28 000 Br на 2-ю печь без роста спроса
        final ovenReport = runForecast(
          simulation: sim,
          days: 30,
          modifiers: ScenarioDefinition.eduExtraOvenLoan.modifiers,
        );
        expect(sim.stateHash(), equals(hashBefore));
        expect(
          ovenReport.capitalProductivityAnnual!,
          lessThan(baseline.capitalProductivityAnnual!),
        );
        expect(
          ovenReport.roaAnnualizedPct!,
          lessThan(baseline.roaAnnualizedPct!),
        );
        // Дополнительные 28 000 Br в ОС (~+43% к 65 000) не оставили пустым отчёт
        expect(ovenReport.capitalProductivityAnnual!, greaterThan(0.0));
      },
    );

    test(
      'ForecastReport JSON round-trip preserves old and new optional fields',
      () {
        final sim = Simulation.fromPreset(seed: 42, registerEvents: false);
        sim.runDays(5);
        final report = runForecast(
          simulation: sim,
          days: 30,
          modifiers: ScenarioModifiers(
            extraEquipmentLoanAmount: Money.fromByn(28000),
          ),
        );
        final json = report.toJson();
        final restored = ForecastReport.fromJson(json);
        expect(restored.operatingRosPct, equals(report.operatingRosPct));
        expect(
          restored.productProfitabilityPct,
          equals(report.productProfitabilityPct),
        );
        expect(
          restored.capitalProductivityAnnual,
          equals(report.capitalProductivityAnnual),
        );
        expect(
          restored.wageProductivityTotal,
          equals(report.wageProductivityTotal),
        );

        // Старый формат без новых полей загружается без исключений
        final minimalJson = Map<String, dynamic>.from(json)
          ..remove('operatingRosPct')
          ..remove('productProfitabilityPct')
          ..remove('roaAnnualizedPct')
          ..remove('roeAnnualizedPct')
          ..remove('capitalProductivityAnnual')
          ..remove('wageProductivityTotal');
        final fromOld = ForecastReport.fromJson(minimalJson);
        expect(fromOld.operatingRosPct, isNull);
        expect(fromOld.totalNetProfit, equals(report.totalNetProfit));
      },
    );

    testWidgets(
      'CustomScenarioSheet displays 3 educational presets and applying recalculates scenario',
      (tester) async {
        final sim = Simulation.fromPreset(seed: 42, registerEvents: false);
        sim.runDays(5);
        final bloc = SimulationBloc(
          initialSimulation: sim,
          tickerStream: const Stream.empty(),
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
              home: const ScenarioAnalysisPage(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Прокручиваем вниз к ScenarioInsightCard (на мобильном экране 360x780 карточка ниже таблицы)
        final mainScrollable = find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first;
        await tester.scrollUntilVisible(
          find.text('Прогноз · Оценка модели, не гарантия'),
          250,
          scrollable: mainScrollable,
        );
        await tester.pumpAndSettle();

        // ScenarioInsightCard отображает метрики эффективности и дисклеймер
        expect(
          find.text('Прогноз · Оценка модели, не гарантия'),
          findsOneWidget,
        );
        expect(find.textContaining('Rпрод:'), findsOneWidget);
        expect(find.textContaining('Фондоотдача:'), findsOneWidget);

        // Открываем «Настроить свой сценарий»
        await tester.scrollUntilVisible(
          find.text('Настроить свой сценарий'),
          250,
          scrollable: mainScrollable,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Настроить свой сценарий'));
        await tester.pumpAndSettle();

        expect(
          find.text('Учебные кейсы экономики организации'),
          findsOneWidget,
        );
        expect(find.text('Зарплаты +15% без роста выработки'), findsOneWidget);
        expect(find.text('Отсрочка поставщиков ×0,5'), findsOneWidget);
        expect(find.text('Кредит 28 000 Br на 2-ю печь'), findsOneWidget);

        // Тапаем по кейсу «Зарплаты +15% без роста выработки» -> применяется сразу
        await tester.tap(find.text('Зарплаты +15% без роста выработки'));
        await tester.pumpAndSettle();

        // Модалка закрыта, выбрана вкладка «Свой», отображаются «Свой сценарий» и тег «ФОТ +15%»
        expect(find.text('Настройка своего сценария'), findsNothing);
        expect(find.text('Свой сценарий'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('ФОТ +15%'),
          -250,
          scrollable: mainScrollable,
        );
        await tester.pumpAndSettle();
        expect(find.text('ФОТ +15%'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
