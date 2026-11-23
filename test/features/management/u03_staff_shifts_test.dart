import 'package:flutter/material.dart' hide Simulation;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:economic_lab/app/theme/app_theme.dart';
import 'package:economic_lab/core/storage/save_storage.dart';
import 'package:economic_lab/engine/model/pending_hire.dart';
import 'package:economic_lab/engine/money.dart';
import 'package:economic_lab/engine/reports/staff_shift_forecast.dart';
import 'package:economic_lab/engine/simulation.dart';
import 'package:economic_lab/features/management/cubit/management_cubit.dart';
import 'package:economic_lab/features/management/widgets/fire_employee_sheet.dart';
import 'package:economic_lab/features/management/widgets/shift_schedule_card.dart';
import 'package:economic_lab/features/management/widgets/staff_tab.dart';
import 'package:economic_lab/features/simulation/bloc/simulation_bloc.dart';

void main() {
  group('U03 Pure Dart Unit Tests (staff_shift_forecast.dart)', () {
    late Simulation simulation;

    setUp(() {
      simulation = Simulation.fromPreset(seed: 42);
    });

    test(
      'buildStaffShiftSchedule with default 4 bakers and 2 cashiers has 0 partial and 0 empty days',
      () {
        final enterprise = simulation.enterprise;
        final schedules = buildStaffShiftSchedule(enterprise, horizonDays: 14);

        expect(schedules.length, 3);

        final bakers = schedules[0];
        expect(bakers.roleLabel, 'Пекари · 2/2');
        expect(bakers.headcount, 4);
        expect(bakers.targetPerShift, 2);
        expect(bakers.partialDaysCount, 0);
        expect(bakers.emptyDaysCount, 0);
        expect(bakers.days.length, 14);

        final cashiers = schedules[1];
        expect(cashiers.roleLabel, 'Продавцы · 2/2');
        expect(cashiers.headcount, 2);
        expect(cashiers.targetPerShift, 1);
        expect(cashiers.partialDaysCount, 0);
        expect(cashiers.emptyDaysCount, 0);

        final office = schedules[2];
        expect(office.roleLabel, 'Специалисты · 5/2');
        expect(office.emptyDaysCount, 0);
      },
    );

    test(
      'analyzeFireImpact for baker: labor decreases from 1320 to 990 min, causes output cut and 7 partial days',
      () {
        final enterprise = simulation.enterprise;
        final impact = analyzeFireImpact(
          enterprise,
          'пекарь_1',
          horizonDays: 14,
        );

        expect(impact.laborMinutesBefore, 1320.0);
        expect(impact.laborMinutesAfter, 990.0);
        expect(impact.requiredLaborMinutes, 1044.0);
        expect(impact.utilizationBeforePct, closeTo(79.09, 0.1));
        expect(impact.utilizationAfterPct, closeTo(105.45, 0.1));
        expect(impact.estimatedOutputCutPct, closeTo(5.17, 0.1));
        expect(impact.estimatedMonthlyMarginLoss.kopecks, greaterThan(0));

        // After firing 1 baker (3 remain), in 2/2 schedule: 7 days have 2 bakers, 7 days have 1 baker (partial)
        expect(impact.roleScheduleAfter.headcount, 3);
        expect(impact.roleScheduleAfter.partialDaysCount, 7);
        expect(impact.roleScheduleAfter.emptyDaysCount, 0);
      },
    );

    test(
      'analyzeFireImpact for cashier: firing 1 of 2 cashiers causes exactly 7 empty days (downtime)',
      () {
        final enterprise = simulation.enterprise;
        final impact = analyzeFireImpact(
          enterprise,
          'продавец-кассир_1',
          horizonDays: 14,
        );

        expect(impact.estimatedOutputCutPct, 0.0);
        expect(impact.estimatedMonthlyMarginLoss, Money.zero);
        expect(impact.roleScheduleAfter.headcount, 1);
        expect(impact.roleScheduleAfter.emptyDaysCount, 7);
        expect(impact.roleScheduleAfter.partialDaysCount, 0);
      },
    );
  });

  group('U03 Widget Tests (StaffTab & FireEmployeeSheet)', () {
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

    Widget buildTestableStaffTab({List<PendingHire>? pendingHires}) {
      if (pendingHires != null) {
        simulation.enterprise.pendingHires.addAll(pendingHires);
      }
      final cubit = ManagementCubit(simulation: simulation);
      return MultiBlocProvider(
        providers: [
          BlocProvider<SimulationBloc>.value(value: simulationBloc),
          BlocProvider<ManagementCubit>.value(value: cubit),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: StaffTab(
              simulation: simulation,
              state: cubit.state,
              cubit: cubit,
            ),
          ),
        ),
      );
    }

    Widget buildTestableFireSheet() {
      return BlocProvider<SimulationBloc>.value(
        value: simulationBloc,
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(body: FireEmployeeSheet(simulation: simulation)),
        ),
      );
    }

    testWidgets(
      'StaffTab displays ShiftScheduleCard with 14-day schedule and help icon',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(buildTestableStaffTab());
        await tester.pumpAndSettle();

        // Help icon exists beside Штат
        expect(find.byIcon(Icons.help_outline), findsOneWidget);

        // ShiftScheduleCard is displayed
        expect(find.byType(ShiftScheduleCard), findsOneWidget);
        expect(find.text('График смен на 14 дней'), findsOneWidget);
        expect(find.text('Пекари · 2/2'), findsOneWidget);
        expect(find.text('Продавцы · 2/2'), findsOneWidget);
        expect(find.text('Специалисты · 5/2'), findsOneWidget);
      },
    );

    testWidgets(
      'StaffTab displays pendingHires card when candidates are waiting to start',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final hire = PendingHire(
          id: 'hire_test_1',
          position: 'Пекарь (стажёр)',
          monthlySalary: Money.fromByn(1200),
          schedule: '2/2',
          departmentAccountCode: '20',
          startDate: simulation.enterprise.currentDate.addDays(5),
        );

        await tester.pumpWidget(buildTestableStaffTab(pendingHires: [hire]));
        await tester.pumpAndSettle();

        expect(find.text('Ожидают выхода на работу'), findsOneWidget);
        expect(find.text('Пекарь (стажёр)'), findsOneWidget);
        expect(find.text('через 5 дн.'), findsOneWidget);
      },
    );

    testWidgets(
      'FireEmployeeSheet displays production impact, labor deficit, and embedded ShiftScheduleCard',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(buildTestableFireSheet());
        await tester.pumpAndSettle();

        // Header and sections
        expect(find.text('Уволить сотрудника'), findsOneWidget);
        expect(find.text('Экономия затрат предприятия'), findsOneWidget);
        expect(find.text('Влияние на производство и смены'), findsOneWidget);

        // Baker calculations
        expect(find.text('Фонд труда пекарей'), findsOneWidget);
        expect(find.text('1320 → 990 мин/день'), findsOneWidget);
        expect(find.text('1044 мин/день'), findsOneWidget);
        expect(find.text('79% → 105%'), findsOneWidget);
        expect(find.text('Снижение выпуска'), findsOneWidget);
        expect(find.text('~5.2%'), findsOneWidget);
        expect(find.text('Оценка потери маржи'), findsOneWidget);

        // Embedded compact shift schedule
        expect(find.byType(ShiftScheduleCard), findsOneWidget);
        expect(find.text('Трудовой график после увольнения'), findsOneWidget);
        expect(find.text('Неполная смена: 7 из 14 дн.'), findsOneWidget);
      },
    );

    testWidgets(
      'FireEmployeeSheet displays cashier warning when cashier is selected',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(buildTestableFireSheet());
        await tester.pumpAndSettle();

        // Find dropdown and tap to select cashier
        final dropdownFinder = find.byType(DropdownButton<String>);
        expect(dropdownFinder, findsOneWidget);
        await tester.tap(dropdownFinder);
        await tester.pumpAndSettle();

        // Find cashier menu item
        final cashierItemFinder = find
            .textContaining('Продавец-кассир (продавец-кассир_1)')
            .last;
        await tester.tap(cashierItemFinder);
        await tester.pumpAndSettle();

        // Check cashier warning
        expect(
          find.textContaining('Внимание: график 2/2 будет нарушен!'),
          findsOneWidget,
        );
        expect(find.text('Простой смены: 7 из 14 дн.'), findsOneWidget);
      },
    );
  });
}
