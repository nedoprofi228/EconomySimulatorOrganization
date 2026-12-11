import 'package:economic_lab/engine/accounting/accounts.dart';
import 'package:economic_lab/engine/accounting/statements.dart';
import 'package:economic_lab/engine/decisions/decision.dart';
import 'package:economic_lab/engine/money.dart';
import 'package:economic_lab/engine/presets/furniture_preset.dart';
import 'package:economic_lab/engine/presets/textile_preset.dart';
import 'package:economic_lab/engine/simulation.dart';
import 'package:economic_lab/features/management/cubit/management_cubit.dart';
import 'package:economic_lab/features/management/widgets/buy_equipment_sheet.dart';
import 'package:economic_lab/features/management/widgets/expansion_tab.dart';
import 'package:economic_lab/features/simulation/bloc/simulation_bloc.dart';
import 'package:economic_lab/core/storage/save_storage.dart';
import 'package:flutter/material.dart' hide Simulation;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Expansion engine: equipment purchase, premises, build vs rent, branches', () {
    test(
      'Default untouched simulation has 100% backward-compatible JSON and baseline multipliers',
      () {
        final sim = Simulation.fromPreset(seed: 42);
        final json = sim.enterprise.toJson();
        expect(json.containsKey('premises'), isFalse);
        expect(json.containsKey('pendingInvestments'), isFalse);
        expect(sim.enterprise.isHqOwned, isFalse);
        expect(sim.enterprise.totalAreaSqm, equals(65));
        expect(sim.enterprise.usedEquipmentSlots, equals(5));
        expect(sim.enterprise.maxEquipmentSlots, equals(6));
        expect(sim.enterprise.usedStaffSlots, equals(8));
        expect(sim.enterprise.maxStaffSlots, equals(10));
        expect(sim.enterprise.expansionDemandMultiplier, equals(1.0));
        expect(sim.enterprise.warehouseCapacityMultiplier, equals(1.0));
      },
    );

    test(
      'Buying a 2nd oven in loan posts Dt 08/18 Kt 67, commissions Dt 01 Kt 08 after 4 days, adds +330 capacity and backs up broken oven',
      () {
        final sim = Simulation.fromPreset(seed: 42);
        final loansBefore = sim.enterprise.loans.length;

        sim.applyDecisionNow(
          BuyEquipment(
            date: sim.currentDate,
            catalogItemId: 'buy_bakery_oven',
            useLoan: true,
          ),
        );

        expect(sim.enterprise.loans.length, equals(loansBefore + 1));
        expect(sim.enterprise.usedEquipmentSlots, equals(6));
        expect(sim.enterprise.pendingInvestments.length, equals(1));
        expect(
          sim.enterprise.ledger.getBalance(Account.a08).debit,
          equals(const Money(2000000)), // 24 000 Br / 1.2 = 20 000 Br без НДС
        );
        expect(
          generateBalanceSheet(
            sim.enterprise.ledger,
            asOf: sim.currentDate,
          ).isBalanced,
          isTrue,
        );

        // Попытка купить ещё одну печь без свободного слота должна отклоняться
        sim.applyDecisionNow(
          BuyEquipment(
            date: sim.currentDate,
            catalogItemId: 'buy_bakery_showcase',
            useLoan: true,
          ),
        );
        expect(sim.enterprise.pendingInvestments.length, equals(1));

        // Прокручиваем 5 дней: через 4 дня печь вводится в эксплуатацию (08 -> 01)
        for (var i = 0; i < 5; i++) {
          sim.step(allowRandomBreakdowns: false);
        }

        expect(sim.enterprise.pendingInvestments, isEmpty);
        expect(
          sim.enterprise.ledger.getBalance(Account.a08).debit,
          equals(Money.zero),
        );
        expect(sim.enterprise.dailyOvenCapacity, equals(990.0));
        expect(
          generateBalanceSheet(
            sim.enterprise.ledger,
            asOf: sim.currentDate,
          ).isBalanced,
          isTrue,
        );

        // Если основная печь сломалась, вторая продолжает работать (330 у.е. вместо 0)
        sim.enterprise.brokenEquipment.add('oven');
        sim.enterprise.equipmentRepairDays['oven'] = 2;
        sim.step(allowRandomBreakdowns: false);
        expect(sim.enterprise.dailyOvenCapacity, equals(330.0));
      },
    );

    test(
      'Building own HQ in credit (45 days) commissions 30-year building, zeroes base rent on the 5th, and expands slots/area',
      () {
        final sim = Simulation.fromPreset(seed: 42);
        sim.applyDecisionNow(
          ExpandPremises(
            date: sim.currentDate,
            optionId: 'bakery_hq_build_own',
            useLoan: true,
          ),
        );

        expect(sim.enterprise.isHqOwned, isFalse);
        expect(sim.enterprise.pendingInvestments.length, equals(1));

        // Проходим 50 дней (стройка завершится на 45-й день — 15 февраля 2026)
        for (var i = 0; i < 50; i++) {
          sim.step(allowRandomBreakdowns: false);
        }

        expect(sim.enterprise.isHqOwned, isTrue);
        expect(sim.enterprise.totalAreaSqm, equals(120));
        expect(sim.enterprise.maxEquipmentSlots, equals(11));
        expect(sim.enterprise.maxStaffSlots, equals(18));
        expect(sim.enterprise.warehouseCapacityMultiplier, equals(2.0));
        expect(
          sim.enterprise.equipment.any((e) => e.id.startsWith('building_hq_')),
          isTrue,
        );

        // Проверяем 5 марта: базовая аренда НЕ должна начисляться
        final rentPostingsBeforeMarch = sim.enterprise.ledger.postings
            .where((p) => p.description.contains('Аренда помещения'))
            .length;
        while (sim.currentDate.month < 3 || sim.currentDate.day <= 6) {
          sim.step(allowRandomBreakdowns: false);
        }
        final rentPostingsAfterMarch = sim.enterprise.ledger.postings
            .where((p) => p.description.contains('Аренда помещения'))
            .length;
        expect(rentPostingsAfterMarch, equals(rentPostingsBeforeMarch));
        expect(
          generateBalanceSheet(
            sim.enterprise.ledger,
            asOf: sim.currentDate,
          ).isBalanced,
          isTrue,
        );
      },
    );

    test(
      'Opening rented branch (14d), buying it out (45d), and JSON save/load roundtrip preserve full state',
      () {
        final sim = Simulation.fromPreset(seed: 42);
        sim.applyDecisionNow(
          OpenBranch(
            date: sim.currentDate,
            optionId: 'bakery_branch_mini_rent',
            useLoan: false,
          ),
        );

        for (var i = 0; i < 15; i++) {
          sim.step(allowRandomBreakdowns: false);
        }

        expect(sim.enterprise.branches.length, equals(1));
        final branch = sim.enterprise.branches.first;
        expect(branch.isOwned, isFalse);
        expect(branch.areaSqm, equals(35));
        expect(sim.enterprise.totalAreaSqm, equals(100));
        expect(sim.enterprise.expansionDemandMultiplier, closeTo(1.35, 1e-6));
        expect(
          sim.enterprise.totalExtraMonthlyRentGross,
          equals(const Money(190000)),
        );

        // Выкупаем здание под арендованный филиал в кредит
        sim.applyDecisionNow(
          OpenBranch(
            date: sim.currentDate,
            optionId: 'buyout_branch',
            useLoan: true,
            targetBranchId: branch.id,
          ),
        );
        for (var i = 0; i < 46; i++) {
          sim.step(allowRandomBreakdowns: false);
        }

        expect(sim.enterprise.branches.first.isOwned, isTrue);
        expect(sim.enterprise.totalExtraMonthlyRentGross, equals(Money.zero));

        // Проверяем сериализацию/десериализацию (сохранение/загрузка)
        final restored = Simulation.fromJson(
          sim.toJson(),
          preset: sim.enterprise.preset,
        );
        expect(restored.enterprise.branches.length, equals(1));
        expect(restored.enterprise.branches.first.isOwned, isTrue);
        expect(restored.enterprise.totalAreaSqm, equals(100));
        expect(
          restored.enterprise.expansionDemandMultiplier,
          closeTo(1.35, 1e-6),
        );
      },
    );

    test(
      'Furniture and Textile factories can buy industry equipment and scale machine capacity',
      () {
        final furn = Simulation.fromPreset(
          preset: FurniturePreset.create(),
          seed: 42,
        );
        final furnBaseCap = furn.enterprise.preset.baseMachineCapacity;
        furn.applyDecisionNow(
          BuyEquipment(
            date: furn.currentDate,
            catalogItemId: 'buy_furniture_cnc',
            useLoan: true,
          ),
        );
        for (var i = 0; i < 6; i++) {
          furn.step(allowRandomBreakdowns: false);
        }
        expect(furn.enterprise.dailyOvenCapacity, equals(furnBaseCap + 180.0));

        final tex = Simulation.fromPreset(
          preset: TextilePreset.create(),
          seed: 42,
        );
        final texBaseCap = tex.enterprise.preset.baseMachineCapacity;
        tex.applyDecisionNow(
          BuyEquipment(
            date: tex.currentDate,
            catalogItemId: 'buy_textile_cutter',
            useLoan: true,
          ),
        );
        for (var i = 0; i < 5; i++) {
          tex.step(allowRandomBreakdowns: false);
        }
        expect(tex.enterprise.dailyOvenCapacity, equals(texBaseCap + 45.0));
      },
    );
  });

  group('Expansion UI widgets', () {
    testWidgets(
      'ExpansionTab renders premises/branches and BuyEquipmentSheet purchases 2nd oven',
      (tester) async {
        tester.view.physicalSize = const Size(1200, 900);
        tester.view.devicePixelRatio = 1.0;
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
        final cubit = ManagementCubit(simulation: sim);
        addTearDown(cubit.close);

        await tester.pumpWidget(
          MaterialApp(
            home: BlocProvider<SimulationBloc>.value(
              value: bloc,
              child: Scaffold(
                body: ExpansionTab(
                  simulation: sim,
                  state: cubit.state,
                  cubit: cubit,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Площади и масштаб предприятия'), findsOneWidget);
        expect(
          find.text('Головное помещение: аренда или стройка'),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('expansion_buy_equipment_btn')),
          findsOneWidget,
        );

        // Открываем диалог покупки оборудования и покупаем 2-ю печь в кредит
        await tester.tap(find.byKey(const Key('expansion_buy_equipment_btn')));
        await tester.pumpAndSettle();
        expect(find.byType(BuyEquipmentSheet), findsOneWidget);

        final loanCard = find.byKey(const Key('buy_eq_pay_loan'));
        await tester.ensureVisible(loanCard);
        await tester.pumpAndSettle();
        await tester.tap(loanCard);
        await tester.pumpAndSettle();

        final buyBtn = find.textContaining('Купить в кредит');
        await tester.ensureVisible(buyBtn);
        await tester.tap(buyBtn);
        await tester.pumpAndSettle();

        expect(sim.enterprise.pendingInvestments.length, equals(1));
        expect(
          sim.enterprise.pendingInvestments.first.catalogItemId,
          equals('buy_bakery_oven'),
        );
      },
    );
  });
}
