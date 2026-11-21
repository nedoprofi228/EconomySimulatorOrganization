import 'package:economic_lab/engine/accounting/accounts.dart';
import 'package:economic_lab/engine/accounting/statements.dart';
import 'package:economic_lab/engine/calendar.dart';
import 'package:economic_lab/engine/money.dart';
import 'package:economic_lab/engine/simulation.dart';
import 'package:test/test.dart';

void main() {
  group('Payroll and Social Contributions (T24)', () {
    test('January preset: FOT 11400, advance 4560, PIT 1482, FSZN 1% 114, '
        'FSZN 34% 3876, Belgosstrakh 68.40, settlement 5244', () {
      final sim = Simulation.fromPreset(seed: 42);

      // 1. Дни 1-19: начислений и выплат зарплаты нет
      sim.runDays(19);
      expect(sim.currentDate, const SimDate(2026, 1, 20));

      var bal70 = sim.enterprise.ledger.getBalance(Account.a70);
      expect(bal70.debit, Money.zero);
      expect(bal70.credit, Money.zero);

      // 2. День 20: выплата аванса (40% оклада = 4 560 Br)
      sim.step();
      expect(sim.currentDate, const SimDate(2026, 1, 21));

      bal70 = sim.enterprise.ledger.getBalance(Account.a70);
      // Аванс на дебете счета 70: 4 560.00 Br
      expect(bal70.debit, const Money(456000));
      expect(bal70.credit, Money.zero);

      // Расчётный счёт уменьшился на аванс (с учётом дневной выручки)
      final advancePostings = sim.enterprise.ledger.postings
          .where((p) => p.hasTag('advance'))
          .toList();
      expect(advancePostings.length, 1);
      expect(advancePostings.first.amount, const Money(456000));
      expect(advancePostings.first.debit, Account.a70);
      expect(advancePostings.first.credit, Account.a51);

      // Баланс сходится
      var bs = generateBalanceSheet(
        sim.enterprise.ledger,
        asOf: sim.currentDate,
      );
      expect(bs.isBalanced, isTrue);

      // 3. Дни 21-30: работа без зарплатных проводок
      sim.runDays(10);
      expect(sim.currentDate, const SimDate(2026, 1, 31));

      // 4. День 31: последний день января -> начисления и удержания
      sim.step();
      expect(sim.currentDate, const SimDate(2026, 2, 1));

      final jan31 = const SimDate(2026, 1, 31);

      // Начисление ФОТ: Дт 20/44/26 Кт 70 на сумму 11 400.00 Br
      final salaryPostings = sim.enterprise.ledger.postings
          .where((p) => p.date == jan31 && p.hasTag('salary_accrual'))
          .toList();
      final totalGrossSalary = salaryPostings.fold(
        Money.zero,
        (s, p) => s + p.amount,
      );
      expect(
        totalGrossSalary,
        const Money(1140000),
        reason: 'Месячный ФОТ января должен быть 11 400 Br',
      );

      // По подразделениям:
      final prodSalary = salaryPostings
          .where((p) => p.debit == Account.a20)
          .fold(Money.zero, (s, p) => s + p.amount);
      expect(
        prodSalary,
        const Money(600000),
        reason: 'Пекари (сч. 20): 4 * 1500 = 6000 Br',
      );

      final salesSalary = salaryPostings
          .where((p) => p.debit == Account.a44)
          .fold(Money.zero, (s, p) => s + p.amount);
      expect(
        salesSalary,
        const Money(260000),
        reason: 'Продавцы (сч. 44): 2 * 1300 = 2600 Br',
      );

      final adminSalary = salaryPostings
          .where((p) => p.debit == Account.a26)
          .fold(Money.zero, (s, p) => s + p.amount);
      expect(
        adminSalary,
        const Money(280000),
        reason: 'Технолог + уборщик (сч. 26): 2200 + 600 = 2800 Br',
      );

      // Взнос ФСЗН нанимателя 34%: Дт 20/44/26 Кт 69 на сумму 3 876.00 Br
      final fsznEmployerPostings = sim.enterprise.ledger.postings
          .where((p) => p.date == jan31 && p.hasTag('fszn_employer'))
          .toList();
      final totalFsznEmployer = fsznEmployerPostings.fold(
        Money.zero,
        (s, p) => s + p.amount,
      );
      expect(
        totalFsznEmployer,
        const Money(387600),
        reason: 'Взнос ФСЗН 34% с нанимателя: 11 400 * 0.34 = 3 876 Br',
      );

      // Взнос Белгосстрах 0.6%: Дт 20/44/26 Кт 76.Белгосстрах на сумму 68.40 Br
      final insurancePostings = sim.enterprise.ledger.postings
          .where((p) => p.date == jan31 && p.hasTag('belgosstrakh'))
          .toList();
      final totalInsurance = insurancePostings.fold(
        Money.zero,
        (s, p) => s + p.amount,
      );
      expect(
        totalInsurance,
        const Money(6840),
        reason: 'Белгосстрах 0.6%: 11 400 * 0.006 = 68.40 Br',
      );

      // Удержание подоходного налога 13%: Дт 70 Кт 68.Подоходный на сумму 1 482.00 Br
      final pitPostings = sim.enterprise.ledger.postings
          .where((p) => p.date == jan31 && p.hasTag('pit_withholding'))
          .toList();
      final totalPit = pitPostings.fold(Money.zero, (s, p) => s + p.amount);
      expect(
        totalPit,
        const Money(148200),
        reason: 'Подоходный налог 13%: 11 400 * 0.13 = 1 482 Br',
      );

      // Удержание ФСЗН с работника 1%: Дт 70 Кт 69 на сумму 114.00 Br
      final fsznEmployeePostings = sim.enterprise.ledger.postings
          .where((p) => p.date == jan31 && p.hasTag('fszn_employee'))
          .toList();
      final totalFsznEmployee = fsznEmployeePostings.fold(
        Money.zero,
        (s, p) => s + p.amount,
      );
      expect(
        totalFsznEmployee,
        const Money(11400),
        reason: 'ФСЗН 1% с работника: 11 400 * 0.01 = 114 Br',
      );

      // Сальдо счета 70 к выплате («на руки»):
      // 11 400 (ФОТ) - 4 560 (аванс) - 1 482 (подоходный) - 114 (ФСЗН 1%) = 5 244.00 Br
      bal70 = sim.enterprise.ledger.getBalance(Account.a70);
      expect(bal70.debit, Money.zero);
      expect(
        bal70.credit,
        const Money(524400),
        reason: 'Кредитовое сальдо сч. 70 к выплате: 5 244 Br',
      );

      // Сальдо налогов к перечислению
      final balPit = sim.enterprise.ledger.getBalance(Account.a68Pit);
      expect(balPit.credit, const Money(148200));

      final balFszn = sim.enterprise.ledger.getBalance(Account.a69);
      expect(balFszn.credit, const Money(399000)); // 3876 + 114 = 3990

      final balIns = sim.enterprise.ledger.getBalance(Account.a76Insurance);
      expect(balIns.credit, const Money(6840));

      // Баланс сходится
      bs = generateBalanceSheet(sim.enterprise.ledger, asOf: sim.currentDate);
      expect(bs.isBalanced, isTrue);

      // 5. Дни 1-4 февраля: налоги и зарплата ждут 5-го числа
      sim.runDays(3);
      expect(sim.currentDate, const SimDate(2026, 2, 4));

      // 6. День 5 февраля: день окончательного расчёта и уплаты налогов
      sim.step();
      expect(sim.currentDate, const SimDate(2026, 2, 5));

      // В день 5-го числа:
      sim.step();
      expect(sim.currentDate, const SimDate(2026, 2, 6));

      // Проверяем, что все счета расчётов с работниками и бюджетом обнулились
      bal70 = sim.enterprise.ledger.getBalance(Account.a70);
      expect(
        bal70.credit,
        Money.zero,
        reason: 'Задолженность по зарплате полностью выплачена',
      );
      expect(bal70.debit, Money.zero);

      final balPitAfter = sim.enterprise.ledger.getBalance(Account.a68Pit);
      expect(
        balPitAfter.credit,
        Money.zero,
        reason: 'Подоходный налог перечислен в бюджет',
      );

      final balFsznAfter = sim.enterprise.ledger.getBalance(Account.a69);
      expect(
        balFsznAfter.credit,
        Money.zero,
        reason: 'Взносы в ФСЗН перечислены',
      );

      final balInsAfter = sim.enterprise.ledger.getBalance(
        Account.a76Insurance,
      );
      expect(
        balInsAfter.credit,
        Money.zero,
        reason: 'Взносы в Белгосстрах перечислены',
      );

      // Итоговый баланс предприятия соблюдается
      bs = generateBalanceSheet(sim.enterprise.ledger, asOf: sim.currentDate);
      expect(bs.isBalanced, isTrue);
    });

    test('Invariants hold continuously on every single day for 60 days', () {
      final sim = Simulation.fromPreset(seed: 42);
      for (var day = 0; day < 60; day++) {
        sim.step();
        final bs = generateBalanceSheet(
          sim.enterprise.ledger,
          asOf: sim.currentDate,
        );
        expect(
          bs.isBalanced,
          isTrue,
          reason: 'Баланс нарушен на день $day (${sim.currentDate})',
        );
      }
    });

    test(
      'Progressive PIT scale correctly applies 25% bracket above 350 000 Br',
      () {
        final sim = Simulation.fromPreset(seed: 42);

        // Устанавливаем сотруднику предварительный совокупный доход 340 000 Br
        // и оклад 20 000 Br за текущий месяц (итого 360 000 Br: 350к по 13%, 10к по 25%)
        final emp = sim.enterprise.employees.first;
        emp.cumulativeYearlyIncome = const Money(34000000); // 340 000 Br
        emp.cumulativeYearlyPitPaid = const Money(
          34000000,
        ).percentBp(1300); // 44 200 Br
        emp.monthlySalary = const Money(2000000); // 20 000 Br

        // Запускаем симуляцию до конца января
        sim.runDays(31);

        // Ожидаемый налог:
        // Всего за год 360 000 Br:
        // 350 000 * 13% = 45 500 Br
        // 10 000 * 25% = 2 500 Br
        // Итого годовой налог = 48 000 Br
        // Ранее уплачено = 44 200 Br
        // К уплате за месяц = 48 000 - 44 200 = 3 800 Br
        expect(emp.cumulativeYearlyIncome, const Money(36000000));
        expect(emp.cumulativeYearlyPitPaid, const Money(4800000));
      },
    );

    test('Employee serialization preserves full state and pending advance', () {
      final sim1 = Simulation.fromPreset(seed: 42);
      sim1.runDays(20); // 20 января: аванс выдан

      final json = sim1.toJson();
      final sim2 = Simulation.fromJson(json);

      expect(
        sim2.enterprise.employees.length,
        sim1.enterprise.employees.length,
      );
      for (var i = 0; i < sim1.enterprise.employees.length; i++) {
        final e1 = sim1.enterprise.employees[i];
        final e2 = sim2.enterprise.employees[i];
        expect(e2.id, e1.id);
        expect(e2.position, e1.position);
        expect(e2.monthlySalary, e1.monthlySalary);
        expect(e2.departmentAccountCode, e1.departmentAccountCode);
        expect(e2.pendingAdvance, e1.pendingAdvance);
        expect(e2.cumulativeYearlyIncome, e1.cumulativeYearlyIncome);
        expect(e2.cumulativeYearlyPitPaid, e1.cumulativeYearlyPitPaid);
      }
      expect(sim2.stateHash(), sim1.stateHash());
    });
  });
}
