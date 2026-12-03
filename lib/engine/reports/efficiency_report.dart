import '../accounting/accounts.dart';
import '../accounting/statements.dart';
import '../calendar.dart';
import '../formulas/costs.dart';
import '../formulas/fixed_assets.dart';
import '../formulas/labor.dart';
import '../formulas/liquidity.dart';
import '../formulas/pricing.dart';
import '../formulas/production.dart';
import '../formulas/result.dart';
import '../formulas/working_capital.dart';
import '../model/enterprise.dart';
import '../money.dart';
import 'monthly_report.dart';

/// Показатели рентабельности и пирамиды Дюпона (за период и в годовом эквиваленте).
class ProfitabilityMetrics {
  /// Операционная рентабельность продаж: Преал / Выручка_без_НДС * 100% (F163).
  final FormulaResult<double> rosOperating;

  /// Чистая рентабельность продаж: Пч / Выручка_без_НДС * 100%.
  final FormulaResult<double> rosNet;

  /// Валовая рентабельность продаж: Пвал / Выручка_без_НДС * 100%.
  final FormulaResult<double> grossMargin;

  /// Рентабельность продукции (затрат): Преал / Сполн * 100%.
  final FormulaResult<double> productProfitability;

  /// Рентабельность активов за период: Пч / Аср * 100% (F164).
  final FormulaResult<double> roaPeriod;

  /// Рентабельность активов в годовом эквиваленте, % годовых.
  final FormulaResult<double> roaAnnualized;

  /// Рентабельность собственного капитала за период: Пч / СКср * 100% (F165).
  final FormulaResult<double> roePeriod;

  /// Рентабельность собственного капитала в годовом эквиваленте, % годовых.
  final FormulaResult<double> roeAnnualized;

  /// Рентабельность основных фондов (по EBIT, годовой экв.), % годовых (F081).
  final FormulaResult<double> returnOnFixedAssetsAnnual;

  /// Рентабельность оборотных средств (по EBIT, годовой экв.), % годовых (F129).
  final FormulaResult<double> returnOnWorkingCapitalAnnual;

  /// Рентабельность производственных фондов (по EBIT, годовой экв.), % годовых (F082/F166).
  final FormulaResult<double> returnOnProductiveFundsAnnual;

  /// Рентабельность инвестированного капитала (NOPAT / (СКср + Долг_ср), год. экв.), %.
  final FormulaResult<double> roicAnnual;

  /// Рентабельность материальных затрат: Преал / МЗ * 100%.
  final FormulaResult<double> returnOnMaterialCosts;

  /// Рентабельность затрат на оплату труда: Преал / (ФОТ + взносы) * 100%.
  final FormulaResult<double> returnOnPayroll;

  /// Рентабельность амортизационных отчислений: Преал / АО * 100% (F085).
  final FormulaResult<double> returnOnDepreciation;

  /// 3-факторная пирамида Дюпона (на годовых потоках и средних остатках баланса).
  final FormulaResult<DupontBreakdown> dupont;

  const ProfitabilityMetrics({
    required this.rosOperating,
    required this.rosNet,
    required this.grossMargin,
    required this.productProfitability,
    required this.roaPeriod,
    required this.roaAnnualized,
    required this.roePeriod,
    required this.roeAnnualized,
    required this.returnOnFixedAssetsAnnual,
    required this.returnOnWorkingCapitalAnnual,
    required this.returnOnProductiveFundsAnnual,
    required this.roicAnnual,
    required this.returnOnMaterialCosts,
    required this.returnOnPayroll,
    required this.returnOnDepreciation,
    required this.dupont,
  });
}

/// Показатели отдачи производственных ресурсов, фондов и мощностей.
class ResourceReturnMetrics {
  /// Фондоотдача (годовой экв.): В_год / Фср (F077).
  final FormulaResult<double> capitalProductivityAnnual;

  /// Фондоёмкость: Фср / В_год = 1 / Фо (F078).
  final FormulaResult<double> capitalIntensity;

  /// Фондоотдача активной части ОС (годовой экв.): В_год / Фср.акт.
  final FormulaResult<double> activeCapitalProductivityAnnual;

  /// Доля активной части ОС на конец периода, %.
  final FormulaResult<double> activeFixedAssetsSharePct;

  /// Фондовооружённость труда: Фср / Чср (F079).
  final FormulaResult<Money> capitalLaborRatio;

  /// Амортоотдача: В / АО (F083).
  final FormulaResult<double> amortizationProductivity;

  /// Амортоёмкость: АО / В (F084).
  final FormulaResult<double> amortizationIntensity;

  /// Коэффициент износа ОС: Износ / Фперв * 100% (F063).
  final FormulaResult<double> wearRatioPct;

  /// Коэффициент годности ОС: Фост / Фперв * 100% (F064).
  final FormulaResult<double> fitnessRatioPct;

  /// Материалоотдача: В / МЗ.
  final FormulaResult<double> materialProductivity;

  /// Материалоёмкость: МЗ / В.
  final FormulaResult<double> materialIntensity;

  /// Доля списания (порчи) в объёме выпуска, %.
  final FormulaResult<double> spoilageShareOfOutputPct;

  /// Затраты на 1 рубль выручки: Сполн / В (F154).
  final FormulaResult<double> costPerRuble;

  /// Затратоотдача: В / Сполн.
  final FormulaResult<double> costProductivity;

  /// Ресурсоотдача (оборачиваемость активов, годовой экв.): В_год / Аср.
  final FormulaResult<double> assetTurnoverAnnual;

  /// Загрузка конвекционной печи, %.
  final FormulaResult<double> ovenUtilizationPct;

  /// Загрузка рабочего времени пекарей, %.
  final FormulaResult<double> bakerUtilizationPct;

  const ResourceReturnMetrics({
    required this.capitalProductivityAnnual,
    required this.capitalIntensity,
    required this.activeCapitalProductivityAnnual,
    required this.activeFixedAssetsSharePct,
    required this.capitalLaborRatio,
    required this.amortizationProductivity,
    required this.amortizationIntensity,
    required this.wearRatioPct,
    required this.fitnessRatioPct,
    required this.materialProductivity,
    required this.materialIntensity,
    required this.spoilageShareOfOutputPct,
    required this.costPerRuble,
    required this.costProductivity,
    required this.assetTurnoverAnnual,
    required this.ovenUtilizationPct,
    required this.bakerUtilizationPct,
  });
}

/// Показатели оборачиваемости оборотного капитала и финансового цикла.
class WorkingCapitalMetrics {
  /// Коэффициент оборачиваемости ОбС (годовой экв.): В_год / ОбСср (F126).
  final FormulaResult<double> turnoverRatioAnnual;

  /// Длительность 1 оборота ОбС, дн. (F128).
  final FormulaResult<double> turnoverDurationDays;

  /// Коэффициент закрепления ОбС (к годовой выручке): ОбСср / В_год (F127).
  final FormulaResult<double> capitalFixingRatio;

  /// Относительное высвобождение (+) / вовлечение (-) ОбС к прошлому месяцу (F131).
  final FormulaResult<Money> relativeCapitalRelease;

  /// Длительность оборота запасов, дн. (DIO).
  final FormulaResult<double> dioDays;

  /// Длительность оборота дебиторской задолженности и эквайринга, дн. (DSO).
  final FormulaResult<double> dsoDays;

  /// Длительность отсрочки поставщикам, дн. (DPO).
  final FormulaResult<double> dpoDays;

  /// Операционный цикл, дн. (DIO + DSO).
  final FormulaResult<double> operatingCycleDays;

  /// Финансовый (денежный) цикл, дн. (CCC = DIO + DSO - DPO).
  final FormulaResult<double> cashConversionCycleDays;

  /// Чистый оборотный капитал (СОС / NWC = ОА - КО).
  final Money netWorkingCapital;

  const WorkingCapitalMetrics({
    required this.turnoverRatioAnnual,
    required this.turnoverDurationDays,
    required this.capitalFixingRatio,
    required this.relativeCapitalRelease,
    required this.dioDays,
    required this.dsoDays,
    required this.dpoDays,
    required this.operatingCycleDays,
    required this.cashConversionCycleDays,
    required this.netWorkingCapital,
  });
}

/// Показатели эффективности использования трудовых ресурсов.
class LaborMetrics {
  /// Численность персонала на конец периода, чел.
  final int headcount;

  /// Численность пекарей на конец периода, чел.
  final int bakersCount;

  /// Натуральная выработка на 1 работника, шт./чел. (F086).
  final FormulaResult<double> outputPerEmployeeUnits;

  /// Натуральная выработка на 1 пекаря, шт./пекаря.
  final FormulaResult<double> outputPerBakerUnits;

  /// Стоимостная выработка (выручка без НДС) на 1 работника, Br/чел.
  final FormulaResult<Money> revenuePerEmployee;

  /// Стоимостная выработка на 1 пекаря, Br/пекаря.
  final FormulaResult<Money> revenuePerBaker;

  /// Зарплатоотдача по начисленному ФОТ: В / ФОТ.
  final FormulaResult<double> wageProductivityGross;

  /// Зарплатоотдача с учётом взносов 34,6%: В / (ФОТ + взносы).
  final FormulaResult<double> wageProductivityTotal;

  /// Зарплатоёмкость с учётом взносов 34,6%: (ФОТ + взносы) / В.
  final FormulaResult<double> wageIntensityTotal;

  /// Операционная прибыль на 1 работника: Преал / Чср.
  final FormulaResult<Money> operatingProfitPerEmployee;

  /// Чистая прибыль на 1 работника: Пч / Чср.
  final FormulaResult<Money> netProfitPerEmployee;

  /// Индекс производительности труда к предыдущему месяцу (Iпт, по дневной выработке).
  final FormulaResult<double> productivityIndexVsPrev;

  /// Индекс средней зарплаты к предыдущему месяцу (Iзп).
  final FormulaResult<double> wageIndexVsPrev;

  /// Коэффициент опережения производительности труда над зарплатой: Iпт / Iзп.
  final FormulaResult<double> advanceRatio;

  /// Относительная экономия ФОТ к предыдущему месяцу (F125).
  final FormulaResult<Money> relativePayrollSaving;

  const LaborMetrics({
    required this.headcount,
    required this.bakersCount,
    required this.outputPerEmployeeUnits,
    required this.outputPerBakerUnits,
    required this.revenuePerEmployee,
    required this.revenuePerBaker,
    required this.wageProductivityGross,
    required this.wageProductivityTotal,
    required this.wageIntensityTotal,
    required this.operatingProfitPerEmployee,
    required this.netProfitPerEmployee,
    required this.productivityIndexVsPrev,
    required this.wageIndexVsPrev,
    required this.advanceRatio,
    required this.relativePayrollSaving,
  });
}

/// Показатели платёжеспособности и финансовой устойчивости по методике РБ.
class SolvencyRbMetrics {
  /// Коэффициент текущей ликвидности (К1 РБ): ОА / КО (F210).
  final FormulaResult<double> k1CurrentLiquidity;

  /// Коэффициент быстрой (срочной) ликвидности: (ОА - Запасы) / КО.
  final FormulaResult<double> quickLiquidity;

  /// Коэффициент абсолютной ликвидности: Деньги / КО.
  final FormulaResult<double> absoluteLiquidity;

  /// Коэффициент обеспеченности СОС (К2 РБ): (СК - ДА) / ОА.
  final FormulaResult<double> k2OwnWorkingCapital;

  /// Коэффициент обеспеченности обязательств активами (К3 РБ): (ДО + КО) / Активы.
  final FormulaResult<double> k3LiabilitiesToAssets;

  /// Коэффициент автономии: СК / Активы (F211).
  final FormulaResult<double> autonomyRatio;

  /// Долговая нагрузка (Debt-to-Equity): (ДО + КО) / СК (F212).
  final FormulaResult<double> debtToEquity;

  /// Коэффициент манёвренности собственного капитала: (СК - ДА) / СК.
  final FormulaResult<double> equityManeuverability;

  /// Эффект финансового рычага (ЭФР, годовой), п.п.
  final FormulaResult<double> financialLeverageEffect;

  /// Коэффициент покрытия процентов: EBIT / Проценты (ICR).
  final FormulaResult<double> interestCoverageRatio;

  /// EBITDA = Прибыль от реализации + Амортизация.
  final Money ebitda;

  /// Налоговая нагрузка периода: (Чистый НДС + Налог на прибыль + Взносы 34,6%) / В * 100%.
  final FormulaResult<double> taxBurdenPercent;

  const SolvencyRbMetrics({
    required this.k1CurrentLiquidity,
    required this.quickLiquidity,
    required this.absoluteLiquidity,
    required this.k2OwnWorkingCapital,
    required this.k3LiabilitiesToAssets,
    required this.autonomyRatio,
    required this.debtToEquity,
    required this.equityManeuverability,
    required this.financialLeverageEffect,
    required this.interestCoverageRatio,
    required this.ebitda,
    required this.taxBurdenPercent,
  });
}

/// Эффективность отдельного вида продукции (ассортиментный маржинальный анализ).
class ProductEfficiencyItem {
  final String productId;
  final String productName;
  final int producedQty;
  final int soldQty;
  final Money revenueNet;
  final Money variableCosts;
  final Money contributionMargin;

  /// Маржинальность: МД / Выручка_без_НДС * 100%.
  final FormulaResult<double> marginPercent;

  /// Наценка к переменным затратам: МД / ПеремЗатраты * 100%.
  final FormulaResult<double> directMarkupPercent;

  /// Доля изделия в общей выручке без НДС, %.
  final FormulaResult<double> revenueSharePercent;

  /// Маржинальный вклад на 1 минуту рабочего времени пекаря (узкий ресурс труда).
  final FormulaResult<Money> marginPerBakerMinute;

  /// Маржинальный вклад на 1 печную единицу (узкий ресурс печи).
  final FormulaResult<Money> marginPerOvenUnit;

  const ProductEfficiencyItem({
    required this.productId,
    required this.productName,
    required this.producedQty,
    required this.soldQty,
    required this.revenueNet,
    required this.variableCosts,
    required this.contributionMargin,
    required this.marginPercent,
    required this.directMarkupPercent,
    required this.revenueSharePercent,
    required this.marginPerBakerMinute,
    required this.marginPerOvenUnit,
  });
}

/// Дельта ключевых коэффициентов эффективности относительно предыдущего месяца.
class EfficiencyDelta {
  final double? rosOperatingDeltaPp;
  final double? productProfitabilityDeltaPp;
  final double? roaAnnualDeltaPp;
  final double? roeAnnualDeltaPp;
  final double? capitalProductivityDelta;
  final double? turnoverDaysDelta;
  final double? wageProductivityDelta;
  final double? k1Delta;
  final double? k2Delta;

  const EfficiencyDelta({
    this.rosOperatingDeltaPp,
    this.productProfitabilityDeltaPp,
    this.roaAnnualDeltaPp,
    this.roeAnnualDeltaPp,
    this.capitalProductivityDelta,
    this.turnoverDaysDelta,
    this.wageProductivityDelta,
    this.k1Delta,
    this.k2Delta,
  });
}

/// Сводный отчёт экономической эффективности предприятия по данным симуляции.
class EfficiencyReport {
  final SimDate from;
  final SimDate to;
  final int periodDays;
  final bool isClosedMonth;
  final bool hasPreviousPeriod;
  final double annualizationFactor;
  final ProfitabilityMetrics profitability;
  final ResourceReturnMetrics resources;
  final WorkingCapitalMetrics workingCapital;
  final LaborMetrics labor;
  final SolvencyRbMetrics solvency;
  final List<ProductEfficiencyItem> products;
  final EfficiencyDelta? deltaVsPrevious;

  const EfficiencyReport({
    required this.from,
    required this.to,
    required this.periodDays,
    required this.isClosedMonth,
    required this.hasPreviousPeriod,
    required this.annualizationFactor,
    required this.profitability,
    required this.resources,
    required this.workingCapital,
    required this.labor,
    required this.solvency,
    required this.products,
    this.deltaVsPrevious,
  });
}

/// Строит полный отчёт экономической эффективности по данным [enterprise].
///
/// Если передан валидный [monthlyReportIndex], расчёт ведётся по закрытому месяцу.
/// Иначе рассчитывается текущий незакрытый месяц (MTD) по дату `enterprise.currentDate`.
EfficiencyReport buildEfficiencyReport({
  required Enterprise enterprise,
  int? monthlyReportIndex,
}) {
  return _buildEfficiencyReportInternal(
    enterprise: enterprise,
    monthlyReportIndex: monthlyReportIndex,
    includePreviousDelta: true,
  );
}

EfficiencyReport _buildEfficiencyReportInternal({
  required Enterprise enterprise,
  int? monthlyReportIndex,
  required bool includePreviousDelta,
}) {
  final hasValidClosedIndex =
      monthlyReportIndex != null &&
      monthlyReportIndex >= 0 &&
      monthlyReportIndex < enterprise.monthlyReports.length;

  final isClosedMonth = hasValidClosedIndex;
  final MonthlyReport? prevReport;
  final SimDate from;
  final SimDate to;
  final int periodDays;
  final double annualizationFactor;
  final IncomeStatement pnl;
  final BalanceSheet endBalance;
  final BalanceSheet beginBalance;
  final int totalProduced;
  final int totalSpoiled;
  final int headcount;
  final int bakersCount;
  final Money payrollGross;
  final Money employerContrib;
  final Money materialCosts;
  final Money depreciationExpense;
  final Money beginActiveFixedAssetsGross;
  final Money endActiveFixedAssetsGross;
  final Map<String, int> producedByProduct;
  final Map<String, int> soldByProduct;
  final Map<String, Money> revenueNetByProduct;
  final Map<String, Money> variableCostByProduct;

  if (hasValidClosedIndex) {
    final closed = enterprise.monthlyReports[monthlyReportIndex];
    prevReport = monthlyReportIndex > 0
        ? enterprise.monthlyReports[monthlyReportIndex - 1]
        : null;
    from = closed.incomeStatement.from;
    to = closed.incomeStatement.to;
    periodDays = closed.month.daysInMonth;
    annualizationFactor = periodDays > 0 ? 12.0 : 0.0;
    pnl = closed.incomeStatement;
    endBalance = closed.balanceSheet;

    if (prevReport != null) {
      beginBalance = prevReport.balanceSheet;
      beginActiveFixedAssetsGross = prevReport.activeFixedAssetsGross;
    } else {
      beginBalance = _openingBalanceForPeriod(enterprise, from: from);
      beginActiveFixedAssetsGross = _initialActiveFixedAssetsGross(enterprise);
    }

    totalProduced = closed.totalProduced;
    totalSpoiled = closed.totalSpoiled;
    headcount = closed.headcount;
    bakersCount = closed.bakersCount;
    payrollGross = closed.payrollGross;
    employerContrib = closed.payrollEmployerContributions;
    materialCosts = closed.materialCosts;
    depreciationExpense = closed.depreciationExpense;
    endActiveFixedAssetsGross = closed.activeFixedAssetsGross;
    producedByProduct = closed.producedByProduct;
    soldByProduct = closed.soldByProduct;
    revenueNetByProduct = closed.revenueNetByProduct;
    variableCostByProduct = closed.variableCostByProduct;
  } else {
    prevReport = enterprise.monthlyReports.isNotEmpty
        ? enterprise.monthlyReports.last
        : null;
    from = SimDate(
      enterprise.currentDate.year,
      enterprise.currentDate.month,
      1,
    );
    to = enterprise.currentDate;

    final hasActivityOnCurrentDate = enterprise.ledger.postings.any(
      (p) => p.date == to && p.credit != Account.a00 && p.debit != Account.a00,
    );
    periodDays = hasActivityOnCurrentDate ? to.day : (to.day - 1);
    annualizationFactor = periodDays > 0 ? (365.0 / periodDays) : 0.0;

    pnl = generateIncomeStatement(enterprise.ledger, from: from, to: to);
    endBalance = generateBalanceSheet(enterprise.ledger, asOf: to);

    if (prevReport != null) {
      beginBalance = prevReport.balanceSheet;
      beginActiveFixedAssetsGross = prevReport.activeFixedAssetsGross;
    } else {
      beginBalance = _openingBalanceForPeriod(enterprise, from: from);
      beginActiveFixedAssetsGross = _initialActiveFixedAssetsGross(enterprise);
    }

    totalProduced = enterprise.monthlyProduced;
    totalSpoiled = enterprise.monthlySpoiled;
    headcount = enterprise.employees.length;
    bakersCount = enterprise.employees.where((e) {
      final pos = e.position.toLowerCase();
      final id = e.id.toLowerCase();
      return pos == 'пекарь' || pos == 'baker' || id.contains('baker');
    }).length;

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
    payrollGross = Money(payrollGrossKopecks);
    employerContrib = Money(employerContribKopecks);
    materialCosts = Money(materialCostsKopecks);
    depreciationExpense = Money(depreciationKopecks);

    var activeGross = Money.zero;
    for (final eq in enterprise.equipment) {
      if (eq.id != 'furniture') {
        activeGross += eq.cost;
      }
    }
    endActiveFixedAssetsGross = activeGross;

    producedByProduct = enterprise.monthlyProducedByProduct;
    soldByProduct = enterprise.monthlySoldByProduct;
    revenueNetByProduct = enterprise.monthlyRevenueNetByProduct;
    variableCostByProduct = enterprise.monthlyVariableCostByProduct;
  }

  final hasPreviousPeriod = prevReport != null;

  // Средние балансовые остатки за период
  Money avgMoney(Money a, Money b) => Money((a.kopecks + b.kopecks) ~/ 2);

  final avgAssets = avgMoney(beginBalance.totalAssets, endBalance.totalAssets);
  final avgEquity = avgMoney(beginBalance.totalEquity, endBalance.totalEquity);
  final avgFixedAssetsGross = avgMoney(
    beginBalance.fixedAssetsGross,
    endBalance.fixedAssetsGross,
  );
  final avgFixedAssetsNet = avgMoney(
    beginBalance.fixedAssetsNet,
    endBalance.fixedAssetsNet,
  );
  final avgActiveFixedAssetsGross = avgMoney(
    beginActiveFixedAssetsGross,
    endActiveFixedAssetsGross,
  );
  final avgCurrentAssets = avgMoney(
    beginBalance.currentAssets,
    endBalance.currentAssets,
  );
  final avgInventories = avgMoney(
    beginBalance.totalInventories,
    endBalance.totalInventories,
  );
  final avgReceivables = avgMoney(
    beginBalance.accountsReceivable + beginBalance.cashInTransit,
    endBalance.accountsReceivable + endBalance.cashInTransit,
  );
  final avgPayables = avgMoney(
    beginBalance.accountsPayableSuppliers,
    endBalance.accountsPayableSuppliers,
  );
  final beginLoans = beginBalance.longTermLoans + beginBalance.shortTermLoans;
  final endLoans = endBalance.longTermLoans + endBalance.shortTermLoans;
  final avgLoans = avgMoney(beginLoans, endLoans);

  final fullCost =
      pnl.costOfGoodsSold + pnl.administrativeExpenses + pnl.sellingExpenses;
  final totalPayrollWithContrib = payrollGross + employerContrib;
  final incomeTaxRate = enterprise.settings.tax.incomeTaxRateBp / 10000.0;

  Money annualize(Money m) => annualizationFactor > 0
      ? m.multiplyRate(annualizationFactor)
      : Money.zero;

  final revAnnual = annualize(pnl.revenueNet);
  final opProfitAnnual = annualize(pnl.operatingProfit);
  final netProfitAnnual = annualize(pnl.netProfit);

  const noCompletedDays = FormulaResult<double>.undefined(
    'Нет завершённых дней в периоде',
  );
  const noCompletedDaysDupont = FormulaResult<DupontBreakdown>.undefined(
    'Нет завершённых дней в периоде',
  );

  // 1. Блок рентабельности
  final rosOperating = returnOnSales(
    operatingProfit: pnl.operatingProfit,
    revenue: pnl.revenueNet,
  );
  final rosNet = netReturnOnSales(
    netProfit: pnl.netProfit,
    revenue: pnl.revenueNet,
  );
  final grossMargin = grossMarginPercent(
    grossProfit: pnl.grossProfit,
    revenue: pnl.revenueNet,
  );
  final prodProfitability = productProfitability(
    operatingProfit: pnl.operatingProfit,
    fullCost: fullCost,
  );
  final roaPeriod = periodDays > 0
      ? returnOnAssets(netProfit: pnl.netProfit, averageAssets: avgAssets)
      : noCompletedDays;
  final roaAnnualized = periodDays > 0
      ? returnOnAssets(netProfit: netProfitAnnual, averageAssets: avgAssets)
      : noCompletedDays;
  final roePeriod = periodDays > 0
      ? returnOnEquity(netProfit: pnl.netProfit, averageEquity: avgEquity)
      : noCompletedDays;
  final roeAnnualized = periodDays > 0
      ? returnOnEquity(netProfit: netProfitAnnual, averageEquity: avgEquity)
      : noCompletedDays;
  final returnOnFixedAnnual = periodDays > 0
      ? returnOnFixedAssets(
          profit: opProfitAnnual,
          averageFixedAssets: avgFixedAssetsNet,
        )
      : noCompletedDays;
  final returnOnWcAnnual = periodDays > 0
      ? returnOnWorkingCapital(
          profit: opProfitAnnual,
          averageWorkingCapital: avgCurrentAssets,
        )
      : noCompletedDays;
  final returnOnProdFundsAnnual = periodDays > 0
      ? returnOnProductionFunds(
          profit: opProfitAnnual,
          averageFixedAssets: avgFixedAssetsNet,
          averageWorkingCapital: avgCurrentAssets,
        )
      : noCompletedDays;
  final roicAnnual = periodDays > 0
      ? returnOnInvestedCapital(
          operatingProfit: opProfitAnnual,
          incomeTaxRate: incomeTaxRate,
          investedCapital: avgEquity + avgLoans,
        )
      : noCompletedDays;
  final retOnMaterials = returnOnMaterialCosts(
    profit: pnl.operatingProfit,
    materialCosts: materialCosts,
  );
  final retOnPayroll = returnOnPayroll(
    profit: pnl.operatingProfit,
    payrollCosts: totalPayrollWithContrib,
  );
  final retOnDepreciation = returnOnDepreciation(
    profit: pnl.operatingProfit,
    depreciation: depreciationExpense,
  );
  final dupont = periodDays > 0
      ? dupontRoe(
          netProfit: netProfitAnnual,
          revenue: revAnnual,
          averageAssets: avgAssets,
          averageEquity: avgEquity,
        )
      : noCompletedDaysDupont;

  final profitability = ProfitabilityMetrics(
    rosOperating: rosOperating,
    rosNet: rosNet,
    grossMargin: grossMargin,
    productProfitability: prodProfitability,
    roaPeriod: roaPeriod,
    roaAnnualized: roaAnnualized,
    roePeriod: roePeriod,
    roeAnnualized: roeAnnualized,
    returnOnFixedAssetsAnnual: returnOnFixedAnnual,
    returnOnWorkingCapitalAnnual: returnOnWcAnnual,
    returnOnProductiveFundsAnnual: returnOnProdFundsAnnual,
    roicAnnual: roicAnnual,
    returnOnMaterialCosts: retOnMaterials,
    returnOnPayroll: retOnPayroll,
    returnOnDepreciation: retOnDepreciation,
    dupont: dupont,
  );

  // 2. Блок отдачи ресурсов
  var actualOvenUnits = 0.0;
  var actualBakerMinutes = 0.0;
  for (final prod in enterprise.preset.products) {
    final qty = producedByProduct[prod.id] ?? 0;
    actualOvenUnits += qty * prod.ovenLoadingUnits;
    actualBakerMinutes += qty * prod.bakerTimeMinutes;
  }

  final ovenUtilPct = periodDays > 0
      ? capacityUtilizationRate(
          actualOutput: actualOvenUnits,
          averageCapacity: enterprise.dailyOvenCapacity * periodDays,
        ).map((r) => r * 100.0)
      : noCompletedDays;
  final bakerUtilPct = periodDays > 0
      ? capacityUtilizationRate(
          actualOutput: actualBakerMinutes,
          averageCapacity: enterprise.dailyLaborLimitMinutes * periodDays,
        ).map((r) => r * 100.0)
      : noCompletedDays;

  final spoilageSharePct = totalProduced > 0
      ? economicIndexNum(
          current: totalSpoiled,
          base: totalProduced,
        ).map((r) => r * 100.0)
      : const FormulaResult<double>.undefined(
          'Объём выпуска должен быть строго больше 0',
        );

  final resources = ResourceReturnMetrics(
    capitalProductivityAnnual: capitalProductivity(
      outputOrRevenue: revAnnual,
      averageFixedAssets: avgFixedAssetsGross,
    ),
    capitalIntensity: capitalIntensity(
      averageFixedAssets: avgFixedAssetsGross,
      outputOrRevenue: revAnnual,
    ),
    activeCapitalProductivityAnnual: activeFixedAssetsProductivity(
      outputOrRevenue: revAnnual,
      averageActiveFixedAssets: avgActiveFixedAssetsGross,
    ),
    activeFixedAssetsSharePct: fixedAssetGroupShare(
      groupCost: endActiveFixedAssetsGross,
      totalCost: endBalance.fixedAssetsGross,
    ),
    capitalLaborRatio: capitalLaborRatio(
      averageFixedAssets: avgFixedAssetsGross,
      workerCount: headcount,
    ),
    amortizationProductivity: amortizationProductivity(
      grossOutput: pnl.revenueNet,
      depreciation: depreciationExpense,
    ),
    amortizationIntensity: amortizationIntensity(
      depreciation: depreciationExpense,
      grossOutput: pnl.revenueNet,
    ),
    wearRatioPct: wearRatio(
      accumulatedDepreciation: endBalance.accumulatedDepreciation,
      initialCost: endBalance.fixedAssetsGross,
    ).map((r) => r * 100.0),
    fitnessRatioPct: fitnessRatio(
      residualValue: endBalance.fixedAssetsNet,
      initialCost: endBalance.fixedAssetsGross,
    ).map((r) => r * 100.0),
    materialProductivity: materialProductivity(
      revenue: pnl.revenueNet,
      materialCosts: materialCosts,
    ),
    materialIntensity: materialIntensity(
      materialCosts: materialCosts,
      revenue: pnl.revenueNet,
    ),
    spoilageShareOfOutputPct: spoilageSharePct,
    costPerRuble: costPerRubleOfOutput(
      totalCost: fullCost,
      grossOutput: pnl.revenueNet,
    ),
    costProductivity: costProductivity(
      revenue: pnl.revenueNet,
      totalCost: fullCost,
    ),
    assetTurnoverAnnual: assetTurnover(
      revenue: revAnnual,
      averageAssets: avgAssets,
    ),
    ovenUtilizationPct: ovenUtilPct,
    bakerUtilizationPct: bakerUtilPct,
  );

  // 3. Блок оборотных средств
  final prevReportStats =
      (includePreviousDelta &&
          prevReport != null &&
          enterprise.monthlyReports.isNotEmpty)
      ? _buildEfficiencyReportInternal(
          enterprise: enterprise,
          monthlyReportIndex: hasValidClosedIndex
              ? monthlyReportIndex - 1
              : enterprise.monthlyReports.length - 1,
          includePreviousDelta: false,
        )
      : null;

  final turnoverRatioAnnual = turnoverRatio(
    salesRevenue: revAnnual,
    averageWorkingCapital: avgCurrentAssets,
  );
  final turnoverDuration = turnoverDurationDays(
    averageWorkingCapital: avgCurrentAssets,
    salesRevenue: revAnnual,
    daysInPeriod: 365,
  );
  final capFixingRatio = capitalFixingRatio(
    averageWorkingCapital: avgCurrentAssets,
    salesRevenue: revAnnual,
  );

  final FormulaResult<Money> relCapitalRelease;
  if (prevReportStats != null &&
      prevReportStats.workingCapital.turnoverDurationDays.isDefined &&
      turnoverDuration.isDefined &&
      periodDays > 0) {
    relCapitalRelease = relativeCapitalRelease(
      salesPeriod2: pnl.revenueNet,
      daysPeriod2: periodDays,
      turnoverDaysPeriod1:
          prevReportStats.workingCapital.turnoverDurationDays.valueOrThrow,
      turnoverDaysPeriod2: turnoverDuration.valueOrThrow,
    );
  } else {
    relCapitalRelease = const FormulaResult<Money>.undefined(
      'Нет сопоставимого предыдущего периода для расчёта высвобождения',
    );
  }

  final effectiveDays = periodDays > 0 ? periodDays : 1;
  final dioDays = inventoryTurnoverDays(
    averageInventory: avgInventories,
    costOfGoodsSold: pnl.costOfGoodsSold,
    daysInPeriod: effectiveDays,
  );
  final dsoDays = receivablesTurnoverDays(
    averageReceivables: avgReceivables,
    revenue: pnl.revenueNet,
    daysInPeriod: effectiveDays,
  );
  final dpoDays = payablesTurnoverDays(
    averagePayables: avgPayables,
    costOfGoodsSold: pnl.costOfGoodsSold,
    daysInPeriod: effectiveDays,
  );

  final FormulaResult<double> opCycleDays;
  if (dioDays.isDefined && dsoDays.isDefined) {
    opCycleDays = operatingCycleDays(
      dioDays: dioDays.valueOrThrow,
      dsoDays: dsoDays.valueOrThrow,
    );
  } else {
    opCycleDays = const FormulaResult<double>.undefined(
      'Недостаточно данных по DIO или DSO для расчёта операционного цикла',
    );
  }

  final FormulaResult<double> cccDays;
  if (dioDays.isDefined && dsoDays.isDefined && dpoDays.isDefined) {
    cccDays = cashConversionCycleDays(
      dioDays: dioDays.valueOrThrow,
      dsoDays: dsoDays.valueOrThrow,
      dpoDays: dpoDays.valueOrThrow,
    );
  } else {
    cccDays = const FormulaResult<double>.undefined(
      'Недостаточно данных по DIO, DSO или DPO для расчёта цикла CCC',
    );
  }

  final workingCapital = WorkingCapitalMetrics(
    turnoverRatioAnnual: turnoverRatioAnnual,
    turnoverDurationDays: turnoverDuration,
    capitalFixingRatio: capFixingRatio,
    relativeCapitalRelease: relCapitalRelease,
    dioDays: dioDays,
    dsoDays: dsoDays,
    dpoDays: dpoDays,
    operatingCycleDays: opCycleDays,
    cashConversionCycleDays: cccDays,
    netWorkingCapital: netWorkingCapital(
      currentAssets: endBalance.currentAssets,
      shortTermLiabilities: endBalance.currentLiabilities,
    ),
  );

  // 4. Блок труда
  final revPerEmp = laborProductivityMoney(
    grossOutput: pnl.revenueNet,
    averageHeadcount: headcount,
  );
  final revPerBaker = laborProductivityMoney(
    grossOutput: pnl.revenueNet,
    averageHeadcount: bakersCount,
  );
  final wageProdGross = wageProductivity(
    revenue: pnl.revenueNet,
    payrollCosts: payrollGross,
  );
  final wageProdTotal = wageProductivity(
    revenue: pnl.revenueNet,
    payrollCosts: totalPayrollWithContrib,
  );
  final wageIntTotal = wageIntensity(
    payrollCosts: totalPayrollWithContrib,
    revenue: pnl.revenueNet,
  );

  FormulaResult<double> ptIdx = const FormulaResult<double>.undefined(
    'Нет предыдущего месяца для сравнения производительности',
  );
  FormulaResult<double> wIdx = const FormulaResult<double>.undefined(
    'Нет данных по ФОТ за оба периода',
  );
  FormulaResult<double> advRatio = const FormulaResult<double>.undefined(
    'Недостаточно данных для коэффициента опережения',
  );
  FormulaResult<Money> relPayrollSaving = const FormulaResult<Money>.undefined(
    'Недостаточно данных для расчёта экономии ФОТ',
  );

  if (prevReport != null &&
      prevReportStats != null &&
      periodDays > 0 &&
      prevReportStats.periodDays > 0 &&
      headcount > 0 &&
      prevReport.headcount > 0) {
    final curDailyRevPerEmp = Money(
      (pnl.revenueNet.kopecks / (periodDays * headcount)).round(),
    );
    final prevDailyRevPerEmp = Money(
      (prevReport.incomeStatement.revenueNet.kopecks /
              (prevReportStats.periodDays * prevReport.headcount))
          .round(),
    );
    ptIdx = economicIndex(current: curDailyRevPerEmp, base: prevDailyRevPerEmp);

    if (payrollGross > Money.zero && prevReport.payrollGross > Money.zero) {
      final curAvgWage = Money((payrollGross.kopecks / headcount).round());
      final prevAvgWage = Money(
        (prevReport.payrollGross.kopecks / prevReport.headcount).round(),
      );
      wIdx = economicIndex(current: curAvgWage, base: prevAvgWage);
    }

    if (ptIdx.isDefined && wIdx.isDefined) {
      advRatio = productivityWageAdvanceRatio(
        productivityIndex: ptIdx.valueOrThrow,
        wageIndex: wIdx.valueOrThrow,
      );
      relPayrollSaving = relativePayrollSaving(
        plannedPayroll: payrollGross,
        wageIndex: wIdx.valueOrThrow,
        productivityIndex: ptIdx.valueOrThrow,
      );
    }
  }

  final labor = LaborMetrics(
    headcount: headcount,
    bakersCount: bakersCount,
    outputPerEmployeeUnits: laborProductivity(
      outputOrGrossValue: totalProduced,
      averageHeadcount: headcount,
    ),
    outputPerBakerUnits: laborProductivity(
      outputOrGrossValue: totalProduced,
      averageHeadcount: bakersCount,
    ),
    revenuePerEmployee: revPerEmp,
    revenuePerBaker: revPerBaker,
    wageProductivityGross: wageProdGross,
    wageProductivityTotal: wageProdTotal,
    wageIntensityTotal: wageIntTotal,
    operatingProfitPerEmployee: profitPerEmployee(
      profit: pnl.operatingProfit,
      averageHeadcount: headcount,
    ),
    netProfitPerEmployee: profitPerEmployee(
      profit: pnl.netProfit,
      averageHeadcount: headcount,
    ),
    productivityIndexVsPrev: ptIdx,
    wageIndexVsPrev: wIdx,
    advanceRatio: advRatio,
    relativePayrollSaving: relPayrollSaving,
  );

  // 5. Блок устойчивости и платёжеспособности РБ
  final totalDebtEnd =
      endBalance.longTermLiabilities + endBalance.currentLiabilities;
  final roaEbitAnnual = periodDays > 0
      ? returnOnAssets(netProfit: opProfitAnnual, averageAssets: avgAssets)
      : noCompletedDays;

  var activeLoanWeightSum = 0;
  var weightedRateSum = 0.0;
  for (final loan in enterprise.loans) {
    if (loan.remainingPrincipal > Money.zero) {
      activeLoanWeightSum += loan.remainingPrincipal.kopecks;
      weightedRateSum += loan.remainingPrincipal.kopecks * loan.annualRate;
    }
  }
  final avgDebtRateAnnualPct = activeLoanWeightSum > 0
      ? (weightedRateSum / activeLoanWeightSum) * 100.0
      : 0.0;

  final efrResult = roaEbitAnnual.isDefined
      ? financialLeverageEffect(
          economicReturnOnAssetsAnnualPercent: roaEbitAnnual.valueOrThrow,
          averageDebtInterestRateAnnualPercent: avgDebtRateAnnualPct,
          incomeTaxRate: incomeTaxRate,
          totalDebt: endLoans,
          equity: endBalance.totalEquity,
        )
      : const FormulaResult<double>.undefined(
          'Недостаточно данных для расчёта ROA (EBIT)',
        );

  // Налоговая нагрузка по начислениям периода [from..to]
  var inputVatAccruedKopecks = 0;
  for (final p in enterprise.ledger.postings) {
    if (p.date.compareTo(from) < 0 || p.date.compareTo(to) > 0) continue;
    if (p.debit == Account.a18) {
      inputVatAccruedKopecks += p.amount.kopecks;
    }
  }
  final inputVatAccrued = Money(inputVatAccruedKopecks);
  final netVatAccrued = pnl.vatOnSales > inputVatAccrued
      ? pnl.vatOnSales - inputVatAccrued
      : Money.zero;
  final totalTaxAccrued = netVatAccrued + pnl.incomeTax + employerContrib;
  final taxBurdenPct = efficiencyRatio(
    economicResult: totalTaxAccrued,
    resourcesOrCosts: pnl.revenueNet,
  ).map((r) => r * 100.0);

  final k1 = currentLiquidityRatio(
    currentAssets: endBalance.currentAssets,
    shortTermLiabilities: endBalance.currentLiabilities,
  );
  final k2 = ownWorkingCapitalRatio(
    equity: endBalance.totalEquity,
    nonCurrentAssets: endBalance.nonCurrentAssets,
    currentAssets: endBalance.currentAssets,
  );

  final solvency = SolvencyRbMetrics(
    k1CurrentLiquidity: k1,
    quickLiquidity: quickLiquidityRatio(
      currentAssets: endBalance.currentAssets,
      inventory: endBalance.totalInventories,
      shortTermLiabilities: endBalance.currentLiabilities,
    ),
    absoluteLiquidity: absoluteLiquidityRatio(
      cashAndEquivalents: endBalance.totalCash,
      shortTermLiabilities: endBalance.currentLiabilities,
    ),
    k2OwnWorkingCapital: k2,
    k3LiabilitiesToAssets: liabilitiesToAssetsRatio(
      longTermLiabilities: endBalance.longTermLiabilities,
      currentLiabilities: endBalance.currentLiabilities,
      totalAssets: endBalance.totalAssets,
    ),
    autonomyRatio: autonomyRatio(
      equity: endBalance.totalEquity,
      totalAssets: endBalance.totalAssets,
    ),
    debtToEquity: debtToEquityRatio(
      totalDebt: totalDebtEnd,
      equity: endBalance.totalEquity,
    ),
    equityManeuverability: equityManeuverabilityRatio(
      equity: endBalance.totalEquity,
      nonCurrentAssets: endBalance.nonCurrentAssets,
    ),
    financialLeverageEffect: efrResult,
    interestCoverageRatio: interestCoverageRatio(
      operatingProfit: pnl.operatingProfit,
      interestExpense: pnl.interestExpense,
    ),
    ebitda: pnl.operatingProfit + depreciationExpense,
    taxBurdenPercent: taxBurdenPct,
  );

  // 6. Ассортиментный анализ по продуктам
  var totalProductRevNet = Money.zero;
  for (final prod in enterprise.preset.products) {
    totalProductRevNet += revenueNetByProduct[prod.id] ?? Money.zero;
  }

  final products = <ProductEfficiencyItem>[];
  for (final prod in enterprise.preset.products) {
    final pProduced = producedByProduct[prod.id] ?? 0;
    final pSold = soldByProduct[prod.id] ?? 0;
    final pRevNet = revenueNetByProduct[prod.id] ?? Money.zero;
    final pVarCost = variableCostByProduct[prod.id] ?? Money.zero;
    final pMargin = contributionMargin(
      revenue: pRevNet,
      variableCosts: pVarCost,
    );

    final pMarginPct = contributionMarginRatio(
      contributionMargin: pMargin,
      revenue: pRevNet,
    ).map((r) => r * 100.0);

    final pMarkupPct = productProfitability(
      operatingProfit: pMargin,
      fullCost: pVarCost,
    );

    final pRevSharePct = costComponentPercentage(
      componentCost: pRevNet,
      totalCost: totalProductRevNet,
    );

    final FormulaResult<Money> marginPerBakerMin;
    final FormulaResult<Money> marginPerOven;
    if (pSold > 0) {
      final unitPriceNet = Money((pRevNet.kopecks / pSold).round());
      final unitVarCost = Money((pVarCost.kopecks / pSold).round());
      marginPerBakerMin = marginPerBottleneckUnit(
        unitPriceNet: unitPriceNet,
        unitVariableCost: unitVarCost,
        resourcePerUnit: prod.bakerTimeMinutes,
      );
      marginPerOven = marginPerBottleneckUnit(
        unitPriceNet: unitPriceNet,
        unitVariableCost: unitVarCost,
        resourcePerUnit: prod.ovenLoadingUnits,
      );
    } else {
      const noSales = FormulaResult<Money>.undefined('Нет продаж в периоде');
      marginPerBakerMin = noSales;
      marginPerOven = noSales;
    }

    products.add(
      ProductEfficiencyItem(
        productId: prod.id,
        productName: prod.name,
        producedQty: pProduced,
        soldQty: pSold,
        revenueNet: pRevNet,
        variableCosts: pVarCost,
        contributionMargin: pMargin,
        marginPercent: pMarginPct,
        directMarkupPercent: pMarkupPct,
        revenueSharePercent: pRevSharePct,
        marginPerBakerMinute: marginPerBakerMin,
        marginPerOvenUnit: marginPerOven,
      ),
    );
  }

  // 7. Дельта к предыдущему периоду
  EfficiencyDelta? deltaVsPrevious;
  if (prevReportStats != null) {
    double? diff(FormulaResult<double> cur, FormulaResult<double> prev) {
      if (cur.isDefined && prev.isDefined) {
        return cur.valueOrThrow - prev.valueOrThrow;
      }
      return null;
    }

    deltaVsPrevious = EfficiencyDelta(
      rosOperatingDeltaPp: diff(
        rosOperating,
        prevReportStats.profitability.rosOperating,
      ),
      productProfitabilityDeltaPp: diff(
        prodProfitability,
        prevReportStats.profitability.productProfitability,
      ),
      roaAnnualDeltaPp: diff(
        roaAnnualized,
        prevReportStats.profitability.roaAnnualized,
      ),
      roeAnnualDeltaPp: diff(
        roeAnnualized,
        prevReportStats.profitability.roeAnnualized,
      ),
      capitalProductivityDelta: diff(
        resources.capitalProductivityAnnual,
        prevReportStats.resources.capitalProductivityAnnual,
      ),
      turnoverDaysDelta: diff(
        workingCapital.turnoverDurationDays,
        prevReportStats.workingCapital.turnoverDurationDays,
      ),
      wageProductivityDelta: diff(
        labor.wageProductivityTotal,
        prevReportStats.labor.wageProductivityTotal,
      ),
      k1Delta: diff(k1, prevReportStats.solvency.k1CurrentLiquidity),
      k2Delta: diff(k2, prevReportStats.solvency.k2OwnWorkingCapital),
    );
  }

  return EfficiencyReport(
    from: from,
    to: to,
    periodDays: periodDays,
    isClosedMonth: isClosedMonth,
    hasPreviousPeriod: hasPreviousPeriod,
    annualizationFactor: annualizationFactor,
    profitability: profitability,
    resources: resources,
    workingCapital: workingCapital,
    labor: labor,
    solvency: solvency,
    products: List<ProductEfficiencyItem>.unmodifiable(products),
    deltaVsPrevious: deltaVsPrevious,
  );
}

BalanceSheet _openingBalanceForPeriod(
  Enterprise enterprise, {
  required SimDate from,
}) {
  final hasPriorPostings = enterprise.ledger.postings.any(
    (p) => p.date.compareTo(from) < 0,
  );
  if (hasPriorPostings) {
    return generateBalanceSheet(enterprise.ledger, asOf: from.addDays(-1));
  }

  final p = enterprise.preset;
  final fa = p.initialFixedAssets;
  final mat = p.initialMaterials;
  final cash = p.initialCash;
  final currentAssets = mat + cash;
  final totalAssets = fa + currentAssets;
  final eq = p.initialEquity;
  final loan = p.initialLoan;

  return BalanceSheet(
    asOf: from,
    fixedAssetsGross: fa,
    accumulatedDepreciation: Money.zero,
    fixedAssetsNet: fa,
    constructionInProgress: Money.zero,
    nonCurrentAssets: fa,
    materials: mat,
    workInProgress: Money.zero,
    finishedGoods: Money.zero,
    totalInventories: mat,
    vatReceivable: Money.zero,
    accountsReceivable: Money.zero,
    cashRegister: Money.zero,
    bankAccount: cash,
    cashInTransit: Money.zero,
    totalCash: cash,
    currentAssets: currentAssets,
    totalAssets: totalAssets,
    charterCapital: eq,
    retainedEarnings: Money.zero,
    currentYearProfit: Money.zero,
    totalEquity: eq,
    longTermLoans: loan,
    longTermLiabilities: loan,
    shortTermLoans: Money.zero,
    accountsPayableSuppliers: Money.zero,
    taxesPayable: Money.zero,
    socialInsurancePayable: Money.zero,
    payrollPayable: Money.zero,
    otherPayables: Money.zero,
    currentLiabilities: Money.zero,
    totalLiabilitiesAndEquity: eq + loan,
  );
}

Money _initialActiveFixedAssetsGross(Enterprise enterprise) {
  var total = Money.zero;
  for (final eq in enterprise.preset.equipment) {
    if (eq.id != 'furniture') {
      total += eq.cost;
    }
  }
  return total;
}
