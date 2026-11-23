import 'dart:async';

import 'package:flutter/material.dart' hide Simulation;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:economic_lab/app/router.dart';
import 'package:economic_lab/app/theme/app_theme.dart';
import 'package:economic_lab/core/storage/save_storage.dart';
import 'package:economic_lab/engine/events/catalog/events_catalog.dart';
import 'package:economic_lab/engine/model/game_event.dart';
import 'package:economic_lab/engine/simulation.dart';
import 'package:economic_lab/features/events/models/event_forecast.dart';
import 'package:economic_lab/features/events/view/decision_result_page.dart';
import 'package:economic_lab/features/events/view/economic_event_page.dart';
import 'package:economic_lab/features/events/widgets/event_choice_card.dart';
import 'package:economic_lab/features/simulation/bloc/simulation_bloc.dart';

class _SlowSaveStorage extends SaveStorage {
  _SlowSaveStorage() : super(useInMemoryOnly: true);

  @override
  Future<void> saveGame(String slot, SimulationSave save) async {
    await Future<void>.delayed(const Duration(milliseconds: 120));
    await super.saveGame(slot, save);
  }
}

GameEvent _buildE01Event(Simulation sim) {
  final e01 = EventsCatalog.e01FlourPrice;
  return GameEvent(
    id: e01.id,
    title: e01.title,
    description: e01.buildDescription(sim.enterprise),
    category: e01.category.name,
    lessonId: e01.lessonId,
    severity: e01.severity.name,
    defaultChoiceId: e01.defaultChoiceId,
    choices: e01.choices
        .map(
          (c) => GameEventChoice(
            id: c.id,
            text: c.title,
            description: c.description,
            costHint: c.costHint,
            risk: c.risk.description,
            explanation: c.explanation,
          ),
        )
        .toList(),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Event flow & post-decision navigation regressions', () {
    testWidgets(
      'Slow autosave + concurrent ticks opens only ONE EconomicEventPage',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final tickerController = StreamController<Duration>.broadcast();
        addTearDown(tickerController.close);

        final sim = Simulation.fromPreset(seed: 42, registerEvents: true);
        final bloc = SimulationBloc(
          initialSimulation: sim,
          saveStorage: _SlowSaveStorage(),
          tickerStream: tickerController.stream,
        );
        addTearDown(bloc.close);

        final router = createAppRouter(
          initialLocation: AppRoutePaths.simulator,
        );
        addTearDown(router.dispose);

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

        sim.pendingEvent = _buildE01Event(sim);

        bloc.add(const PauseToggled());
        await tester.pump();

        // Fire 3 concurrent ticks spaced 40ms apart while 120ms autosave runs
        tickerController.add(const Duration(seconds: 10));
        await tester.pump(const Duration(milliseconds: 40));
        tickerController.add(const Duration(seconds: 10));
        await tester.pump(const Duration(milliseconds: 40));
        tickerController.add(const Duration(seconds: 10));
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pumpAndSettle();

        expect(
          find.byType(EconomicEventPage, skipOffstage: false),
          findsOneWidget,
        );
        expect(bloc.state.status, equals(SimulationStatus.awaitingDecision));
      },
    );

    testWidgets(
      'Disabled choice cannot be selected while enabled choice switches cleanly',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final sim = Simulation.fromPreset(seed: 42, registerEvents: true);
        final bloc = SimulationBloc(
          initialSimulation: sim,
          saveStorage: SaveStorage(useInMemoryOnly: true),
          tickerStream: const Stream.empty(),
        );
        addTearDown(bloc.close);

        const event = GameEvent(
          id: 'E12_refinancing_rate',
          title: 'Повышение ставки рефинансирования',
          description: 'Ставки по новым кредитам выросли.',
          category: 'finance',
          lessonId: 'L09',
          severity: 'info',
          defaultChoiceId: 'A',
          choices: [
            GameEventChoice(
              id: 'A',
              text: 'Ничего не делать',
              description: 'Продолжать обслуживать текущий кредит',
              isEnabled: true,
            ),
            GameEventChoice(
              id: 'B',
              text: 'Досрочно погасить 5 000 Br кредита',
              description: 'Требуется свободный остаток > 10 000 Br',
              isEnabled: false,
            ),
          ],
        );

        await tester.pumpWidget(
          BlocProvider<SimulationBloc>.value(
            value: bloc,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const EconomicEventPage(event: event),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text('Недоступно при текущем остатке средств'),
          findsOneWidget,
        );

        // Tap disabled choice B -> selection stays on A
        await tester.tap(find.text('Досрочно погасить 5 000 Br кредита'));
        await tester.pumpAndSettle();

        final cardA = tester.widget<EventChoiceCard>(
          find.ancestor(
            of: find.text('Ничего не делать'),
            matching: find.byType(EventChoiceCard),
          ),
        );
        final cardB = tester.widget<EventChoiceCard>(
          find.ancestor(
            of: find.text('Досрочно погасить 5 000 Br кредита'),
            matching: find.byType(EventChoiceCard),
          ),
        );
        expect(cardA.isSelected, isTrue);
        expect(cardB.isSelected, isFalse);
      },
    );

    testWidgets(
      'DecisionResultPage stays paused while reading and navigates directly to ManagementPage',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final tickerController = StreamController<Duration>.broadcast();
        addTearDown(tickerController.close);

        final sim = Simulation.fromPreset(seed: 42, registerEvents: true);
        final bloc = SimulationBloc(
          initialSimulation: sim,
          saveStorage: SaveStorage(useInMemoryOnly: true),
          tickerStream: tickerController.stream,
        );
        addTearDown(bloc.close);

        final router = createAppRouter(
          initialLocation: AppRoutePaths.simulator,
        );
        addTearDown(router.dispose);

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

        sim.pendingEvent = _buildE01Event(sim);
        bloc.add(const PauseToggled());
        await tester.pump();
        tickerController.add(const Duration(seconds: 10));
        await tester.pumpAndSettle();

        expect(find.text('Экономическое событие'), findsOneWidget);

        // Select choice B
        await tester.ensureVisible(
          find.text('Поднять цены на 8% на все продукты'),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Поднять цены на 8% на все продукты'));
        await tester.pumpAndSettle();

        // Confirm decision
        await tester.tap(find.text('Принять решение'));
        await tester.pumpAndSettle();

        expect(find.byType(DecisionResultPage), findsOneWidget);
        expect(sim.pendingEvent, isNull);
        expect(bloc.state.status, equals(SimulationStatus.paused));

        // Ticks while reading DecisionResultPage must NOT advance the day
        final dayAtResult = sim.dayIndex;
        tickerController.add(const Duration(seconds: 30));
        await tester.pump();
        expect(sim.dayIndex, equals(dayAtResult));

        // Tap «Управление предприятием» from DecisionResultPage
        final mgmtBtn = find.byKey(
          const Key('decision_result_management_button'),
        );
        await tester.ensureVisible(mgmtBtn);
        await tester.pumpAndSettle();
        await tester.tap(mgmtBtn);
        await tester.pumpAndSettle();

        expect(find.byType(DecisionResultPage), findsNothing);
        expect(find.text('Управление предприятием'), findsOneWidget);
        expect(find.text('Применить со следующего дня'), findsOneWidget);
      },
    );

    testWidgets(
      'DecisionResultPage «Продолжить симуляцию ×8» returns to SimulationPage and allows opening ManagementPage',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final tickerController = StreamController<Duration>.broadcast();
        addTearDown(tickerController.close);

        final sim = Simulation.fromPreset(seed: 42, registerEvents: true);
        final bloc = SimulationBloc(
          initialSimulation: sim,
          saveStorage: SaveStorage(useInMemoryOnly: true),
          tickerStream: tickerController.stream,
        );
        addTearDown(bloc.close);

        final router = createAppRouter(
          initialLocation: AppRoutePaths.simulator,
        );
        addTearDown(router.dispose);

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

        sim.pendingEvent = _buildE01Event(sim);
        bloc.add(const PauseToggled());
        await tester.pump();
        tickerController.add(const Duration(seconds: 10));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Принять решение'));
        await tester.pumpAndSettle();

        expect(find.text('Результат решения'), findsOneWidget);

        await tester.ensureVisible(find.text('Продолжить симуляцию ×8'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Продолжить симуляцию ×8'));
        await tester.pumpAndSettle();

        expect(find.text('Панель предприятия'), findsOneWidget);
        expect(bloc.state.status, equals(SimulationStatus.running));
        expect(bloc.state.speed, equals(8));

        // Open ManagementPage from SimulationPage
        await tester.tap(find.text('Управление предприятием'));
        await tester.pumpAndSettle();

        expect(find.text('Управление предприятием'), findsOneWidget);
        expect(find.text('Применить со следующего дня'), findsOneWidget);
      },
    );

    test(
      'EventForecastHelper.computeComparison reuses precomputed forecasts accurately',
      () {
        final sim = Simulation.fromPreset(seed: 42, registerEvents: true);
        final event = _buildE01Event(sim);
        final forecasts = EventForecastHelper.forecastAllChoices(
          simulation: sim,
          event: event,
          days: 30,
        );
        final before = EventForecastHelper.forecastBeforeEvent(
          simulation: sim,
          days: 30,
        );

        final fresh = EventForecastHelper.computeComparison(
          simulation: sim,
          event: event,
          selectedChoiceId: 'B',
          days: 30,
        );
        final reused = EventForecastHelper.computeComparison(
          simulation: sim,
          event: event,
          selectedChoiceId: 'B',
          days: 30,
          precomputedForecasts: forecasts,
          precomputedBeforeEvent: before,
        );

        expect(
          reused.withDecision.netProfit,
          equals(fresh.withDecision.netProfit),
        );
        expect(
          reused.withoutDecision.netProfit,
          equals(fresh.withoutDecision.netProfit),
        );
        expect(
          reused.beforeEvent.netProfit,
          equals(fresh.beforeEvent.netProfit),
        );
      },
    );
  });
}
