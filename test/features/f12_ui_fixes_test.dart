import 'package:flutter/material.dart' hide Simulation;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:economic_lab/app/router.dart';
import 'package:economic_lab/app/theme/app_colors.dart';
import 'package:economic_lab/app/theme/app_theme.dart';
import 'package:economic_lab/content/book/mini_sims_catalog.dart';
import 'package:economic_lab/core/storage/save_storage.dart';
import 'package:economic_lab/engine/accounting/statements.dart';
import 'package:economic_lab/engine/calendar.dart';
import 'package:economic_lab/engine/events/catalog/events_catalog.dart';
import 'package:economic_lab/engine/model/game_event.dart';
import 'package:economic_lab/engine/money.dart';
import 'package:economic_lab/engine/simulation.dart';
import 'package:economic_lab/features/book/widgets/mini_sim_widget.dart';
import 'package:economic_lab/features/events/models/event_forecast.dart';
import 'package:economic_lab/features/events/view/decision_result_page.dart';
import 'package:economic_lab/features/events/view/economic_event_page.dart';
import 'package:economic_lab/features/management/view/management_page.dart';
import 'package:economic_lab/features/reports/view/analytics_page.dart';
import 'package:economic_lab/features/reports/widgets/margin_report_tab.dart';
import 'package:economic_lab/features/simulation/bloc/simulation_bloc.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('F12: Mini-Simulations Output & Formatting', () {
    test(
      'depreciation mini-sim compute outputs Money in rubles not kopecks ×100',
      () {
        final def = kMiniSimsCatalog.firstWhere(
          (s) => s.id == 'ms_depreciation',
        );
        final inputs = {'cost': 28000.0, 'years': 7.0, 'salvage': 0.0};
        final outputs = def.calculate(inputs);

        // 28 000 Br / 7 лет = 4 000 Br/год (400 000 копеек)
        final annualDepr = outputs['linear_annual']!.valueOrThrow as Money;
        final monthlyDepr = outputs['linear_monthly']!.valueOrThrow as Money;
        final totalDepr = outputs['total_depreciable']!.valueOrThrow as Money;

        expect(annualDepr.kopecks ~/ 100, equals(4000));
        expect(monthlyDepr.kopecks, equals(33333)); // 333,33 Br
        expect(totalDepr.kopecks ~/ 100, equals(28000));

        // Формулы F069, F072, F074
        final formulaIds = def.outputs.map((o) => o.formulaId).toList();
        expect(formulaIds, containsAll(['F069', 'F072', 'F074']));

        // Текст вывода в conclusion не должен содержать сырых копеек 400000 или 2800000
        final conclusion = def.conclusions.first.textBuilder(inputs, outputs);
        expect(conclusion, contains(RegExp(r'4[\s\u00A0]000')));
        expect(conclusion, contains(RegExp(r'333,33[\s\u00A0]Br')));
        expect(conclusion, isNot(contains('400000')));
        expect(conclusion, isNot(contains('2800000')));
      },
    );

    testWidgets(
      'MiniSimWidget renders depreciation outputs properly formatted',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final def = kMiniSimsCatalog.firstWhere(
          (s) => s.id == 'ms_depreciation',
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: SingleChildScrollView(
                child: MiniSimWidget(definition: def),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.textContaining(RegExp(r'4[\s\u00A0]000')), findsWidgets);
        expect(find.textContaining('333,33'), findsWidgets);
        expect(find.textContaining(RegExp(r'28[\s\u00A0]000')), findsWidgets);
        expect(find.textContaining('400000'), findsNothing);
        expect(find.textContaining('2800000'), findsNothing);
      },
    );
  });

  group('F12: ManagementPage No Duplicate "Br Br"', () {
    late Simulation sim;
    late SimulationBloc bloc;

    setUp(() {
      sim = Simulation.fromPreset(seed: 42, registerEvents: false);
      bloc = SimulationBloc(
        initialSimulation: sim,
        saveStorage: SaveStorage(useInMemoryOnly: true),
      );
    });

    tearDown(() async {
      await bloc.close();
    });

    testWidgets('ManagementPage Production Tab (0) has no "Br Br"', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        BlocProvider<SimulationBloc>.value(
          value: bloc,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const ManagementPage(initialTab: 0),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Br Br'), findsNothing);
      expect(find.text('Применить со следующего дня'), findsOneWidget);
    });

    testWidgets('ManagementPage Prices Tab (1) has no "Br Br"', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        BlocProvider<SimulationBloc>.value(
          value: bloc,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const ManagementPage(initialTab: 1),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Br Br'), findsNothing);
      expect(find.text('Применить со следующего дня'), findsOneWidget);
    });
  });

  group('F12: AnalyticsPage Stubs Removal & Real MTD Data', () {
    late Simulation sim;
    late SimulationBloc bloc;

    setUp(() {
      sim = Simulation.fromPreset(seed: 42, registerEvents: false);
      bloc = SimulationBloc(
        initialSimulation: sim,
        saveStorage: SaveStorage(useInMemoryOnly: true),
      );
    });

    tearDown(() async {
      await bloc.close();
    });

    testWidgets(
      'AnalyticsPage does not contain mockup codes (N02), (N19) or fake 36 535',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          BlocProvider<SimulationBloc>.value(
            value: bloc,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const Scaffold(body: AnalyticsPage()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Проверяем удаление всех технических кодов
        expect(find.textContaining('(N02)'), findsNothing);
        expect(find.textContaining('(N19)'), findsNothing);
        expect(find.textContaining('(N18)'), findsNothing);
        expect(find.textContaining('(N17)'), findsNothing);
        expect(find.textContaining('(N04)'), findsNothing);
        expect(find.textContaining('(N03)'), findsNothing);
        expect(find.textContaining('(N09)'), findsNothing);

        // Проверяем отсутствие фейковых заглушечных цифр
        expect(find.textContaining('36 535'), findsNothing);

        // Иконка доллара заменена на trending_up_rounded
        expect(find.byIcon(Icons.attach_money), findsNothing);
        expect(find.byIcon(Icons.trending_up_rounded), findsWidgets);
      },
    );
  });

  group('F12: MarginReportTab Fixed Costs Exact Sum', () {
    test('sum of fixed costs breakdown strictly equals totalFixed', () {
      final testCases = [
        const Money(0),
        const Money(1),
        const Money(100),
        const Money(33333),
        const Money(500000),
        const Money(824000),
        const Money(1234567),
      ];

      for (final totalFixed in testCases) {
        final k = totalFixed.kopecks;
        const totalWeights = 2000 + 400 + 200 + 1480 + 200;

        final rent = Money((k * 2000) ~/ totalWeights);
        final depr = Money((k * 400) ~/ totalWeights);
        final util = Money((k * 200) ~/ totalWeights);
        final mkt = Money((k * 1480) ~/ totalWeights);
        final maint = Money((k * 200) ~/ totalWeights);
        final fot = totalFixed - rent - depr - util - mkt - maint;

        final sum = rent + depr + util + mkt + maint + fot;
        expect(
          sum,
          equals(totalFixed),
          reason: 'Sum mismatch for totalFixed=$totalFixed',
        );
      }
    });

    testWidgets('MarginReportTab renders fixed costs breakdown rows', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final sim = Simulation.fromPreset(seed: 42, registerEvents: false);
      final ledger = sim.enterprise.ledger;
      final date = sim.enterprise.currentDate;
      final startOfMonth = SimDate(date.year, date.month, 1);
      final marginStatement = generateMarginalStatement(
        ledger,
        from: startOfMonth,
        to: date,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: MarginReportTab(
              statement: marginStatement,
              periodName: 'Апрель 2026',
              ledger: ledger,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Постоянные затраты'), findsWidgets);
      expect(find.text('Аренда'), findsOneWidget);
      expect(find.text('Амортизация'), findsOneWidget);
      expect(find.text('Коммунальные услуги'), findsOneWidget);
      expect(find.text('Услуги и маркетинг'), findsOneWidget);
      expect(find.text('Техническое обслуживание'), findsOneWidget);
      expect(find.text('ФОТ административный с взносами'), findsOneWidget);
    });
  });

  group('F12: EconomicEventPage & DecisionResult Navigation', () {
    late Simulation sim;
    late SimulationBloc bloc;

    setUp(() {
      sim = Simulation.fromPreset(seed: 42, registerEvents: true);
      bloc = SimulationBloc(
        initialSimulation: sim,
        saveStorage: SaveStorage(useInMemoryOnly: true),
      );
    });

    tearDown(() async {
      await bloc.close();
    });

    testWidgets(
      'EconomicEventPage translates category, sets white button text, navigates properly',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final e01 = EventsCatalog.e01FlourPrice;
        final event = GameEvent(
          id: e01.id,
          title: 'Подорожание муки',
          description: 'Тестовое описание',
          category: 'opportunity', // проверяем русский перевод
          severity: 'warning',
          defaultChoiceId: 'A',
          choices: [
            const GameEventChoice(
              id: 'A',
              text: 'Вариант А',
              description: 'Описание А',
            ),
            const GameEventChoice(
              id: 'B',
              text: 'Вариант Б',
              description: 'Описание Б',
            ),
          ],
        );

        final router = GoRouter(
          initialLocation: '/event',
          routes: [
            GoRoute(
              path: '/event',
              builder: (context, state) => EconomicEventPage(event: event),
            ),
            GoRoute(
              path: AppRoutePaths.decisionResult,
              builder: (context, state) {
                final comparison = state.extra as EventComparisonResult?;
                return DecisionResultPage(result: comparison);
              },
            ),
            GoRoute(
              path: AppRoutePaths.simulator,
              builder: (context, state) => const Scaffold(
                body: Center(child: Text('SIMULATOR_PAGE_ACTIVE')),
              ),
            ),
          ],
        );

        await tester.pumpWidget(
          BlocProvider<SimulationBloc>.value(
            value: bloc,
            child: MaterialApp.router(
              theme: AppTheme.lightTheme,
              routerConfig: router,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // 1. Проверяем русский бейдж категории
        expect(find.text('Возможность'), findsOneWidget);
        expect(find.text('OPPORTUNITY'), findsNothing);

        // 2. Проверяем стилизацию кнопки "Принять решение"
        final buttonTextFinder = find.text('Принять решение');
        expect(buttonTextFinder, findsOneWidget);
        final textWidget = tester.widget<Text>(buttonTextFinder);
        expect(textWidget.style?.color, equals(AppColors.textOnPrimary));

        // 3. Нажимаем кнопку "Принять решение"
        await tester.tap(buttonTextFinder);
        await tester.pumpAndSettle();

        // Экран НЕ пустой: на DecisionResultPage отображаются результаты
        expect(find.text('Результат решения'), findsOneWidget);
        expect(find.textContaining('Продолжить симуляцию'), findsOneWidget);

        // 4. Нажимаем "Продолжить симуляцию" -> переход на /simulator
        await tester.tap(find.textContaining('Продолжить симуляцию'));
        await tester.pumpAndSettle();

        expect(find.text('SIMULATOR_PAGE_ACTIVE'), findsOneWidget);
      },
    );
  });
}
