import 'package:economic_lab/core/storage/save_storage.dart';
import 'package:economic_lab/engine/accounting/accounts.dart';
import 'package:economic_lab/engine/calendar.dart';
import 'package:economic_lab/engine/decisions/decision.dart';
import 'package:economic_lab/engine/decisions/decision_applier.dart';
import 'package:economic_lab/engine/money.dart';
import 'package:economic_lab/engine/simulation.dart';
import 'package:economic_lab/engine/systems/day_start_system.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Decision Engine & Applier Tests (T34, ARCHITECTURE §3)', () {
    const testDate = SimDate(2026, 1, 15);

    test(
      'All 10 Decision types serialize and deserialize round-trip cleanly',
      () {
        final decisions = <Decision>[
          const ChangeSetting(
            date: testDate,
            path: 'tax.isVatEnabled',
            value: false,
          ),
          const SetPrice(
            date: testDate,
            productId: 'bread_white',
            price: Money(320),
          ),
          const SetProductionPlan(
            date: testDate,
            productId: 'baguette',
            dailyQuantity: 150,
          ),
          const OrderMaterial(
            date: testDate,
            materialId: 'flour',
            quantity: 500.0,
            isUrgent: true,
          ),
          const ToggleAutoOrder(date: testDate, isEnabled: false),
          const HireEmployee(
            date: testDate,
            position: 'Пекарь',
            monthlySalary: Money(190000),
            schedule: '2/2, 06:00–17:00',
            departmentAccountCode: '20',
          ),
          const FireEmployee(date: testDate, employeeId: 'baker_1'),
          const RepairEquipment(date: testDate, equipmentId: 'deck_oven'),
          const TakeLoan(
            date: testDate,
            amount: Money(1000000),
            termMonths: 24,
            annualRateBp: 1400,
          ),
          const RepayLoanEarly(date: testDate, amount: Money(500000)),
        ];

        for (final decision in decisions) {
          final json = decision.toJson();
          final restored = Decision.fromJson(json);
          expect(restored, equals(decision));
          expect(restored.hashCode, equals(decision.hashCode));
          expect(restored.toString(), equals(decision.toString()));
        }
      },
    );

    test(
      'DecisionApplier correctly modifies Enterprise for management decisions',
      () {
        final sim = Simulation.fromPreset();
        final ent = sim.enterprise;
        const applier = DecisionApplier();

        // 1. SetPrice
        expect(ent.retailPrices['bread_white'], isNull);
        applier.apply(
          ent,
          const SetPrice(
            date: testDate,
            productId: 'bread_white',
            price: Money(290),
          ),
        );
        expect(ent.retailPrices['bread_white'], equals(const Money(290)));

        // 2. SetProductionPlan
        applier.apply(
          ent,
          const SetProductionPlan(
            date: testDate,
            productId: 'bread_white',
            dailyQuantity: 300,
          ),
        );
        expect(ent.productionPlan['bread_white'], equals(300));

        // 3. OrderMaterial
        final initialOrders = ent.orders.length;
        applier.apply(
          ent,
          const OrderMaterial(
            date: testDate,
            materialId: 'flour',
            quantity: 200.0,
          ),
        );
        expect(ent.orders.length, equals(initialOrders + 1));
        expect(ent.orders.last.materialId, equals('flour'));
        expect(ent.orders.last.quantity, equals(200.0));

        // 4. ToggleAutoOrder
        expect(ent.isAutoOrderEnabled, isTrue);
        applier.apply(
          ent,
          const ToggleAutoOrder(date: testDate, isEnabled: false),
        );
        expect(ent.isAutoOrderEnabled, isFalse);

        // 5. HireEmployee (7 days delay + 300 Br recruiting cost)
        final initialEmpCount = ent.employees.length;
        applier.apply(
          ent,
          const HireEmployee(
            date: testDate,
            position: 'Пекарь',
            monthlySalary: Money(190000),
          ),
        );
        expect(ent.pendingHires.length, equals(1));
        expect(ent.pendingHires.first.position, equals('Пекарь'));
        expect(ent.pendingHires.first.startDate, equals(testDate.addDays(7)));

        // Advance 7 days and trigger DayStartSystem to activate employee
        ent.currentDate = testDate.addDays(7);
        const DayStartSystem().step(ent, 7, 42);

        expect(ent.employees.length, equals(initialEmpCount + 1));
        expect(ent.employees.last.position, equals('Пекарь'));
        expect(ent.employees.last.monthlySalary, equals(const Money(190000)));

        // 6. FireEmployee (severance paid and removed)
        final hiredId = ent.employees.last.id;
        applier.apply(
          ent,
          FireEmployee(date: testDate.addDays(7), employeeId: hiredId),
        );
        expect(ent.employees.length, equals(initialEmpCount));

        // 7. RepairEquipment (broken)
        ent.brokenEquipment.add('deck_oven');
        ent.equipmentRepairDays['deck_oven'] = 3;
        ent.equipmentCondition['deck_oven'] = 0.5;
        applier.apply(
          ent,
          const RepairEquipment(date: testDate, equipmentId: 'deck_oven'),
        );
        expect(ent.brokenEquipment.contains('deck_oven'), isFalse);
        expect(ent.equipmentRepairDays.containsKey('deck_oven'), isFalse);
        expect(ent.equipmentCondition['deck_oven'], equals(0.65));

        // 8. RepairEquipment (preventive maintenance)
        ent.equipmentCondition['dough_mixer'] = 0.8;
        applier.apply(
          ent,
          const RepairEquipment(date: testDate, equipmentId: 'dough_mixer'),
        );
        expect(ent.equipmentCondition['dough_mixer'], equals(0.9));

        // 9. TakeLoan (long term, > 12 months)
        final cashBefore = ent.totalCash;
        applier.apply(
          ent,
          const TakeLoan(
            date: testDate,
            amount: Money(1500000),
            termMonths: 24,
            annualRateBp: 1400,
          ),
        );
        expect(ent.totalCash, equals(cashBefore + const Money(1500000)));
        final bal67 = ent.ledger.getBalance(Account.a67);
        expect(
          bal67.credit - bal67.debit,
          equals(const Money(4500000)),
        ); // 30k + 15k

        // 10. RepayLoanEarly
        applier.apply(
          ent,
          const RepayLoanEarly(date: testDate, amount: Money(500000)),
        );
        final bal67After = ent.ledger.getBalance(Account.a67);
        expect(
          bal67After.credit - bal67After.debit,
          equals(const Money(4000000)),
        );
      },
    );

    test('Decisions submitted on Day 0 take effect on Day 1 in Simulation', () {
      final sim = Simulation.fromPreset();
      expect(sim.enterprise.retailPrices['bread_white'], isNull);
      expect(sim.enterprise.productionPlan['baguette'], isNull);

      sim.submitDecision(
        const SetPrice(
          date: SimDate(2026, 1, 1),
          productId: 'bread_white',
          price: Money(300),
        ),
      );
      sim.submitDecision(
        const SetProductionPlan(
          date: SimDate(2026, 1, 1),
          productId: 'baguette',
          dailyQuantity: 120,
        ),
      );

      expect(sim.decisions.length, 2);
      expect(sim.pendingDecisions.length, 2);

      // Шаг 1 (1 января): решения от 1 января ещё не применились
      sim.step();
      expect(sim.currentDate, equals(const SimDate(2026, 1, 2)));
      expect(sim.pendingDecisions.length, 2);

      // Шаг 2 (2 января): при старте дня решения вступают в силу!
      sim.step();
      expect(sim.currentDate, equals(const SimDate(2026, 1, 3)));
      expect(sim.pendingDecisions, isEmpty);
      expect(sim.decisions.length, 2);

      // Решения применились
      expect(
        sim.enterprise.retailPrices['bread_white'],
        equals(const Money(300)),
      );
      expect(sim.enterprise.productionPlan['baguette'], equals(120));
    });

    test(
      'Simulation save & load preserves decisions history and pending queue',
      () async {
        final storage = SaveStorage(useInMemoryOnly: true);
        final sim = Simulation.fromPreset();

        sim.submitDecision(
          const SetPrice(
            date: SimDate(2026, 1, 1),
            productId: 'croissant',
            price: Money(350),
          ),
        );

        final save = SimulationSave(
          presetId: 'bakery_default',
          seed: sim.seed,
          createdAt: '2026-01-01T12:00:00.000',
          virtualDate: sim.currentDate.toString(),
          speed: 1,
          state: sim.toJson(),
          decisions: sim.decisions.map((d) => d.toJson()).toList(),
        );

        await storage.saveGame('slot_decisions', save);

        final loadedSave = await storage.loadGame('slot_decisions');
        expect(loadedSave, isNotNull);

        final restoredSim = Simulation.fromJson(loadedSave!.state);
        expect(restoredSim.decisions.length, 1);
        expect(restoredSim.decisions.first, isA<SetPrice>());
        final d = restoredSim.decisions.first as SetPrice;
        expect(d.productId, 'croissant');
        expect(d.price, const Money(350));
        expect(restoredSim.stateHash(), equals(sim.stateHash()));
      },
    );
  });
}
