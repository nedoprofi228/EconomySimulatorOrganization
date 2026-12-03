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

  /// Число сотрудников на конец месяца.
  final int headcount;

  /// Число пекарей на конец месяца.
  final int bakersCount;

  /// Начисленный ФОТ за месяц (кредит сч. 70).
  final Money payrollGross;

  /// Взносы нанимателя 34,6% за месяц (кредит сч. 69 без 1% удержания + сч. 76.Белгосстрах).
  final Money payrollEmployerContributions;

  /// Материальные затраты месяца (Дт 43 Кт 10).
  final Money materialCosts;

  /// Начисленная амортизация за месяц (кредит сч. 02).
  final Money depreciationExpense;

  /// Первоначальная стоимость активной части ОС на конец месяца (всё кроме furniture).
  final Money activeFixedAssetsGross;

  /// Выпуск продукции за месяц по изделиям (шт).
  final Map<String, int> producedByProduct;

  /// Продажи продукции за месяц по изделиям (шт).
  final Map<String, int> soldByProduct;

  /// Выручка без НДС за месяц по изделиям.
  final Map<String, Money> revenueNetByProduct;

  /// Списанная переменная себестоимость за месяц по изделиям.
  final Map<String, Money> variableCostByProduct;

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
    this.headcount = 0,
    this.bakersCount = 0,
    this.payrollGross = Money.zero,
    this.payrollEmployerContributions = Money.zero,
    this.materialCosts = Money.zero,
    this.depreciationExpense = Money.zero,
    this.activeFixedAssetsGross = Money.zero,
    this.producedByProduct = const {},
    this.soldByProduct = const {},
    this.revenueNetByProduct = const {},
    this.variableCostByProduct = const {},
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

    var payrollGrossKopecks = 0;
    var employerContribKopecks = 0;
    var materialCostsKopecks = 0;
    var depreciationKopecks = 0;

    for (final p in enterprise.ledger.postings) {
      if (p.date.compareTo(from) < 0 || p.date.compareTo(to) > 0) continue;

      if (p.credit == Account.a70) {
        payrollGrossKopecks += p.amount.kopecks;
      }
      if ((p.credit == Account.a69 && p.debit != Account.a70) ||
          p.credit == Account.a76Insurance) {
        employerContribKopecks += p.amount.kopecks;
      }
      if (p.debit == Account.a43 && p.credit == Account.a10) {
        materialCostsKopecks += p.amount.kopecks;
      }
      if (p.credit == Account.a02) {
        depreciationKopecks += p.amount.kopecks;
      }
    }

    final headcount = enterprise.employees.length;
    final bakersCount = enterprise.employees.where((e) {
      final pos = e.position.toLowerCase();
      final id = e.id.toLowerCase();
      return pos == 'пекарь' || pos == 'baker' || id.contains('baker');
    }).length;

    var activeFixedAssetsGross = Money.zero;
    for (final eq in enterprise.equipment) {
      if (eq.id != 'furniture') {
        activeFixedAssetsGross += eq.cost;
      }
    }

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
      headcount: headcount,
      bakersCount: bakersCount,
      payrollGross: Money(payrollGrossKopecks),
      payrollEmployerContributions: Money(employerContribKopecks),
      materialCosts: Money(materialCostsKopecks),
      depreciationExpense: Money(depreciationKopecks),
      activeFixedAssetsGross: activeFixedAssetsGross,
      producedByProduct: Map<String, int>.unmodifiable(
        enterprise.monthlyProducedByProduct,
      ),
      soldByProduct: Map<String, int>.unmodifiable(
        enterprise.monthlySoldByProduct,
      ),
      revenueNetByProduct: Map<String, Money>.unmodifiable(
        enterprise.monthlyRevenueNetByProduct,
      ),
      variableCostByProduct: Map<String, Money>.unmodifiable(
        enterprise.monthlyVariableCostByProduct,
      ),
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
    'otherIncome': incomeStatement.otherIncome.kopecks,
    'otherExpenses': incomeStatement.otherExpenses.kopecks,
    'interestExpense': incomeStatement.interestExpense.kopecks,
    'profitBeforeTax': incomeStatement.profitBeforeTax.kopecks,
    'incomeTax': incomeStatement.incomeTax.kopecks,
    'netProfit': incomeStatement.netProfit.kopecks,
    'totalAssets': balanceSheet.totalAssets.kopecks,
    'totalEquity': balanceSheet.totalEquity.kopecks,
    'totalLiabilities':
        (balanceSheet.longTermLiabilities + balanceSheet.currentLiabilities)
            .kopecks,
    'balanceSheet': {
      'asOf': balanceSheet.asOf.toJson(),
      'fixedAssetsGross': balanceSheet.fixedAssetsGross.kopecks,
      'accumulatedDepreciation': balanceSheet.accumulatedDepreciation.kopecks,
      'fixedAssetsNet': balanceSheet.fixedAssetsNet.kopecks,
      'constructionInProgress': balanceSheet.constructionInProgress.kopecks,
      'nonCurrentAssets': balanceSheet.nonCurrentAssets.kopecks,
      'materials': balanceSheet.materials.kopecks,
      'workInProgress': balanceSheet.workInProgress.kopecks,
      'finishedGoods': balanceSheet.finishedGoods.kopecks,
      'totalInventories': balanceSheet.totalInventories.kopecks,
      'vatReceivable': balanceSheet.vatReceivable.kopecks,
      'accountsReceivable': balanceSheet.accountsReceivable.kopecks,
      'cashRegister': balanceSheet.cashRegister.kopecks,
      'bankAccount': balanceSheet.bankAccount.kopecks,
      'cashInTransit': balanceSheet.cashInTransit.kopecks,
      'totalCash': balanceSheet.totalCash.kopecks,
      'currentAssets': balanceSheet.currentAssets.kopecks,
      'totalAssets': balanceSheet.totalAssets.kopecks,
      'charterCapital': balanceSheet.charterCapital.kopecks,
      'retainedEarnings': balanceSheet.retainedEarnings.kopecks,
      'currentYearProfit': balanceSheet.currentYearProfit.kopecks,
      'totalEquity': balanceSheet.totalEquity.kopecks,
      'longTermLoans': balanceSheet.longTermLoans.kopecks,
      'longTermLiabilities': balanceSheet.longTermLiabilities.kopecks,
      'shortTermLoans': balanceSheet.shortTermLoans.kopecks,
      'accountsPayableSuppliers': balanceSheet.accountsPayableSuppliers.kopecks,
      'taxesPayable': balanceSheet.taxesPayable.kopecks,
      'socialInsurancePayable': balanceSheet.socialInsurancePayable.kopecks,
      'payrollPayable': balanceSheet.payrollPayable.kopecks,
      'otherPayables': balanceSheet.otherPayables.kopecks,
      'currentLiabilities': balanceSheet.currentLiabilities.kopecks,
      'totalLiabilitiesAndEquity':
          balanceSheet.totalLiabilitiesAndEquity.kopecks,
    },
    'netOperatingCashFlow': cashFlowStatement.netOperatingCashFlow.kopecks,
    'cashFlowStatement': {
      'operatingInflows': cashFlowStatement.operatingInflows.kopecks,
      'operatingOutflows': cashFlowStatement.operatingOutflows.kopecks,
      'netOperatingCashFlow': cashFlowStatement.netOperatingCashFlow.kopecks,
      'investingInflows': cashFlowStatement.investingInflows.kopecks,
      'investingOutflows': cashFlowStatement.investingOutflows.kopecks,
      'netInvestingCashFlow': cashFlowStatement.netInvestingCashFlow.kopecks,
      'financingInflows': cashFlowStatement.financingInflows.kopecks,
      'financingOutflows': cashFlowStatement.financingOutflows.kopecks,
      'netFinancingCashFlow': cashFlowStatement.netFinancingCashFlow.kopecks,
      'netCashFlow': cashFlowStatement.netCashFlow.kopecks,
      'beginningCash': cashFlowStatement.beginningCash.kopecks,
      'endingCash': cashFlowStatement.endingCash.kopecks,
    },
    'contributionMargin': marginalStatement.contributionMargin.kopecks,
    'fixedCosts': marginalStatement.fixedCosts.kopecks,
    'totalProduced': totalProduced,
    'totalSold': totalSold,
    'totalSpoiled': totalSpoiled,
    'endingCash': endingCash.kopecks,
    'headcount': headcount,
    'bakersCount': bakersCount,
    'payrollGross': payrollGross.kopecks,
    'payrollEmployerContributions': payrollEmployerContributions.kopecks,
    'materialCosts': materialCosts.kopecks,
    'depreciationExpense': depreciationExpense.kopecks,
    'activeFixedAssetsGross': activeFixedAssetsGross.kopecks,
    'producedByProduct': Map.fromEntries(
      producedByProduct.entries.toList()
        ..sort((a, b) => a.key.compareTo(b.key)),
    ),
    'soldByProduct': Map.fromEntries(
      soldByProduct.entries.toList()..sort((a, b) => a.key.compareTo(b.key)),
    ),
    'revenueNetByProduct': Map.fromEntries(
      (revenueNetByProduct.entries.toList()
            ..sort((a, b) => a.key.compareTo(b.key)))
          .map((e) => MapEntry(e.key, e.value.kopecks)),
    ),
    'variableCostByProduct': Map.fromEntries(
      (variableCostByProduct.entries.toList()
            ..sort((a, b) => a.key.compareTo(b.key)))
          .map((e) => MapEntry(e.key, e.value.kopecks)),
    ),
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
    final otherIncome = Money(json['otherIncome'] as int? ?? 0);
    final otherExpenses = Money(json['otherExpenses'] as int? ?? 0);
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
      otherIncome: otherIncome,
      otherExpenses: otherExpenses,
      interestExpense: interest,
      profitBeforeTax: pbt,
      incomeTax: tax,
      netProfit: netProfit,
    );

    final totalAssets = Money(json['totalAssets'] as int);
    final totalEquity = Money(json['totalEquity'] as int);
    final totalLiab = Money(json['totalLiabilities'] as int);

    final BalanceSheet bs;
    if (json['balanceSheet'] is Map<String, dynamic>) {
      final b = json['balanceSheet'] as Map<String, dynamic>;
      bs = BalanceSheet(
        asOf: b['asOf'] != null ? SimDate.fromJson(b['asOf']) : to,
        fixedAssetsGross: Money(b['fixedAssetsGross'] as int? ?? 0),
        accumulatedDepreciation: Money(
          b['accumulatedDepreciation'] as int? ?? 0,
        ),
        fixedAssetsNet: Money(b['fixedAssetsNet'] as int? ?? 0),
        constructionInProgress: Money(b['constructionInProgress'] as int? ?? 0),
        nonCurrentAssets: Money(b['nonCurrentAssets'] as int? ?? 0),
        materials: Money(b['materials'] as int? ?? 0),
        workInProgress: Money(b['workInProgress'] as int? ?? 0),
        finishedGoods: Money(b['finishedGoods'] as int? ?? 0),
        totalInventories: Money(b['totalInventories'] as int? ?? 0),
        vatReceivable: Money(b['vatReceivable'] as int? ?? 0),
        accountsReceivable: Money(b['accountsReceivable'] as int? ?? 0),
        cashRegister: Money(b['cashRegister'] as int? ?? 0),
        bankAccount: Money(b['bankAccount'] as int? ?? 0),
        cashInTransit: Money(b['cashInTransit'] as int? ?? 0),
        totalCash: Money(b['totalCash'] as int? ?? 0),
        currentAssets: Money(b['currentAssets'] as int? ?? 0),
        totalAssets: Money(b['totalAssets'] as int? ?? totalAssets.kopecks),
        charterCapital: Money(b['charterCapital'] as int? ?? 0),
        retainedEarnings: Money(b['retainedEarnings'] as int? ?? 0),
        currentYearProfit: Money(b['currentYearProfit'] as int? ?? 0),
        totalEquity: Money(b['totalEquity'] as int? ?? totalEquity.kopecks),
        longTermLoans: Money(b['longTermLoans'] as int? ?? 0),
        longTermLiabilities: Money(b['longTermLiabilities'] as int? ?? 0),
        shortTermLoans: Money(b['shortTermLoans'] as int? ?? 0),
        accountsPayableSuppliers: Money(
          b['accountsPayableSuppliers'] as int? ?? 0,
        ),
        taxesPayable: Money(b['taxesPayable'] as int? ?? 0),
        socialInsurancePayable: Money(b['socialInsurancePayable'] as int? ?? 0),
        payrollPayable: Money(b['payrollPayable'] as int? ?? 0),
        otherPayables: Money(b['otherPayables'] as int? ?? 0),
        currentLiabilities: Money(b['currentLiabilities'] as int? ?? 0),
        totalLiabilitiesAndEquity: Money(
          b['totalLiabilitiesAndEquity'] as int? ??
              (totalEquity + totalLiab).kopecks,
        ),
      );
    } else {
      bs = BalanceSheet(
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
    }

    final CashFlowStatement cfs;
    if (json['cashFlowStatement'] is Map<String, dynamic>) {
      final c = json['cashFlowStatement'] as Map<String, dynamic>;
      cfs = CashFlowStatement(
        from: from,
        to: to,
        operatingInflows: Money(c['operatingInflows'] as int? ?? 0),
        operatingOutflows: Money(c['operatingOutflows'] as int? ?? 0),
        netOperatingCashFlow: Money(c['netOperatingCashFlow'] as int? ?? 0),
        investingInflows: Money(c['investingInflows'] as int? ?? 0),
        investingOutflows: Money(c['investingOutflows'] as int? ?? 0),
        netInvestingCashFlow: Money(c['netInvestingCashFlow'] as int? ?? 0),
        financingInflows: Money(c['financingInflows'] as int? ?? 0),
        financingOutflows: Money(c['financingOutflows'] as int? ?? 0),
        netFinancingCashFlow: Money(c['netFinancingCashFlow'] as int? ?? 0),
        netCashFlow: Money(c['netCashFlow'] as int? ?? 0),
        beginningCash: Money(c['beginningCash'] as int? ?? 0),
        endingCash: Money(c['endingCash'] as int? ?? 0),
      );
    } else {
      cfs = CashFlowStatement(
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
    }

    final contributionMargin = Money(json['contributionMargin'] as int);
    final fixedCosts = Money(json['fixedCosts'] as int);
    final variableCosts = revNet - contributionMargin;

    final marginal = MarginalStatement(
      from: from,
      to: to,
      revenueNet: revNet,
      variableCosts: variableCosts,
      contributionMargin: contributionMargin,
      contributionMarginRatio: revNet > Money.zero
          ? contributionMargin.kopecks / revNet.kopecks
          : 0.0,
      fixedCosts: fixedCosts,
      operatingProfit: opProfit,
      interestExpense: interest,
      profitBeforeTax: pbt,
      incomeTax: tax,
      netProfit: netProfit,
    );

    final producedByProd = <String, int>{};
    if (json['producedByProduct'] is Map<String, dynamic>) {
      for (final e
          in (json['producedByProduct'] as Map<String, dynamic>).entries) {
        producedByProd[e.key] = e.value as int;
      }
    }

    final soldByProd = <String, int>{};
    if (json['soldByProduct'] is Map<String, dynamic>) {
      for (final e in (json['soldByProduct'] as Map<String, dynamic>).entries) {
        soldByProd[e.key] = e.value as int;
      }
    }

    final revNetByProd = <String, Money>{};
    if (json['revenueNetByProduct'] is Map<String, dynamic>) {
      for (final e
          in (json['revenueNetByProduct'] as Map<String, dynamic>).entries) {
        revNetByProd[e.key] = Money(e.value as int);
      }
    }

    final varCostByProd = <String, Money>{};
    if (json['variableCostByProduct'] is Map<String, dynamic>) {
      for (final e
          in (json['variableCostByProduct'] as Map<String, dynamic>).entries) {
        varCostByProd[e.key] = Money(e.value as int);
      }
    }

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
      headcount: json['headcount'] as int? ?? 0,
      bakersCount: json['bakersCount'] as int? ?? 0,
      payrollGross: Money(json['payrollGross'] as int? ?? 0),
      payrollEmployerContributions: Money(
        json['payrollEmployerContributions'] as int? ?? 0,
      ),
      materialCosts: Money(json['materialCosts'] as int? ?? 0),
      depreciationExpense: Money(json['depreciationExpense'] as int? ?? 0),
      activeFixedAssetsGross: Money(
        json['activeFixedAssetsGross'] as int? ?? 0,
      ),
      producedByProduct: Map<String, int>.unmodifiable(producedByProd),
      soldByProduct: Map<String, int>.unmodifiable(soldByProd),
      revenueNetByProduct: Map<String, Money>.unmodifiable(revNetByProd),
      variableCostByProduct: Map<String, Money>.unmodifiable(varCostByProd),
    );
  }
}
