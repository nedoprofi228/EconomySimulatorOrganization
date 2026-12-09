import 'package:economic_lab/app/app.dart';
import 'package:economic_lab/app/router.dart';
import 'package:economic_lab/core/storage/save_storage.dart';
import 'package:economic_lab/engine/cases/cases_catalog.dart';
import 'package:economic_lab/engine/settings/realism_settings.dart';
import 'package:economic_lab/engine/settings/sim_settings.dart';
import 'package:economic_lab/engine/simulation.dart';
import 'package:economic_lab/features/book/cubit/book_progress_cubit.dart';
import 'package:economic_lab/features/simulation/bloc/simulation_bloc.dart';
import 'package:flutter/material.dart' hide Simulation;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  group('D07: Desktop Dashboard View, Pipeline, 30d Chart & Inspector', () {
    void setViewport(WidgetTester tester, Size size) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
    }

    Simulation buildAdvancedSim({bool withCase = true, int days = 15}) {
      final sim = withCase
          ? createSimulationForCase(
              CasesCatalog.case01Start,
              difficulty: SimDifficulty.realistic,
              seed: 42,
            )
          : Simulation.fromPreset(seed: 42, settings: SimSettings.realistic());
      for (var d = 0; d < days; d++) {
        sim.step();
        if (sim.pendingEvent != null) {
          final ev = sim.pendingEvent!;
          sim.eventsSystem.selectChoice(
            enterprise: sim.enterprise,
            eventId: ev.id,
            choiceId: ev.defaultChoiceId ?? ev.choices.first.id,
            seed: sim.seed,
            dayIndex: sim.dayIndex,
          );
        }
      }
      return sim;
    }

    Future<({SimulationBloc bloc, GoRouter router})> pumpDashboard(
      WidgetTester tester, {
      required Simulation simulation,
      Size size = const Size(1440, 900),
    }) async {
      setViewport(tester, size);
      final storage = SaveStorage(useInMemoryOnly: true);
      final bloc = SimulationBloc(
        saveStorage: storage,
        tickerStream: const Stream.empty(),
        initialSimulation: simulation,
      );
      final bookCubit = BookProgressCubit(saveStorage: storage);
      addTearDown(bloc.close);
      addTearDown(bookCubit.close);

      final router = createAppRouter(initialLocation: AppRoutePaths.simulator);
      await tester.pumpWidget(
        EconomicLabApp(
          router: router,
          simulationBloc: bloc,
          bookProgressCubit: bookCubit,
          saveStorage: storage,
        ),
      );
      await tester.pumpAndSettle();
      return (bloc: bloc, router: router);
    }

    testWidgets(
      '1440x900 renders 4 KPIs, 4-stage pipeline, 30d chart and case inspector',
      (tester) async {
        final sim = buildAdvancedSim(withCase: true, days: 15);
        await pumpDashboard(tester, simulation: sim);

        expect(find.byKey(const Key('desktop_dashboard_view')), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Верхний ряд KPI
        expect(find.text('Свободные деньги'), findsOneWidget);
        expect(find.text('Выручка без НДС'), findsWidgets);
        expect(find.text('Ожидаемая прибыль'), findsOneWidget);
        expect(find.text('Запас прочности'), findsOneWidget);

        // Клик по карточке «Свободные деньги» открывает разбивку резерва
        await tester.tap(find.byKey(const Key('desktop_kpi_free_cash')));
        await tester.pumpAndSettle();
        expect(find.text('Разбивка денег и резерва'), findsOneWidget);
        await tester.tap(find.byIcon(Icons.close));
        await tester.pumpAndSettle();

        // Интерактивный конвейер пекарни
        expect(
          find.byKey(const Key('desktop_bakery_pipeline_card')),
          findsOneWidget,
        );
        expect(find.text('Конвейер пекарни · Сегодня'), findsOneWidget);
        expect(find.byKey(const Key('pipeline_stage_supply')), findsOneWidget);
        expect(
          find.byKey(const Key('pipeline_stage_capacity')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('pipeline_stage_production')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('pipeline_stage_sales')), findsOneWidget);

        // 30-дневный график ДДС
        expect(
          find.byKey(const Key('desktop_cashflow_chart_card')),
          findsOneWidget,
        );
        expect(find.text('Денежный поток и прогноз (30 дней)'), findsOneWidget);
        expect(find.textContaining('Прогноз · Оценка модели'), findsWidgets);

        // Правая колонка инспектора в режиме кейса
        expect(
          find.byKey(const Key('inspector_case_goals_card')),
          findsOneWidget,
        );
        expect(find.text('Цели учебного кейса'), findsOneWidget);
        expect(
          find.byKey(const Key('inspector_upcoming_payments_card')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('inspector_business_pulse_card')),
          findsOneWidget,
        );

        // Клик по этапу «Сырьё» переводит в Управление -> Закупки
        await tester.tap(find.byKey(const Key('pipeline_stage_supply')));
        await tester.pumpAndSettle();
        expect(find.text('Управление предприятием'), findsWidgets);
        expect(find.text('Материалы'), findsOneWidget);
      },
    );

    testWidgets(
      'Sandbox mode renders Health & Reputation card instead of case goals',
      (tester) async {
        final sim = buildAdvancedSim(withCase: false, days: 5);
        await pumpDashboard(tester, simulation: sim);

        expect(
          find.byKey(const Key('inspector_case_goals_card')),
          findsNothing,
        );
        expect(
          find.byKey(const Key('inspector_health_reputation_card')),
          findsOneWidget,
        );
        expect(find.text('Здоровье и репутация'), findsOneWidget);
        expect(find.text('Репутация пекарни'), findsOneWidget);
        expect(find.text('Санитарное состояние'), findsOneWidget);
        expect(find.text('Усталость пекарей'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('980x800 compact desktop layout renders without overflow', (
      tester,
    ) async {
      final sim = buildAdvancedSim(withCase: true, days: 10);
      await pumpDashboard(tester, simulation: sim, size: const Size(980, 800));

      expect(find.byKey(const Key('desktop_dashboard_view')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      '800x600 preserves mobile SimulationPage instead of desktop dashboard',
      (tester) async {
        final sim = buildAdvancedSim(withCase: true, days: 5);
        await pumpDashboard(
          tester,
          simulation: sim,
          size: const Size(800, 600),
        );

        expect(find.byKey(const Key('desktop_dashboard_view')), findsNothing);
        expect(find.text('Панель предприятия'), findsOneWidget);
      },
    );
  });
}
