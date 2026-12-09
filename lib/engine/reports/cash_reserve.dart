import '../accounting/accounts.dart';
import '../accounting/statements.dart';
import '../calendar.dart';
import '../model/enterprise.dart';
import '../model/obligation.dart';
import '../money.dart';

/// Разбивка зарезервированных средств и расчёт свободного остатка денег (§3.8).
class CashReserveBreakdown {
  /// Суммарный фактический остаток денег (сч. 50 + сч. 51).
  final Money totalCash;

  /// Накопленный, но не выплаченный ФОТ и страховые взносы (34,6% + удержания).
  final Money accruedPayrollAndContributions;

  /// Резерв под НДС (сч. 68.НДС − сч. 18) и налог на прибыль (сч. 68.Прибыль).
  final Money vatAndTaxesReserve;

  /// Кредиторская задолженность перед поставщиками и подрядчиками (сч. 60 + 76).
  final Money suppliersPayable;

  /// Ближайший платёж по кредитам в течение 30 дней (плюс просроченные аннуитеты).
  final Money nextLoanAnnuity;

  /// Суммарный обязательный резерв.
  final Money reservedTotal;

  /// Свободный остаток денег: `totalCash - reservedTotal`.
  final Money freeCash;

  const CashReserveBreakdown({
    required this.totalCash,
    required this.accruedPayrollAndContributions,
    required this.vatAndTaxesReserve,
    required this.suppliersPayable,
    required this.nextLoanAnnuity,
    required this.reservedTotal,
    required this.freeCash,
  });
}

/// Рассчитывает накопленные, но ещё не уплаченные обязательства и свободный остаток денег.
CashReserveBreakdown computeCashReserve(Enterprise ent) {
  final totalCash = ent.totalCash;
  final startOfMonth = SimDate(ent.currentDate.year, ent.currentDate.month, 1);

  final hasMonthPayrollAccrual = ent.ledger.postings.any(
    (p) =>
        p.date.compareTo(startOfMonth) >= 0 &&
        p.date.compareTo(ent.currentDate) <= 0 &&
        p.tags.contains('salary_accrual'),
  );

  // 1. Задолженность по зарплате и взносам (сч. 70, 69, 68.Подоходный, 76.Белгосстрах)
  //    плюс пропорция за прошедшие дни месяца до начисления в последний день.
  final bal70 = ent.ledger.getBalance(Account.a70);
  final bal69 = ent.ledger.getBalance(Account.a69).credit;
  final bal68Pit = ent.ledger.getBalance(Account.a68Pit).credit;
  final bal76Ins = ent.ledger.getBalance(Account.a76Insurance).credit;

  var payrollReserve =
      (bal70.credit - bal70.debit) + bal69 + bal68Pit + bal76Ins;
  if (!hasMonthPayrollAccrual) {
    final monthlyGross = ent.employees.fold<Money>(
      Money.zero,
      (s, e) => s + e.monthlySalary,
    );
    final contribBp =
        ent.settings.payroll.fsznEmployerPensionBp +
        ent.settings.payroll.fsznEmployerSocialBp +
        ent.settings.payroll.belgosstrakhBp;
    final monthlyPayrollTotal =
        monthlyGross + monthlyGross.percentBp(contribBp);
    final proportion = ent.currentDate.day / ent.currentDate.daysInMonth;
    payrollReserve =
        payrollReserve + monthlyPayrollTotal.multiplyRate(proportion);
  }
  if (payrollReserve < Money.zero) {
    payrollReserve = Money.zero;
  }

  // 2. Резерв под НДС (с учётом зафиксированного за закрытый период и сч. 18) и налог на прибыль
  final vat68Credit = ent.ledger.getBalance(Account.a68Vat).credit;
  final vat18Debit = ent.ledger.getBalance(Account.a18).debit;
  final fixedVat = ent.vatPayableForClosedPeriod;
  final unfixedVat = vat68Credit > fixedVat
      ? vat68Credit - fixedVat
      : Money.zero;
  final currentPeriodVat = unfixedVat > vat18Debit
      ? unfixedVat - vat18Debit
      : Money.zero;
  final profitTax68 = ent.ledger.getBalance(Account.a68IncomeTax).credit;
  final vatAndTaxesReserve = fixedVat + currentPeriodVat + profitTax68;

  // 3. Кредиторка поставщикам и разным кредиторам (сч. 60 + 76 без субсчёта 76.Белгосстрах)
  final suppliersPayable =
      ent.ledger.getBalance(Account.a60).credit +
      ent.ledger.getBalance(Account.a76).credit;

  // 4. Ближайший платёж по кредитам в течение 30 дней и непогашенные просроченные аннуитеты
  var nextLoanAnnuity = Money.zero;
  for (final loan in ent.loans) {
    if (loan.remainingPrincipal > Money.zero && loan.remainingMonths > 0) {
      nextLoanAnnuity = nextLoanAnnuity + loan.monthlyAnnuity;
    }
  }
  for (final ob in ent.obligations) {
    if (!ob.isFullyPaid && ob.type == ObligationType.loanAnnuity) {
      nextLoanAnnuity = nextLoanAnnuity + ob.remainingAmount;
    }
  }

  final reservedTotal =
      payrollReserve + vatAndTaxesReserve + suppliersPayable + nextLoanAnnuity;
  final freeCash = totalCash - reservedTotal;

  return CashReserveBreakdown(
    totalCash: totalCash,
    accruedPayrollAndContributions: payrollReserve,
    vatAndTaxesReserve: vatAndTaxesReserve,
    suppliersPayable: suppliersPayable,
    nextLoanAnnuity: nextLoanAnnuity,
    reservedTotal: reservedTotal,
    freeCash: freeCash,
  );
}

/// Оценка ожидаемой прибыли текущего месяца с учётом пропорциональной доли
/// ещё не начисленных в конце месяца ФОТ, взносов и амортизации (§3.8).
Money computeEstimatedFullMonthProfit(Enterprise ent) {
  final startOfMonth = SimDate(ent.currentDate.year, ent.currentDate.month, 1);
  final pnl = generateIncomeStatement(
    ent.ledger,
    from: startOfMonth,
    to: ent.currentDate,
  );

  final hasMonthPayrollAccrual = ent.ledger.postings.any(
    (p) =>
        p.date.compareTo(startOfMonth) >= 0 &&
        p.date.compareTo(ent.currentDate) <= 0 &&
        p.tags.contains('salary_accrual'),
  );
  if (hasMonthPayrollAccrual) {
    return pnl.netProfit;
  }

  final monthlyGross = ent.employees.fold<Money>(
    Money.zero,
    (s, e) => s + e.monthlySalary,
  );
  final contribBp =
      ent.settings.payroll.fsznEmployerPensionBp +
      ent.settings.payroll.fsznEmployerSocialBp +
      ent.settings.payroll.belgosstrakhBp;
  final monthlyDepr = ent.equipment.fold<Money>(
    Money.zero,
    (s, e) => s + e.monthlyDepreciation,
  );
  final unaccruedFixed =
      monthlyGross + monthlyGross.percentBp(contribBp) + monthlyDepr;
  final proportion = ent.currentDate.day / ent.currentDate.daysInMonth;
  return pnl.netProfit - unaccruedFixed.multiplyRate(proportion);
}
