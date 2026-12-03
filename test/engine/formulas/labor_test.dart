import 'package:economic_lab/engine/formulas/labor.dart';
import 'package:economic_lab/engine/money.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Labor Formulas (T15, F086–F107)', () {
    test('F086: laborProductivity computes natural and value productivity', () {
      final natural = laborProductivity(
        outputOrGrossValue: 1000,
        averageHeadcount: 5,
      );
      expect(natural.valueOrNull, closeTo(200.0, 0.0001));

      final value = laborProductivityMoney(
        grossOutput: Money.parse('15000.00'),
        averageHeadcount: 5,
      );
      expect(value.valueOrNull, equals(Money.parse('3000.00')));

      // Zero headcount boundary
      expect(
        laborProductivity(
          outputOrGrossValue: 1000,
          averageHeadcount: 0,
        ).isUndefined,
        isTrue,
      );
    });

    test(
      'F087 vs F088: different units (F087 inverse productivity in pers/unit vs F088 labor intensity in pers-hrs/unit)',
      () {
        // 5 работников выпустили 1000 изделий за месяц. Всего отработано 800 человеко-часов (по 160 ч на человека).
        const headcount = 5;
        const quantity = 1000;
        const totalPersonHours = 800.0;

        // F087: Обратная выработка: 5 чел / 1000 шт = 0.005 чел./шт.
        final f087 = inverseProductivity(
          averageHeadcount: headcount,
          quantityProduced: quantity,
        );
        expect(f087.isDefined, isTrue);
        expect(f087.valueOrThrow, closeTo(0.005, 0.000001));

        // F088: Трудоёмкость в человеко-часах: 800 чел.-ч / 1000 шт = 0.8 чел.-ч/шт.
        final f088 = laborIntensityHours(
          personHoursWorked: totalPersonHours,
          quantityProduced: quantity,
        );
        expect(f088.isDefined, isTrue);
        expect(f088.valueOrThrow, closeTo(0.8, 0.000001));

        // Проверка различия единиц измерения и значений
        expect(f087.valueOrThrow != f088.valueOrThrow, isTrue);
      },
    );

    test('F089–F091: annual, daily, and hourly labor productivity', () {
      final daily = dailyLaborProductivity(
        quantityProduced: 2200,
        averageHeadcount: 10,
        workingDays: 22,
      );
      expect(daily.valueOrNull, closeTo(10.0, 0.0001));

      final hourly = hourlyLaborProductivity(
        quantityProduced: 2200,
        averageHeadcount: 10,
        workingDays: 22,
        hoursPerShift: 8.0,
      );
      expect(hourly.valueOrNull, closeTo(1.25, 0.0001));
    });

    test('F092 & F093: productivity growth and index', () {
      // При снижении трудоёмкости на 20%: рост ПТ = 100 * 20 / 80 = 25%
      final growth = productivityGrowthFromIntensityReduction(20.0);
      expect(growth.valueOrNull, closeTo(25.0, 0.0001));

      final idx = productivityIndex(
        actualProductivity: 125.0,
        baseProductivity: 100.0,
      );
      expect(idx.valueOrNull, closeTo(1.25, 0.0001));
    });

    test('F096–F100: headcount requirements always round up (ceil)', () {
      // F096: По трудоёмкости: 165 часов при фонде 160 часов -> 165 / 160 = 1.03125 -> ceil = 2 работника!
      final byIntensity = requiredHeadcountByLaborIntensity(
        totalLaborHours: 165.0,
        effectiveTimeFundHours: 160.0,
      );
      expect(byIntensity.valueOrNull, equals(2));

      // Если ровно 160 / 160 -> ceil = 1
      expect(
        requiredHeadcountByLaborIntensity(
          totalLaborHours: 160.0,
          effectiveTimeFundHours: 160.0,
        ).valueOrNull,
        equals(1),
      );

      // F097: По нормам выработки: план 105 изделий, норма 100 -> ceil(1.05) = 2 работника!
      final byOutput = requiredHeadcountByOutputNorm(
        plannedQuantity: 105,
        outputNormPerWorker: 100.0,
      );
      expect(byOutput.valueOrNull, equals(2));

      // F098: По нормам обслуживания: 5 станков, норма 2 станка/чел, 1 смена -> 5/2 = 2.5 -> ceil = 3 работника!
      final byService = requiredHeadcountByServiceNorm(
        equipmentCount: 5,
        serviceNormPerWorker: 2.0,
        shiftCount: 1,
      );
      expect(byService.valueOrNull, equals(3));

      // F100: По объёму и выработке: 101 шт / 50 шт/чел = 2.02 -> ceil = 3 работника!
      final byProd = plannedHeadcountFromOutputAndProductivity(
        plannedQuantity: 101,
        plannedProductivity: 50.0,
      );
      expect(byProd.valueOrNull, equals(3));
    });

    test('F101–F107: staff turnover and movement ratios', () {
      final avgHeadcount = 50;

      final hiring = hiringRatio(hiredCount: 5, averageHeadcount: avgHeadcount);
      expect(hiring.valueOrNull, closeTo(10.0, 0.0001));

      final turnover = turnoverDisposalRatio(
        dismissedCount: 4,
        averageHeadcount: avgHeadcount,
      );
      expect(turnover.valueOrNull, closeTo(8.0, 0.0001));

      final total = totalLaborTurnoverRatio(
        hiredCount: 5,
        dismissedCount: 4,
        averageHeadcount: avgHeadcount,
      );
      expect(total.valueOrNull, closeTo(18.0, 0.0001));

      final churn = churnRate(
        voluntaryDismissed: 2,
        disciplinaryDismissed: 1,
        averageHeadcount: avgHeadcount,
      );
      expect(churn.valueOrNull, closeTo(6.0, 0.0001));

      final replacement = replacementRatio(hiredCount: 6, dismissedCount: 3);
      expect(replacement.valueOrNull, closeTo(200.0, 0.0001));
    });

    test(
      'E01: Wage productivity, intensity, profit per employee, advance ratio, F125',
      () {
        final revenue = Money.parse('36535.00');
        final payroll = Money.parse('11400.00');
        final payrollWithContrib = Money.parse('15344.40');
        final opProfit = Money.parse('3687.00');

        // 1. wageProductivity: 36535 / 11400 = 3.2048 ≈ 3.20
        final zo = wageProductivity(revenue: revenue, payrollCosts: payroll);
        expect(zo.isDefined, isTrue);
        expect(zo.valueOrThrow, closeTo(3.2048, 0.001));
        expect(
          wageProductivity(
            revenue: revenue,
            payrollCosts: Money.zero,
          ).isUndefined,
          isTrue,
        );

        // 2. wageIntensity: 15344.40 / 36535 ≈ 0.4200
        final ze = wageIntensity(
          payrollCosts: payrollWithContrib,
          revenue: revenue,
        );
        expect(ze.isDefined, isTrue);
        expect(ze.valueOrThrow, closeTo(0.4200, 0.001));
        expect(
          wageIntensity(payrollCosts: payroll, revenue: Money.zero).isUndefined,
          isTrue,
        );

        // 3. profitPerEmployee: 3687 / 8 = 460.88 Br
        final ppe = profitPerEmployee(profit: opProfit, averageHeadcount: 8);
        expect(ppe.isDefined, isTrue);
        expect(ppe.valueOrThrow, equals(Money.parse('460.88')));
        // Отрицательная прибыль с половиной вверх по модулю: -1.05 / 2 = -0.53
        final ppeNeg = profitPerEmployee(
          profit: Money.parse('-1.05'),
          averageHeadcount: 2,
        );
        expect(ppeNeg.valueOrThrow, equals(Money.parse('-0.53')));
        expect(
          profitPerEmployee(profit: opProfit, averageHeadcount: 0).isUndefined,
          isTrue,
        );

        // 4. returnOnPayroll: 3687 / 15344.40 * 100 ≈ 24.028%
        final rFot = returnOnPayroll(
          profit: opProfit,
          payrollCosts: payrollWithContrib,
        );
        expect(rFot.isDefined, isTrue);
        expect(rFot.valueOrThrow, closeTo(24.0283, 0.001));
        expect(
          returnOnPayroll(
            profit: opProfit,
            payrollCosts: Money.zero,
          ).isUndefined,
          isTrue,
        );

        // 5. productivityWageAdvanceRatio: Iпт / Iзп
        final adv = productivityWageAdvanceRatio(
          productivityIndex: 1.10,
          wageIndex: 1.05,
        );
        expect(adv.isDefined, isTrue);
        expect(adv.valueOrThrow, closeTo(1.10 / 1.05, 0.0001));
        expect(
          productivityWageAdvanceRatio(
            productivityIndex: 0.0,
            wageIndex: 1.05,
          ).isUndefined,
          isTrue,
        );
        expect(
          productivityWageAdvanceRatio(
            productivityIndex: 1.10,
            wageIndex: 0.0,
          ).isUndefined,
          isTrue,
        );

        // 6. relativePayrollSaving (F125): 11 400 * (1 - 1.05 / 1.10) = 518.18 Br
        final saving = relativePayrollSaving(
          plannedPayroll: payroll,
          wageIndex: 1.05,
          productivityIndex: 1.10,
        );
        expect(saving.isDefined, isTrue);
        expect(saving.valueOrThrow, equals(Money.parse('518.18')));
        expect(
          relativePayrollSaving(
            plannedPayroll: payroll,
            wageIndex: 1.05,
            productivityIndex: 0.0,
          ).isUndefined,
          isTrue,
        );
      },
    );
  });
}
