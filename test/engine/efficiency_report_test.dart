import 'package:economic_lab/engine/money.dart';
import 'package:economic_lab/engine/reports/efficiency_report.dart';
import 'package:economic_lab/engine/settings/sim_settings.dart';
import 'package:economic_lab/engine/simulation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('E02: EfficiencyReport engine calculations', () {
    test(
      '65-day simulation without noise: January & February closed reports, DuPont & F080 identities, MTD March',
      () {
        final defaults = SimSettings.defaults();
        final settings = defaults.copyWith(
          simulation: defaults.simulation.copyWith(
            demandNoise: 0.0,
            purchaseInflationYearly: 0.0,
          ),
        );
        final sim = Simulation.fromPreset(
          settings: settings,
          seed: 42,
          registerEvents: false,
        );

        sim.runDays(65);
        expect(sim.enterprise.monthlyReports.length, equals(2));

        // 1. Закрытый Январь (index = 0)
        final jan = buildEfficiencyReport(
          enterprise: sim.enterprise,
          monthlyReportIndex: 0,
        );
        expect(jan.isClosedMonth, isTrue);
        expect(jan.hasPreviousPeriod, isFalse);
        expect(jan.deltaVsPrevious, isNull);
        expect(jan.annualizationFactor, equals(12.0));

        // ROS (опер.) ~ 9%..12%, и Rпрод > ROS
        expect(jan.profitability.rosOperating.isDefined, isTrue);
        expect(
          jan.profitability.rosOperating.valueOrThrow,
          inInclusiveRange(7.0, 14.0),
        );
        expect(jan.profitability.productProfitability.isDefined, isTrue);
        expect(
          jan.profitability.productProfitability.valueOrThrow,
          greaterThan(jan.profitability.rosOperating.valueOrThrow),
        );

        // Пирамида Дюпона: dupont.roePercent == roeAnnualized в пределах 0.15 п.п.
        expect(jan.profitability.dupont.isDefined, isTrue);
        expect(jan.profitability.roeAnnualized.isDefined, isTrue);
        final dupontVal = jan.profitability.dupont.valueOrThrow;
        expect(
          (dupontVal.roePercent - jan.profitability.roeAnnualized.valueOrThrow)
              .abs(),
          lessThan(0.15),
        );
        expect(
          (dupontVal.assetTurnover -
                  jan.resources.assetTurnoverAnnual.valueOrThrow)
              .abs(),
          lessThan(0.001),
        );

        // Тождество F080: Фо == (Выручка_на_1_чел * 12) / Фв в пределах 0.05
        expect(jan.resources.capitalProductivityAnnual.isDefined, isTrue);
        expect(jan.labor.revenuePerEmployee.isDefined, isTrue);
        expect(jan.resources.capitalLaborRatio.isDefined, isTrue);
        final ptAnnualByn =
            jan.labor.revenuePerEmployee.valueOrThrow.toByn() * 12.0;
        final fvByn = jan.resources.capitalLaborRatio.valueOrThrow.toByn();
        expect(
          (jan.resources.capitalProductivityAnnual.valueOrThrow -
                  (ptAnnualByn / fvByn))
              .abs(),
          lessThan(0.05),
        );

        // Взаимная обратность: Фо * Фе ≈ 1.0, Мо * Ме ≈ 1.0
        expect(
          jan.resources.capitalProductivityAnnual.valueOrThrow *
              jan.resources.capitalIntensity.valueOrThrow,
          closeTo(1.0, 0.0001),
        );
        expect(jan.resources.materialProductivity.isDefined, isTrue);
        expect(jan.resources.materialIntensity.isDefined, isTrue);
        expect(
          jan.resources.materialProductivity.valueOrThrow *
              jan.resources.materialIntensity.valueOrThrow,
          closeTo(1.0, 0.0001),
        );

        // Ассортиментный анализ: 3 продукта, сумма долей ≈ 100%
        expect(jan.products.length, equals(3));
        final shareSum = jan.products.fold<double>(
          0.0,
          (sum, p) => sum + p.revenueSharePercent.valueOrThrow,
        );
        expect(shareSum, closeTo(100.0, 0.01));
        for (final prod in jan.products) {
          expect(prod.soldQty, greaterThan(0));
          expect(prod.marginPercent.isDefined, isTrue);
          expect(prod.directMarkupPercent.isDefined, isTrue);
          expect(prod.marginPerBakerMinute.isDefined, isTrue);
          expect(prod.marginPerOvenUnit.isDefined, isTrue);
        }

        // Устойчивость РБ
        expect(jan.solvency.k3LiabilitiesToAssets.isDefined, isTrue);
        expect(jan.solvency.k3LiabilitiesToAssets.valueOrThrow, lessThan(0.85));
        expect(jan.solvency.autonomyRatio.isDefined, isTrue);
        expect(jan.solvency.autonomyRatio.valueOrThrow, greaterThan(0.5));
        expect(jan.solvency.ebitda > Money.zero, isTrue);
        expect(jan.solvency.financialLeverageEffect.isDefined, isTrue);
        expect(jan.solvency.taxBurdenPercent.isDefined, isTrue);

        // 2. Закрытый Февраль (index = 1): есть прошлый период, дельты и индексы труда
        final feb = buildEfficiencyReport(
          enterprise: sim.enterprise,
          monthlyReportIndex: 1,
        );
        expect(feb.isClosedMonth, isTrue);
        expect(feb.hasPreviousPeriod, isTrue);
        expect(feb.deltaVsPrevious, isNotNull);
        expect(feb.deltaVsPrevious!.rosOperatingDeltaPp, isNotNull);
        expect(feb.workingCapital.relativeCapitalRelease.isDefined, isTrue);
        expect(feb.labor.productivityIndexVsPrev.isDefined, isTrue);
        expect(feb.labor.wageIndexVsPrev.isDefined, isTrue);
        expect(feb.labor.advanceRatio.isDefined, isTrue);
        expect(feb.labor.relativePayrollSaving.isDefined, isTrue);

        // 3. Текущий незакрытый месяц Март (MTD, monthlyReportIndex = null)
        final marMtd = buildEfficiencyReport(enterprise: sim.enterprise);
        expect(marMtd.isClosedMonth, isFalse);
        expect(marMtd.hasPreviousPeriod, isTrue);
        expect(marMtd.periodDays, greaterThan(0));
        expect(
          marMtd.annualizationFactor,
          closeTo(365.0 / marMtd.periodDays, 0.0001),
        );
        expect(marMtd.profitability.rosOperating.isDefined, isTrue);
      },
    );

    test(
      'Day 0 boundary case (zero sales): no exceptions and revenue-denominator ratios are FormulaResult.undefined',
      () {
        final sim = Simulation.fromPreset(seed: 42, registerEvents: false);
        final day0 = buildEfficiencyReport(enterprise: sim.enterprise);

        expect(day0.isClosedMonth, isFalse);
        expect(day0.periodDays, equals(0));
        expect(day0.annualizationFactor, equals(0.0));
        expect(day0.profitability.rosOperating.isUndefined, isTrue);
        expect(day0.profitability.rosNet.isUndefined, isTrue);
        expect(day0.profitability.productProfitability.isUndefined, isTrue);
        expect(day0.profitability.dupont.isUndefined, isTrue);
        expect(day0.resources.capitalIntensity.isUndefined, isTrue);
        expect(day0.workingCapital.turnoverDurationDays.isUndefined, isTrue);
        expect(day0.workingCapital.dioDays.isUndefined, isTrue);
        expect(day0.solvency.taxBurdenPercent.isUndefined, isTrue);
        expect(day0.products.length, equals(3));
        for (final p in day0.products) {
          expect(p.soldQty, equals(0));
          expect(p.marginPercent.isUndefined, isTrue);
          expect(p.marginPerBakerMinute.isUndefined, isTrue);
        }
      },
    );
  });
}
