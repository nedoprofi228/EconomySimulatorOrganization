import 'package:economic_lab/engine/formulas/costs.dart';
import 'package:economic_lab/engine/money.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Costs and CVP formulas', () {
    test('F001: revenueSingle calculates revenue accurately', () {
      final rev = revenueSingle(
        unitPrice: Money.parse('2.10'),
        quantitySold: 280,
      );
      expect(rev, equals(Money.parse('588.00')));

      // Boundary: 0 quantity or 0 price
      expect(
        revenueSingle(unitPrice: Money.zero, quantitySold: 280),
        equals(Money.zero),
      );
      expect(
        revenueSingle(unitPrice: Money.parse('2.10'), quantitySold: 0),
        equals(Money.zero),
      );
    });

    test(
      'F002: revenueMulti calculates total revenue across multiple products',
      () {
        final items = [
          (unitPrice: Money.parse('2.10'), quantitySold: 280), // 588.00
          (unitPrice: Money.parse('1.60'), quantitySold: 240), // 384.00
          (unitPrice: Money.parse('3.50'), quantitySold: 100), // 350.00
        ];
        final total = revenueMulti(items);
        expect(total, equals(Money.parse('1322.00')));

        // Empty items list
        expect(revenueMulti([]), equals(Money.zero));
      },
    );

    test('F147: unitCost calculates average cost per unit produced', () {
      final res = unitCost(
        totalCost: Money.parse('1000.00'),
        quantityProduced: 500,
      );
      expect(res.isDefined, isTrue);
      expect(res.valueOrNull, equals(Money.parse('2.00')));

      // Rounding with kopecks: 1000 kopecks / 3 units = 333 kopecks
      final roundRes = unitCost(
        totalCost: const Money(1000),
        quantityProduced: 3,
      );
      expect(roundRes.valueOrNull, equals(const Money(333)));

      // Boundary: quantity <= 0 -> undefined
      expect(
        unitCost(
          totalCost: Money.parse('100.00'),
          quantityProduced: 0,
        ).isUndefined,
        isTrue,
      );
      expect(
        unitCost(
          totalCost: Money.parse('100.00'),
          quantityProduced: -5,
        ).isUndefined,
        isTrue,
      );
    });

    test(
      'F148: unitCostSimplified adds unit variable cost to fixed per unit',
      () {
        final res = unitCostSimplified(
          unitVariableCost: Money.parse('0.50'),
          fixedProductionCosts: Money.parse('300.00'),
          quantityProduced: 1000,
        );
        expect(res.isDefined, isTrue);
        expect(res.valueOrNull, equals(Money.parse('0.80')));

        // Boundary: quantity <= 0
        expect(
          unitCostSimplified(
            unitVariableCost: Money.parse('0.50'),
            fixedProductionCosts: Money.parse('300.00'),
            quantityProduced: 0,
          ).isUndefined,
          isTrue,
        );
      },
    );

    test('F149: variableCostsOfProduction calculates total variable costs', () {
      final costs = variableCostsOfProduction(
        unitVariableCost: Money.parse('0.60'),
        quantityProduced: 300,
      );
      expect(costs, equals(Money.parse('180.00')));

      expect(
        variableCostsOfProduction(
          unitVariableCost: Money.parse('0.60'),
          quantityProduced: 0,
        ),
        equals(Money.zero),
      );
    });

    test('F150: totalCostsCvp computes fixed plus variable costs', () {
      final total = totalCostsCvp(
        fixedCosts: Money.parse('1000.00'),
        unitVariableCost: Money.parse('0.70'),
        quantity: 500,
      );
      expect(total, equals(Money.parse('1350.00')));

      expect(
        totalCostsCvp(
          fixedCosts: Money.parse('1000.00'),
          unitVariableCost: Money.parse('0.70'),
          quantity: 0,
        ),
        equals(Money.parse('1000.00')),
      );
    });

    test('F151: overheadRate computes overhead percentage over base', () {
      final rate = overheadRate(
        totalOverhead: Money.parse('1500.00'),
        allocationBase: Money.parse('1000.00'),
      );
      expect(rate.isDefined, isTrue);
      expect(rate.valueOrNull, closeTo(150.0, 0.0001));

      // Boundary: base <= 0
      expect(
        overheadRate(
          totalOverhead: Money.parse('1500.00'),
          allocationBase: Money.zero,
        ).isUndefined,
        isTrue,
      );
    });

    test('F152: allocatedOverhead applies overhead rate to product base', () {
      final allocated = allocatedOverhead(
        productBase: Money.parse('200.00'),
        overheadRatePercent: 150.0,
      );
      expect(allocated, equals(Money.parse('300.00')));
    });

    test('F153: costComponentShare and costComponentPercentage', () {
      final share = costComponentShare(
        componentCost: Money.parse('250.00'),
        totalCost: Money.parse('1000.00'),
      );
      expect(share.valueOrNull, closeTo(0.25, 0.0001));

      final percent = costComponentPercentage(
        componentCost: Money.parse('250.00'),
        totalCost: Money.parse('1000.00'),
      );
      expect(percent.valueOrNull, closeTo(25.0, 0.0001));

      // Boundary: totalCost <= 0
      expect(
        costComponentShare(
          componentCost: Money.parse('50.00'),
          totalCost: Money.zero,
        ).isUndefined,
        isTrue,
      );
    });

    test(
      'F154: costPerRubleOfOutput computes cost per ruble of gross output',
      () {
        final ratio = costPerRubleOfOutput(
          totalCost: Money.parse('850.00'),
          grossOutput: Money.parse('1000.00'),
        );
        expect(ratio.isDefined, isTrue);
        expect(ratio.valueOrNull, closeTo(0.85, 0.0001));

        // Boundary: grossOutput <= 0
        expect(
          costPerRubleOfOutput(
            totalCost: Money.parse('850.00'),
            grossOutput: Money.zero,
          ).isUndefined,
          isTrue,
        );
      },
    );

    test('F155 & F159: audit counterexample (P=100, v=70, F=100)', () {
      // Контрпример из аудита:
      // P = 100 руб. (10000 коп.), v = 70 руб. (7000 коп.), F = 100 руб. (10000 коп.)
      // Q0_теор = 100 / (100 - 70) = 3.333...
      // Q0_цел = ceil(3.333...) = 4
      // В0_теор = 333.33 руб. (33333 коп.)
      // В0_цел = 400.00 руб. (40000 коп.)
      final p = Money.parse('100.00');
      final v = Money.parse('70.00');
      final f = Money.parse('100.00');

      final unitsResult = breakEvenUnits(
        fixedCosts: f,
        unitPrice: p,
        unitVariableCost: v,
      );

      expect(unitsResult.isDefined, isTrue);
      final units = unitsResult.valueOrThrow;
      expect(units.theoretical, closeTo(3.33333333, 0.0001));
      expect(units.discrete, equals(4));

      final revResult = breakEvenRevenue(
        fixedCosts: f,
        unitPrice: p,
        unitVariableCost: v,
      );
      expect(revResult.isDefined, isTrue);
      final rev = revResult.valueOrThrow;
      expect(rev.theoretical, equals(Money.parse('333.33')));
      expect(rev.discrete, equals(Money.parse('400.00')));
    });

    test('F155: breakEvenUnits boundary conditions and errors', () {
      // P == v
      final equalRes = breakEvenUnits(
        fixedCosts: Money.parse('100.00'),
        unitPrice: Money.parse('50.00'),
        unitVariableCost: Money.parse('50.00'),
      );
      expect(equalRes.isUndefined, isTrue);

      // P < v
      final lessRes = breakEvenUnits(
        fixedCosts: Money.parse('100.00'),
        unitPrice: Money.parse('40.00'),
        unitVariableCost: Money.parse('50.00'),
      );
      expect(lessRes.isUndefined, isTrue);

      // F < 0
      final negFixed = breakEvenUnits(
        fixedCosts: const Money(-1000),
        unitPrice: Money.parse('100.00'),
        unitVariableCost: Money.parse('50.00'),
      );
      expect(negFixed.isUndefined, isTrue);

      // F == 0 -> Q0 = 0
      final zeroFixed = breakEvenUnits(
        fixedCosts: Money.zero,
        unitPrice: Money.parse('100.00'),
        unitVariableCost: Money.parse('50.00'),
      );
      expect(zeroFixed.isDefined, isTrue);
      expect(zeroFixed.valueOrThrow.theoretical, equals(0.0));
      expect(zeroFixed.valueOrThrow.discrete, equals(0));
    });

    test('F156: unit and total contribution margin', () {
      final unitMargin = unitContributionMargin(
        unitPrice: Money.parse('2.10'),
        unitVariableCost: Money.parse('0.60'),
      );
      expect(unitMargin, equals(Money.parse('1.50')));

      final totalMargin = contributionMargin(
        revenue: Money.parse('1000.00'),
        variableCosts: Money.parse('400.00'),
      );
      expect(totalMargin, equals(Money.parse('600.00')));
    });

    test('F157: cvpProfit evaluates profit at given volume', () {
      // Counterexample scenario: P=100, v=70, F=100
      final p = Money.parse('100.00');
      final v = Money.parse('70.00');
      final f = Money.parse('100.00');

      // Below break-even (3 units): 3 * 30 - 100 = -10 Br
      expect(
        cvpProfit(
          quantity: 3,
          unitPrice: p,
          unitVariableCost: v,
          fixedCosts: f,
        ),
        equals(Money.parse('-10.00')),
      );

      // At discrete break-even (4 units): 4 * 30 - 100 = +20 Br
      expect(
        cvpProfit(
          quantity: 4,
          unitPrice: p,
          unitVariableCost: v,
          fixedCosts: f,
        ),
        equals(Money.parse('20.00')),
      );

      // Well above break-even (10 units): 10 * 30 - 100 = 200 Br
      expect(
        cvpProfit(
          quantity: 10,
          unitPrice: p,
          unitVariableCost: v,
          fixedCosts: f,
        ),
        equals(Money.parse('200.00')),
      );
    });

    test(
      'F158: marginOfSafety evaluates safety buffer in units, %, and revenue',
      () {
        final p = Money.parse('100.00');
        final v = Money.parse('70.00');
        final f = Money.parse('100.00');
        final be = breakEvenUnits(
          fixedCosts: f,
          unitPrice: p,
          unitVariableCost: v,
        ).valueOrThrow;

        final mos = marginOfSafety(
          quantitySold: 10,
          breakEvenUnits: be,
          unitPrice: p,
        );
        expect(mos.isDefined, isTrue);
        final val = mos.valueOrThrow;

        // Discrete: 10 - 4 = 6 units, revenue = 600 Br, % = 60%
        expect(val.units, equals(6));
        expect(val.percentageDiscrete, closeTo(60.0, 0.0001));
        expect(val.revenue, equals(Money.parse('600.00')));

        // Theoretical: 10 - 3.33333333 = 6.66666667 units, % = 66.6667%, revenue = 666.67 Br
        expect(val.unitsTheoretical, closeTo(6.66666667, 0.0001));
        expect(val.percentage, closeTo(66.666667, 0.0001));
        expect(val.revenueTheoretical, equals(Money.parse('666.67')));

        // Boundary: quantitySold <= 0
        expect(
          marginOfSafety(
            quantitySold: 0,
            breakEvenUnits: be,
            unitPrice: p,
          ).isUndefined,
          isTrue,
        );
      },
    );

    test('F160-F162: profit cascade (operating, before tax, net)', () {
      final opProfit = operatingProfit(
        revenue: Money.parse('1000.00'),
        cogs: Money.parse('600.00'),
        commercialAndAdministrativeExpenses: Money.parse('150.00'),
      );
      expect(opProfit, equals(Money.parse('250.00')));

      final pbt = profitBeforeTax(
        operatingProfit: opProfit,
        otherIncome: Money.parse('20.00'),
        otherExpenses: Money.parse('10.00'),
        interestExpenses: Money.parse('30.00'),
      );
      expect(pbt, equals(Money.parse('230.00')));

      final net = netProfit(
        profitBeforeTax: pbt,
        profitTax: Money.parse('46.00'),
      );
      expect(net, equals(Money.parse('184.00')));
    });

    test('F163-F167: profitability and efficiency ratios', () {
      // F163: Return on Sales (ROS)
      final ros = returnOnSales(
        operatingProfit: Money.parse('250.00'),
        revenue: Money.parse('1000.00'),
      );
      expect(ros.valueOrNull, closeTo(25.0, 0.0001));
      expect(
        returnOnSales(
          operatingProfit: Money.parse('250.00'),
          revenue: Money.zero,
        ).isUndefined,
        isTrue,
      );

      // F164: Return on Assets (ROA)
      final roa = returnOnAssets(
        netProfit: Money.parse('184.00'),
        averageAssets: Money.parse('2000.00'),
      );
      expect(roa.valueOrNull, closeTo(9.2, 0.0001));
      expect(
        returnOnAssets(
          netProfit: Money.parse('184.00'),
          averageAssets: Money.zero,
        ).isUndefined,
        isTrue,
      );

      // F165: Return on Equity (ROE)
      final roe = returnOnEquity(
        netProfit: Money.parse('184.00'),
        averageEquity: Money.parse('1000.00'),
      );
      expect(roe.valueOrNull, closeTo(18.4, 0.0001));
      expect(
        returnOnEquity(
          netProfit: Money.parse('184.00'),
          averageEquity: Money.zero,
        ).isUndefined,
        isTrue,
      );

      // F166: Return on Production Funds
      final ropf = returnOnProductionFunds(
        profit: Money.parse('250.00'),
        averageFixedAssets: Money.parse('1500.00'),
        averageWorkingCapital: Money.parse('500.00'),
      );
      expect(ropf.valueOrNull, closeTo(12.5, 0.0001));
      expect(
        returnOnProductionFunds(
          profit: Money.parse('250.00'),
          averageFixedAssets: Money.zero,
          averageWorkingCapital: Money.zero,
        ).isUndefined,
        isTrue,
      );

      // F167: Efficiency ratio
      final eff = efficiencyRatio(
        economicResult: Money.parse('1200.00'),
        resourcesOrCosts: Money.parse('1000.00'),
      );
      expect(eff.valueOrNull, closeTo(1.2, 0.0001));
      expect(
        efficiencyRatio(
          economicResult: Money.parse('1200.00'),
          resourcesOrCosts: Money.zero,
        ).isUndefined,
        isTrue,
      );
    });

    test('ECONOMIC_MODEL §12: CVP and leverage extensions', () {
      // Contribution margin ratio: Kмд = MD / B
      final cmRatio = contributionMarginRatio(
        contributionMargin: Money.parse('700.00'),
        revenue: Money.parse('1000.00'),
      );
      expect(cmRatio.valueOrNull, closeTo(0.70, 0.0001));

      // Break-even revenue from ratio: B0 = F / Kмд
      final beRev = breakEvenRevenueFromRatio(
        fixedCosts: Money.parse('21911.00'),
        contributionMarginRatio: 0.701,
      );
      // 2191100 / 0.701 = 3125677.6 коп -> 31256.78 Br
      expect(beRev.valueOrNull, equals(Money.parse('31256.78')));

      // Operating leverage: DOL = MD / Преал
      final dol = operatingLeverage(
        contributionMargin: Money.parse('25598.00'),
        operatingProfit: Money.parse('3687.00'),
      );
      expect(dol.isDefined, isTrue);
      expect(dol.valueOrThrow, closeTo(6.94277, 0.0001));

      // DOL undefined when operating profit <= 0
      expect(
        operatingLeverage(
          contributionMargin: Money.parse('25598.00'),
          operatingProfit: Money.zero,
        ).isUndefined,
        isTrue,
      );
      expect(
        operatingLeverage(
          contributionMargin: Money.parse('25598.00'),
          operatingProfit: Money.parse('-500.00'),
        ).isUndefined,
        isTrue,
      );

      // Product profitability: Rпрод = Преал / Сполн * 100%
      final prodProf = productProfitability(
        operatingProfit: Money.parse('200.00'),
        fullCost: Money.parse('1000.00'),
      );
      expect(prodProf.valueOrNull, closeTo(20.0, 0.0001));
      expect(
        productProfitability(
          operatingProfit: Money.parse('200.00'),
          fullCost: Money.zero,
        ).isUndefined,
        isTrue,
      );
    });

    test('B01: Factor cost reduction formulas and boundary conditions', () {
      // 1. Снижение себестоимости за счёт норм и цен сырья: (1 - I_нр * I_ц) * d_м * 100%
      // Нормы снизились на 5% (I_нр = 0.95), цены сырья выросли на 2% (I_ц = 1.02), доля сырья d_м = 0.50
      // (1 - 0.95 * 1.02) * 0.50 * 100 = (1 - 0.969) * 50 = 1.55%
      final matRed = costReductionFromMaterialsPercent(
        normIndex: 0.95,
        priceIndex: 1.02,
        materialCostShare: 0.50,
      );
      expect(matRed.isDefined, isTrue);
      expect(matRed.valueOrThrow, closeTo(1.55, 0.0001));

      // Рост себестоимости при росте цен выше экономии норм (отрицательное снижение)
      final matGrowth = costReductionFromMaterialsPercent(
        normIndex: 1.05,
        priceIndex: 1.10,
        materialCostShare: 0.40,
      );
      expect(matGrowth.isDefined, isTrue);
      expect(matGrowth.valueOrThrow, closeTo(-6.2, 0.0001));

      // Граничные и недопустимые условия материалов
      expect(
        costReductionFromMaterialsPercent(
          normIndex: 0.0,
          priceIndex: 1.0,
          materialCostShare: 0.5,
        ).isDefined,
        isFalse,
      );
      expect(
        costReductionFromMaterialsPercent(
          normIndex: 1.0,
          priceIndex: -1.0,
          materialCostShare: 0.5,
        ).isDefined,
        isFalse,
      );
      expect(
        costReductionFromMaterialsPercent(
          normIndex: 1.0,
          priceIndex: 1.0,
          materialCostShare: -0.1,
        ).isDefined,
        isFalse,
      );
      expect(
        costReductionFromMaterialsPercent(
          normIndex: 1.0,
          priceIndex: 1.0,
          materialCostShare: 1.05,
        ).isDefined,
        isFalse,
      );

      // 2. Снижение себестоимости за счёт производительности и зарплаты: (1 - I_зп / I_пт) * d_зп * 100%
      // Зарплата выросла на 5% (I_зп = 1.05), производительность труда выросла на 10% (I_пт = 1.10), доля ФОТ d_зп = 0.30
      // (1 - 1.05 / 1.10) * 0.30 * 100 = 0.0454545 * 30 = 1.3636%
      final labRed = costReductionFromLaborPercent(
        wageIndex: 1.05,
        productivityIndex: 1.10,
        laborCostShare: 0.30,
      );
      expect(labRed.isDefined, isTrue);
      expect(labRed.valueOrThrow, closeTo(1.363636, 0.0001));

      // Граничные и недопустимые условия труда
      expect(
        costReductionFromLaborPercent(
          wageIndex: 0.0,
          productivityIndex: 1.1,
          laborCostShare: 0.3,
        ).isDefined,
        isFalse,
      );
      expect(
        costReductionFromLaborPercent(
          wageIndex: 1.0,
          productivityIndex: 0.0,
          laborCostShare: 0.3,
        ).isDefined,
        isFalse,
      );
      expect(
        costReductionFromLaborPercent(
          wageIndex: 1.0,
          productivityIndex: 1.1,
          laborCostShare: -0.2,
        ).isDefined,
        isFalse,
      );
      expect(
        costReductionFromLaborPercent(
          wageIndex: 1.0,
          productivityIndex: 1.1,
          laborCostShare: 1.1,
        ).isDefined,
        isFalse,
      );

      // 3. Снижение себестоимости за счёт объёма (эффект масштаба): (1 - I_пост / I_Q) * d_пост * 100%
      // Постоянные расходы выросли на 2% (I_пост = 1.02), объём вырос на 15% (I_Q = 1.15), доля пост. расходов d_пост = 0.25
      // (1 - 1.02 / 1.15) * 0.25 * 100 = 2.826086%
      final volRed = costReductionFromVolumePercent(
        fixedCostIndex: 1.02,
        volumeIndex: 1.15,
        fixedCostShare: 0.25,
      );
      expect(volRed.isDefined, isTrue);
      expect(volRed.valueOrThrow, closeTo(2.826086, 0.0001));

      // Граничные и недопустимые условия объёма
      expect(
        costReductionFromVolumePercent(
          fixedCostIndex: 0.0,
          volumeIndex: 1.15,
          fixedCostShare: 0.25,
        ).isDefined,
        isFalse,
      );
      expect(
        costReductionFromVolumePercent(
          fixedCostIndex: 1.0,
          volumeIndex: -1.0,
          fixedCostShare: 0.25,
        ).isDefined,
        isFalse,
      );
      expect(
        costReductionFromVolumePercent(
          fixedCostIndex: 1.0,
          volumeIndex: 1.15,
          fixedCostShare: -0.01,
        ).isDefined,
        isFalse,
      );
      expect(
        costReductionFromVolumePercent(
          fixedCostIndex: 1.0,
          volumeIndex: 1.15,
          fixedCostShare: 1.01,
        ).isDefined,
        isFalse,
      );
    });

    test(
      'E01: Profitability, ROIC, asset turnover, cost productivity, DuPont',
      () {
        // Контрольные цифры Пекарни «Успех» (§11.8, годовой эквивалент):
        final revenue = Money.parse('438420.00');
        final grossProfit = Money.parse('312960.00');
        final opProfit = Money.parse('44244.00');
        final fullCost = Money.parse('394176.00');
        final netProfitVal = Money.parse('32040.00');
        final avgAssets = Money.parse('85000.00');
        final avgEquity = Money.parse('55000.00');

        // 1. grossMarginPercent
        final gpm = grossMarginPercent(
          grossProfit: grossProfit,
          revenue: revenue,
        );
        expect(gpm.isDefined, isTrue);
        expect(gpm.valueOrThrow, closeTo(312960 / 438420 * 100.0, 0.0001));
        expect(
          grossMarginPercent(
            grossProfit: grossProfit,
            revenue: Money.zero,
          ).isUndefined,
          isTrue,
        );

        // 2. netReturnOnSales
        final netRos = netReturnOnSales(
          netProfit: netProfitVal,
          revenue: revenue,
        );
        expect(netRos.isDefined, isTrue);
        expect(netRos.valueOrThrow, closeTo(7.30806, 0.001));
        expect(
          netReturnOnSales(
            netProfit: netProfitVal,
            revenue: Money.zero,
          ).isUndefined,
          isTrue,
        );

        // 3. returnOnInvestedCapital
        final roic = returnOnInvestedCapital(
          operatingProfit: opProfit,
          incomeTaxRate: 0.20,
          investedCapital: avgAssets,
        );
        expect(roic.isDefined, isTrue);
        expect(roic.valueOrThrow, closeTo(44244 * 0.8 / 85000 * 100.0, 0.001));
        expect(
          returnOnInvestedCapital(
            operatingProfit: opProfit,
            incomeTaxRate: 0.20,
            investedCapital: Money.zero,
          ).isUndefined,
          isTrue,
        );
        expect(
          returnOnInvestedCapital(
            operatingProfit: opProfit,
            incomeTaxRate: 1.5,
            investedCapital: avgAssets,
          ).isUndefined,
          isTrue,
        );

        // 4. assetTurnover
        final turnover = assetTurnover(
          revenue: revenue,
          averageAssets: avgAssets,
        );
        expect(turnover.isDefined, isTrue);
        expect(turnover.valueOrThrow, closeTo(5.15788, 0.001));
        expect(
          assetTurnover(
            revenue: revenue,
            averageAssets: Money.zero,
          ).isUndefined,
          isTrue,
        );

        // 5. costProductivity
        final cp = costProductivity(revenue: revenue, totalCost: fullCost);
        expect(cp.isDefined, isTrue);
        expect(cp.valueOrThrow, closeTo(438420 / 394176, 0.0001));
        expect(
          costProductivity(revenue: revenue, totalCost: Money.zero).isUndefined,
          isTrue,
        );

        // 6. productUnitProfitability
        // Батон: цена с НДС 2.10 -> без НДС 1.91 Br, прямые затраты 0.59 Br
        final unitProf = productUnitProfitability(
          unitPriceNet: Money.parse('1.91'),
          unitCost: Money.parse('0.59'),
        );
        expect(unitProf.isDefined, isTrue);
        expect(unitProf.valueOrThrow, closeTo((191 - 59) / 59 * 100.0, 0.001));
        expect(
          productUnitProfitability(
            unitPriceNet: Money.parse('1.91'),
            unitCost: Money.zero,
          ).isUndefined,
          isTrue,
        );

        // 7. dupontRoe: тождество 58.25%
        final dupont = dupontRoe(
          netProfit: netProfitVal,
          revenue: revenue,
          averageAssets: avgAssets,
          averageEquity: avgEquity,
        );
        expect(dupont.isDefined, isTrue);
        final d = dupont.valueOrThrow;
        expect(d.netRosPercent, closeTo(7.30806, 0.001));
        expect(d.assetTurnover, closeTo(5.15788, 0.001));
        expect(d.equityMultiplier, closeTo(1.54545, 0.001));
        expect(d.roePercent, closeTo(58.2545, 0.01));

        // Проверка равенства с returnOnEquity
        final roeDirect = returnOnEquity(
          netProfit: netProfitVal,
          averageEquity: avgEquity,
        ).valueOrThrow;
        expect(d.roePercent, closeTo(roeDirect, 0.0001));

        // Границы Дюпона
        expect(
          dupontRoe(
            netProfit: netProfitVal,
            revenue: Money.zero,
            averageAssets: avgAssets,
            averageEquity: avgEquity,
          ).isUndefined,
          isTrue,
        );
        expect(
          dupontRoe(
            netProfit: netProfitVal,
            revenue: revenue,
            averageAssets: Money.zero,
            averageEquity: avgEquity,
          ).isUndefined,
          isTrue,
        );
        expect(
          dupontRoe(
            netProfit: netProfitVal,
            revenue: revenue,
            averageAssets: avgAssets,
            averageEquity: Money.zero,
          ).isUndefined,
          isTrue,
        );
      },
    );
  });
}
