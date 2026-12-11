import '../accounting/accounts.dart';
import '../accounting/statements.dart';
import '../calendar.dart';
import '../formulas/liquidity.dart';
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
    final elapsedDays = ent.currentDate.day - 1;
    final proportion = elapsedDays > 0
        ? elapsedDays / ent.currentDate.daysInMonth
        : 0.0;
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

/// Оценка ожидаемой чистой прибыли за текущий полный месяц с учётом
/// уже накопленного маржинального темпа и полных месячных постоянных расходов
/// (аренда, коммунальные, ФОТ с взносами, амортизация, проценты по кредиту) (§3.8).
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

  // После шага дня currentDate переводится на следующий календарный день,
  // поэтому число фактически отработанных дней в месяце = day - 1.
  final elapsedDays = ent.currentDate.day - 1;
  if (elapsedDays <= 0) {
    return pnl.netProfit;
  }

  final daysInMonth = ent.currentDate.daysInMonth;
  final marginal = generateMarginalStatement(
    ent.ledger,
    from: startOfMonth,
    to: ent.currentDate,
  );

  // Экстраполируем накопленный маржинальный доход (выручка − себестоимость − порча − эквайринг)
  // на полный календарный месяц.
  final projectedContribution = marginal.contributionMargin.multiplyRate(
    daysInMonth / elapsedDays,
  );

  // 1. Месячный ФОТ, страховые взносы и амортизация
  final monthlyGross = ent.employees.fold<Money>(
    Money.zero,
    (s, e) => s + e.monthlySalary,
  );
  final contribBp =
      ent.settings.payroll.fsznEmployerPensionBp +
      ent.settings.payroll.fsznEmployerSocialBp +
      ent.settings.payroll.belgosstrakhBp;
  final monthlyPayrollTotal = monthlyGross + monthlyGross.percentBp(contribBp);
  final monthlyDepr = ent.equipment.fold<Money>(
    Money.zero,
    (s, e) => s + e.monthlyDepreciation,
  );

  // 2. Регулярные постоянные расходы месяца без НДС (как в PaymentsSystem)
  var monthlyFixedOperating = Money.zero;
  if (ent.areFixedExpensesEnabled) {
    final isVatEnabled = ent.settings.tax.effectiveVatEnabled;
    for (final exp in ent.preset.fixedExpenses) {
      final lower = exp.name.toLowerCase();
      final isMaintenance = lower.contains('то');
      if (isMaintenance && !(ent.equipmentMaintenanceEnabled['all'] ?? true)) {
        continue;
      }
      var amountGross = exp.amountGross;
      if (lower.contains('аренда') || lower.contains('rent')) {
        if (ent.isHqOwned) {
          continue; // Собственное головное помещение: базовая аренда = 0
        }
        final mult =
            ent.tariffMultipliers['rent'] ??
            ent.tariffMultipliers['all'] ??
            1.0;
        amountGross = amountGross.multiplyRate(mult);
      } else if (lower.contains('коммунал') || lower.contains('utilities')) {
        final mult =
            (ent.tariffMultipliers['utilities'] ??
                ent.tariffMultipliers['all'] ??
                1.0) *
            ent.inflationMultiplier;
        amountGross = amountGross.multiplyRate(mult);
      } else if (lower.contains('маркетинг') || lower.contains('marketing')) {
        final mult =
            ent.tariffMultipliers['marketing'] ??
            ent.tariffMultipliers['all'] ??
            1.0;
        amountGross = amountGross.multiplyRate(mult);
      }
      final netExpense = (isVatEnabled && exp.vatRateBp > 0)
          ? amountGross.netFromGross(exp.vatRateBp)
          : amountGross;
      monthlyFixedOperating = monthlyFixedOperating + netExpense;
    }
    for (final extra in ent.extraRecurringExpenses) {
      monthlyFixedOperating = monthlyFixedOperating + extra.amountPerMonth;
    }
    final extraRentGross = ent.totalExtraMonthlyRentGross;
    if (extraRentGross > Money.zero) {
      final mult =
          ent.tariffMultipliers['rent'] ?? ent.tariffMultipliers['all'] ?? 1.0;
      final adjRent = extraRentGross.multiplyRate(mult);
      monthlyFixedOperating =
          monthlyFixedOperating +
          (isVatEnabled ? adjRent.netFromGross(2000) : adjRent);
    }
    final extraUtilGross = ent.totalExtraMonthlyUtilitiesGross;
    if (extraUtilGross > Money.zero) {
      final mult =
          (ent.tariffMultipliers['utilities'] ??
              ent.tariffMultipliers['all'] ??
              1.0) *
          ent.inflationMultiplier;
      final adjUtil = extraUtilGross.multiplyRate(mult);
      monthlyFixedOperating =
          monthlyFixedOperating +
          (isVatEnabled ? adjUtil.netFromGross(2000) : adjUtil);
    }
  }

  // Разовые внеплановые расходы текущего месяца (ремонты, подбор персонала и т.п.)
  var oneOffExpenses = Money.zero;
  for (final p in ent.ledger.postings) {
    if (p.date.compareTo(startOfMonth) < 0 ||
        p.date.compareTo(ent.currentDate) > 0) {
      continue;
    }
    if (p.debit == Account.a26 &&
        (p.tags.contains('repair') || p.tags.contains('recruitment'))) {
      oneOffExpenses = oneOffExpenses + p.amount;
    }
  }

  // 3. Месячные проценты по кредитам (факт месяца, если уже начислены, иначе расчёт)
  var monthlyInterest = pnl.interestExpense;
  if (monthlyInterest <= Money.zero) {
    for (final loan in ent.loans) {
      if (loan.remainingPrincipal > Money.zero && loan.remainingMonths > 0) {
        monthlyInterest =
            monthlyInterest +
            interestForPeriod(
              remainingPrincipal: loan.remainingPrincipal,
              annualInterestRate: loan.annualRate,
              daysInPeriod: daysInMonth,
              baseDays: 365,
            );
      }
    }
  }

  final totalMonthlyFixed =
      monthlyPayrollTotal +
      monthlyDepr +
      monthlyFixedOperating +
      oneOffExpenses;

  final projectedPbt =
      projectedContribution -
      totalMonthlyFixed +
      pnl.otherIncome -
      pnl.otherExpenses -
      monthlyInterest;

  // 4. Оценка налога (УСН 6% от выручки или налог на прибыль 20% в конце квартала)
  var estimatedTax = Money.zero;
  final isQuarterEnd = ent.currentDate.month % 3 == 0;
  if (ent.settings.tax.isUsn) {
    final projectedRevenue = pnl.revenueNet.multiplyRate(
      daysInMonth / elapsedDays,
    );
    if (projectedRevenue > Money.zero) {
      estimatedTax = projectedRevenue.percentBp(ent.settings.tax.usnRateBp);
    }
  } else if (projectedPbt > Money.zero) {
    var taxableBase = projectedPbt;
    if (ent.settings.tax.lossCarryforward &&
        ent.accumulatedLossCarryforward > Money.zero) {
      taxableBase = taxableBase > ent.accumulatedLossCarryforward
          ? taxableBase - ent.accumulatedLossCarryforward
          : Money.zero;
    }
    if (isQuarterEnd && taxableBase > Money.zero) {
      estimatedTax = taxableBase.percentBp(ent.settings.tax.incomeTaxRateBp);
    }
  }

  return projectedPbt - estimatedTax;
}
