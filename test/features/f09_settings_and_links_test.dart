import 'package:flutter/material.dart' hide Simulation;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:economic_lab/app/theme/app_theme.dart';
import 'package:economic_lab/core/format/money_format.dart';
import 'package:economic_lab/core/storage/save_storage.dart';
import 'package:economic_lab/engine/accounting/statements.dart';
import 'package:economic_lab/engine/decisions/decision.dart';
import 'package:economic_lab/engine/money.dart';
import 'package:economic_lab/engine/presets/bakery_preset.dart';
import 'package:economic_lab/engine/simulation.dart';
import 'package:economic_lab/features/management/cubit/management_cubit.dart';
import 'package:economic_lab/features/management/widgets/equipment_tab.dart';
import 'package:economic_lab/features/management/widgets/hire_sheet.dart';
import 'package:economic_lab/features/management/widgets/purchases_tab.dart';
import 'package:economic_lab/features/management/widgets/staff_tab.dart';
import 'package:economic_lab/features/reports/view/payment_calendar_page.dart';
import 'package:economic_lab/features/reports/view/payroll_taxes_page.dart';
import 'package:economic_lab/features/reports/widgets/balance_report_tab.dart';
import 'package:economic_lab/features/reports/widgets/margin_report_tab.dart';
import 'package:economic_lab/features/reports/widgets/pnl_report_tab.dart';
import 'package:economic_lab/features/settings/view/settings_page.dart';
import 'package:economic_lab/features/simulation/bloc/simulation_bloc.dart';

void main() {
  setUp(() {
    defaultCurrencySymbol = 'Br';
  });

  tearDown(() {
    defaultCurrencySymbol = 'Br';
  });

  group('F09: Settings, Currency Symbol, and Contextual Links', () {
    test(
      '1) Currency symbol dynamically affects formatMoney and MoneyText',
      () {
        expect(formatMoney(100000), '1\u00A0000,00\u00A0Br');
        expect(formatMoney(100000, showKopecks: false), '1\u00A0000\u00A0Br');

        defaultCurrencySymbol = 'BYN';
        expect(formatMoney(100000), '1\u00A0000,00\u00A0BYN');
        expect(formatMoney(100000, showKopecks: false), '1\u00A0000\u00A0BYN');

        defaultCurrencySymbol = 'руб.';
        expect(formatMoney(100000), '1\u00A0000,00\u00A0руб.');
        expect(formatMoney(100000, showKopecks: false), '1\u00A0000\u00A0руб.');

        // Explicit symbol parameter overrides defaultCurrencySymbol
        expect(formatMoney(100000, symbol: 'USD'), '1\u00A0000,00\u00A0USD');
      },
    );

    testWidgets(
      '2) SettingsPage allows editing demandNoise and incomeTaxRateBp',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final sim = Simulation.fromPreset(seed: 42, registerEvents: false);
        final bloc = SimulationBloc(
          initialSimulation: sim,
          saveStorage: SaveStorage(useInMemoryOnly: true),
          tickerStream: const Stream.empty(),
        );
        addTearDown(() => bloc.close());

        await tester.pumpWidget(
          BlocProvider<SimulationBloc>.value(
            value: bloc,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const SettingsPage(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Open Симуляция section
        await tester.tap(find.text('Симуляция'));
        await tester.pumpAndSettle();

        // Edit Шум спроса
        expect(find.text('Шум спроса'), findsOneWidget);
        await tester.tap(find.text('Шум спроса'));
        await tester.pumpAndSettle();

        // Dialog should be displayed
        expect(find.text('Шум спроса'), findsWidgets);
        final field = find.byType(TextField);
        expect(field, findsOneWidget);
        await tester.enterText(field, '15');
        await tester.pumpAndSettle();

        await tester.tap(find.text('Сохранить'));
        await tester.pump();
        await tester.pump(const Duration(seconds: 3)); // settle SnackBar

        // Decision should be queued in simulation
        expect(
          sim.decisions.any(
            (d) =>
                d is ChangeSetting &&
                d.path == 'simulation.demandNoise' &&
                d.value == 0.15,
          ),
          isTrue,
        );

        // Edit Налог на прибыль (Налоги section is expanded by default)
        final taxFinder = find.text('Налог на прибыль');
        expect(taxFinder, findsOneWidget);
        await tester.ensureVisible(taxFinder);
        await tester.pumpAndSettle();
        await tester.tap(taxFinder);
        await tester.pumpAndSettle();

        final taxField = find.byType(TextField);
        expect(taxField, findsOneWidget);
        await tester.enterText(taxField, '25');
        await tester.pumpAndSettle();

        await tester.tap(find.text('Сохранить'));
        await tester.pump();
        await tester.pump(const Duration(seconds: 3)); // settle SnackBar

        expect(
          sim.decisions.any(
            (d) =>
                d is ChangeSetting &&
                d.path == 'tax.incomeTaxRateBp' &&
                d.value == 2500,
          ),
          isTrue,
        );
      },
    );

    testWidgets(
      '3) SettingsPage currency segmented button switches defaultCurrencySymbol',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final sim = Simulation.fromPreset(seed: 42, registerEvents: false);
        final bloc = SimulationBloc(
          initialSimulation: sim,
          saveStorage: SaveStorage(useInMemoryOnly: true),
          tickerStream: const Stream.empty(),
        );
        addTearDown(() => bloc.close());

        await tester.pumpWidget(
          BlocProvider<SimulationBloc>.value(
            value: bloc,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const SettingsPage(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Open Валюта section
        await tester.tap(find.text('Валюта'));
        await tester.pumpAndSettle();

        // Tap 'BYN'
        await tester.tap(find.text('BYN'));
        await tester.pump();
        await tester.pump(const Duration(seconds: 3)); // settle SnackBar

        expect(defaultCurrencySymbol, 'BYN');
      },
    );

    testWidgets(
      '4) HireSheet shows minimum wage (МЗП) warning when full-time salary < 858 Br',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final sim = Simulation.fromPreset(seed: 42, registerEvents: false);
        final bloc = SimulationBloc(
          initialSimulation: sim,
          saveStorage: SaveStorage(useInMemoryOnly: true),
          tickerStream: const Stream.empty(),
        );
        addTearDown(() => bloc.close());

        await tester.pumpWidget(
          BlocProvider<SimulationBloc>.value(
            value: bloc,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: Scaffold(body: HireSheet(simulation: sim)),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Default position is Пекарь with 1500 Br salary -> No МЗП warning
        expect(find.text('Ниже МЗП'), findsNothing);

        // Decrement salary until it is below 858 Br (e.g. 800 Br)
        final removeIcon = find.byIcon(Icons.remove_rounded);
        expect(removeIcon, findsWidgets);

        for (var i = 0; i < 14; i++) {
          await tester.tap(removeIcon.first);
          await tester.pumpAndSettle();
        }

        // Now salary is 800 Br < 858 Br -> Warning banner appears
        expect(find.text('Ниже МЗП'), findsOneWidget);
        expect(find.textContaining('858'), findsOneWidget);
      },
    );

    testWidgets(
      '5) StaffTab shows МЗП warning if any full-time employee has salary < minSalary',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final sim = Simulation.fromPreset(seed: 42, registerEvents: false);
        final bloc = SimulationBloc(
          initialSimulation: sim,
          saveStorage: SaveStorage(useInMemoryOnly: true),
          tickerStream: const Stream.empty(),
        );
        addTearDown(() => bloc.close());
        final mgmtCubit = ManagementCubit(simulation: sim);

        // Initially all salaries >= 858 Br
        await tester.pumpWidget(
          BlocProvider<SimulationBloc>.value(
            value: bloc,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: Scaffold(
                body: StaffTab(
                  simulation: sim,
                  state: mgmtCubit.state,
                  cubit: mgmtCubit,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Предупреждение о МЗП'), findsNothing);

        // Re-pump with an underpaid employee
        final defaultPreset = BakeryPreset.defaultPreset();
        final modPreset = defaultPreset.copyWith(
          employees: [
            const EmployeeConfig(
              position: 'Пекарь',
              count: 2,
              monthlySalary: Money(70000), // 700 Br < 858 Br
              schedule: '2/2 · 06:00–17:00',
              departmentAccountCode: '20',
            ),
            ...defaultPreset.employees.skip(1),
          ],
        );
        final modSim = Simulation.fromPreset(
          preset: modPreset,
          seed: 42,
          registerEvents: false,
        );
        final modBloc = SimulationBloc(
          initialSimulation: modSim,
          saveStorage: SaveStorage(useInMemoryOnly: true),
          tickerStream: const Stream.empty(),
        );
        addTearDown(() => modBloc.close());
        final modMgmtCubit = ManagementCubit(simulation: modSim);

        await tester.pumpWidget(
          BlocProvider<SimulationBloc>.value(
            value: modBloc,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: Scaffold(
                body: StaffTab(
                  simulation: modSim,
                  state: modMgmtCubit.state,
                  cubit: modMgmtCubit,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Предупреждение о МЗП'), findsOneWidget);
      },
    );

    testWidgets(
      '6) Contextual help icons are present in all 7 designated screens/tabs',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final sim = Simulation.fromPreset(seed: 42, registerEvents: false);
        final bloc = SimulationBloc(
          initialSimulation: sim,
          saveStorage: SaveStorage(useInMemoryOnly: true),
          tickerStream: const Stream.empty(),
        );
        addTearDown(() => bloc.close());
        final mgmtCubit = ManagementCubit(simulation: sim);

        // Helper to pump and verify help tooltip
        Future<void> verifyHelpIcon(Widget widget) async {
          await tester.pumpWidget(
            BlocProvider<SimulationBloc>.value(
              value: bloc,
              child: MaterialApp(
                theme: AppTheme.lightTheme,
                home: Scaffold(body: widget),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.byTooltip('Открыть урок'), findsOneWidget);
        }

        // 1. PnlReportTab -> L07
        final pnlStmt = generateIncomeStatement(
          sim.enterprise.ledger,
          from: sim.currentDate,
          to: sim.currentDate,
        );
        await verifyHelpIcon(
          PnlReportTab(statement: pnlStmt, periodName: 'Январь 2026'),
        );

        // 2. MarginReportTab -> L02
        final marginStmt = generateMarginalStatement(
          sim.enterprise.ledger,
          from: sim.currentDate,
          to: sim.currentDate,
        );
        await verifyHelpIcon(
          MarginReportTab(statement: marginStmt, periodName: 'Январь 2026'),
        );

        // 3. BalanceReportTab -> L08
        final balStmt = generateBalanceSheet(
          sim.enterprise.ledger,
          asOf: sim.currentDate,
        );
        await verifyHelpIcon(
          BalanceReportTab(statement: balStmt, asOfLabel: 'На 31 января 2026'),
        );

        // 4. PaymentCalendarPage -> L08
        await verifyHelpIcon(const PaymentCalendarPage());

        // 5. PayrollTaxesPage -> L06
        await verifyHelpIcon(const PayrollTaxesPage());

        // 6. EquipmentTab -> L04
        await verifyHelpIcon(
          EquipmentTab(
            simulation: sim,
            state: mgmtCubit.state,
            cubit: mgmtCubit,
          ),
        );

        // 7. PurchasesTab -> L05
        await verifyHelpIcon(
          PurchasesTab(
            simulation: sim,
            state: mgmtCubit.state,
            cubit: mgmtCubit,
          ),
        );
      },
    );
  });
}
