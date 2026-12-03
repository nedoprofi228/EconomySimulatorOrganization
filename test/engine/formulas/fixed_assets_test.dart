import 'package:economic_lab/engine/formulas/fixed_assets.dart';
import 'package:economic_lab/engine/money.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Fixed Assets & Depreciation Formulas (T14, F055–F085)', () {
    test(
      'F055: initialCost sums purchase price, delivery, installation, other',
      () {
        final cost = initialCost(
          purchasePrice: Money.parse('10000.00'),
          deliveryCost: Money.parse('500.00'),
          installationCost: Money.parse('300.00'),
          otherCosts: Money.parse('200.00'),
        );
        expect(cost, equals(Money.parse('11000.00')));
      },
    );

    test(
      'F056: residualValue computes cost minus accumulated depreciation',
      () {
        final res = residualValue(
          initialCost: Money.parse('10000.00'),
          accumulatedDepreciation: Money.parse('4000.00'),
        );
        expect(res, equals(Money.parse('6000.00')));

        // Clamped to zero if depreciation exceeds initial cost
        final overDep = residualValue(
          initialCost: Money.parse('10000.00'),
          accumulatedDepreciation: Money.parse('12000.00'),
        );
        expect(overDep, equals(Money.zero));
      },
    );

    test('F057: closingFixedAssets = opening + introduced - disposed', () {
      final closing = closingFixedAssets(
        openingAssets: Money.parse('50000.00'),
        introducedAssets: Money.parse('10000.00'),
        disposedAssets: Money.parse('4000.00'),
      );
      expect(closing, equals(Money.parse('56000.00')));
    });

    test('F058: averageAnnualFixedAssets weighs introduction and disposal', () {
      final avg = averageAnnualFixedAssets(
        openingAssets: Money.parse('100000.00'),
        introduced: [
          (amount: Money.parse('12000.00'), monthsInOperation: 6), // +6 000
        ],
        disposed: [
          (amount: Money.parse('6000.00'), monthsOutOfOperation: 4), // -2 000
        ],
      );
      expect(avg.isDefined, isTrue);
      expect(avg.valueOrThrow, equals(Money.parse('104000.00')));

      // Invalid months
      expect(
        averageAnnualFixedAssets(
          openingAssets: Money.parse('100000.00'),
          introduced: [(amount: Money.parse('1000.00'), monthsInOperation: 13)],
          disposed: [],
        ).isUndefined,
        isTrue,
      );
    });

    test('F059–F062: asset structure and movement ratios', () {
      // F059: Group share
      final share = fixedAssetGroupShare(
        groupCost: Money.parse('25000.00'),
        totalCost: Money.parse('100000.00'),
      );
      expect(share.valueOrNull, closeTo(25.0, 0.0001));

      // F060: Renewal ratio
      final renewal = renewalRatio(
        newAssetsCost: Money.parse('20000.00'),
        closingAssetsCost: Money.parse('100000.00'),
      );
      expect(renewal.valueOrNull, closeTo(0.20, 0.0001));

      // F061: Disposal ratio
      final disposal = disposalRatio(
        disposedAssetsCost: Money.parse('5000.00'),
        openingAssetsCost: Money.parse('100000.00'),
      );
      expect(disposal.valueOrNull, closeTo(0.05, 0.0001));

      // F062: Introduction ratio
      final intro = introductionRatio(
        introducedAssetsCost: Money.parse('15000.00'),
        closingAssetsCost: Money.parse('100000.00'),
      );
      expect(intro.valueOrNull, closeTo(0.15, 0.0001));

      // Zero denominator boundaries
      expect(
        fixedAssetGroupShare(
          groupCost: Money.parse('100.00'),
          totalCost: Money.zero,
        ).isUndefined,
        isTrue,
      );
      expect(
        renewalRatio(
          newAssetsCost: Money.parse('100.00'),
          closingAssetsCost: Money.zero,
        ).isUndefined,
        isTrue,
      );
    });

    test('F063–F067: condition, usage, and obsolescence ratios', () {
      // F063: Wear ratio
      final wear = wearRatio(
        accumulatedDepreciation: Money.parse('30000.00'),
        initialCost: Money.parse('100000.00'),
      );
      expect(wear.valueOrNull, closeTo(0.30, 0.0001));

      // F064: Fitness ratio
      final fitness = fitnessRatio(
        residualValue: Money.parse('70000.00'),
        initialCost: Money.parse('100000.00'),
      );
      expect(fitness.valueOrNull, closeTo(0.70, 0.0001));

      // F065: Service life usage %
      final usage = serviceLifeUsagePercent(
        actualServiceMonths: 24,
        normalServiceMonths: 60,
      );
      expect(usage.valueOrNull, closeTo(40.0, 0.0001));

      // F066: Moral obsolescence form 1
      final obs1 = obsolescenceForm1(
        originalCost: Money.parse('10000.00'),
        replacementCost: Money.parse('8000.00'),
      );
      expect(obs1.valueOrNull, closeTo(20.0, 0.0001));

      // F067: Moral obsolescence form 2
      final obs2 = obsolescenceForm2(
        newProductivity: 150.0,
        oldProductivity: 100.0,
      );
      expect(obs2.valueOrNull, closeTo(33.333333, 0.0001));
    });

    test(
      'F068 & F069: Linear depreciation schedule exact down to the kopeck and >= salvage',
      () {
        // 10 000 Br initial, 1 000 Br salvage, 5 years
        final initial = Money.parse('10000.00');
        final salvage = Money.parse('1000.00');
        const years = 5;

        final rate = linearDepreciationRatePercent(years);
        expect(rate.valueOrNull, closeTo(20.0, 0.0001));

        final scheduleResult = linearDepreciationAnnualSchedule(
          initialCost: initial,
          salvageValue: salvage,
          usefulLifeYears: years,
        );
        expect(scheduleResult.isDefined, isTrue);
        final schedule = scheduleResult.valueOrThrow;
        expect(schedule.length, equals(years));

        var totalDep = Money.zero;
        for (final item in schedule) {
          expect(item.residualValue >= salvage, isTrue);
          totalDep += item.depreciation;
        }

        // Критерий готовности: сумма амортизации за срок = амортизируемая стоимость до копейки
        final depreciable = initial - salvage;
        expect(totalDep, equals(depreciable));
        expect(schedule.last.residualValue, equals(salvage));

        // Неделимая сумма копеек: 1000.00 Br на 3 года (100 000 коп / 3)
        final indivisibleSchedule = linearDepreciationAnnualSchedule(
          initialCost: Money.parse('1000.00'),
          salvageValue: Money.zero,
          usefulLifeYears: 3,
        ).valueOrThrow;

        var indivisibleTotal = Money.zero;
        for (final item in indivisibleSchedule) {
          indivisibleTotal += item.depreciation;
        }
        expect(indivisibleTotal, equals(Money.parse('1000.00')));
        expect(indivisibleSchedule.last.residualValue, equals(Money.zero));

        // Помесячный график: 60 месяцев
        final monthly = linearDepreciationMonthlySchedule(
          initialCost: Money.parse('6000.00'),
          salvageValue: Money.parse('600.00'),
          usefulLifeMonths: 60,
        ).valueOrThrow;
        expect(monthly.length, equals(60));
        var monthlyTotal = Money.zero;
        for (final m in monthly) {
          expect(m.residualValue >= Money.parse('600.00'), isTrue);
          monthlyTotal += m.depreciation;
        }
        expect(monthlyTotal, equals(Money.parse('5400.00')));
        expect(monthly.last.residualValue, equals(Money.parse('600.00')));
      },
    );

    test(
      'F071 & F072: Sum-of-the-Years-Digits schedule exact to the kopeck and >= salvage',
      () {
        // СЧЛ(5) = 15
        expect(sumOfYearsDigits(5), equals(15));
        expect(sumOfYearsDigits(0), equals(0));

        // 15 000 Br initial, 0 salvage, 5 years
        final initial = Money.parse('15000.00');
        final schedule = sumOfYearsDigitsSchedule(
          initialCost: initial,
          salvageValue: Money.zero,
          usefulLifeYears: 5,
        ).valueOrThrow;

        expect(schedule.length, equals(5));
        expect(schedule[0].depreciation, equals(Money.parse('5000.00')));
        expect(schedule[1].depreciation, equals(Money.parse('4000.00')));
        expect(schedule[2].depreciation, equals(Money.parse('3000.00')));
        expect(schedule[3].depreciation, equals(Money.parse('2000.00')));
        expect(schedule[4].depreciation, equals(Money.parse('1000.00')));

        var totalDep = Money.zero;
        for (final item in schedule) {
          totalDep += item.depreciation;
        }
        expect(totalDep, equals(initial));
        expect(schedule.last.residualValue, equals(Money.zero));

        // С ненулевой ликвидационной стоимостью: 10 000 Br, ликвидационная 1 000 Br
        final withSalvage = sumOfYearsDigitsSchedule(
          initialCost: Money.parse('10000.00'),
          salvageValue: Money.parse('1000.00'),
          usefulLifeYears: 5,
        ).valueOrThrow;

        var totalWithSalvage = Money.zero;
        for (final item in withSalvage) {
          expect(item.residualValue >= Money.parse('1000.00'), isTrue);
          totalWithSalvage += item.depreciation;
        }
        expect(totalWithSalvage, equals(Money.parse('9000.00')));
        expect(withSalvage.last.residualValue, equals(Money.parse('1000.00')));
      },
    );

    test(
      'F073 & F074: Declining Balance method with last year rule exact to the kopeck and >= salvage',
      () {
        // 10 000 Br initial, 1 000 Br salvage, 5 years, Куск = 2.0 (На = 40%)
        final initial = Money.parse('10000.00');
        final salvage = Money.parse('1000.00');
        const years = 5;

        final rate = decliningBalanceRatePercent(
          usefulLifeYears: years,
          accelerationFactor: 2.0,
        );
        expect(rate.valueOrNull, closeTo(40.0, 0.0001));

        final scheduleResult = decliningBalanceSchedule(
          initialCost: initial,
          salvageValue: salvage,
          usefulLifeYears: years,
          accelerationFactor: 2.0,
        );
        expect(scheduleResult.isDefined, isTrue);
        final schedule = scheduleResult.valueOrThrow;

        expect(schedule.length, equals(years));
        // Год 1: 10 000 * 0.40 = 4 000, остаток 6 000
        expect(schedule[0].depreciation, equals(Money.parse('4000.00')));
        expect(schedule[0].residualValue, equals(Money.parse('6000.00')));

        // Год 2: 6 000 * 0.40 = 2 400, остаток 3 600
        expect(schedule[1].depreciation, equals(Money.parse('2400.00')));
        expect(schedule[1].residualValue, equals(Money.parse('3600.00')));

        // Год 3: 3 600 * 0.40 = 1 440, остаток 2 160
        expect(schedule[2].depreciation, equals(Money.parse('1440.00')));
        expect(schedule[2].residualValue, equals(Money.parse('2160.00')));

        // Год 4: 2 160 * 0.40 = 864, остаток 1 296
        expect(schedule[3].depreciation, equals(Money.parse('864.00')));
        expect(schedule[3].residualValue, equals(Money.parse('1296.00')));

        // Год 5 (правило последнего года): списывается весь оставшийся остаток сверх ликвидационной: 1 296 - 1 000 = 296
        expect(schedule[4].depreciation, equals(Money.parse('296.00')));
        expect(schedule[4].residualValue, equals(salvage));

        var totalDep = Money.zero;
        for (final item in schedule) {
          expect(item.residualValue >= salvage, isTrue);
          totalDep += item.depreciation;
        }

        // Критерий готовности: сумма амортизации за срок = амортизируемая стоимость до копейки
        expect(totalDep, equals(Money.parse('9000.00')));
        expect(schedule.last.residualValue, equals(salvage));

        // Агрессивное ускорение: списание не превышает лимит Фост - Фликв
        final aggressive = decliningBalanceSchedule(
          initialCost: Money.parse('1000.00'),
          salvageValue: Money.parse('200.00'),
          usefulLifeYears: 2,
          accelerationFactor: 3.0, // На = 150%
        ).valueOrThrow;

        var totalAggressive = Money.zero;
        for (final item in aggressive) {
          expect(item.residualValue >= Money.parse('200.00'), isTrue);
          totalAggressive += item.depreciation;
        }
        expect(totalAggressive, equals(Money.parse('800.00')));
        expect(aggressive.last.residualValue, equals(Money.parse('200.00')));
      },
    );

    test(
      'F075: Productive method exact to the kopeck and never drops below salvage',
      () {
        // 100 000 Br initial, 10 000 Br salvage, 1 000 000 units total planned resource
        final initial = Money.parse('100000.00');
        final salvage = Money.parse('10000.00');
        const plannedResource = 1000000;

        // Период 1: выработка 200 000 шт -> 90 000 * (200 000 / 1 000 000) = 18 000 Br
        final p1 = productiveDepreciation(
          initialCost: initial,
          salvageValue: salvage,
          totalPlannedResource: plannedResource,
          actualProduction: 200000,
        );
        expect(p1.isDefined, isTrue);
        expect(p1.valueOrThrow, equals(Money.parse('18000.00')));

        // Полный график с суммой выработки = плановому ресурсу
        final batches = [250000, 300000, 200000, 250000]; // sum = 1 000 000
        final schedule = productiveDepreciationSchedule(
          initialCost: initial,
          salvageValue: salvage,
          totalPlannedResource: plannedResource,
          productionByPeriod: batches,
        ).valueOrThrow;

        expect(schedule.length, equals(4));
        var totalDep = Money.zero;
        for (final item in schedule) {
          expect(item.residualValue >= salvage, isTrue);
          totalDep += item.depreciation;
        }
        expect(totalDep, equals(Money.parse('90000.00')));
        expect(schedule.last.residualValue, equals(salvage));

        // Избыточная выработка (больше ресурса): амортизация не превышает доступный лимит
        final overBatches = [600000, 600000]; // sum = 1 200 000
        final overSchedule = productiveDepreciationSchedule(
          initialCost: initial,
          salvageValue: salvage,
          totalPlannedResource: plannedResource,
          productionByPeriod: overBatches,
        ).valueOrThrow;

        var overTotal = Money.zero;
        for (final item in overSchedule) {
          expect(item.residualValue >= salvage, isTrue);
          overTotal += item.depreciation;
        }
        expect(overTotal, equals(Money.parse('90000.00')));
        expect(overSchedule.last.residualValue, equals(salvage));
      },
    );

    test('F077–F085: Efficiency, return, and productivity of fixed assets', () {
      final grossOutput = Money.parse('200000.00');
      final avgFixed = Money.parse('100000.00');
      final profit = Money.parse('25000.00');
      final dep = Money.parse('10000.00');

      // F077: Фондоотдача
      final fo = capitalProductivity(
        outputOrRevenue: grossOutput,
        averageFixedAssets: avgFixed,
      );
      expect(fo.valueOrNull, closeTo(2.0, 0.0001));

      // F078: Фондоёмкость
      final fe = capitalIntensity(
        averageFixedAssets: avgFixed,
        outputOrRevenue: grossOutput,
      );
      expect(fe.valueOrNull, closeTo(0.5, 0.0001));

      // F079: Фондовооружённость труда
      final fv = capitalLaborRatio(
        averageFixedAssets: avgFixed,
        workerCount: 5,
      );
      expect(fv.valueOrNull, equals(Money.parse('20000.00')));

      // F080: Связь Фо = ПТ / Фв
      final pt = Money.parse('40000.00'); // 200 000 / 5
      final foFromLabor = capitalProductivityFromLabor(
        laborProductivity: pt,
        capitalLaborRatio: fv.valueOrThrow,
      );
      expect(foFromLabor.valueOrNull, closeTo(2.0, 0.0001));

      // F081: Рентабельность основных фондов
      final rof = returnOnFixedAssets(
        profit: profit,
        averageFixedAssets: avgFixed,
      );
      expect(rof.valueOrNull, closeTo(25.0, 0.0001));

      // F082: Рентабельность производственных фондов
      final rpf = returnOnProductiveFunds(
        profit: profit,
        averageFixedAssets: avgFixed,
        averageWorkingCapital: Money.parse('25000.00'),
      );
      // 25 000 / 125 000 = 20%
      expect(rpf.valueOrNull, closeTo(20.0, 0.0001));

      // F083: Амортоотдача
      final aotd = amortizationProductivity(
        grossOutput: grossOutput,
        depreciation: dep,
      );
      expect(aotd.valueOrNull, closeTo(20.0, 0.0001));

      // F084: Амортоёмкость
      final aemk = amortizationIntensity(
        depreciation: dep,
        grossOutput: grossOutput,
      );
      expect(aemk.valueOrNull, closeTo(0.05, 0.0001));

      // F085: Рентабельность амортизации
      final rao = returnOnDepreciation(profit: profit, depreciation: dep);
      expect(rao.valueOrNull, closeTo(250.0, 0.0001));
    });

    test('E01: activeFixedAssetsProductivity on bakery preset', () {
      // Годовая выручка 438 420 Br, активная часть ОС 57 000 Br -> 7.69157...
      final foActive = activeFixedAssetsProductivity(
        outputOrRevenue: Money.parse('438420.00'),
        averageActiveFixedAssets: Money.parse('57000.00'),
      );
      expect(foActive.isDefined, isTrue);
      expect(foActive.valueOrThrow, closeTo(7.691578, 0.0001));

      expect(
        activeFixedAssetsProductivity(
          outputOrRevenue: Money.parse('438420.00'),
          averageActiveFixedAssets: Money.zero,
        ).isUndefined,
        isTrue,
      );
    });
  });
}
