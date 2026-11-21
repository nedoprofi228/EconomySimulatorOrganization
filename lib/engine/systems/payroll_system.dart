import '../accounting/accounts.dart';
import '../formulas/payroll.dart';
import '../model/enterprise.dart';
import '../model/obligation.dart';
import '../money.dart';
import 'base_system.dart';

/// Подсистема 8-9: Зарплата, взносы и подоходный налог (§5, §11.5).
///
/// Реализует:
/// 1. Выплату аванса 20-го числа месяца (40% оклада, без удержаний):
///    - Проводка: Дт 70 Кт 51.
/// 2. Начисление зарплаты и взносов в последний день месяца:
///    - Начисление ФОТ: Дт 20/44/26 Кт 70
///    - Взнос ФСЗН нанимателя (34% = 28% пенсионное + 6% социальное): Дт 20/44/26 Кт 69
///    - Взнос Белгосстрах (0,6%): Дт 20/44/26 Кт 76.Белгосстрах
///    - Удержание подоходного налога (13%/25%/30% нарастающим итогом): Дт 70 Кт 68.Подоходный
///    - Удержание взноса ФСЗН с работника (1% пенсионное): Дт 70 Кт 69
/// 3. Окончательный расчёт и уплату налогов 5-го числа следующего месяца:
///    - Выплата зарплаты «на руки»: Дт 70 Кт 51
///    - Перечисление подоходного налога в бюджет: Дт 68.Подоходный Кт 51
///    - Перечисление взносов в ФСЗН (34% + 1% = 35%): Дт 69 Кт 51
///    - Перечисление взносов в Белгосстрах (0,6%): Дт 76.Белгосстрах Кт 51
class PayrollSystem implements SimulationSubsystem {
  const PayrollSystem();

  @override
  String get name => 'Payroll';

  @override
  void step(Enterprise enterprise, int dayIndex, int seed) {
    processPayments(enterprise, dayIndex, seed);
    processAccruals(enterprise, dayIndex, seed);
  }

  /// Обработка денежных выплат по заработной плате (Шаг 8 симуляции).
  void processPayments(Enterprise enterprise, int dayIndex, int seed) {
    final curDate = enterprise.currentDate;
    final payrollSettings = enterprise.settings.payroll;

    // 1. Выплата аванса 20-го числа месяца (§5.4)
    if (curDate.day == payrollSettings.advanceDay) {
      final advanceRateBp = (payrollSettings.advanceShare * 10000).round();
      var totalAdvance = Money.zero;

      for (final emp in enterprise.employees) {
        final advance = emp.monthlySalary.percentBp(advanceRateBp);
        emp.pendingAdvance = emp.pendingAdvance + advance;
        totalAdvance = totalAdvance + advance;
      }

      if (totalAdvance > Money.zero) {
        if (enterprise.availableCash >= totalAdvance) {
          enterprise.ledger.post(
            date: curDate,
            debit: Account.a70,
            credit: Account.a51,
            amount: totalAdvance,
            description:
                'Выплата аванса по заработной плате за ${curDate.month} месяц',
            tags: ['payment', 'payroll', 'advance'],
          );
        } else {
          final obId = 'payroll_advance_${curDate.year}_${curDate.month}';
          if (!enterprise.obligations.any((o) => o.id == obId)) {
            enterprise.obligations.add(
              Obligation(
                id: obId,
                description: 'Аванс по заработной плате',
                type: ObligationType.payrollAdvance,
                dueDate: curDate,
                originalAmount: totalAdvance,
              ),
            );
          }
        }
      }
    }

    // 2. Окончательный расчёт и уплата налогов 5-го числа (§5.4)
    if (curDate.day == payrollSettings.settlementDay) {
      // А. Выплата оставшейся задолженности работникам («на руки»)
      final unpaidSalary = enterprise.ledger.getBalance(Account.a70).credit;
      if (unpaidSalary > Money.zero) {
        if (enterprise.availableCash >= unpaidSalary) {
          enterprise.ledger.post(
            date: curDate,
            debit: Account.a70,
            credit: Account.a51,
            amount: unpaidSalary,
            description: 'Выплата заработной платы (окончательный расчёт)',
            tags: ['payment', 'payroll', 'salary_settlement'],
          );
        } else {
          final obId = 'payroll_salary_${curDate.year}_${curDate.month}';
          if (!enterprise.obligations.any((o) => o.id == obId)) {
            enterprise.obligations.add(
              Obligation(
                id: obId,
                description: 'Заработная плата (окончательный расчёт)',
                type: ObligationType.payrollSalary,
                dueDate: curDate,
                originalAmount: unpaidSalary,
              ),
            );
          }
        }
      }

      // Б. Перечисление удержанного подоходного налога в бюджет
      final unpaidPit = enterprise.ledger.getBalance(Account.a68Pit).credit;
      if (unpaidPit > Money.zero) {
        if (enterprise.availableCash >= unpaidPit) {
          enterprise.ledger.post(
            date: curDate,
            debit: Account.a68Pit,
            credit: Account.a51,
            amount: unpaidPit,
            description: 'Уплата подоходного налога в бюджет',
            tags: ['payment', 'tax', 'tax_pit'],
          );
        } else {
          final obId = 'payroll_pit_${curDate.year}_${curDate.month}';
          if (!enterprise.obligations.any((o) => o.id == obId)) {
            enterprise.obligations.add(
              Obligation(
                id: obId,
                description: 'Подоходный налог с заработной платы',
                type: ObligationType.payrollIncomeTax,
                dueDate: curDate,
                originalAmount: unpaidPit,
              ),
            );
          }
        }
      }

      // В. Перечисление взносов в ФСЗН (34% наниматель + 1% работник = 35%)
      final unpaidFszn = enterprise.ledger.getBalance(Account.a69).credit;
      if (unpaidFszn > Money.zero) {
        if (enterprise.availableCash >= unpaidFszn) {
          enterprise.ledger.post(
            date: curDate,
            debit: Account.a69,
            credit: Account.a51,
            amount: unpaidFszn,
            description: 'Перечисление страховых взносов в ФСЗН (35%)',
            tags: ['payment', 'tax', 'fszn_payment'],
          );
        } else {
          final obId = 'payroll_fszn_${curDate.year}_${curDate.month}';
          if (!enterprise.obligations.any((o) => o.id == obId)) {
            enterprise.obligations.add(
              Obligation(
                id: obId,
                description: 'Взносы в ФСЗН',
                type: ObligationType.payrollFszn,
                dueDate: curDate,
                originalAmount: unpaidFszn,
              ),
            );
          }
        }
      }

      // Г. Перечисление взносов в Белгосстрах (0,6%)
      final unpaidInsurance = enterprise.ledger
          .getBalance(Account.a76Insurance)
          .credit;
      if (unpaidInsurance > Money.zero) {
        if (enterprise.availableCash >= unpaidInsurance) {
          enterprise.ledger.post(
            date: curDate,
            debit: Account.a76Insurance,
            credit: Account.a51,
            amount: unpaidInsurance,
            description: 'Перечисление страховых взносов в Белгосстрах (0,6%)',
            tags: ['payment', 'insurance', 'belgosstrakh_payment'],
          );
        } else {
          final obId = 'payroll_insurance_${curDate.year}_${curDate.month}';
          if (!enterprise.obligations.any((o) => o.id == obId)) {
            enterprise.obligations.add(
              Obligation(
                id: obId,
                description: 'Страховые взносы в Белгосстрах',
                type: ObligationType.payrollInsurance,
                dueDate: curDate,
                originalAmount: unpaidInsurance,
              ),
            );
          }
        }
      }
    }
  }

  /// Обработка начислений и удержаний по заработной плате (Шаг 9 симуляции).
  void processAccruals(Enterprise enterprise, int dayIndex, int seed) {
    final curDate = enterprise.currentDate;
    final isLastDay = curDate.addDays(1).month != curDate.month;

    // Начисления производятся только в последний день месяца (§5.1)
    if (!isLastDay) return;

    final payrollSettings = enterprise.settings.payroll;
    final fsznEmployerBp =
        payrollSettings.fsznEmployerPensionBp +
        payrollSettings.fsznEmployerSocialBp; // 2800 + 600 = 3400 bp (34%)
    final belgosstrakhBp = payrollSettings.belgosstrakhBp; // 60 bp (0.6%)

    // Группировка начисленного оклада по счетам затрат подразделений ('20', '44', '26')
    final deptGross = <String, Money>{};
    for (final emp in enterprise.employees) {
      final dept = emp.departmentAccountCode;
      deptGross[dept] = (deptGross[dept] ?? Money.zero) + emp.monthlySalary;
    }

    // 1. Начисление ФОТ, ФСЗН 34% и Белгосстраха 0.6% по подразделениям
    for (final entry in deptGross.entries) {
      final deptCode = entry.key;
      final gross = entry.value;
      if (gross <= Money.zero) continue;

      final deptAccount = _accountForDeptCode(deptCode);

      // А. Начисление заработной платы: Дт <Счет> Кт 70
      enterprise.ledger.post(
        date: curDate,
        debit: deptAccount,
        credit: Account.a70,
        amount: gross,
        description: 'Начисление заработной платы: подразделение $deptCode',
        tags: ['accrual', 'payroll', 'salary_accrual', 'dept_$deptCode'],
      );

      // Б. Взнос ФСЗН нанимателя (34%): Дт <Счет> Кт 69
      final fsznEmployerAmount = gross.percentBp(fsznEmployerBp);
      if (fsznEmployerAmount > Money.zero) {
        enterprise.ledger.post(
          date: curDate,
          debit: deptAccount,
          credit: Account.a69,
          amount: fsznEmployerAmount,
          description: 'Взнос в ФСЗН нанимателя (34%): подразделение $deptCode',
          tags: ['accrual', 'payroll', 'fszn_employer', 'dept_$deptCode'],
        );
      }

      // В. Взнос в Белгосстрах (0,6%): Дт <Счет> Кт 76.Белгосстрах
      final insuranceAmount = gross.percentBp(belgosstrakhBp);
      if (insuranceAmount > Money.zero) {
        enterprise.ledger.post(
          date: curDate,
          debit: deptAccount,
          credit: Account.a76Insurance,
          amount: insuranceAmount,
          description: 'Взнос в Белгосстрах (0,6%): подразделение $deptCode',
          tags: ['accrual', 'payroll', 'belgosstrakh', 'dept_$deptCode'],
        );
      }
    }

    // 2. Удержание подоходного налога (13%/25%/30%) по работникам нарастающим итогом
    var totalPit = Money.zero;
    for (final emp in enterprise.employees) {
      emp.cumulativeYearlyIncome =
          emp.cumulativeYearlyIncome + emp.monthlySalary;
      final pit = calculatePersonalIncomeTaxYearly(
        cumulativeYearlyIncome: emp.cumulativeYearlyIncome,
        previousTaxPaid: emp.cumulativeYearlyPitPaid,
      );
      emp.cumulativeYearlyPitPaid = emp.cumulativeYearlyPitPaid + pit;
      totalPit = totalPit + pit;
    }

    if (totalPit > Money.zero) {
      enterprise.ledger.post(
        date: curDate,
        debit: Account.a70,
        credit: Account.a68Pit,
        amount: totalPit,
        description: 'Удержание подоходного налога из заработной платы',
        tags: ['withholding', 'payroll', 'pit_withholding'],
      );
    }

    // 3. Удержание взноса ФСЗН с работников (1%): Дт 70 Кт 69
    var totalEmployeeFszn = Money.zero;
    for (final emp in enterprise.employees) {
      final empFszn = employeeFszn(
        emp.monthlySalary,
        rateBp: payrollSettings.fsznEmployeeBp,
      );
      totalEmployeeFszn = totalEmployeeFszn + empFszn;
    }

    if (totalEmployeeFszn > Money.zero) {
      enterprise.ledger.post(
        date: curDate,
        debit: Account.a70,
        credit: Account.a69,
        amount: totalEmployeeFszn,
        description: 'Удержание взноса в ФСЗН (1%) из заработной платы',
        tags: ['withholding', 'payroll', 'fszn_employee'],
      );
    }

    // 4. Сброс выданных авансов за закрытый месяц
    for (final emp in enterprise.employees) {
      emp.pendingAdvance = Money.zero;
    }
  }

  /// Сброс налоговой базы подоходного налога в начале нового календарного года.
  void resetYearlyTaxBase(Enterprise enterprise) {
    for (final emp in enterprise.employees) {
      emp.cumulativeYearlyIncome = Money.zero;
      emp.cumulativeYearlyPitPaid = Money.zero;
    }
  }

  /// Сопоставляет строковый код подразделения бухгалтерскому счету.
  static Account _accountForDeptCode(String code) {
    switch (code) {
      case '20':
        return Account.a20;
      case '44':
        return Account.a44;
      case '26':
        return Account.a26;
      default:
        return Account.fromCode(code);
    }
  }
}
