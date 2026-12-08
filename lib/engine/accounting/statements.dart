import '../calendar.dart';
import '../money.dart';
import 'accounts.dart';
import 'ledger.dart';

/// Бухгалтерский баланс предприятия (упрощённая форма Республики Беларусь).
class BalanceSheet {
  final SimDate asOf;

  // I. Долгосрочные активы
  final Money fixedAssetsGross;
  final Money accumulatedDepreciation;
  final Money fixedAssetsNet;
  final Money constructionInProgress;
  final Money nonCurrentAssets;

  // II. Краткосрочные активы
  final Money materials;
  final Money workInProgress;
  final Money finishedGoods;
  final Money totalInventories;
  final Money vatReceivable;
  final Money accountsReceivable;
  final Money cashRegister;
  final Money bankAccount;
  final Money cashInTransit;
  final Money totalCash;
  final Money currentAssets;

  /// Итого АКТИВЫ (Раздел I + Раздел II).
  final Money totalAssets;

  // III. Собственный капитал
  final Money charterCapital;
  final Money retainedEarnings;
  final Money currentYearProfit;
  final Money totalEquity;

  // IV. Долгосрочные обязательства
  final Money longTermLoans;
  final Money longTermLiabilities;

  // V. Краткосрочные обязательства
  final Money shortTermLoans;
  final Money accountsPayableSuppliers;
  final Money taxesPayable;
  final Money socialInsurancePayable;
  final Money payrollPayable;
  final Money otherPayables;
  final Money currentLiabilities;

  /// Итого ПАССИВЫ (Раздел III + Раздел IV + Раздел V).
  final Money totalLiabilitiesAndEquity;

  const BalanceSheet({
    required this.asOf,
    required this.fixedAssetsGross,
    required this.accumulatedDepreciation,
    required this.fixedAssetsNet,
    required this.constructionInProgress,
    required this.nonCurrentAssets,
    required this.materials,
    required this.workInProgress,
    required this.finishedGoods,
    required this.totalInventories,
    required this.vatReceivable,
    required this.accountsReceivable,
    required this.cashRegister,
    required this.bankAccount,
    required this.cashInTransit,
    required this.totalCash,
    required this.currentAssets,
    required this.totalAssets,
    required this.charterCapital,
    required this.retainedEarnings,
    required this.currentYearProfit,
    required this.totalEquity,
    required this.longTermLoans,
    required this.longTermLiabilities,
    required this.shortTermLoans,
    required this.accountsPayableSuppliers,
    required this.taxesPayable,
    required this.socialInsurancePayable,
    required this.payrollPayable,
    required this.otherPayables,
    required this.currentLiabilities,
    required this.totalLiabilitiesAndEquity,
  });

  /// Проверяет фундаментальное бухгалтерское равенство: Активы == Пассивы.
  bool get isBalanced => totalAssets == totalLiabilitiesAndEquity;

  /// Величина разбалансировки (в копейках). Должна быть строго 0.
  Money get imbalance => totalAssets - totalLiabilitiesAndEquity;
}

/// Отчёт о прибылях и убытках (ОПиУ, форма РБ).
class IncomeStatement {
  final SimDate from;
  final SimDate to;

  final Money revenueGross;
  final Money vatOnSales;
  final Money revenueNet;
  final Money costOfGoodsSold;
  final Money grossProfit;
  final Money administrativeExpenses;
  final Money sellingExpenses;
  final Money operatingProfit;
  final Money otherIncome;
  final Money otherExpenses;
  final Money interestExpense;
  final Money profitBeforeTax;
  final Money incomeTax;
  final Money netProfit;

  const IncomeStatement({
    required this.from,
    required this.to,
    required this.revenueGross,
    required this.vatOnSales,
    required this.revenueNet,
    required this.costOfGoodsSold,
    required this.grossProfit,
    required this.administrativeExpenses,
    required this.sellingExpenses,
    required this.operatingProfit,
    required this.otherIncome,
    required this.otherExpenses,
    required this.interestExpense,
    required this.profitBeforeTax,
    required this.incomeTax,
    required this.netProfit,
  });
}

/// Управленческий маржинальный отчёт предприятия (для CVP-анализа).
class MarginalStatement {
  final SimDate from;
  final SimDate to;

  final Money revenueNet;
  final Money variableCosts;
  final Money contributionMargin;
  final double contributionMarginRatio;
  final Money fixedCosts;
  final Money operatingProfit;
  final Money interestExpense;
  final Money profitBeforeTax;
  final Money incomeTax;
  final Money netProfit;

  const MarginalStatement({
    required this.from,
    required this.to,
    required this.revenueNet,
    required this.variableCosts,
    required this.contributionMargin,
    required this.contributionMarginRatio,
    required this.fixedCosts,
    required this.operatingProfit,
    required this.interestExpense,
    required this.profitBeforeTax,
    required this.incomeTax,
    required this.netProfit,
  });
}

/// Отчёт о движении денежных средств (ДДС).
class CashFlowStatement {
  final SimDate from;
  final SimDate to;

  // Текущая деятельность
  final Money operatingInflows;
  final Money operatingOutflows;
  final Money netOperatingCashFlow;

  // Инвестиционная деятельность
  final Money investingInflows;
  final Money investingOutflows;
  final Money netInvestingCashFlow;

  // Финансовая деятельность
  final Money financingInflows;
  final Money financingOutflows;
  final Money netFinancingCashFlow;

  // Итоговое изменение
  final Money netCashFlow;
  final Money beginningCash;
  final Money endingCash;

  const CashFlowStatement({
    required this.from,
    required this.to,
    required this.operatingInflows,
    required this.operatingOutflows,
    required this.netOperatingCashFlow,
    required this.investingInflows,
    required this.investingOutflows,
    required this.netInvestingCashFlow,
    required this.financingInflows,
    required this.financingOutflows,
    required this.netFinancingCashFlow,
    required this.netCashFlow,
    required this.beginningCash,
    required this.endingCash,
  });
}

/// Формирует бухгалтерский баланс предприятия на дату [asOf].
BalanceSheet generateBalanceSheet(Ledger ledger, {required SimDate asOf}) {
  // Вспомогательная функция для сальдо по синтетическому счёту (с субсчетами)
  AccountBalance bal(Account account, {bool includeSubaccounts = false}) =>
      ledger.getBalance(
        account,
        asOf: asOf,
        includeSubaccounts: includeSubaccounts,
      );

  // I. Долгосрочные активы
  final faGross = bal(Account.a01).debit;
  final accDepr = bal(Account.a02).credit;
  final faNet = faGross > accDepr ? faGross - accDepr : Money.zero;
  final cip = bal(Account.a08).debit;
  final nonCurrent = faNet + cip;

  // II. Краткосрочные активы
  final materials = bal(Account.a10).debit;
  final wip = bal(Account.a20).debit;
  final goods = bal(Account.a43).debit;
  final totalInventories = materials + wip + goods;

  final vatReceivable = bal(Account.a18).debit;

  // Дебиторка: 62 (Дт) + авансы поставщикам 60 (Дт) + дебиторка 76 (Дт) + переплаты 68/69/70 (Дт)
  final ar62 = bal(Account.a62).debit;
  final ar60 = bal(Account.a60).debit;
  final ar76 = bal(Account.a76, includeSubaccounts: true).debit;
  final ar68 = bal(Account.a68, includeSubaccounts: true).debit;
  final ar69 = bal(Account.a69).debit;
  final ar70 = bal(Account.a70).debit;
  final accountsReceivable = ar62 + ar60 + ar76 + ar68 + ar69 + ar70;

  final cash50 = bal(Account.a50).debit;
  final cash51 = bal(Account.a51).debit;
  final cash57 = bal(Account.a57).debit;
  final totalCash = cash50 + cash51 + cash57;

  final currentAssets =
      totalInventories + vatReceivable + accountsReceivable + totalCash;
  final totalAssets = nonCurrent + currentAssets;

  // III. Собственный капитал
  final charter = bal(Account.a80).credit;
  final retained = bal(Account.a84).credit - bal(Account.a84).debit;

  // Прибыль текущего года: сальдо 99 + нереформированные сальдо 90, 91, 26, 44
  final profit99 = bal(Account.a99).credit - bal(Account.a99).debit;
  // На случай, если баланс запрашивается до закрытия месяца (90/91/26/44 не реформированы):
  var unclosed90 = Money.zero;
  for (final a in Account.values.where((a) => a.syntheticCode == '90')) {
    unclosed90 = unclosed90 + (bal(a).credit - bal(a).debit);
  }
  var unclosed91 = Money.zero;
  for (final a in Account.values.where((a) => a.syntheticCode == '91')) {
    unclosed91 = unclosed91 + (bal(a).credit - bal(a).debit);
  }
  final unclosedExpenses =
      (bal(Account.a26).debit - bal(Account.a26).credit) +
      (bal(Account.a44).debit - bal(Account.a44).credit);
  final currentYearProfit =
      profit99 + unclosed90 + unclosed91 - unclosedExpenses;
  final totalEquity = charter + retained + currentYearProfit;

  // IV. Долгосрочные обязательства
  final longTerm = bal(Account.a67).credit - bal(Account.a67).debit;

  // V. Краткосрочные обязательства
  // Краткосрочные кредиты (66) + овердрафт по денежным счетам (50, 51, 57)
  final overdraft =
      bal(Account.a51).credit +
      bal(Account.a50).credit +
      bal(Account.a57).credit;
  final shortTerm =
      (bal(Account.a66).credit - bal(Account.a66).debit) + overdraft;
  final apSuppliers = bal(Account.a60).credit;
  final taxesPayable = bal(Account.a68, includeSubaccounts: true).credit;
  final socialInsurance = bal(Account.a69).credit;
  final payrollPayable = bal(Account.a70).credit;
  // Прочая кредиторка: сч. 76 (Кт) + авансы полученные от покупателей по сч. 62 (Кт)
  final otherPayables =
      bal(Account.a76, includeSubaccounts: true).credit +
      bal(Account.a62).credit;

  final currentLiabilities =
      shortTerm +
      apSuppliers +
      taxesPayable +
      socialInsurance +
      payrollPayable +
      otherPayables;

  final totalLiabilitiesAndEquity = totalEquity + longTerm + currentLiabilities;

  return BalanceSheet(
    asOf: asOf,
    fixedAssetsGross: faGross,
    accumulatedDepreciation: accDepr,
    fixedAssetsNet: faNet,
    constructionInProgress: cip,
    nonCurrentAssets: nonCurrent,
    materials: materials,
    workInProgress: wip,
    finishedGoods: goods,
    totalInventories: totalInventories,
    vatReceivable: vatReceivable,
    accountsReceivable: accountsReceivable,
    cashRegister: cash50,
    bankAccount: cash51,
    cashInTransit: cash57,
    totalCash: totalCash,
    currentAssets: currentAssets,
    totalAssets: totalAssets,
    charterCapital: charter,
    retainedEarnings: retained,
    currentYearProfit: currentYearProfit,
    totalEquity: totalEquity,
    longTermLoans: longTerm,
    longTermLiabilities: longTerm,
    shortTermLoans: shortTerm,
    accountsPayableSuppliers: apSuppliers,
    taxesPayable: taxesPayable,
    socialInsurancePayable: socialInsurance,
    payrollPayable: payrollPayable,
    otherPayables: otherPayables,
    currentLiabilities: currentLiabilities,
    totalLiabilitiesAndEquity: totalLiabilitiesAndEquity,
  );
}

/// Формирует отчёт о прибылях и убытках за период от [from] до [to].
IncomeStatement generateIncomeStatement(
  Ledger ledger, {
  required SimDate from,
  required SimDate to,
}) {
  // Выручка: кредитовый оборот субсчёта 90.Выручка (за вычетом проводок закрытия счёта)
  var revenueGrossKopecks = 0;
  var vatKopecks = 0;
  var costKopecks = 0;
  var adminKopecks = 0;
  var sellingKopecks = 0;
  var interestKopecks = 0;
  var otherIncomeKopecks = 0;
  var otherExpenseKopecks = 0;
  var incomeTaxKopecks = 0;

  for (final p in ledger.postings) {
    if (p.date.compareTo(from) < 0 || p.date.compareTo(to) > 0) continue;

    // Выручка (по кредиту 90.Выручка, кроме закрытия)
    if (p.credit == Account.a90Revenue && p.debit != Account.a99) {
      revenueGrossKopecks += p.amount.kopecks;
    }

    // НДС (по дебету 90.НДС, кроме закрытия)
    if (p.debit == Account.a90Vat && p.credit != Account.a99) {
      vatKopecks += p.amount.kopecks;
    }

    // Себестоимость реализованной продукции и списания порчи (по дебету 90.Себестоимость / 90.Списания)
    if ((p.debit == Account.a90Cost || p.debit == Account.a90Spoilage) &&
        p.credit != Account.a99) {
      costKopecks += p.amount.kopecks;
    }

    // Управленческие расходы (по дебету 90.Управленческие или 26)
    if ((p.debit == Account.a90Admin || p.debit == Account.a26) &&
        p.credit != Account.a99 &&
        p.credit != Account.a26) {
      adminKopecks += p.amount.kopecks;
    }

    // Коммерческие расходы (по дебету 90.Коммерческие или 44)
    if ((p.debit == Account.a90Selling || p.debit == Account.a44) &&
        p.credit != Account.a99 &&
        p.credit != Account.a44) {
      sellingKopecks += p.amount.kopecks;
    }

    // Проценты по кредитам (по дебету 91.Проценты)
    if (p.debit == Account.a91Interest && p.credit != Account.a99) {
      interestKopecks += p.amount.kopecks;
    }

    // Прочие доходы (сч. 91, кроме процентов и закрытия)
    if (p.credit == Account.a91 && p.debit != Account.a99) {
      otherIncomeKopecks += p.amount.kopecks;
    }

    // Прочие расходы (сч. 91, кроме процентов и закрытия)
    if (p.debit == Account.a91 && p.credit != Account.a99) {
      otherExpenseKopecks += p.amount.kopecks;
    }

    // Налог на прибыль: проводка Дт 99 Кт 68.Прибыль
    if (p.debit == Account.a99 && p.credit == Account.a68IncomeTax) {
      incomeTaxKopecks += p.amount.kopecks;
    }
  }

  final revenueGross = Money(revenueGrossKopecks);
  final vatOnSales = Money(vatKopecks);
  final revenueNet = revenueGross - vatOnSales;
  final costOfGoodsSold = Money(costKopecks);
  final grossProfit = revenueNet - costOfGoodsSold;
  final administrativeExpenses = Money(adminKopecks);
  final sellingExpenses = Money(sellingKopecks);
  final operatingProfit =
      grossProfit - administrativeExpenses - sellingExpenses;
  final otherIncome = Money(otherIncomeKopecks);
  final otherExpenses = Money(otherExpenseKopecks);
  final interestExpense = Money(interestKopecks);
  final profitBeforeTax =
      operatingProfit + otherIncome - otherExpenses - interestExpense;
  final incomeTax = Money(incomeTaxKopecks);
  final netProfit = profitBeforeTax - incomeTax;

  return IncomeStatement(
    from: from,
    to: to,
    revenueGross: revenueGross,
    vatOnSales: vatOnSales,
    revenueNet: revenueNet,
    costOfGoodsSold: costOfGoodsSold,
    grossProfit: grossProfit,
    administrativeExpenses: administrativeExpenses,
    sellingExpenses: sellingExpenses,
    operatingProfit: operatingProfit,
    otherIncome: otherIncome,
    otherExpenses: otherExpenses,
    interestExpense: interestExpense,
    profitBeforeTax: profitBeforeTax,
    incomeTax: incomeTax,
    netProfit: netProfit,
  );
}

/// Формирует маржинальный управленческий отчёт за период от [from] до [to].
MarginalStatement generateMarginalStatement(
  Ledger ledger, {
  required SimDate from,
  required SimDate to,
}) {
  final stmt = generateIncomeStatement(ledger, from: from, to: to);

  // Переменные затраты считаются напрямую по проводкам:
  // 1. Списание себестоимости реализованной продукции: Дт 90.Себестоимость Кт 43 (сырьё, упаковка, электроэнергия выпечки)
  // 2. Списание порчи: Дт 90.Списания Кт 43
  // 3. Комиссия эквайринга: Дт 44 (или 90.Коммерческие) Кт 57
  var variableCostsKopecks = 0;
  for (final p in ledger.postings) {
    if (p.date.compareTo(from) < 0 || p.date.compareTo(to) > 0) continue;

    final isCogs = p.debit == Account.a90Cost && p.credit == Account.a43;
    final isSpoilage =
        p.debit == Account.a90Spoilage && p.credit == Account.a43;
    final isAcquiringFee =
        p.credit == Account.a57 &&
        (p.debit == Account.a44 || p.debit == Account.a90Selling);

    if (isCogs || isSpoilage || isAcquiringFee) {
      variableCostsKopecks += p.amount.kopecks;
    }
  }

  final variableCosts = Money(variableCostsKopecks);
  final contributionMargin = stmt.revenueNet - variableCosts;
  final contributionMarginRatio = stmt.revenueNet > Money.zero
      ? contributionMargin.toByn() / stmt.revenueNet.toByn()
      : 0.0;

  // Постоянные затраты: все остальные расходы по текущей деятельности
  // (ФОТ и взносы пекарей/продавцов/администрации, аренда, коммуналка, маркетинг, ТО, амортизация и т.д.)
  final totalOperatingExpenses =
      stmt.costOfGoodsSold + stmt.administrativeExpenses + stmt.sellingExpenses;
  final fixedCosts = totalOperatingExpenses - variableCosts;
  final operatingProfit = contributionMargin - fixedCosts;
  final profitBeforeTax =
      operatingProfit -
      stmt.interestExpense +
      stmt.otherIncome -
      stmt.otherExpenses;
  final netProfit = profitBeforeTax - stmt.incomeTax;

  return MarginalStatement(
    from: from,
    to: to,
    revenueNet: stmt.revenueNet,
    variableCosts: variableCosts,
    contributionMargin: contributionMargin,
    contributionMarginRatio: contributionMarginRatio,
    fixedCosts: fixedCosts,
    operatingProfit: operatingProfit,
    interestExpense: stmt.interestExpense,
    profitBeforeTax: profitBeforeTax,
    incomeTax: stmt.incomeTax,
    netProfit: netProfit,
  );
}

/// Формирует отчёт о движении денежных средств (ДДС) за период от [from] до [to].
CashFlowStatement generateCashFlowStatement(
  Ledger ledger, {
  required SimDate from,
  required SimDate to,
}) {
  var opIn = 0;
  var opOut = 0;
  var invIn = 0;
  var invOut = 0;
  var finIn = 0;
  var finOut = 0;

  bool isCash(Account a) => a == Account.a50 || a == Account.a51;

  for (final p in ledger.postings) {
    if (p.date.compareTo(from) < 0 || p.date.compareTo(to) > 0) continue;

    final debitIsCash = isCash(p.debit);
    final creditIsCash = isCash(p.credit);

    // Внутреннее перемещение денег (например, 50 -> 51 инкассация) не меняет сумму денежных средств
    if (debitIsCash && creditIsCash) {
      continue;
    }

    if (debitIsCash) {
      // Поступление денег
      final other = p.credit;
      if (p.hasTag('disposal_cash') ||
          other == Account.a01 ||
          other == Account.a08) {
        invIn += p.amount.kopecks;
      } else if (other == Account.a66 ||
          other == Account.a67 ||
          other == Account.a80) {
        finIn += p.amount.kopecks;
      } else {
        opIn += p.amount.kopecks;
      }
    } else if (creditIsCash) {
      // Выбытие денег
      final other = p.debit;
      if (p.hasTag('capex') || other == Account.a01 || other == Account.a08) {
        invOut += p.amount.kopecks;
      } else if (other == Account.a66 ||
          other == Account.a67 ||
          other == Account.a91Interest ||
          other == Account.a80) {
        finOut += p.amount.kopecks;
      } else {
        opOut += p.amount.kopecks;
      }
    }
  }

  final operatingInflows = Money(opIn);
  final operatingOutflows = Money(opOut);
  final netOperating = operatingInflows - operatingOutflows;

  final investingInflows = Money(invIn);
  final investingOutflows = Money(invOut);
  final netInvesting = investingInflows - investingOutflows;

  final financingInflows = Money(finIn);
  final financingOutflows = Money(finOut);
  final netFinancing = financingInflows - financingOutflows;

  final netCashFlow = netOperating + netInvesting + netFinancing;

  final beforeFrom = from.addDays(-1);
  final beg50 = ledger.getBalance(Account.a50, asOf: beforeFrom).netAmount;
  final beg51 = ledger.getBalance(Account.a51, asOf: beforeFrom).netAmount;
  final beginningCash = beg50 + beg51;

  final end50 = ledger.getBalance(Account.a50, asOf: to).netAmount;
  final end51 = ledger.getBalance(Account.a51, asOf: to).netAmount;
  final endingCash = end50 + end51;

  return CashFlowStatement(
    from: from,
    to: to,
    operatingInflows: operatingInflows,
    operatingOutflows: operatingOutflows,
    netOperatingCashFlow: netOperating,
    investingInflows: investingInflows,
    investingOutflows: investingOutflows,
    netInvestingCashFlow: netInvesting,
    financingInflows: financingInflows,
    financingOutflows: financingOutflows,
    netFinancingCashFlow: netFinancing,
    netCashFlow: netCashFlow,
    beginningCash: beginningCash,
    endingCash: endingCash,
  );
}
