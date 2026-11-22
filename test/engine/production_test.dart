import 'package:economic_lab/engine/accounting/accounts.dart';
import 'package:economic_lab/engine/formulas/production.dart';
import 'package:economic_lab/engine/money.dart';
import 'package:economic_lab/engine/simulation.dart';
import 'package:test/test.dart';

void main() {
  group('Production Formulas (F008-F028, F192)', () {
    test('F008: calendar time fund', () {
      expect(calendarTimeFundHours(30), 720);
      expect(calendarTimeFundHours(365), 8760);
      expect(calendarTimeFundHours(0), 0);
    });

    test('F009, F010: regime and effective time funds', () {
      // 21 working days, 8 hours, 2 shifts, 1 pre-holiday reduction hour
      final regime = regimeTimeFundHours(
        workingDays: 21,
        hoursPerShift: 8.0,
        shiftsCount: 2,
        preHolidayReductionHours: 1,
      );
      expect(regime, 335); // 21 * 8 * 2 - 1 = 336 - 1 = 335

      final effective = effectiveTimeFundHours(
        regimeFundHours: regime,
        plannedMaintenanceHours: 15,
      );
      expect(effective, 320);
    });

    test('F011-F016: capacity and machine count', () {
      final m1 = singleMachineCapacity(
        hourlyProductivity: 50.0,
        annualFundHours: 2000.0,
      );
      expect(m1, 100000.0);

      final mIn = initialTotalCapacity(
        initialMachineCount: 3,
        singleCapacity: m1,
      );
      expect(mIn, 300000.0);

      final nEnd = endingMachineCount(
        initialCount: 3,
        addedCount: 2,
        retiredCount: 1,
      );
      expect(nEnd, 4);

      final mOut = endingTotalCapacity(
        endingMachineCount: nEnd,
        singleCapacity: m1,
      );
      expect(mOut, 400000.0);

      final nAvg = averageAnnualMachineCount(
        initialCount: 3,
        additions: [(count: 2, monthsOperated: 6)], // 2 * 6/12 = 1.0
        retirements: [(count: 1, monthsNotOperated: 3)], // 1 * 3/12 = 0.25
      );
      expect(nAvg, 3.75);
    });

    test('F018: capacity utilization rate', () {
      final res = capacityUtilizationRate(
        actualOutput: 80000.0,
        averageCapacity: 100000.0,
      );
      expect(res.isDefined, isTrue);
      expect(res.valueOrThrow, closeTo(0.8, 1e-6));

      final undefinedRes = capacityUtilizationRate(
        actualOutput: 100.0,
        averageCapacity: 0.0,
      );
      expect(undefinedRes.isDefined, isFalse);
    });

    test('F021, F022: capacity deficit and additional machines', () {
      final deficit = capacityDeficit(
        orderQuantity: 120000,
        feasibleCapacity: 100000,
      );
      expect(deficit, 20000);

      // Deficit 20 000, machine capacity 10 000, utilization 0.8, full year (12m)
      // Denom = 10000 * 0.8 * 1.0 = 8000
      // ceil(20000 / 8000) = ceil(2.5) = 3
      final nAdd = requiredAdditionalMachines(
        deficitQuantity: deficit,
        newMachineCapacity: 10000.0,
        utilizationCoeff: 0.8,
      );
      expect(nAdd, 3);
    });

    test('F192: daily production limit bottleneck', () {
      final q = calculateDailyProductionLimit(
        plan: 300,
        capacityLimit: 500,
        laborLimit: 400,
        availableStock: {'flour': 100.0, 'water': 50.0},
        consumptionNorms: {'flour': 0.25, 'water': 0.10},
      );
      // Flour allows: 100 / 0.25 = 400
      // Water allows: 50 / 0.10 = 500
      // Min of (300, 500, 400, 400, 500) = 300 (plan is bottleneck)
      expect(q, 300);

      // Raw material is bottleneck
      final qMat = calculateDailyProductionLimit(
        plan: 300,
        capacityLimit: 500,
        laborLimit: 400,
        availableStock: {'flour': 50.0, 'water': 50.0},
        consumptionNorms: {'flour': 0.25, 'water': 0.10},
      );
      // Flour allows: 50 / 0.25 = 200 -> bottleneck is 200
      expect(qMat, 200);

      // Missing raw material (0) -> output 0
      final qZero = calculateDailyProductionLimit(
        plan: 300,
        capacityLimit: 500,
        laborLimit: 400,
        availableStock: {'flour': 0.0, 'water': 50.0},
        consumptionNorms: {'flour': 0.25, 'water': 0.10},
      );
      expect(qZero, 0);
    });
  });

  group('Production System in Simulation (T22)', () {
    test(
      'normal day: 100% plan produced, Dt 43 Kt 10 & Dt 43 Kt 76, invariants hold',
      () {
        final sim = Simulation.fromPreset(seed: 42);
        sim.enterprise.isAutoOrderEnabled = false;

        // Before step: finished goods are 0
        expect(sim.enterprise.finishedGoodsStock['baton'], 0);
        expect(sim.enterprise.finishedGoodsStock['bun'], 0);
        expect(sim.enterprise.finishedGoodsStock['croissant'], 0);

        // Run 1 day
        sim.step();

        // Baton: 295, Bun: 250, Croissant: 105 produced today
        expect(sim.enterprise.lastDailyProduction['baton'], 295);
        expect(sim.enterprise.lastDailyProduction['bun'], 250);
        expect(sim.enterprise.lastDailyProduction['croissant'], 105);

        // Check materials consumed:
        // Flour: 400 - (295*0.260 + 250*0.060 + 105*0.035) = 400 - 95.375 = 304.625 kg
        expect(sim.enterprise.materialStock['flour'], closeTo(304.625, 1e-5));
        // Butter: 20 - (295*0.005 + 250*0.008 + 105*0.025) = 20 - 6.1 = 13.9 kg
        expect(sim.enterprise.materialStock['butter'], closeTo(13.9, 1e-5));
        // Sugar: 50 - (295*0.010 + 250*0.012 + 105*0.005) = 50 - 6.475 = 43.525 kg
        expect(sim.enterprise.materialStock['sugar'], closeTo(43.525, 1e-5));
        // Eggs: 360 - (0 + 250*0.2 + 105*0.2) = 360 - 71 = 289 pcs
        expect(sim.enterprise.materialStock['eggs'], closeTo(289.0, 1e-5));
        // Packaging: 2000 - 650 = 1350 pcs
        expect(
          sim.enterprise.materialStock['packaging'],
          closeTo(1350.0, 1e-5),
        );

        // Postings:
        // Dt 43 Kt 10 (materials) = 315.71 Br = 31 571 kopecks
        // Dt 43 Kt 76 (electricity 104.25 kWh @ 0.30 Br) = 31.28 Br = 3 128 kopecks
        expect(
          sim.enterprise.ledger.getDebitTurnover(Account.a43),
          const Money(31571 + 3128),
        );
        expect(
          sim.enterprise.ledger.getBalance(Account.a43).netAmount,
          Money.zero,
        );

        final bal10 = sim.enterprise.ledger.getBalance(Account.a10);
        expect(bal10.netAmount, const Money(125580 - 31571));

        final bal76 = sim.enterprise.ledger.getBalance(Account.a76);
        // Электроэнергия 31.28 Br + входной НДС 20% 6.26 Br = 37.54 Br (3 754 коп.) (§11.2, F01)
        expect(bal76.credit, const Money(3754));

        // Strict balance invariant: Assets == Liabilities + Equity
        sim.enterprise.assertInvariants();
      },
    );

    test(
      'mixer breakdown: output is 0, no materials consumed, no goods added',
      () {
        final sim = Simulation.fromPreset(seed: 42);
        sim.enterprise.isAutoOrderEnabled = false;

        // Mixer broke down! (§11.4: "без него выпуск 0")
        sim.enterprise.brokenEquipment.add('mixer');

        sim.step();

        expect(sim.enterprise.finishedGoodsStock['baton'], 0);
        expect(sim.enterprise.finishedGoodsStock['bun'], 0);
        expect(sim.enterprise.finishedGoodsStock['croissant'], 0);

        // Raw materials remain completely intact
        expect(sim.enterprise.materialStock['flour'], 400.0);
        expect(sim.enterprise.materialStock['butter'], 20.0);

        // Account 43 is zero
        expect(sim.enterprise.ledger.getBalance(Account.a43).debit, Money.zero);

        sim.enterprise.assertInvariants();
      },
    );

    test('oven breakdown: output is 0', () {
      final sim = Simulation.fromPreset(seed: 42);
      sim.enterprise.isAutoOrderEnabled = false;

      // Oven broke down
      sim.enterprise.brokenEquipment.add('oven');

      sim.step();

      expect(sim.enterprise.finishedGoodsStock['baton'], 0);
      expect(sim.enterprise.finishedGoodsStock['bun'], 0);
      expect(sim.enterprise.finishedGoodsStock['croissant'], 0);

      sim.enterprise.assertInvariants();
    });

    test(
      'proofer breakdown: oven capacity halved to 330 units, production scaled down',
      () {
        final sim = Simulation.fromPreset(seed: 42);
        sim.enterprise.isAutoOrderEnabled = false;

        // Proofer broke down! (§11.4: "при поломке мощность −50%")
        sim.enterprise.brokenEquipment.add('proofer');

        sim.step();

        // Planned oven units: 295*1.0 + 250*0.4 + 105*0.5 = 447.5
        // Available oven capacity: 660 * 0.5 = 330
        // Ratio = 330 / 447.5 ≈ 0.7374
        // Baton: floor(295 * 330 / 447.5) = 217
        // Bun: floor(250 * 330 / 447.5) = 184
        // Croissant: floor(105 * 330 / 447.5) = 77
        expect(sim.enterprise.lastDailyProduction['baton'], 217);
        expect(sim.enterprise.lastDailyProduction['bun'], 184);
        expect(sim.enterprise.lastDailyProduction['croissant'], 77);

        // Total oven units used: 217*1.0 + 184*0.4 + 77*0.5 = 329.1 <= 330
        final totalOvenUnits = 217 * 1.0 + 184 * 0.4 + 77 * 0.5;
        expect(totalOvenUnits, lessThanOrEqualTo(330.0));

        sim.enterprise.assertInvariants();
      },
    );

    test(
      'shortage of single material: only affected products stop or reduce',
      () {
        final sim = Simulation.fromPreset(seed: 42);
        sim.enterprise.isAutoOrderEnabled = false;

        // Eggs are written off (spoilage/loss):
        // Baton requires NO eggs (norm = 0.0).
        // Bun and Croissant require eggs (norm = 0.2).
        final eggsCost = sim.enterprise.materialBookValue['eggs']!;
        sim.enterprise.ledger.post(
          date: sim.enterprise.currentDate,
          debit: Account.a90Spoilage,
          credit: Account.a10,
          amount: eggsCost,
          description: 'Списание испорченных яиц',
        );
        sim.enterprise.materialStock['eggs'] = 0.0;
        sim.enterprise.materialBookValue['eggs'] = Money.zero;

        sim.step();

        // Baton is produced at full plan (295)
        expect(sim.enterprise.lastDailyProduction['baton'], 295);

        // Bun and Croissant cannot be produced without eggs
        expect(sim.enterprise.lastDailyProduction['bun'], 0);
        expect(sim.enterprise.lastDailyProduction['croissant'], 0);

        // Invariants strictly hold
        sim.enterprise.assertInvariants();
      },
    );

    test(
      'shortage of all-product material (flour = 0): all production stops',
      () {
        final sim = Simulation.fromPreset(seed: 42);
        sim.enterprise.isAutoOrderEnabled = false;

        // Flour is written off:
        final flourCost = sim.enterprise.materialBookValue['flour']!;
        sim.enterprise.ledger.post(
          date: sim.enterprise.currentDate,
          debit: Account.a90Spoilage,
          credit: Account.a10,
          amount: flourCost,
          description: 'Списание испорченной муки',
        );
        sim.enterprise.materialStock['flour'] = 0.0;
        sim.enterprise.materialBookValue['flour'] = Money.zero;

        sim.step();

        expect(sim.enterprise.finishedGoodsStock['baton'], 0);
        expect(sim.enterprise.finishedGoodsStock['bun'], 0);
        expect(sim.enterprise.finishedGoodsStock['croissant'], 0);

        sim.enterprise.assertInvariants();
      },
    );
  });
}
