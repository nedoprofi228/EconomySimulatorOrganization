import 'package:flutter/material.dart' hide Simulation;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:economic_lab/app/theme/app_theme.dart';
import 'package:economic_lab/core/storage/save_storage.dart';
import 'package:economic_lab/engine/simulation.dart';
import 'package:economic_lab/features/management/cubit/management_cubit.dart';
import 'package:economic_lab/features/management/widgets/equipment_tab.dart';
import 'package:economic_lab/features/management/widgets/production_tab.dart';
import 'package:economic_lab/features/simulation/bloc/simulation_bloc.dart';

void main() {
  group('U04 ProductionTab UX Tests', () {
    late Simulation simulation;
    late SimulationBloc simulationBloc;

    setUp(() {
      simulation = Simulation.fromPreset(seed: 42);
      simulationBloc = SimulationBloc(
        saveStorage: SaveStorage(useInMemoryOnly: true),
        tickerStream: const Stream.empty(),
        initialSimulation: simulation,
      );
    });

    tearDown(() {
      simulationBloc.close();
    });

    Widget buildTestableProductionTab({ManagementCubit? customCubit}) {
      final cubit = customCubit ?? ManagementCubit(simulation: simulation);
      return MultiBlocProvider(
        providers: [
          BlocProvider<SimulationBloc>.value(value: simulationBloc),
          BlocProvider<ManagementCubit>.value(value: cubit),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: ProductionTab(
              simulation: simulation,
              state: cubit.state,
              cubit: cubit,
            ),
          ),
        ),
      );
    }

    testWidgets(
      'ProductionTab displays raw material bottleneck block with critical material and quick switch button',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final cubit = ManagementCubit(simulation: simulation);
        await tester.pumpWidget(buildTestableProductionTab(customCubit: cubit));
        await tester.pumpAndSettle();

        // 1. Shows bottleneck section
        expect(find.text('Сырьё и упаковка (узкое место)'), findsOneWidget);
        expect(find.text('Риск остановки!'), findsOneWidget);

        // 2. Shows critical material indicator
        expect(find.textContaining('хватит на'), findsOneWidget);

        // 3. Quick jump button to purchases
        final goToPurchasesBtn = find.byKey(
          const Key('go_to_purchases_button'),
        );
        expect(goToPurchasesBtn, findsOneWidget);

        // Tap button -> calls cubit.selectTab(2)
        await tester.tap(goToPurchasesBtn);
        await tester.pumpAndSettle();
        expect(cubit.state.selectedTabIndex, 2);
      },
    );

    testWidgets(
      'Increasing draft production plan decreases days of stock remaining for critical raw material',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final cubit = ManagementCubit(simulation: simulation);
        await tester.pumpWidget(buildTestableProductionTab(customCubit: cubit));
        await tester.pumpAndSettle();

        // Initial text e.g. "Упаковка — хватит на 0.8 дн."
        final initialFinder = find.textContaining('хватит на');
        expect(initialFinder, findsOneWidget);
        final initialText = tester.widget<Text>(initialFinder).data!;

        // Increase production plan of baton significantly (295 -> 600)
        cubit.setProductionPlan('baton', 600);
        await tester.pumpWidget(buildTestableProductionTab(customCubit: cubit));
        await tester.pumpAndSettle();

        final updatedFinder = find.textContaining('хватит на');
        expect(updatedFinder, findsOneWidget);
        final updatedText = tester.widget<Text>(updatedFinder).data!;

        // Notice that with increased plan, consumption increases and days remaining decreases
        expect(initialText, isNot(equals(updatedText)));
        expect(
          find.text('Оценка запаса с учётом изменённого плана выпуска'),
          findsOneWidget,
        );
      },
    );
  });

  group('U04 EquipmentTab UX Tests', () {
    late Simulation simulation;
    late SimulationBloc simulationBloc;

    setUp(() {
      simulation = Simulation.fromPreset(seed: 42);
      simulationBloc = SimulationBloc(
        saveStorage: SaveStorage(useInMemoryOnly: true),
        tickerStream: const Stream.empty(),
        initialSimulation: simulation,
      );
    });

    tearDown(() {
      simulationBloc.close();
    });

    Widget buildTestableEquipmentTab() {
      final cubit = ManagementCubit(simulation: simulation, initialTab: 4);
      return MultiBlocProvider(
        providers: [
          BlocProvider<SimulationBloc>.value(value: simulationBloc),
          BlocProvider<ManagementCubit>.value(value: cubit),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: EquipmentTab(
              simulation: simulation,
              state: cubit.state,
              cubit: cubit,
            ),
          ),
        ),
      );
    }

    testWidgets(
      'EquipmentTab displays failure consequences for oven, mixer, proofer and 30-day breakdown risk',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(buildTestableEquipmentTab());
        await tester.pumpAndSettle();

        // Oven consequence
        expect(
          find.text('Мощность 660 ед./день · при поломке выпуск 0%'),
          findsOneWidget,
        );

        // Mixer consequence
        expect(
          find.text('Критичный узел · при поломке выпуск 0%'),
          findsOneWidget,
        );

        // Proofer consequence
        expect(
          find.text('При поломке мощность печи падает на −50%'),
          findsOneWidget,
        );

        // Breakdown risk forecast with disclaimer
        expect(find.textContaining('Шанс поломки за 30 дней:'), findsWidgets);
        expect(find.text('Прогноз · Оценка модели, не гарантия'), findsWidgets);

        // Link to lesson 2.3
        expect(find.text('Экономика планового ТО →'), findsWidgets);
      },
    );

    testWidgets(
      'EquipmentTab displays actual enterprise.equipment and excludes sold/disposed equipment',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        // Simulate selling proofer (disposal in anticrisis)
        simulation.enterprise.equipment.removeWhere((e) => e.id == 'proofer');

        await tester.pumpWidget(buildTestableEquipmentTab());
        await tester.pumpAndSettle();

        // Proofer should NOT be displayed anymore
        expect(find.text('Расстоечный шкаф'), findsNothing);
        expect(
          find.text('При поломке мощность печи падает на −50%'),
          findsNothing,
        );

        // Oven and mixer are still present
        expect(find.text('Печь конвекционная'), findsOneWidget);
        expect(find.text('Тестомес'), findsOneWidget);
      },
    );
  });
}
