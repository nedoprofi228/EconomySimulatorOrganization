import 'package:flutter/material.dart' hide Simulation;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:economic_lab/app/theme/app_theme.dart';
import 'package:economic_lab/core/format/money_format.dart';
import 'package:economic_lab/core/storage/save_storage.dart';
import 'package:economic_lab/engine/decisions/decision.dart';
import 'package:economic_lab/engine/money.dart';
import 'package:economic_lab/engine/simulation.dart';
import 'package:economic_lab/features/management/view/management_page.dart';
import 'package:economic_lab/features/management/widgets/loan_sheet.dart';
import 'package:economic_lab/features/management/widgets/repair_equipment_sheet.dart';
import 'package:economic_lab/features/simulation/bloc/simulation_bloc.dart';

Widget _buildHarness({required SimulationBloc bloc, Widget? child}) {
  return MaterialApp(
    theme: AppTheme.lightTheme,
    home: BlocProvider<SimulationBloc>.value(
      value: bloc,
      child: Scaffold(body: child),
    ),
  );
}

void main() {
  group('EquipmentTab & RepairEquipmentSheet Tests (T37, N07, N21)', () {
    testWidgets('EquipmentTab renders summary, cards, and repair buttons', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final sim = Simulation.fromPreset(seed: 42);
      final bloc = SimulationBloc(
        saveStorage: SaveStorage(useInMemoryOnly: true),
        tickerStream: const Stream.empty(),
        initialSimulation: sim,
      );
      addTearDown(bloc.close);

      await tester.pumpWidget(
        _buildHarness(bloc: bloc, child: const ManagementPage(initialTab: 4)),
      );
      await tester.pumpAndSettle();

      // Проверяем элементы макета N07_equipment
      expect(find.text('Основные средства'), findsOneWidget);
      expect(find.text('Первоначальная стоимость'), findsWidgets);
      expect(find.text('Накопленная амортизация (сч. 02)'), findsOneWidget);
      expect(find.text('Остаточная стоимость (баланс)'), findsOneWidget);
      expect(find.text('Единицы оборудования'), findsOneWidget);

      // Проверяем названия оборудования из пресета
      expect(find.text('Печь конвекционная'), findsOneWidget);
      expect(find.text('Тестомес'), findsOneWidget);

      // Кнопка обслуживания печи
      expect(find.byKey(const Key('repair_equipment_oven')), findsOneWidget);
    });

    testWidgets(
      'RepairEquipmentSheet opens and submits RepairEquipment decision for maintenance',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final sim = Simulation.fromPreset(seed: 42);
        final bloc = SimulationBloc(
          saveStorage: SaveStorage(useInMemoryOnly: true),
          tickerStream: const Stream.empty(),
          initialSimulation: sim,
        );
        addTearDown(bloc.close);

        await tester.pumpWidget(
          _buildHarness(
            bloc: bloc,
            child: RepairEquipmentSheet(
              simulation: sim,
              initialEquipmentId: 'oven',
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Техобслуживание оборудования'), findsOneWidget);
        expect(find.text('Плановое ТО'), findsOneWidget);
        expect(find.text(formatMoney(const Money(20000))), findsOneWidget);

        // Нажимаем «Провести ТО»
        final submitFinder = find.widgetWithText(FilledButton, 'Провести ТО');
        expect(submitFinder, findsOneWidget);
        await tester.tap(submitFinder);
        await tester.pumpAndSettle();

        // Проверяем, что решение принято в симуляцию
        final decisions = bloc.simulation?.pendingDecisions ?? [];
        expect(
          decisions.any((d) => d is RepairEquipment && d.equipmentId == 'oven'),
          isTrue,
        );
      },
    );

    testWidgets(
      'RepairEquipmentSheet shows capital repair when equipment is broken',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final sim = Simulation.fromPreset(seed: 42);
        // Ломаем тестомес
        sim.enterprise.brokenEquipment.add('mixer');
        sim.enterprise.equipmentRepairDays['mixer'] = 2;

        final bloc = SimulationBloc(
          saveStorage: SaveStorage(useInMemoryOnly: true),
          tickerStream: const Stream.empty(),
          initialSimulation: sim,
        );
        addTearDown(bloc.close);

        await tester.pumpWidget(
          _buildHarness(
            bloc: bloc,
            child: RepairEquipmentSheet(
              simulation: sim,
              initialEquipmentId: 'mixer',
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Ремонт оборудования'), findsOneWidget);
        expect(find.text('Капитальный ремонт'), findsOneWidget);
        expect(find.text(formatMoney(const Money(100000))), findsOneWidget);

        final submitFinder = find.widgetWithText(
          FilledButton,
          'Отремонтировать',
        );
        expect(submitFinder, findsOneWidget);
        await tester.tap(submitFinder);
        await tester.pumpAndSettle();

        final decisions = bloc.simulation?.pendingDecisions ?? [];
        expect(
          decisions.any(
            (d) => d is RepairEquipment && d.equipmentId == 'mixer',
          ),
          isTrue,
        );
      },
    );
  });

  group('FinanceTab & LoanSheet Tests (T37, N08, N21)', () {
    testWidgets('FinanceTab renders loan summary, schedule, and buttons', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final sim = Simulation.fromPreset(seed: 42);
      final bloc = SimulationBloc(
        saveStorage: SaveStorage(useInMemoryOnly: true),
        tickerStream: const Stream.empty(),
        initialSimulation: sim,
      );
      addTearDown(bloc.close);

      await tester.pumpWidget(
        _buildHarness(bloc: bloc, child: const ManagementPage(initialTab: 5)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Кредитные обязательства'), findsOneWidget);
      expect(find.text('Кредит на открытие бизнеса'), findsOneWidget);
      expect(find.text('Ближайшие платежи по графику'), findsOneWidget);
      expect(find.text('Проценты vs Основной долг'), findsOneWidget);

      expect(find.byKey(const Key('take_loan_button')), findsOneWidget);
      expect(find.byKey(const Key('repay_loan_button')), findsOneWidget);
    });

    testWidgets(
      'LoanSheet in TakeLoan mode calculates annuity and submits TakeLoan decision',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final sim = Simulation.fromPreset(seed: 42);
        final bloc = SimulationBloc(
          saveStorage: SaveStorage(useInMemoryOnly: true),
          tickerStream: const Stream.empty(),
          initialSimulation: sim,
        );
        addTearDown(bloc.close);

        await tester.pumpWidget(
          _buildHarness(
            bloc: bloc,
            child: LoanSheet(simulation: sim, initialIsRepayment: false),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Оформить банковский кредит'), findsOneWidget);
        expect(find.text('Расчёт аннуитета'), findsOneWidget);
        expect(find.text('14,0% годовых'), findsOneWidget);

        final submitFinder = find.widgetWithText(FilledButton, 'Взять кредит');
        expect(submitFinder, findsOneWidget);
        await tester.tap(submitFinder);
        await tester.pumpAndSettle();

        final decisions = bloc.simulation?.pendingDecisions ?? [];
        expect(
          decisions.any((d) => d is TakeLoan && d.amount.kopecks == 1000000),
          isTrue,
        );
      },
    );

    testWidgets('LoanSheet in RepayLoan mode submits RepayLoanEarly decision', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final sim = Simulation.fromPreset(seed: 42);
      final bloc = SimulationBloc(
        saveStorage: SaveStorage(useInMemoryOnly: true),
        tickerStream: const Stream.empty(),
        initialSimulation: sim,
      );
      addTearDown(bloc.close);

      await tester.pumpWidget(
        _buildHarness(
          bloc: bloc,
          child: LoanSheet(simulation: sim, initialIsRepayment: true),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Досрочное погашение кредита'), findsOneWidget);
      expect(find.text('Эффект погашения'), findsOneWidget);

      final submitFinder = find.widgetWithText(FilledButton, 'Погасить кредит');
      expect(submitFinder, findsOneWidget);
      await tester.tap(submitFinder);
      await tester.pumpAndSettle();

      final decisions = bloc.simulation?.pendingDecisions ?? [];
      expect(
        decisions.any((d) => d is RepayLoanEarly && d.amount.kopecks == 100000),
        isTrue,
      );
    });
  });
}
