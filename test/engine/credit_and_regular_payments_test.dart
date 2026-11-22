import 'package:economic_lab/engine/accounting/accounts.dart';
import 'package:economic_lab/engine/accounting/statements.dart';
import 'package:economic_lab/engine/calendar.dart';
import 'package:economic_lab/engine/formulas/investments.dart';
import 'package:economic_lab/engine/formulas/liquidity.dart';
import 'package:economic_lab/engine/money.dart';
import 'package:economic_lab/engine/simulation.dart';
import 'package:test/test.dart';

void main() {
  group('Credit, Overdraft and Regular Payments (T27)', () {
    test(
      'Annuity on 5th: sum(interest) + sum(principal) == sum(annuities); remaining debt on 15.04 matches schedule',
      () {
        final sim = Simulation.fromPreset(seed: 42);

        // Расчёт эталонного графика погашения кредита 30 000 Br / 14% / 36 мес (§11.7)
        final schedule = annuityLoanSchedule(
          principal: sim.enterprise.preset.loanAmount,
          annualInterestRate: sim.enterprise.preset.loanAnnualRate,
          termMonths: sim.enterprise.preset.loanTermMonths,
        ).valueOrThrow;

        expect(schedule.length, 36);
        // Месяц 1 (январь): проценты 350.00, долг 675.33, остаток 29 324.67
        expect(schedule[0].payment, const Money(102533));
        expect(schedule[0].interest, const Money(35000));
        expect(schedule[0].principalPaid, const Money(67533));
        expect(schedule[0].remainingDebt, const Money(2932467));

        // Месяц 2 (февраль): проценты 342.12, долг 683.21, остаток 28 641.46
        expect(schedule[1].payment, const Money(102533));
        expect(schedule[1].interest, const Money(34212));
        expect(schedule[1].principalPaid, const Money(68321));
        expect(schedule[1].remainingDebt, const Money(2864146));

        // Месяц 3 (март): проценты 334.15, долг 691.18, остаток 27 950.28
        expect(schedule[2].payment, const Money(102533));
        expect(schedule[2].interest, const Money(33415));
        expect(schedule[2].principalPaid, const Money(69118));
        expect(schedule[2].remainingDebt, const Money(2795028));

        // Месяц 4 (апрель): проценты 326.09, долг 699.24, остаток 27 251.04
        expect(schedule[3].payment, const Money(102533));
        expect(schedule[3].interest, const Money(32609));
        expect(schedule[3].principalPaid, const Money(69924));
        expect(schedule[3].remainingDebt, const Money(2725104));

        // Запуск симуляции до 15 апреля 2026 года (105 дней: 31 + 28 + 31 + 15)
        sim.runDays(105);
        expect(sim.currentDate, const SimDate(2026, 4, 16));

        // 1. Проверка остатка кредита на 15.04 (сходится с графиком до копейки)
        expect(
          sim.enterprise.loanPrincipal,
          const Money(2725104),
          reason:
              'Остаток основного долга на 15.04 должен составлять 27 251.04 Br',
        );
        expect(
          sim.enterprise.ledger.getBalance(Account.a67).credit,
          const Money(2725104),
          reason: 'Сальдо счета 67 на 15.04 должно составлять 27 251.04 Br',
        );

        // 2. Проверка: сумма процентов + основного долга = сумме аннуитетов
        final totalInterest = sim.enterprise.accumulatedLoanInterest;
        final totalPrincipal = sim.enterprise.accumulatedLoanPrincipalRepaid;
        const totalExpectedAnnuities = Money(102533 * 4); // 4 101.32 Br

        expect(
          totalInterest,
          const Money(35000 + 34212 + 33415 + 32609), // 1 352.36 Br
        );
        expect(
          totalPrincipal,
          const Money(67533 + 68321 + 69118 + 69924), // 2 748.96 Br
        );
        expect(
          totalInterest + totalPrincipal,
          totalExpectedAnnuities,
          reason:
              'Сумма процентов и основного долга должна быть равна сумме аннуитетов',
        );

        // 3. Баланс сходится
        final bs = generateBalanceSheet(
          sim.enterprise.ledger,
          asOf: sim.currentDate,
        );
        expect(bs.isBalanced, isTrue);
      },
    );

    test('Daily interest accrual via F207 (base 365)', () {
      final sim = Simulation.fromPreset(seed: 42);

      // В день 1 долг = 30 000 Br. Суточный процент = 30 000 * 0.14 / 365 ≈ 11.51 Br
      sim.step();
      final expectedDailyInterest = interestForPeriod(
        remainingPrincipal: const Money(3000000),
        annualInterestRate: 0.14,
        daysInPeriod: 1,
        baseDays: 365,
      );
      expect(sim.enterprise.dailyLoanInterest, expectedDailyInterest);
      expect(expectedDailyInterest, const Money(1151)); // 11.51 Br = 1 151 коп.
    });

    test(
      'Regular fixed expenses (§11.6) are paid on their scheduled dates',
      () {
        final sim = Simulation.fromPreset(seed: 42);

        // День 1: Маркетинг (300 Br)
        sim.step();
        final marketingPostings = sim.enterprise.ledger.postings
            .where((p) => p.hasTag('Маркетинг'))
            .toList();
        expect(marketingPostings, isNotEmpty);

        // День 5: Аренда (3 500 Br с НДС) и Аннуитет (1 025.33 Br)
        sim.runDays(3); // Дошли до 5 января (было 2-е января, +3 = 5-е)
        expect(sim.currentDate, const SimDate(2026, 1, 5));
        sim.step(); // Выполнили 5 января

        final rentPostings = sim.enterprise.ledger.postings
            .where((p) => p.hasTag('Аренда 100 м²') && p.credit == Account.a51)
            .toList();
        expect(rentPostings.length, 1);
        expect(rentPostings.first.amount, const Money(350000)); // 3 500.00 Br

        final annuityPostings = sim.enterprise.ledger.postings
            .where((p) => p.hasTag('annuity'))
            .toList();
        expect(annuityPostings.length, 2); // interest + principal

        // День 10: Бухгалтерия (700 Br) и Связь/ПО (480 Br)
        sim.runDays(4); // Дошли до 10 января
        expect(sim.currentDate, const SimDate(2026, 1, 10));
        sim.step();

        final acctPostings = sim.enterprise.ledger.postings
            .where(
              (p) =>
                  p.hasTag('Бухгалтерия на аутсорсе') &&
                  p.credit == Account.a51,
            )
            .toList();
        expect(acctPostings.length, 1);
        expect(acctPostings.first.amount, const Money(70000)); // 700.00 Br

        // День 15: Коммунальные (1 320 Br)
        sim.runDays(4); // Дошли до 15 января
        expect(sim.currentDate, const SimDate(2026, 1, 15));
        sim.step();

        final utilPostings = sim.enterprise.ledger.postings
            .where(
              (p) =>
                  p.hasTag('Коммунальные + базовая электроэнергия') &&
                  p.credit == Account.a51,
            )
            .toList();
        expect(utilPostings.length, 1);
        expect(utilPostings.first.amount, const Money(132000)); // 1 320.00 Br

        // День 20: Плановое ТО (200 Br)
        sim.runDays(4); // Дошли до 20 января
        expect(sim.currentDate, const SimDate(2026, 1, 20));
        sim.step();

        final toPostings = sim.enterprise.ledger.postings
            .where(
              (p) =>
                  p.hasTag('Плановое ТО оборудования') &&
                  p.credit == Account.a51,
            )
            .toList();
        expect(toPostings.length, 1);
        expect(
          toPostings.first.amount,
          const Money(24000),
        ); // 240.00 Br с НДС (F01, §11.6: 200 Br без НДС + 20% НДС)

        // Все инварианты баланса выполняются
        sim.enterprise.assertInvariants();
      },
    );

    test('Overdraft interest accrual on negative cash balance (§9, §10)', () {
      final sim = Simulation.fromPreset(seed: 42);

      // Искусственно создаем отрицательный остаток денег (овердрафт)
      sim.enterprise.ledger.post(
        date: sim.currentDate,
        debit: Account.a76,
        credit: Account.a51,
        amount: const Money(
          2500000,
        ), // списываем 25 000 Br при стартовых ~18 744 Br
        description: 'Внезапный отток денег',
      );

      final cashBal = sim.enterprise.ledger.getBalance(Account.a51).netAmount;
      expect(cashBal < Money.zero, isTrue);

      // Шаг: в AccrualsSystem начисляются проценты по овердрафту (16% годовых, база 365)
      sim.step();

      final overdraftPostings = sim.enterprise.ledger.postings
          .where((p) => p.hasTag('overdraft'))
          .toList();
      expect(overdraftPostings, isNotEmpty);
      expect(overdraftPostings.first.debit, Account.a91Interest);
      expect(overdraftPostings.first.credit, Account.a66);

      // Баланс сходится
      final bs = generateBalanceSheet(
        sim.enterprise.ledger,
        asOf: sim.currentDate,
      );
      expect(bs.isBalanced, isTrue);
    });
  });
}
