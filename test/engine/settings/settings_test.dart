import 'package:economic_lab/engine/money.dart';
import 'package:economic_lab/engine/presets/bakery_preset.dart';
import 'package:economic_lab/engine/settings/sim_settings.dart';
import 'package:test/test.dart';

void main() {
  group('SimSettings (T19)', () {
    test('default settings correspond to ECONOMIC_MODEL.md §10', () {
      final s = SimSettings.defaults();

      // Time
      expect(s.time.dayDurationSeconds, 8);
      expect(s.time.pauseOnEvents, isTrue);
      expect(s.time.pauseOnCashGap, isTrue);
      expect(s.time.pauseOnOverdue, isTrue);
      expect(s.time.restoreSpeedAfterDecision, isTrue);

      // Simulation
      expect(s.simulation.seed, 42);
      expect(s.simulation.demandNoise, 0.08);
      expect(s.simulation.eventFrequency, 1.0);
      expect(s.simulation.purchaseInflationYearly, 0.06);

      // Currency
      expect(s.currency.symbol, 'Br');

      // Taxes (§3, §4)
      expect(s.tax.isVatEnabled, isTrue);
      expect(s.tax.vatRateReducedBp, 1000); // 10%
      expect(s.tax.vatRateStandardBp, 2000); // 20%
      expect(s.tax.vatPaymentDay, 22);
      expect(s.tax.incomeTaxRateBp, 2000); // 20%
      expect(s.tax.incomeTaxHighRateBp, 2500); // 25%
      expect(s.tax.lossCarryforward, isTrue);

      // Payroll (§5)
      expect(s.payroll.advanceDay, 20);
      expect(s.payroll.advanceShare, 0.40);
      expect(s.payroll.settlementDay, 5);
      expect(s.payroll.nightShiftBonus, 0.20);
      expect(s.payroll.holidayMultiplier, 2.0);
      expect(s.payroll.minSalary, const Money(85800)); // 858 Br
      expect(s.payroll.fsznEmployerPensionBp, 2800); // 28%
      expect(s.payroll.fsznEmployerSocialBp, 600); // 6%
      expect(s.payroll.fsznEmployeeBp, 100); // 1%
      expect(s.payroll.belgosstrakhBp, 60); // 0.6%
      expect(s.payroll.pitRateBaseBp, 1300); // 13%
      expect(s.payroll.pitRateMidBp, 2500); // 25%
      expect(s.payroll.pitRateHighBp, 3000); // 30%

      // Depreciation (§6)
      expect(
        s.depreciation.fixedAssetThreshold,
        const Money(200000),
      ); // 2000 Br
      expect(s.depreciation.defaultMethod, 'linear');
      expect(s.depreciation.acceleratedCoefficient, 2.0);

      // Accounting & Finance (§7, §10)
      expect(s.accounting.inventoryValuation, 'average');
      expect(s.accounting.costingMethod, 'direct_costing');
      expect(s.finance.refinancingRate, 0.0925);
      expect(s.finance.overdraftLimit, const Money(1000000)); // 10 000 Br
      expect(s.finance.overdraftRate, 0.16);

      // Crisis (§9)
      expect(s.crisis.daysOverdueBeforeCrash, 90);
      expect(
        s.crisis.overdueThresholdAmount,
        const Money(1000000),
      ); // 10 000 Br
      expect(s.crisis.penaltyDailyRateFraction, closeTo(1.0 / 360.0, 1e-6));
    });

    test('round-trip JSON serialization preserves all settings', () {
      final original = SimSettings.defaults();
      final json = original.toJson();
      final restored = SimSettings.fromJson(json);

      expect(
        restored.time.dayDurationSeconds,
        original.time.dayDurationSeconds,
      );
      expect(restored.simulation.seed, original.simulation.seed);
      expect(restored.tax.incomeTaxRateBp, original.tax.incomeTaxRateBp);
      expect(restored.payroll.minSalary, original.payroll.minSalary);
      expect(
        restored.depreciation.fixedAssetThreshold,
        original.depreciation.fixedAssetThreshold,
      );
      expect(restored.finance.overdraftLimit, original.finance.overdraftLimit);
      expect(
        restored.crisis.overdueThresholdAmount,
        original.crisis.overdueThresholdAmount,
      );
    });
  });

  group('BakeryPreset (T19)', () {
    test('initial balance is 85 000.00 Br = 85 000.00 Br (§11.7)', () {
      final preset = BakeryPreset.defaultPreset();

      expect(preset.totalInitialAssets, const Money(8500000));
      expect(preset.totalInitialLiabilitiesAndEquity, const Money(8500000));
      expect(
        preset.totalInitialAssets,
        preset.totalInitialLiabilitiesAndEquity,
      );

      expect(preset.initialFixedAssets, const Money(6500000));
      expect(preset.initialMaterials, const Money(125580));
      expect(preset.initialCash, const Money(1874420));
      expect(preset.initialEquity, const Money(5500000));
      expect(preset.initialLoan, const Money(3000000));
    });

    test('direct costs per unit match §11.2: 0.591 / 0.412 / 0.664 Br', () {
      final preset = BakeryPreset.defaultPreset();

      final batonCost = preset.directCostPerUnit(preset.products[0]);
      final bunCost = preset.directCostPerUnit(preset.products[1]);
      final croissantCost = preset.directCostPerUnit(preset.products[2]);

      expect(batonCost, closeTo(0.591, 0.001));
      expect(bunCost, closeTo(0.412, 0.001));
      expect(croissantCost, closeTo(0.664, 0.001));
    });

    test('equipment monthly depreciation totals 950.00 Br (§11.4)', () {
      final preset = BakeryPreset.defaultPreset();

      expect(preset.totalEquipmentCost, const Money(6500000));
      expect(preset.totalMonthlyDepreciation, const Money(95000)); // 950.00 Br
    });

    test('monthly payroll totals 11 400.00 Br for 8 employees (§11.5)', () {
      final preset = BakeryPreset.defaultPreset();

      expect(preset.totalHeadcount, 8);
      expect(preset.totalMonthlyPayroll, const Money(1140000)); // 11 400.00 Br
    });

    test(
      'bank loan parameters match §11.7 (30 000 Br, 14%, 36 mos, annuity 1 025.33 Br)',
      () {
        final preset = BakeryPreset.defaultPreset();

        expect(preset.loanAmount, const Money(3000000));
        expect(preset.loanAnnualRate, 0.14);
        expect(preset.loanTermMonths, 36);
        expect(preset.loanMonthlyAnnuity, const Money(102533));
      },
    );
  });
}
