import 'package:economic_lab/engine/formulas/payroll.dart';
import 'package:economic_lab/engine/money.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Payroll, Taxes, and Contributions Formulas (T15, F108–F125, §5)', () {
    test('F108–F114: Tariff, hourly rate, time-based and piece-rate wages', () {
      // F108: Тарифная ставка разряда
      final gradeRate = tariffRateByGrade(
        baseRate: Money.parse('100.00'),
        gradeCoeff: 1.35,
      );
      expect(gradeRate, equals(Money.parse('135.00')));

      // F109: Часовая ставка: оклад 1600.00 Br / 160 ч = 10.00 Br/ч
      final hourly = hourlyTariffRate(
        monthlySalary: Money.parse('1600.00'),
        standardMonthlyHours: 160.0,
      );
      expect(hourly.valueOrNull, equals(Money.parse('10.00')));

      // F110: Повременная по часам
      final timeWage = simpleTimeBasedWage(
        hourlyRate: Money.parse('10.00'),
        actualHours: 160.0,
      );
      expect(timeWage, equals(Money.parse('1600.00')));

      // F110: Повременная по дням (20 из 22 дней отработано)
      final dayWage = simpleTimeBasedWageByDays(
        monthlySalary: Money.parse('2200.00'),
        actualDays: 20,
        plannedDays: 22,
      );
      expect(dayWage.valueOrNull, equals(Money.parse('2000.00')));

      // F111: Повременно-премиальная: премия 25%
      final timeBonus = timeBasedBonusWage(
        baseTimeWage: Money.parse('1000.00'),
        bonusRate: 0.25,
      );
      expect(timeBonus, equals(Money.parse('1250.00')));

      // F112 & F113: Сдельная расценка и сдельная зарплата
      final piece = pieceRate(
        hourlyRate: Money.parse('12.00'),
        standardHoursPerUnit: 0.25, // 15 минут на изделие
      );
      expect(piece, equals(Money.parse('3.00')));

      final directPiece = directPieceWage(
        pieceRate: piece,
        actualQuantity: 500,
      );
      expect(directPiece, equals(Money.parse('1500.00')));

      // F114: Сдельно-премиальная
      final pieceBonus = pieceBonusWage(
        pieceWage: directPiece,
        bonusAmount: Money.parse('300.00'),
      );
      expect(pieceBonus, equals(Money.parse('1800.00')));
    });

    test('F115–F117: Overfulfillment and progressive piece rate', () {
      final over = overfulfillmentPercent(
        actualQuantity: 120,
        normQuantity: 100,
      );
      expect(over.valueOrNull, closeTo(20.0, 0.0001));

      final bonusRate = bonusRateFromOverfulfillment(
        overfulfillmentPercent: 20.0,
        ratePerPercentPoint: 0.015, // 1.5% премии за каждый 1% перевыполнения
      );
      expect(bonusRate, closeTo(0.30, 0.0001));

      // F117: Сдельно-прогрессивная: 100 шт по базе (1.0x), 20 шт по повышенной (1.5x)
      final prog = pieceRateProgressive(
        basePieceRate: Money.parse('2.00'),
        tiers: [
          (quantity: 100, multiplier: 1.0), // 200.00 Br
          (quantity: 20, multiplier: 1.5), // 60.00 Br
        ],
      );
      expect(prog, equals(Money.parse('260.00')));
    });

    test('F119: Tariff-free wage allocates total fund to the exact kopeck', () {
      // Фонд 1000.00 Br, веса КТУ: [110, 100, 90]
      final fund = Money.parse('1000.00');
      final ktu = [110, 100, 90]; // sum = 300
      final allocated = tariffFreeWage(
        totalPayrollFund: fund,
        ktuWeights: ktu,
      ).valueOrThrow;

      expect(allocated.length, equals(3));
      var total = Money.zero;
      for (final part in allocated) {
        total += part;
      }
      expect(total, equals(fund));
    });

    test(
      'F123: Itemized payroll sums base, bonus, night, and holiday allowances',
      () {
        final fop = itemizedPayroll(
          baseSalary: Money.parse('1000.00'),
          bonus: Money.parse('200.00'),
          nightAllowance: Money.parse('50.00'),
          holidayAllowance: Money.parse('150.00'),
        );
        expect(fop, equals(Money.parse('1400.00')));
      },
    );

    test(
      'ECONOMIC_MODEL §5.2: Personal income tax scale with threshold transitions at 350 000 Br and 600 000 Br',
      () {
        // 1. Доход до 350 000 Br облагается по ставке 13%
        final taxUnder350k = calculatePersonalIncomeTaxYearly(
          cumulativeYearlyIncome: Money.parse('100000.00'),
        );
        // 100 000 * 13% = 13 000 Br
        expect(taxUnder350k, equals(Money.parse('13000.00')));

        // Ровно на пороге 350 000 Br: 350 000 * 13% = 45 500 Br
        final taxAt350k = calculatePersonalIncomeTaxYearly(
          cumulativeYearlyIncome: Money.parse('350000.00'),
        );
        expect(taxAt350k, equals(Money.parse('45500.00')));

        // 2. Доход с переходом через порог 350 000 Br (например, 400 000 Br):
        // Первые 350 000 Br по ставке 13%: 45 500 Br
        // Следующие 50 000 Br (сверх 350 000 Br) по ставке 25%: 12 500 Br
        // Итого налог: 45 500 + 12 500 = 58 000 Br!
        final taxOver350k = calculatePersonalIncomeTaxYearly(
          cumulativeYearlyIncome: Money.parse('400000.00'),
        );
        expect(taxOver350k, equals(Money.parse('58000.00')));

        // С зачётом ранее уплаченного (например, в прошлые месяцы уплачено 45 500 Br):
        final taxDueMonth = calculatePersonalIncomeTaxYearly(
          cumulativeYearlyIncome: Money.parse('400000.00'),
          previousTaxPaid: Money.parse('45500.00'),
        );
        expect(taxDueMonth, equals(Money.parse('12500.00')));

        // 3. Доход с переходом через порог 600 000 Br (например, 700 000 Br):
        // Первые 350 000 по 13%: 45 500 Br
        // Следующие 250 000 (350k..600k) по 25%: 62 500 Br
        // Превышение 100 000 (>600k) по 30%: 30 000 Br
        // Итого: 45 500 + 62 500 + 30 000 = 138 000 Br!
        final taxOver600k = calculatePersonalIncomeTaxYearly(
          cumulativeYearlyIncome: Money.parse('700000.00'),
        );
        expect(taxOver600k, equals(Money.parse('138000.00')));
      },
    );

    test(
      'ECONOMIC_MODEL §5.3: FSZN (34% employer + 1% employee) and Belgosstrakh (0.6%)',
      () {
        final salary = Money.parse('1000.00');

        // ФСЗН нанимателя: 34% (3400 bp)
        final fsznEmp = employerFszn(salary);
        expect(fsznEmp, equals(Money.parse('340.00')));

        // ФСЗН работника: 1% (100 bp)
        final fsznWorker = employeeFszn(salary);
        expect(fsznWorker, equals(Money.parse('10.00')));

        // Белгосстрах: 0.6% (60 bp)
        final bgs = belgosstrakh(salary);
        expect(bgs, equals(Money.parse('6.00')));

        // Итого обязательные взносы нанимателя сверх ФОТ: 34.6% (3460 bp)
        final totalSocial = totalEmployerSocialCharges(salary);
        expect(totalSocial, equals(Money.parse('346.00')));

        // Полная стоимость работника: 1000 + 346 = 1346.00 Br
        final fullCost = totalEmployeeCost(salary);
        expect(fullCost, equals(Money.parse('1346.00')));
      },
    );

    test(
      'ECONOMIC_MODEL §5.1, §5.4: Payout to employee and advance calculation',
      () {
        final salary = Money.parse('2000.00');

        // Аванс 20-го числа (40%): 800.00 Br
        final advance = advanceSalary(salary);
        expect(advance, equals(Money.parse('800.00')));

        // Налоги при расчёте за месяц:
        // Подоходный налог: 2000 * 13% = 260.00 Br
        final pit = calculatePersonalIncomeTaxMonthly(monthlyIncome: salary);
        expect(pit, equals(Money.parse('260.00')));

        // ФСЗН работника 1%: 2000 * 1% = 20.00 Br
        final fszn1 = employeeFszn(salary);
        expect(fszn1, equals(Money.parse('20.00')));

        // Окончательный расчёт «на руки»: 2000 - 260 - 20 - 800 = 920.00 Br
        final netPayout = netSalaryPayout(
          grossSalary: salary,
          personalIncomeTax: pit,
          employeeFsznAmount: fszn1,
          previousAdvance: advance,
        );
        expect(netPayout, equals(Money.parse('920.00')));
      },
    );
  });
}
