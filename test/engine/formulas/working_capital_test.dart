import 'package:economic_lab/engine/formulas/working_capital.dart';
import 'package:economic_lab/engine/money.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Working Capital Formulas (T15, F126–F141)', () {
    test(
      'F126–F128: Turnover ratio, fixing ratio, and duration with D=360 and D=180',
      () {
        // Годовая выручка РП = 720 000 Br, Средние ОбС = 120 000 Br
        final sales = Money.parse('720000.00');
        final avgCapital = Money.parse('120000.00');

        // F126: Коэффициент оборачиваемости: 720 000 / 120 000 = 6 оборотов
        final kob = turnoverRatio(
          salesRevenue: sales,
          averageWorkingCapital: avgCapital,
        );
        expect(kob.valueOrNull, closeTo(6.0, 0.0001));

        // F127: Коэффициент закрепления: 120 000 / 720 000 = 1/6 ≈ 0.166667
        final kz = capitalFixingRatio(
          averageWorkingCapital: avgCapital,
          salesRevenue: sales,
        );
        expect(kz.valueOrNull, closeTo(1.0 / 6.0, 0.0001));

        // F128: Длительность оборота при D = 360 дней (год):
        // Тоб = 360 / 6 = 60 дней
        final tob360 = turnoverDurationDays(
          averageWorkingCapital: avgCapital,
          salesRevenue: sales,
          daysInPeriod: 360,
        );
        expect(tob360.isDefined, isTrue);
        expect(tob360.valueOrThrow, closeTo(60.0, 0.0001));

        // F128: Длительность оборота при D = 180 дней (полугодие):
        // Тоб = 180 / 6 = 30 дней
        final tob180 = turnoverDurationDays(
          averageWorkingCapital: avgCapital,
          salesRevenue: sales,
          daysInPeriod: 180,
        );
        expect(tob180.isDefined, isTrue);
        expect(tob180.valueOrThrow, closeTo(30.0, 0.0001));
      },
    );

    test('F129 & F130: Return on working capital and capital requirement', () {
      final profit = Money.parse('24000.00');
      final avgCapital = Money.parse('120000.00');

      // F129: Рентабельность ОбС = 24 000 / 120 000 * 100 = 20%
      final robs = returnOnWorkingCapital(
        profit: profit,
        averageWorkingCapital: avgCapital,
      );
      expect(robs.valueOrNull, closeTo(20.0, 0.0001));

      // F130: Потребность в ОбС при РП = 720 000 Br, Тоб = 60 дн, D = 360 дн:
      // 720 000 * 60 / 360 = 120 000 Br
      final req = workingCapitalFromTurnover(
        salesRevenue: Money.parse('720000.00'),
        turnoverDurationDays: 60.0,
        daysInPeriod: 360,
      );
      expect(req.valueOrNull, equals(avgCapital));
    });

    test(
      'F131–F133: Relative and absolute release/involvement of working capital',
      () {
        // Период 1: Тоб1 = 60 дней
        // Период 2: РП2 = 800 000 Br, D2 = 360 дней, Тоб2 = 45 дней (ускорение на 15 дней)
        // Эотн = (800 000 / 360) * (60 - 45) = 2222.222 * 15 = 33 333.33 Br
        final release = relativeCapitalRelease(
          salesPeriod2: Money.parse('800000.00'),
          daysPeriod2: 360,
          turnoverDaysPeriod1: 60.0,
          turnoverDaysPeriod2: 45.0,
        );
        expect(release.isDefined, isTrue);
        expect(release.valueOrThrow, equals(Money.parse('33333.33')));

        // F133: Абсолютное изменение: ОбС1 = 120 000 Br, ОбС2 = 100 000 Br -> ΔОбС = -20 000 Br
        final delta = absoluteCapitalChange(
          workingCapitalPeriod1: Money.parse('120000.00'),
          workingCapitalPeriod2: Money.parse('100000.00'),
        );
        expect(delta, equals(Money.parse('-20000.00')));
      },
    );

    test('F141: Teacher stock example exactly equals 525 000 Br', () {
      // Конкретный пример преподавателя из лекции и каталога (F141):
      // Qсут = 250 шт, Нр = 2.4 кг/шт, Цена = 25 руб./кг
      // Дни: Nтек = 20, Nподг = 10, Nтр = 1, Nстрах = 4 (сумма 35 дней)
      // Мсут = 250 * 2.4 * 25 = 15 000 руб.
      // Н = 15 000 * 35 = 525 000 руб.!
      final stockNorm = teacherStockExample(
        dailyOutput: 250,
        consumptionNorm: 2.4,
        materialPrice: Money.parse('25.00'),
        currentDays: 20.0,
        preparatoryDays: 10.0,
        transitDays: 1.0,
        safetyDays: 4.0,
      );

      expect(stockNorm, equals(Money.parse('525000.00')));
    });

    test('F134–F140: Stock normatives and components of working capital', () {
      // 1. Однодневный расход
      final dailyCost = dailyRawMaterialCost(
        dailyOutputUnits: 100,
        consumptionNormPerUnit: 2.0,
        materialPrice: Money.parse('5.00'),
      );
      // 100 * 2.0 * 5 = 1000.00 Br
      expect(dailyCost, equals(Money.parse('1000.00')));

      // 2. Норма запаса в днях
      final daysNorm = totalStockNormDays(
        currentStockDays: 10.0,
        preparatoryStockDays: 2.0,
        safetyStockDays: 3.0,
        transitStockDays: 1.0,
      );
      expect(daysNorm, closeTo(16.0, 0.0001));

      // 3. Норматив производственных запасов
      final stockRes = stockReserveNormative(
        dailyMaterialCost: dailyCost,
        totalStockNormDays: daysNorm,
      );
      expect(stockRes, equals(Money.parse('16000.00')));

      // 4. Норматив НЗП
      final wip = workInProgressNormative(
        dailyProductionCosts: Money.parse('2000.00'),
        cycleDurationDays: 3.0,
        costGrowthCoeff: 0.6,
      );
      // 2000 * 3 * 0.6 = 3600.00 Br
      expect(wip, equals(Money.parse('3600.00')));

      // 5. Норматив ГП
      final fg = finishedGoodsNormative(
        dailyOutputAtCost: Money.parse('2500.00'),
        storageDaysNorm: 2.0,
      );
      expect(fg, equals(Money.parse('5000.00')));

      // 6. Общий норматив
      final totalNorm = totalWorkingCapitalNormative(
        stockReserve: stockRes,
        workInProgress: wip,
        finishedGoods: fg,
        prepaidExpenses: Money.parse('400.00'),
      );
      // 16 000 + 3 600 + 5 000 + 400 = 25 000.00 Br
      expect(totalNorm, equals(Money.parse('25000.00')));
    });

    test('B01: ROP (reorder point) calculation and boundary conditions', () {
      // Пекарня: расход муки 100 кг/день, срок поставки 2 дня, страховой запас 2 дня:
      // ROP = (2 + 2) * 100 = 400 кг
      final rop = reorderPoint(
        dailyConsumption: 100.0,
        leadTimeDays: 2.0,
        safetyStockDays: 2.0,
      );
      expect(rop.isDefined, isTrue);
      expect(rop.valueOrThrow, closeTo(400.0, 0.0001));

      // Без страхового запаса (по умолчанию safetyStockDays = 0)
      final ropNoSafety = reorderPoint(
        dailyConsumption: 100.0,
        leadTimeDays: 2.0,
      );
      expect(ropNoSafety.isDefined, isTrue);
      expect(ropNoSafety.valueOrThrow, closeTo(200.0, 0.0001));

      // Граничные и недопустимые условия
      expect(
        reorderPoint(dailyConsumption: 0.0, leadTimeDays: 2.0).isDefined,
        isFalse,
      );
      expect(
        reorderPoint(dailyConsumption: -10.0, leadTimeDays: 2.0).isDefined,
        isFalse,
      );
      expect(
        reorderPoint(dailyConsumption: 100.0, leadTimeDays: -1.0).isDefined,
        isFalse,
      );
      expect(
        reorderPoint(
          dailyConsumption: 100.0,
          leadTimeDays: 2.0,
          safetyStockDays: -0.5,
        ).isDefined,
        isFalse,
      );
    });

    test('B01: EOQ (Wilson formula) calculation and boundary conditions', () {
      // D = 10 000 ед/год, стоимость заказа S = 20 Br, затраты на хранение H = 4 Br/ед.
      // EOQ = sqrt(2 * 10000 * 20 / 4) = sqrt(100 000) ≈ 316.227766
      final eoq = economicOrderQuantity(
        periodDemand: 10000.0,
        orderCost: Money.parse('20.00'),
        holdingCostPerUnit: Money.parse('4.00'),
      );
      expect(eoq.isDefined, isTrue);
      expect(eoq.valueOrThrow, closeTo(316.227766, 0.0001));

      // Граничные и недопустимые условия
      expect(
        economicOrderQuantity(
          periodDemand: 0.0,
          orderCost: Money.parse('20.00'),
          holdingCostPerUnit: Money.parse('4.00'),
        ).isDefined,
        isFalse,
      );
      expect(
        economicOrderQuantity(
          periodDemand: 10000.0,
          orderCost: Money.zero,
          holdingCostPerUnit: Money.parse('4.00'),
        ).isDefined,
        isFalse,
      );
      expect(
        economicOrderQuantity(
          periodDemand: 10000.0,
          orderCost: Money.parse('20.00'),
          holdingCostPerUnit: Money.zero,
        ).isDefined,
        isFalse,
      );
      expect(
        economicOrderQuantity(
          periodDemand: -500.0,
          orderCost: Money.parse('20.00'),
          holdingCostPerUnit: Money.parse('4.00'),
        ).isDefined,
        isFalse,
      );
    });

    test(
      'B01: CCC (Cash Conversion Cycle) calculation and boundary conditions',
      () {
        // DIO = 15 дней (оборот запасов сырья и ГП), DSO = 5 дней (дебиторка/эквайринг), DPO = 14 дней (отсрочка поставщика)
        // CCC = 15 + 5 - 14 = 6 дней
        final ccc = cashConversionCycleDays(
          dioDays: 15.0,
          dsoDays: 5.0,
          dpoDays: 14.0,
        );
        expect(ccc.isDefined, isTrue);
        expect(ccc.valueOrThrow, closeTo(6.0, 0.0001));

        // Отрицательный финансовый цикл (когда поставщик кредитует бизнес дольше, чем длится оборот)
        final negCcc = cashConversionCycleDays(
          dioDays: 10.0,
          dsoDays: 2.0,
          dpoDays: 20.0,
        );
        expect(negCcc.isDefined, isTrue);
        expect(negCcc.valueOrThrow, closeTo(-8.0, 0.0001));

        // Граничные и недопустимые условия
        expect(
          cashConversionCycleDays(
            dioDays: -1.0,
            dsoDays: 5.0,
            dpoDays: 14.0,
          ).isDefined,
          isFalse,
        );
        expect(
          cashConversionCycleDays(
            dioDays: 15.0,
            dsoDays: -0.5,
            dpoDays: 14.0,
          ).isDefined,
          isFalse,
        );
        expect(
          cashConversionCycleDays(
            dioDays: 15.0,
            dsoDays: 5.0,
            dpoDays: -2.0,
          ).isDefined,
          isFalse,
        );
      },
    );

    test('E01: Net working capital (NWC) and DIO/DSO/DPO/Operating cycle', () {
      // 1. NWC = ОА - КО
      final nwc = netWorkingCapital(
        currentAssets: Money.parse('52000.00'),
        shortTermLiabilities: Money.parse('14000.00'),
      );
      expect(nwc, equals(Money.parse('38000.00')));

      // 2. DIO = Запасы_ср * D / Себестоимость
      final dio = inventoryTurnoverDays(
        averageInventory: Money.parse('1500.00'),
        costOfGoodsSold: Money.parse('10000.00'),
        daysInPeriod: 30,
      );
      expect(dio.isDefined, isTrue);
      expect(dio.valueOrThrow, closeTo(4.5, 0.0001));
      expect(
        inventoryTurnoverDays(
          averageInventory: Money.parse('1500.00'),
          costOfGoodsSold: Money.zero,
        ).isUndefined,
        isTrue,
      );

      // 3. DSO = ДЗ_ср * D / Выручка
      final dso = receivablesTurnoverDays(
        averageReceivables: Money.parse('1200.00'),
        revenue: Money.parse('36000.00'),
        daysInPeriod: 30,
      );
      expect(dso.isDefined, isTrue);
      expect(dso.valueOrThrow, closeTo(1.0, 0.0001));
      expect(
        receivablesTurnoverDays(
          averageReceivables: Money.parse('1200.00'),
          revenue: Money.zero,
        ).isUndefined,
        isTrue,
      );

      // 4. DPO = КЗ_ср * D / Себестоимость
      final dpo = payablesTurnoverDays(
        averagePayables: Money.parse('3000.00'),
        costOfGoodsSold: Money.parse('10000.00'),
        daysInPeriod: 30,
      );
      expect(dpo.isDefined, isTrue);
      expect(dpo.valueOrThrow, closeTo(9.0, 0.0001));
      expect(
        payablesTurnoverDays(
          averagePayables: Money.parse('3000.00'),
          costOfGoodsSold: Money.zero,
        ).isUndefined,
        isTrue,
      );

      // 5. Operating cycle = DIO + DSO
      final opCycle = operatingCycleDays(
        dioDays: dio.valueOrThrow,
        dsoDays: dso.valueOrThrow,
      );
      expect(opCycle.isDefined, isTrue);
      expect(opCycle.valueOrThrow, closeTo(5.5, 0.0001));
      expect(
        operatingCycleDays(dioDays: -1.0, dsoDays: 1.0).isUndefined,
        isTrue,
      );
    });
  });
}
