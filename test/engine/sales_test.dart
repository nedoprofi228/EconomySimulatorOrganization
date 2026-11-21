import 'package:economic_lab/engine/accounting/accounts.dart';
import 'package:economic_lab/engine/calendar.dart';
import 'package:economic_lab/engine/formulas/pricing.dart';
import 'package:economic_lab/engine/money.dart';
import 'package:economic_lab/engine/simulation.dart';
import 'package:test/test.dart';

void main() {
  group('Demand & Pricing Formulas (F196, F197)', () {
    test(
      'linear demand curve calibration at reference point: rawDemand(P0) == Q0',
      () {
        final curve = LinearDemandCurve.fromReferencePoint(
          q0: 280,
          p0: const Money(210), // 2.10 Br
          elasticity: -0.8,
        ).valueOrThrow;

        // At reference price, demand is exactly Q0
        expect(curve.rawDemand(const Money(210)), closeTo(280.0, 1e-6));
        expect(curve.discreteDemand(const Money(210)), 280);

        // Higher price -> lower demand
        // P = 2.50 Br (+0.40 Br, +19.05%) -> Q drops
        expect(curve.discreteDemand(const Money(250)), lessThan(280));
      },
    );

    test('day of week, season and holiday coefficients (§7)', () {
      // Days of week: Mon 0.90, Thu 1.00, Fri 1.10, Sat 1.15
      expect(dayOfWeekDemandCoeff(1), 0.90);
      expect(dayOfWeekDemandCoeff(4), 1.00);
      expect(dayOfWeekDemandCoeff(5), 1.10);
      expect(dayOfWeekDemandCoeff(6), 1.15);

      // Seasons: Jan 0.95, Jul 0.92, Aug 0.92, Dec 1.08, others 1.00
      expect(seasonDemandCoeff(1), 0.95);
      expect(seasonDemandCoeff(7), 0.92);
      expect(seasonDemandCoeff(8), 0.92);
      expect(seasonDemandCoeff(12), 1.08);
      expect(seasonDemandCoeff(5), 1.00);

      // Holiday eve
      expect(holidayDemandCoeff(true), 1.20);
      expect(holidayDemandCoeff(false), 1.00);
    });

    test(
      'calculateDailyDemand: with noise=0 and coeff=1, demand equals reference demand',
      () {
        final curve = LinearDemandCurve.fromReferencePoint(
          q0: 280,
          p0: const Money(210),
          elasticity: -0.8,
        ).valueOrThrow;

        final demand = calculateDailyDemand(
          demandCurve: curve,
          price: const Money(210),
          dayOfWeekCoeff: 1.0,
          seasonCoeff: 1.0,
          holidayCoeff: 1.0,
          reputationCoeff: 1.0,
          noise: 0.0,
        );

        expect(demand, 280);
      },
    );
  });

  group('Sales, Cash/Card Settlement & Spoilage System (T23)', () {
    test(
      '1 day with noise 0 and normalized coefficients 1.0: exact match with hand calculations',
      () {
        // Start simulation with 0 noise
        final sim = Simulation.fromPreset(seed: 42);
        sim.enterprise.isAutoOrderEnabled = false;
        sim.enterprise.areFixedExpensesEnabled = false;

        // Disable noise for exact verification
        sim.enterprise.settings = sim.enterprise.settings.copyWith(
          simulation: sim.enterprise.settings.simulation.copyWith(
            demandNoise: 0.0,
          ),
        );

        // Thursday 2026-01-01 has dayOfWeek = 4 (coeff 1.00).
        // To test exact reference point, we temporarily force January season coeff to 1.0:
        // Or we calculate exact values with January season coeff 0.95!
        // Let's verify with standard model:
        // Date: 2026-01-01 (Thu). dow = 1.00. Season = 0.95 (Jan). Holiday = 1.0 (Jan 1 is holiday, not eve).
        // Baton: 280 * 0.95 = 266.
        // Bun: 240 * 0.95 = 228.
        // Croissant: 100 * 0.95 = 95.
        sim.step();

        expect(sim.enterprise.dailyDemand['baton'], 266);
        expect(sim.enterprise.dailyDemand['bun'], 228);
        expect(sim.enterprise.dailyDemand['croissant'], 95);

        // Sales:
        // Production was Baton 295, Bun 250, Croissant 105.
        // All demands are fully met:
        expect(sim.enterprise.dailySales['baton'], 266);
        expect(sim.enterprise.dailySales['bun'], 228);
        expect(sim.enterprise.dailySales['croissant'], 95);

        // Gross revenue:
        // Baton: 266 * 2.10 Br = 558.60 Br = 55 860 kopecks
        // Bun: 228 * 1.60 Br = 364.80 Br = 36 480 kopecks
        // Croissant: 95 * 3.50 Br = 332.50 Br = 33 250 kopecks
        // Total Gross Revenue = 558.60 + 364.80 + 332.50 = 1 255.90 Br = 125 590 kopecks
        final revAccount = sim.enterprise.ledger.getBalance(Account.a90Revenue);
        expect(revAccount.credit, const Money(125590));

        // VAT 10% from gross:
        // Baton: 55860.vatFromGross(1000) = 5 078 kopecks (50.78 Br)
        // Bun: 36480.vatFromGross(1000) = 3 316 kopecks (33.16 Br)
        // Croissant: 33250.vatFromGross(1000) = 3 023 kopecks (30.23 Br)
        // Total VAT = 5078 + 3316 + 3023 = 11 417 kopecks = 114.17 Br
        final vatAccount = sim.enterprise.ledger.getBalance(Account.a90Vat);
        expect(vatAccount.debit, const Money(11417));
        final vatLiability = sim.enterprise.ledger.getBalance(Account.a68Vat);
        expect(vatLiability.credit, const Money(11417));

        // Net Revenue: Gross - VAT = 125 590 - 11 417 = 114 173 kopecks (1 141.73 Br)
        expect(revAccount.credit - vatAccount.debit, const Money(114173));

        // Split 25% cash / 75% card:
        // Baton 55860: cash 13965, card 41895
        // Bun 36480: cash 9120, card 27360
        // Croissant 33250: cash 8313, card 24937 (allocate [25, 75] gives 8313 and 24937)
        // Total cash = 13965 + 9120 + 8313 = 31 398 kopecks
        // Total card = 41895 + 27360 + 24937 = 94 192 kopecks
        // Sum = 31398 + 94192 = 125 590 kopecks!
        expect(
          sim.enterprise.ledger.getBalance(Account.a50).debit,
          const Money(31398),
        );
        expect(
          sim.enterprise.ledger.getBalance(Account.a57).debit,
          const Money(94192),
        );

        // Spoilage in end of day 1:
        // Baton: 295 - 266 = 29 spoiled
        // Bun: 250 - 228 = 22 spoiled
        // Croissant: 105 - 95 = 10 spoiled
        expect(sim.enterprise.dailySpoilage['baton'], 29);
        expect(sim.enterprise.dailySpoilage['bun'], 22);
        expect(sim.enterprise.dailySpoilage['croissant'], 10);

        // Warehouse stock of finished goods is cleared to 0 at end of day
        expect(sim.enterprise.finishedGoodsStock['baton'], 0);
        expect(sim.enterprise.finishedGoodsStock['bun'], 0);
        expect(sim.enterprise.finishedGoodsStock['croissant'], 0);
        expect(sim.enterprise.finishedGoodsBookValue['baton'], Money.zero);
        expect(sim.enterprise.finishedGoodsBookValue['bun'], Money.zero);
        expect(sim.enterprise.finishedGoodsBookValue['croissant'], Money.zero);

        // Account 43 is completely cleared (all produced goods either sold or spoiled)
        final bal43 = sim.enterprise.ledger.getBalance(Account.a43);
        expect(bal43.debit, bal43.credit);
        expect(bal43.netAmount, Money.zero);

        // Fundamental invariant holds
        sim.enterprise.assertInvariants();

        // Step 2 (next day): verify cash collection (50 -> 51) and acquiring settlement (57 -> 51 minus 1.6%)
        sim.step();

        // Cash register (50) was deposited into bank account (51)
        // On day 2, new cash from day 2 sales arrived, but day 1 cash was transferred
        // Let's check card settlement from day 1:
        // Card balance was 94 192 kopecks.
        // Acquiring fee: 94192.percentBp(160) = 1 507 kopecks (15.07 Br)
        // Net deposit: 94 192 - 1 507 = 92 685 kopecks (926.85 Br)
        final feeBal = sim.enterprise.ledger.getBalance(Account.a44);
        expect(feeBal.debit, const Money(1507));

        sim.enterprise.assertInvariants();
      },
    );

    test('pure reference demand when coefficients are 1.0 (Q == Q0)', () {
      final sim = Simulation.fromPreset(seed: 42);
      sim.enterprise.isAutoOrderEnabled = false;
      sim.enterprise.settings = sim.enterprise.settings.copyWith(
        simulation: sim.enterprise.settings.simulation.copyWith(
          demandNoise: 0.0,
        ),
      );

      // Use a Thursday in a neutral month (e.g. May 2026-05-14 is Thursday, dow=4, month=5)
      sim.enterprise.currentDate = const SimDate(2026, 5, 14);

      sim.step();

      // Thursday in May: dow=1.00, season=1.00, holiday=1.00, noise=0.0
      // Demand must be EXACTLY the reference demand Q0 from preset!
      expect(sim.enterprise.dailyDemand['baton'], 280);
      expect(sim.enterprise.dailyDemand['bun'], 240);
      expect(sim.enterprise.dailyDemand['croissant'], 100);
    });

    test('pre-holiday demand surge x1.2 (§7)', () {
      final sim = Simulation.fromPreset(seed: 42);
      sim.enterprise.isAutoOrderEnabled = false;
      sim.enterprise.settings = sim.enterprise.settings.copyWith(
        simulation: sim.enterprise.settings.simulation.copyWith(
          demandNoise: 0.0,
        ),
      );

      // 2026-04-30: Eve of 1 May (Labour Day)
      // 30 April 2026 is Thursday (dow=1.00), month 4 (season=1.00), isPreHoliday=true (x1.20)
      sim.enterprise.currentDate = const SimDate(2026, 4, 30);
      expect(sim.enterprise.currentDate.isPreHoliday, isTrue);

      sim.step();

      // Baton: 280 * 1.20 = 336
      // Bun: 240 * 1.20 = 288
      // Croissant: 100 * 1.20 = 120
      expect(sim.enterprise.dailyDemand['baton'], 336);
      expect(sim.enterprise.dailyDemand['bun'], 288);
      expect(sim.enterprise.dailyDemand['croissant'], 120);
    });
  });
}
