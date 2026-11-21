import '../accounting/accounts.dart';
import '../accounting/statements.dart';
import '../calendar.dart';
import '../model/enterprise.dart';
import '../money.dart';

/// Месячный отчёт предприятия (ОПиУ, Баланс, ДДС, Маржинальный отчёт, натуральные показатели).
class MonthlyReport {
  /// Отчётный месяц (год и месяц).
  final SimDate month;

  /// Отчёт о прибылях и убытках за отчётный месяц (форма РБ).
  final IncomeStatement incomeStatement;

  /// Бухгалтерский баланс на конец отчётного месяца.
  final BalanceSheet balanceSheet;

  /// Отчёт о движении денежных средств (ДДС) за месяц.
  final CashFlowStatement cashFlowStatement;

  /// Управленческий маржинальный отчёт за месяц (CVP).
  final MarginalStatement marginalStatement;

  /// Всего выпущено изделий за месяц (шт).
  final int totalProduced;

  /// Всего продано изделий за месяц (шт).
  final int totalSold;

  /// Всего списано испорченных изделий за месяц (шт).
  final int totalSpoiled;

  /// Конечный остаток денежных средств (касса + расчётный счёт).
  final Money endingCash;

  const MonthlyReport({
    required this.month,
    required this.incomeStatement,
    required this.balanceSheet,
    required this.cashFlowStatement,
    required this.marginalStatement,
    required this.totalProduced,
    required this.totalSold,
    required this.totalSpoiled,
    required this.endingCash,
  });

  /// Формирует полный месячный отчёт предприятия на основе данных бухгалтерского учёта.
  factory MonthlyReport.generate(
    Enterprise enterprise, {
    required SimDate month,
  }) {
    final from = SimDate(month.year, month.month, 1);
    final to = SimDate(month.year, month.month, month.daysInMonth);

    final incomeStatement = generateIncomeStatement(
      enterprise.ledger,
      from: from,
      to: to,
    );

    final balanceSheet = generateBalanceSheet(enterprise.ledger, asOf: to);

    final cashFlowStatement = generateCashFlowStatement(
      enterprise.ledger,
      from: from,
      to: to,
    );

    final marginalStatement = generateMarginalStatement(
      enterprise.ledger,
      from: from,
      to: to,
    );

    final cash50 = enterprise.ledger.getBalance(Account.a50).netAmount;
    final cash51 = enterprise.ledger.getBalance(Account.a51).netAmount;
    final totalCash =
        (cash50 > Money.zero ? cash50 : Money.zero) +
        (cash51 > Money.zero ? cash51 : Money.zero);

    return MonthlyReport(
      month: from,
      incomeStatement: incomeStatement,
      balanceSheet: balanceSheet,
      cashFlowStatement: cashFlowStatement,
      marginalStatement: marginalStatement,
      totalProduced: enterprise.monthlyProduced,
      totalSold: enterprise.monthlySold,
      totalSpoiled: enterprise.monthlySpoiled,
      endingCash: totalCash,
    );
  }

  Map<String, dynamic> toJson() => {
    'month': month.toJson(),
    'revenueGross': incomeStatement.revenueGross.kopecks,
    'vatOnSales': incomeStatement.vatOnSales.kopecks,
    'revenueNet': incomeStatement.revenueNet.kopecks,
    'costOfGoodsSold': incomeStatement.costOfGoodsSold.kopecks,
    'grossProfit': incomeStatement.grossProfit.kopecks,
    'administrativeExpenses': incomeStatement.administrativeExpenses.kopecks,
    'sellingExpenses': incomeStatement.sellingExpenses.kopecks,
    'operatingProfit': incomeStatement.operatingProfit.kopecks,
    'interestExpense': incomeStatement.interestExpense.kopecks,
    'profitBeforeTax': incomeStatement.profitBeforeTax.kopecks,
    'incomeTax': incomeStatement.incomeTax.kopecks,
    'netProfit': incomeStatement.netProfit.kopecks,
    'totalAssets': balanceSheet.totalAssets.kopecks,
    'totalEquity': balanceSheet.totalEquity.kopecks,
    'totalLiabilities':
        (balanceSheet.longTermLiabilities + balanceSheet.currentLiabilities)
            .kopecks,
    'netOperatingCashFlow': cashFlowStatement.netOperatingCashFlow.kopecks,
    'contributionMargin': marginalStatement.contributionMargin.kopecks,
    'fixedCosts': marginalStatement.fixedCosts.kopecks,
    'totalProduced': totalProduced,
    'totalSold': totalSold,
    'totalSpoiled': totalSpoiled,
    'endingCash': endingCash.kopecks,
  };

  factory MonthlyReport.fromJson(Map<String, dynamic> json) {
    final month = SimDate.fromJson(json['month']);
    final from = SimDate(month.year, month.month, 1);
    final to = SimDate(month.year, month.month, month.daysInMonth);

    final revGross = Money(json['revenueGross'] as int);
    final vat = Money(json['vatOnSales'] as int);
    final revNet = Money(json['revenueNet'] as int);
    final cost = Money(json['costOfGoodsSold'] as int);
    final grossProfit = Money(json['grossProfit'] as int);
    final admin = Money(json['administrativeExpenses'] as int);
    final selling = Money(json['sellingExpenses'] as int);
    final opProfit = Money(json['operatingProfit'] as int);
    final interest = Money(json['interestExpense'] as int);
    final pbt = Money(json['profitBeforeTax'] as int);
    final tax = Money(json['incomeTax'] as int);
    final netProfit = Money(json['netProfit'] as int);

    final income = IncomeStatement(
      from: from,
      to: to,
      revenueGross: revGross,
      vatOnSales: vat,
      revenueNet: revNet,
      costOfGoodsSold: cost,
      grossProfit: grossProfit,
      administrativeExpenses: admin,
      sellingExpenses: selling,
      operatingProfit: opProfit,
      otherIncome: Money.zero,
      otherExpenses: Money.zero,
      interestExpense: interest,
      profitBeforeTax: pbt,
      incomeTax: tax,
      netProfit: netProfit,
    );

    final totalAssets = Money(json['totalAssets'] as int);
    final totalEquity = Money(json['totalEquity'] as int);
    final totalLiab = Money(json['totalLiabilities'] as int);

    final bs = BalanceSheet(
      asOf: to,
      fixedAssetsGross: Money.zero,
      accumulatedDepreciation: Money.zero,
      fixedAssetsNet: Money.zero,
      constructionInProgress: Money.zero,
      nonCurrentAssets: Money.zero,
      materials: Money.zero,
      workInProgress: Money.zero,
      finishedGoods: Money.zero,
      totalInventories: Money.zero,
      vatReceivable: Money.zero,
      accountsReceivable: Money.zero,
      cashRegister: Money.zero,
      bankAccount: Money(json['endingCash'] as int),
      cashInTransit: Money.zero,
      totalCash: Money(json['endingCash'] as int),
      currentAssets: totalAssets,
      totalAssets: totalAssets,
      charterCapital: Money.zero,
      retainedEarnings: Money.zero,
      currentYearProfit: netProfit,
      totalEquity: totalEquity,
      longTermLoans: Money.zero,
      longTermLiabilities: Money.zero,
      shortTermLoans: Money.zero,
      accountsPayableSuppliers: Money.zero,
      taxesPayable: Money.zero,
      socialInsurancePayable: Money.zero,
      payrollPayable: Money.zero,
      otherPayables: Money.zero,
      currentLiabilities: totalLiab,
      totalLiabilitiesAndEquity: totalEquity + totalLiab,
    );

    final cfs = CashFlowStatement(
      from: from,
      to: to,
      operatingInflows: revGross,
      operatingOutflows: cost + admin + selling,
      netOperatingCashFlow: Money(json['netOperatingCashFlow'] as int),
      investingInflows: Money.zero,
      investingOutflows: Money.zero,
      netInvestingCashFlow: Money.zero,
      financingInflows: Money.zero,
      financingOutflows: Money.zero,
      netFinancingCashFlow: Money.zero,
      netCashFlow: Money(json['netOperatingCashFlow'] as int),
      beginningCash: Money.zero,
      endingCash: Money(json['endingCash'] as int),
    );

    final marginal = MarginalStatement(
      from: from,
      to: to,
      revenueNet: revNet,
      variableCosts: cost,
      contributionMargin: Money(json['contributionMargin'] as int),
      contributionMarginRatio: revNet > Money.zero
          ? (json['contributionMargin'] as int) / revNet.kopecks
          : 0.0,
      fixedCosts: Money(json['fixedCosts'] as int),
      operatingProfit: opProfit,
      interestExpense: interest,
      profitBeforeTax: pbt,
      incomeTax: tax,
      netProfit: netProfit,
    );

    return MonthlyReport(
      month: month,
      incomeStatement: income,
      balanceSheet: bs,
      cashFlowStatement: cfs,
      marginalStatement: marginal,
      totalProduced: json['totalProduced'] as int? ?? 0,
      totalSold: json['totalSold'] as int? ?? 0,
      totalSpoiled: json['totalSpoiled'] as int? ?? 0,
      endingCash: Money(json['endingCash'] as int),
    );
  }
}
