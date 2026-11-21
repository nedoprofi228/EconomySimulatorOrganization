import 'package:economic_lab/engine/accounting/accounts.dart';
import 'package:economic_lab/engine/accounting/statements.dart';
import 'package:economic_lab/engine/calendar.dart';
import 'package:economic_lab/engine/formulas/fixed_assets.dart';
import 'package:economic_lab/engine/money.dart';
import 'package:economic_lab/engine/simulation.dart';
import 'package:test/test.dart';

void main() {
  group('F215 & F216: Formulas of Equipment Wear and Breakdown (T26)', () {
    test(
      'F215: condition update with daily wear and maintenance restoration',
      () {
        // Normal wear at <=80% load
        final wearNormal = calculateDailyEquipmentWear(loadRatio: 0.68);
        expect(wearNormal, 0.0015);

        // Accelerated wear at >90% load
        final wearHeavy = calculateDailyEquipmentWear(loadRatio: 0.95);
        expect(wearHeavy, closeTo(0.00225, 1e-6));

        // Condition update without restoration
        final c1 = updateEquipmentCondition(
          initialCondition: 1.0,
          dailyWear: 0.0015,
        );
        expect(c1.valueOrThrow, closeTo(0.9985, 1e-6));

        // Condition clamped to 1.0 on restoration
        final cRestored = updateEquipmentCondition(
          initialCondition: 0.98,
          dailyWear: 0.0015,
          repairRestoration: 0.05,
        );
        expect(cRestored.valueOrThrow, 1.0);

        // Condition clamped to 0.0 on extreme wear
        final cZero = updateEquipmentCondition(
          initialCondition: 0.001,
          dailyWear: 0.05,
        );
        expect(cZero.valueOrThrow, 0.0);
      },
    );

    test('F216: breakdown probability based on equipment condition', () {
      // New equipment (condition = 1.0) -> base probability 0.001 (0.1%)
      final pNew = equipmentBreakdownProbability(condition: 1.0);
      expect(pNew.valueOrThrow, closeTo(0.001, 1e-6));

      // Condition 0.8 -> p = 0.001 + 0.02 * (0.2)^2 = 0.001 + 0.0008 = 0.0018
      final p80 = equipmentBreakdownProbability(condition: 0.8);
      expect(p80.valueOrThrow, closeTo(0.0018, 1e-6));

      // Broken / zero condition (0.0) -> p = 0.001 + 0.02 * 1.0 = 0.021 (2.1%)
      final pZero = equipmentBreakdownProbability(condition: 0.0);
      expect(pZero.valueOrThrow, closeTo(0.021, 1e-6));
    });
  });

  group('Depreciation & Fixed Assets System (T26)', () {
    test(
      'January baseline: exactly 950.00 Br depreciation accrued on Jan 31',
      () {
        final sim = Simulation.fromPreset(seed: 42);

        // Run until Jan 30 (day 29): no depreciation yet
        sim.runDays(30);
        expect(sim.currentDate, const SimDate(2026, 1, 31));

        final bal02Before = sim.enterprise.ledger.getBalance(Account.a02);
        expect(bal02Before.credit, Money.zero);

        // Step 31 (Jan 31): last day of month -> depreciation accrual
        sim.step();
        expect(sim.currentDate, const SimDate(2026, 2, 1));

        final bal02After = sim.enterprise.ledger.getBalance(Account.a02);
        // Total monthly depreciation for preset equipment (§11.4):
        // oven: 333.33 + mixer: 166.67 + proofer: 116.67 + fridge: 200.00 + furniture: 133.33 = 950.00 Br
        expect(
          bal02After.credit,
          const Money(95000),
          reason: 'Depreciation on Account 02 must equal exactly 950.00 Br',
        );

        // Check department accounts:
        // fridge (200.00 Br) debited to 44
        // oven, mixer, proofer, furniture (750.00 Br) debited to 26
        final depr26Turnover = sim.enterprise.ledger.postings
            .where((p) => p.debit == Account.a26 && p.credit == Account.a02)
            .fold<Money>(Money.zero, (sum, p) => sum + p.amount);
        final depr44Turnover = sim.enterprise.ledger.postings
            .where((p) => p.debit == Account.a44 && p.credit == Account.a02)
            .fold<Money>(Money.zero, (sum, p) => sum + p.amount);

        expect(depr26Turnover, const Money(75000)); // 750.00 Br
        expect(depr44Turnover, const Money(20000)); // 200.00 Br
        expect(depr26Turnover + depr44Turnover, const Money(95000));

        // Balance Sheet check on Jan 31:
        final bs = generateBalanceSheet(
          sim.enterprise.ledger,
          asOf: const SimDate(2026, 1, 31),
        );
        expect(bs.isBalanced, isTrue);
        expect(bs.fixedAssetsGross, const Money(6500000)); // 65 000.00 Br
        expect(bs.accumulatedDepreciation, const Money(95000)); // 950.00 Br
        expect(bs.fixedAssetsNet, const Money(6500000 - 95000)); // 64 050.00 Br
      },
    );

    test(
      'Equipment condition stays strictly within [0.0, 1.0] over 120 days',
      () {
        final sim = Simulation.fromPreset(seed: 12345);

        for (var d = 0; d < 120; d++) {
          sim.step();
          for (final entry in sim.enterprise.equipmentCondition.entries) {
            expect(
              entry.value,
              greaterThanOrEqualTo(0.0),
              reason: '${entry.key} condition below 0.0 on day $d',
            );
            expect(
              entry.value,
              lessThanOrEqualTo(1.0 + 1e-6),
              reason: '${entry.key} condition above 1.0 on day $d',
            );
          }
        }
      },
    );

    test('Maintenance on day 20 restores condition deterministically', () {
      final sim = Simulation.fromPreset(seed: 42);

      // Advance to day 19
      sim.runDays(19);
      expect(sim.currentDate, const SimDate(2026, 1, 20));

      final condBefore20 = Map<String, double>.from(
        sim.enterprise.equipmentCondition,
      );

      // Execute day 20: maintenance occurs (+0.05)
      sim.step();
      expect(sim.currentDate, const SimDate(2026, 1, 21));

      for (final eq in sim.enterprise.preset.equipment) {
        final before = condBefore20[eq.id]!;
        final after = sim.enterprise.equipmentCondition[eq.id]!;
        // After day 20, condition is restored by +0.05 minus 1 day wear
        expect(after, greaterThan(before));
        expect(after, lessThanOrEqualTo(1.0));
      }
    });

    test(
      'Breakdowns and repairs are 100% reproducible with identical seed',
      () {
        const seed = 777;

        final sim1 = Simulation.fromPreset(seed: seed);
        sim1.runDays(60);

        final sim2 = Simulation.fromPreset(seed: seed);
        sim2.runDays(60);

        expect(
          sim1.enterprise.brokenEquipment,
          sim2.enterprise.brokenEquipment,
        );
        expect(
          sim1.enterprise.equipmentRepairDays,
          sim2.enterprise.equipmentRepairDays,
        );
        for (final eq in sim1.enterprise.preset.equipment) {
          expect(
            sim1.enterprise.equipmentCondition[eq.id],
            sim2.enterprise.equipmentCondition[eq.id],
          );
        }
        expect(sim1.stateHash(), sim2.stateHash());
      },
    );
  });
}
