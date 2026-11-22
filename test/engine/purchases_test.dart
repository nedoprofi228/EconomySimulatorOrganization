import 'package:economic_lab/engine/accounting/accounts.dart';
import 'package:economic_lab/engine/calendar.dart';
import 'package:economic_lab/engine/money.dart';
import 'package:economic_lab/engine/simulation.dart';
import 'package:test/test.dart';

void main() {
  group('Purchases & Deliveries (T21)', () {
    test(
      '60 days without sales and production and no auto-orders: stock intact, invariants hold',
      () {
        final sim = Simulation.fromPreset(seed: 42);
        sim.enterprise.isAutoOrderEnabled = false;
        // Without production:
        for (final p in sim.enterprise.preset.products) {
          sim.enterprise.productionPlan[p.id] = 0;
        }

        // In T21 baseline: run 60 days without sales/production
        sim.runDays(60);

        // 1. Raw materials never go below 0
        for (final entry in sim.enterprise.materialStock.entries) {
          expect(
            entry.value,
            greaterThanOrEqualTo(0.0),
            reason: 'Материал ${entry.key} не должен уходить в минус',
          );
        }

        // 2. Initial material stocks are intact
        expect(sim.enterprise.materialStock['flour'], 400.0);
        expect(sim.enterprise.materialStock['butter'], 20.0);
        expect(sim.enterprise.materialStock['sugar'], 50.0);
        expect(sim.enterprise.materialStock['eggs'], 360.0);
        expect(sim.enterprise.materialStock['other_raw'], 20.0);
        expect(sim.enterprise.materialStock['packaging'], 2000.0);

        // 3. Invariants hold: Assets == Liabilities + Equity
        sim.enterprise.assertInvariants();

        // Date advanced by 60 days
        expect(sim.enterprise.dayIndex, 60);
        expect(sim.enterprise.currentDate, const SimDate(2026, 3, 2));
      },
    );

    test(
      'manual order of flour: arrives in 2 days, posts Dt 10/18 Ct 60, paid in 14 days Dt 60 Ct 51',
      () {
        final sim = Simulation.fromPreset(seed: 42);
        sim.enterprise.isAutoOrderEnabled = false;
        for (final p in sim.enterprise.preset.products) {
          sim.enterprise.productionPlan[p.id] = 0;
        }

        // Day 0: Order 500 kg flour on 2026-01-01
        // Flour: priceNet = 1.15 Br, 10% VAT
        // 500 kg * 1.15 Br = 575.00 Br (57 500 kopecks) net
        // VAT 10% = 57.50 Br (5 750 kopecks)
        // Total gross = 632.50 Br (63 250 kopecks)
        final order = sim.enterprise.orderMaterial(
          materialId: 'flour',
          quantity: 500.0,
        );

        expect(order.deliveryDate, const SimDate(2026, 1, 3));
        expect(order.paymentDueDate, const SimDate(2026, 1, 17)); // 3 + 14 = 17
        expect(order.totalCostNet, const Money(57500));
        expect(order.vatAmount, const Money(5750));
        expect(order.totalCostGross, const Money(63250));

        // Day 1: Step 2026-01-01 -> advances to 2026-01-02
        sim.step();
        expect(sim.enterprise.materialStock['flour'], 400.0);
        expect(order.isDelivered, isFalse);

        // Day 2: Step 2026-01-02 -> advances to 2026-01-03
        sim.step();
        expect(sim.enterprise.materialStock['flour'], 400.0);
        expect(order.isDelivered, isFalse);

        // Day 3: Step 2026-01-03 -> delivery arrives today on morning of 2026-01-03!
        sim.step();
        expect(order.isDelivered, isTrue);
        // Flour stock increased by 500 kg
        expect(sim.enterprise.materialStock['flour'], 900.0);

        // Verify delivery postings: Dt 10 Kt 60 (575.00 Br) and Dt 18 Kt 60 (57.50 Br)
        final bal10 = sim.enterprise.ledger.getBalance(Account.a10);
        // Initial 1 255.80 + 575.00 = 1 830.80 Br
        expect(bal10.debit, const Money(125580 + 57500));

        final bal18 = sim.enterprise.ledger.getBalance(Account.a18);
        // Входной НДС на сч. 18: мука (57.50 Br) + маркетинг 1 января 20% (60.00 Br) = 117.50 Br (11 750 коп.) (F01, §11.6)
        expect(bal18.debit, const Money(11750));

        final bal60 = sim.enterprise.ledger.getBalance(Account.a60);
        expect(bal60.credit, const Money(63250)); // Debt to supplier
        expect(order.isPaid, isFalse);

        // Advance to day before payment (2026-01-16)
        // Current date is 2026-01-04, so 12 steps to reach 2026-01-16
        sim.runDays(12);
        expect(sim.enterprise.currentDate, const SimDate(2026, 1, 16));
        expect(order.isPaid, isFalse);
        expect(
          sim.enterprise.ledger.getBalance(Account.a60).credit,
          const Money(63250),
        );

        // Advance through payment day (2026-01-17)
        sim.step();
        expect(sim.enterprise.currentDate, const SimDate(2026, 1, 17));
        sim.step(); // runs 2026-01-17, where payment is executed
        expect(order.isPaid, isTrue);

        // Debt to supplier is cleared (Dt 60 Kt 51)
        expect(
          sim.enterprise.ledger.getBalance(Account.a60).credit,
          Money.zero,
        );
        expect(sim.enterprise.ledger.getBalance(Account.a60).debit, Money.zero);

        // Balance sheet remains strictly balanced
        sim.enterprise.assertInvariants();
      },
    );

    test(
      'prepayment order (butter): paid immediately on order day Dt 60 Ct 51, arrives in 1 day',
      () {
        final sim = Simulation.fromPreset(seed: 42);
        sim.enterprise.isAutoOrderEnabled = false;
        for (final p in sim.enterprise.preset.products) {
          sim.enterprise.productionPlan[p.id] = 0;
        }

        // Butter: 20 kg, priceNet = 18.00 Br, 10% VAT, delivery 1 day, prepayment
        // Net = 360.00 Br, VAT = 36.00 Br, Gross = 396.00 Br
        final order = sim.enterprise.orderMaterial(
          materialId: 'butter',
          quantity: 20.0,
        );

        expect(order.deliveryDate, const SimDate(2026, 1, 2));
        // Paid immediately on order day
        expect(order.isPaid, isTrue);

        // Day 1: Step 2026-01-01
        sim.step();
        expect(order.isDelivered, isFalse);

        // Day 2: Step 2026-01-02 (delivery day)
        sim.step();
        expect(order.isDelivered, isTrue);
        expect(sim.enterprise.materialStock['butter'], 40.0);

        // Supplier account 60 is fully balanced
        expect(
          sim.enterprise.ledger.getBalance(Account.a60).credit,
          Money.zero,
        );
        expect(sim.enterprise.ledger.getBalance(Account.a60).debit, Money.zero);

        // VAT is on 18: butter (36.00 Br) + marketing 20% VAT on Jan 1 (60.00 Br) = 96.00 Br (F01, §11.6)
        expect(
          sim.enterprise.ledger.getBalance(Account.a18).debit,
          const Money(9600),
        );

        sim.enterprise.assertInvariants();
      },
    );

    test('auto-ordering triggers when stock drops to or below ROP (§8)', () {
      final sim = Simulation.fromPreset(seed: 42);

      // Sugar initial stock is 50 kg.
      // Daily consumption = 295*0.010 + 250*0.012 + 105*0.005 = 6.475 kg/day.
      // ROP = (2 + 2) * 6.475 = 25.9 kg.
      // Artificial drop of sugar stock to 20 kg (<= 25.9 kg):
      sim.enterprise.materialStock['sugar'] = 20.0;

      // Running 1 step triggers DayStartSystem auto-order for sugar
      sim.step();

      final sugarOrders = sim.enterprise.orders
          .where((o) => o.materialId == 'sugar')
          .toList();
      expect(sugarOrders.isNotEmpty, isTrue);
      // Min batch for sugar is 50 kg, target stock is 7 * 6.475 = 45.325 kg.
      // Deficit = 45.325 - 20 = 25.325 kg < minBatch (50 kg) -> order is 50 kg
      expect(sugarOrders.last.quantity, 50.0);
    });
  });
}
