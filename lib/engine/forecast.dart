import 'dart:math' as math;

import 'accounting/accounts.dart';
import 'accounting/statements.dart';
import 'calendar.dart';
import 'decisions/decision.dart';
import 'formulas/costs.dart';
import 'formulas/fixed_assets.dart';
import 'formulas/investments.dart';
import 'formulas/labor.dart';
import 'model/equipment.dart';
import 'model/loan.dart';
import 'model/obligation.dart';
import 'money.dart';
import 'presets/bakery_preset.dart';
import 'settings/tax_settings.dart';
import 'simulation.dart';

/// Точка прогноза для отдельного виртуального дня (ARCHITECTURE.md §3, §5).
class ForecastDayPoint {
  /// Виртуальная дата.
  final SimDate date;

  /// Номер дня симуляции.
  final int dayIndex;

  /// Остаток денежных средств на конец дня (сч. 50 + 51).
  final Money cash;

  /// Выручка за данный день.
  final Money revenue;

  /// Накопленная чистая прибыль с начала месяца/года (сч. 99).
  final Money netProfit;

  /// Уровень финансового кризиса на конец дня.
  final CrisisLevel crisisLevel;

  const ForecastDayPoint({
    required this.date,
    required this.dayIndex,
    required this.cash,
    required this.revenue,
    required this.netProfit,
    required this.crisisLevel,
  });

  Map<String, dynamic> toJson() => {
    'date': date.toJson(),
    'dayIndex': dayIndex,
    'cash': cash.kopecks,
    'revenue': revenue.kopecks,
    'netProfit': netProfit.kopecks,
    'crisisLevel': crisisLevel.name,
  };

  factory ForecastDayPoint.fromJson(Map<String, dynamic> json) =>
      ForecastDayPoint(
        date: SimDate.fromJson(json['date']),
        dayIndex: json['dayIndex'] as int,
        cash: Money(json['cash'] as int),
        revenue: Money(json['revenue'] as int),
        netProfit: Money(json['netProfit'] as int),
        crisisLevel: CrisisLevel.values.firstWhere(
          (c) => c.name == json['crisisLevel'],
        ),
      );
}

/// Сводный отчёт прогнозирования на N дней вперёд (ARCHITECTURE.md §5, T34).
class ForecastReport {
  /// Горизонт прогноза в днях (по умолчанию 30).
  final int forecastDays;

  /// Дата начала прогноза.
  final SimDate startDate;

  /// Дата окончания прогноза.
  final SimDate endDate;

  /// Суточная траектория показателей.
  final List<ForecastDayPoint> dailyTrajectory;

  /// Остаток денег на начало прогноза.
  final Money startCash;

  /// Остаток денег на конец прогноза.
  final Money endCash;

  /// Совокупная прогнозная выручка за период (с НДС).
  final Money totalRevenue;

  /// Совокупная прогнозная выручка за период без НДС (для таблицы сценарного анализа).
  final Money totalRevenueNet;

  /// Прогнозный маржинальный доход за период (Выручка без НДС − Переменные затраты).
  final Money? contributionMargin;

  /// Итоговая прибыль за прогнозный период.
  final Money totalNetProfit;

  /// Наступило ли банкротство в течение прогнозного периода.
  final bool bankruptcyOccurred;

  /// Дата банкротства (если наступило).
  final SimDate? bankruptcyDate;

  /// Максимальный достигнутый уровень кризиса за период.
  final CrisisLevel maxCrisisLevel;

  /// Операционная рентабельность продаж (Преал / ВбезНДС × 100%, E06).
  final double? operatingRosPct;

  /// Рентабельность продукции (Преал / Полная себестоимость × 100%, E06).
  final double? productProfitabilityPct;

  /// Годовая рентабельность активов (ROA, %, E06).
  final double? roaAnnualizedPct;

  /// Годовая рентабельность собственного капитала (ROE, %, E06).
  final double? roeAnnualizedPct;

  /// Годовая фондоотдача (Фо, Br/Br, E06).
  final double? capitalProductivityAnnual;

  /// Зарплатоотдача с учётом взносов 34,6% (В / ФОТобщ, Br/Br, E06).
  final double? wageProductivityTotal;

  const ForecastReport({
    required this.forecastDays,
    required this.startDate,
    required this.endDate,
    required this.dailyTrajectory,
    required this.startCash,
    required this.endCash,
    required this.totalRevenue,
    Money? totalRevenueNet,
    this.contributionMargin,
    required this.totalNetProfit,
    required this.bankruptcyOccurred,
    this.bankruptcyDate,
    required this.maxCrisisLevel,
    this.operatingRosPct,
    this.productProfitabilityPct,
    this.roaAnnualizedPct,
    this.roeAnnualizedPct,
    this.capitalProductivityAnnual,
    this.wageProductivityTotal,
  }) : totalRevenueNet = totalRevenueNet ?? totalRevenue;

  /// Изменение остатка денег за период прогноза.
  Money get cashDelta => endCash - startCash;

  /// Минимальный остаток денежных средств за период прогноза.
  Money get minCash {
    if (dailyTrajectory.isEmpty) return startCash;
    var min = startCash;
    for (final p in dailyTrajectory) {
      if (p.cash < min) min = p.cash;
    }
    return min;
  }

  /// Рентабельность продаж (ROS = Чистая прибыль / Выручка без НДС).
  double get returnOnSales {
    final rev = totalRevenueNet.kopecks > 0
        ? totalRevenueNet.kopecks
        : totalRevenue.kopecks;
    if (rev <= 0) return 0.0;
    return totalNetProfit.kopecks / rev;
  }

  Map<String, dynamic> toJson() => {
    'forecastDays': forecastDays,
    'startDate': startDate.toJson(),
    'endDate': endDate.toJson(),
    'dailyTrajectory': dailyTrajectory.map((p) => p.toJson()).toList(),
    'startCash': startCash.kopecks,
    'endCash': endCash.kopecks,
    'totalRevenue': totalRevenue.kopecks,
    'totalRevenueNet': totalRevenueNet.kopecks,
    if (contributionMargin != null)
      'contributionMargin': contributionMargin!.kopecks,
    'totalNetProfit': totalNetProfit.kopecks,
    'bankruptcyOccurred': bankruptcyOccurred,
    if (bankruptcyDate != null) 'bankruptcyDate': bankruptcyDate!.toJson(),
    'maxCrisisLevel': maxCrisisLevel.name,
    if (operatingRosPct != null) 'operatingRosPct': operatingRosPct,
    if (productProfitabilityPct != null)
      'productProfitabilityPct': productProfitabilityPct,
    if (roaAnnualizedPct != null) 'roaAnnualizedPct': roaAnnualizedPct,
    if (roeAnnualizedPct != null) 'roeAnnualizedPct': roeAnnualizedPct,
    if (capitalProductivityAnnual != null)
      'capitalProductivityAnnual': capitalProductivityAnnual,
    if (wageProductivityTotal != null)
      'wageProductivityTotal': wageProductivityTotal,
  };

  factory ForecastReport.fromJson(Map<String, dynamic> json) => ForecastReport(
    forecastDays: json['forecastDays'] as int,
    startDate: SimDate.fromJson(json['startDate']),
    endDate: SimDate.fromJson(json['endDate']),
    dailyTrajectory: (json['dailyTrajectory'] as List)
        .map((p) => ForecastDayPoint.fromJson(p as Map<String, dynamic>))
        .toList(),
    startCash: Money(json['startCash'] as int),
    endCash: Money(json['endCash'] as int),
    totalRevenue: Money(json['totalRevenue'] as int),
    totalRevenueNet: json['totalRevenueNet'] != null
        ? Money(json['totalRevenueNet'] as int)
        : Money(json['totalRevenue'] as int),
    contributionMargin: json['contributionMargin'] != null
        ? Money(json['contributionMargin'] as int)
        : null,
    totalNetProfit: Money(json['totalNetProfit'] as int),
    bankruptcyOccurred: json['bankruptcyOccurred'] as bool? ?? false,
    bankruptcyDate: json['bankruptcyDate'] != null
        ? SimDate.fromJson(json['bankruptcyDate'])
        : null,
    maxCrisisLevel: json['maxCrisisLevel'] != null
        ? CrisisLevel.values.firstWhere((c) => c.name == json['maxCrisisLevel'])
        : CrisisLevel.none,
    operatingRosPct: (json['operatingRosPct'] as num?)?.toDouble(),
    productProfitabilityPct: (json['productProfitabilityPct'] as num?)
        ?.toDouble(),
    roaAnnualizedPct: (json['roaAnnualizedPct'] as num?)?.toDouble(),
    roeAnnualizedPct: (json['roeAnnualizedPct'] as num?)?.toDouble(),
    capitalProductivityAnnual: (json['capitalProductivityAnnual'] as num?)
        ?.toDouble(),
    wageProductivityTotal: (json['wageProductivityTotal'] as num?)?.toDouble(),
  );
}

/// Параметры чувствительности и внешних условий для сценарного анализа (T45, E06, макет 10).
class ScenarioModifiers {
  /// Процент изменения спроса (например: +0.15 для +15%, -0.15 для -15%).
  final double demandChange;

  /// Процент изменения закупочных цен на сырьё (например: +0.10 для +10%, -0.05 для -5%).
  final double rawMaterialPriceChange;

  /// Процент изменения розничных отпускных цен (например: +0.05 для +5%).
  final double retailPriceChange;

  /// Процент изменения постоянных расходов (например: +0.10 для +10%).
  final double fixedCostsChange;

  /// Процент изменения окладов сотрудников без изменения выработки (например: +0.15 для +15%, E06).
  final double payrollChange;

  /// Множитель отсрочки оплаты поставщикам (например: 0.5 — сокращение вдвое, E06).
  final double supplierDeferralMultiplier;

  /// Дополнительная покупка оборудования в кредит 14% на 36 мес. (E06).
  final Money extraEquipmentLoanAmount;

  const ScenarioModifiers({
    this.demandChange = 0.0,
    this.rawMaterialPriceChange = 0.0,
    this.retailPriceChange = 0.0,
    this.fixedCostsChange = 0.0,
    this.payrollChange = 0.0,
    this.supplierDeferralMultiplier = 1.0,
    this.extraEquipmentLoanAmount = Money.zero,
  });

  bool get isDefault =>
      demandChange == 0.0 &&
      rawMaterialPriceChange == 0.0 &&
      retailPriceChange == 0.0 &&
      fixedCostsChange == 0.0 &&
      payrollChange == 0.0 &&
      supplierDeferralMultiplier == 1.0 &&
      extraEquipmentLoanAmount == Money.zero;
}

/// Результат сравнительного анализа «до / после» управленческих решений (ARCHITECTURE.md §5).
class DecisionComparison {
  /// Базовый прогноз без изменений.
  final ForecastReport baseline;

  /// Прогноз с учётом предложенных решений.
  final ForecastReport withDecisions;

  /// Разница денежных средств на конец горизонта прогноза.
  final Money deltaCash;

  /// Разница совокупной чистой прибыли.
  final Money deltaNetProfit;

  /// Разница совокупной выручки.
  final Money deltaRevenue;

  const DecisionComparison({
    required this.baseline,
    required this.withDecisions,
    required this.deltaCash,
    required this.deltaNetProfit,
    required this.deltaRevenue,
  });

  /// Улучшает ли решение денежный поток.
  bool get isCashflowPositive => deltaCash > Money.zero;

  /// Улучшает ли решение прибыльность.
  bool get isProfitPositive => deltaNetProfit > Money.zero;
}

/// Возвращает длину одного полного календарного цикла (28–31 день) от [start],
/// чтобы каждая ежемесячная дата начислений/платежей (5-е, 10-е, 15-е, 20-е, 22-е
/// и последний день месяца `isLastDayOfMonth`) попала в окно ровно 1 раз.
int calendarMonthForecastDays(SimDate start) {
  if (start.day == 1) {
    return start.daysInMonth;
  }
  final nextYear = start.month == 12 ? start.year + 1 : start.year;
  final nextMonth = start.month == 12 ? 1 : start.month + 1;
  final nextMonthDays = SimDate(nextYear, nextMonth, 1).daysInMonth;
  final endDay = start.isLastDayOfMonth
      ? nextMonthDays - 1
      : math.min(start.day - 1, nextMonthDays - 1);
  final targetEnd = SimDate(nextYear, nextMonth, endDay);
  return targetEnd.dayIndex - start.dayIndex + 1;
}

/// Рассчитывает налог на прибыль (ОСН) или налог при УСН именно за окно прогноза,
/// исключая искажение от квартального начисления за 3 месяца на 31.03 / 30.06 / 30.09 / 31.12.
Money computePeriodIncomeTax({
  required Money revenueNet,
  required Money profitBeforeTax,
  required TaxSettings taxSettings,
  Money lossCarryforward = Money.zero,
}) {
  if (taxSettings.isUsn) {
    return revenueNet > Money.zero
        ? revenueNet.percentBp(taxSettings.usnRateBp)
        : Money.zero;
  }
  var taxableProfit = profitBeforeTax;
  if (taxSettings.lossCarryforward &&
      lossCarryforward > Money.zero &&
      taxableProfit > Money.zero) {
    final offset = taxableProfit < lossCarryforward
        ? taxableProfit
        : lossCarryforward;
    taxableProfit = taxableProfit - offset;
  }
  if (taxableProfit <= Money.zero) {
    return Money.zero;
  }
  if (taxableProfit > taxSettings.incomeTaxHighThreshold) {
    final baseTax = taxSettings.incomeTaxHighThreshold.percentBp(
      taxSettings.incomeTaxRateBp,
    );
    final excessTax = (taxableProfit - taxSettings.incomeTaxHighThreshold)
        .percentBp(taxSettings.incomeTaxHighRateBp);
    return baseTax + excessTax;
  }
  return taxableProfit.percentBp(taxSettings.incomeTaxRateBp);
}

/// Выполняет изолированный расчёт прогноза на [days] дней вперёд.
///
/// **Важное свойство детерминизма:** исходный объект [simulation] остаётся полностью
/// неизменным (гарантируется сохранением `stateHash`).
ForecastReport runForecast({
  required Simulation simulation,
  int days = 30,
  List<Decision> proposedDecisions = const [],
  ScenarioModifiers? modifiers,
  bool allowRandomBreakdowns = true,
  bool normalizePeriodTax = false,
}) {
  // Полное изолированное клонирование состояния симуляции через сериализацию
  final cloned = Simulation.fromJson(
    simulation.toJson(),
    preset: simulation.enterprise.preset,
  );

  // Регистрируем предложенные решения в изолированной копии
  for (final decision in proposedDecisions) {
    cloned.submitDecision(decision);
  }

  // Применяем параметры сценария к изолированной копии
  if (modifiers != null && !modifiers.isDefault) {
    if (modifiers.retailPriceChange != 0.0) {
      for (final p in cloned.enterprise.preset.products) {
        final current =
            cloned.enterprise.retailPrices[p.id] ?? p.retailPriceWithVat;
        cloned.enterprise.retailPrices[p.id] = current.multiplyRate(
          1.0 + modifiers.retailPriceChange,
        );
      }
    }
    if (modifiers.demandChange != 0.0) {
      final cur = cloned.enterprise.demandMultipliers['all'] ?? 1.0;
      cloned.enterprise.demandMultipliers['all'] =
          cur * (1.0 + modifiers.demandChange);
    }
    if (modifiers.rawMaterialPriceChange != 0.0) {
      final cur = cloned.enterprise.materialPriceMultipliers['all'] ?? 1.0;
      cloned.enterprise.materialPriceMultipliers['all'] =
          cur * (1.0 + modifiers.rawMaterialPriceChange);
    }
    if (modifiers.fixedCostsChange != 0.0) {
      final updatedExpenses = cloned.enterprise.preset.fixedExpenses
          .map<FixedExpenseConfig>((exp) {
            final newGross = exp.amountGross.multiplyRate(
              1.0 + modifiers.fixedCostsChange,
            );
            return FixedExpenseConfig(
              name: exp.name,
              amountGross: newGross,
              vatRateBp: exp.vatRateBp,
              paymentDueDay: exp.paymentDueDay,
            );
          })
          .toList();
      cloned.enterprise.preset = cloned.enterprise.preset.copyWith(
        fixedExpenses: updatedExpenses,
      );
    }
    if (modifiers.payrollChange != 0.0) {
      final salaryMult = 1.0 + modifiers.payrollChange;
      for (final emp in cloned.enterprise.employees) {
        emp.monthlySalary = emp.monthlySalary.multiplyRate(salaryMult);
      }
    }
    if (modifiers.supplierDeferralMultiplier != 1.0) {
      final updatedMaterials = cloned.enterprise.preset.materials
          .map<MaterialConfig>((mat) {
            final newDeferral =
                (mat.deferredPaymentDays * modifiers.supplierDeferralMultiplier)
                    .round()
                    .clamp(0, 365);
            return MaterialConfig(
              id: mat.id,
              name: mat.name,
              priceNet: mat.priceNet,
              vatRateBp: mat.vatRateBp,
              unit: mat.unit,
              deliveryDays: mat.deliveryDays,
              isPrepayment: mat.isPrepayment,
              deferredPaymentDays: newDeferral,
              minBatch: mat.minBatch,
              initialStock: mat.initialStock,
            );
          })
          .toList();
      cloned.enterprise.preset = cloned.enterprise.preset.copyWith(
        materials: updatedMaterials,
      );
    }
    if (modifiers.extraEquipmentLoanAmount > Money.zero) {
      final extraAmount = modifiers.extraEquipmentLoanAmount;
      final monthlyDepr = Money((extraAmount.kopecks / (7 * 12)).round());
      final eqId = 'extra_oven_${cloned.enterprise.equipment.length + 1}';
      cloned.enterprise.equipment.add(
        EquipmentState(
          id: eqId,
          name: 'Дополнительная печь',
          cost: extraAmount,
          usefulLifeYears: 7,
          commissionedDate: cloned.currentDate,
          method: 'linear',
          monthlyDepreciation: monthlyDepr,
          residualValue: extraAmount,
          debitAccountCode: '26',
        ),
      );
      final annuityRes = monthlyAnnuityPayment(
        principal: extraAmount,
        annualInterestRate: 0.14,
        termMonths: 36,
      );
      cloned.enterprise.loans.add(
        LoanState(
          id: 'extra_loan_${cloned.enterprise.loans.length + 1}',
          originalPrincipal: extraAmount,
          remainingPrincipal: extraAmount,
          annualRate: 0.14,
          totalTermMonths: 36,
          remainingMonths: 36,
          monthlyAnnuity: annuityRes.isDefined
              ? annuityRes.valueOrThrow
              : Money.zero,
          paymentDay: 5,
          accountCode: '67',
        ),
      );
      cloned.enterprise.ledger.post(
        date: cloned.currentDate,
        debit: Account.a01,
        credit: Account.a67,
        amount: extraAmount,
        description: 'Дополнительная печь в кредит (сценарный анализ)',
        tags: ['capex', 'loan', 'scenario'],
      );
    }
  }

  final startDate = cloned.currentDate;
  final startCash = cloned.enterprise.totalCash;
  final initialLossCarryforward = cloned.enterprise.accumulatedLossCarryforward;
  final startBalance = generateBalanceSheet(
    cloned.enterprise.ledger,
    asOf: startDate,
  );
  final trajectory = <ForecastDayPoint>[];

  var totalRevenue = Money.zero;
  var totalRevenueNet = Money.zero;
  var maxCrisis = cloned.enterprise.crisisLevel;
  bool bankruptcyOccurred = false;
  SimDate? bankruptcyDate;

  final productVatBp = cloned.enterprise.settings.tax.effectiveVatEnabled
      ? cloned.enterprise.preset.productVatRateBp
      : 0;

  for (var i = 0; i < days; i++) {
    cloned.step(allowRandomBreakdowns: allowRandomBreakdowns);

    final date = cloned.currentDate;
    final stepDate = cloned.currentDate.addDays(-1);
    final cash = cloned.enterprise.totalCash;

    // Суточная выручка
    var dayRev = Money.zero;
    var dayRevNet = Money.zero;
    for (final p in cloned.enterprise.preset.products) {
      final sold = cloned.enterprise.dailySales[p.id] ?? 0;
      final price =
          cloned.enterprise.retailPrices[p.id] ?? p.retailPriceWithVat;
      final gross = price * sold;
      dayRev += gross;
      final vat = productVatBp > 0
          ? gross.vatFromGross(productVatBp)
          : Money.zero;
      dayRevNet += (gross - vat);
    }
    totalRevenue += dayRev;
    totalRevenueNet += dayRevNet;

    final dayPnl = generateIncomeStatement(
      cloned.enterprise.ledger,
      from: startDate,
      to: stepDate,
    );
    final profit = normalizePeriodTax
        ? dayPnl.profitBeforeTax -
              computePeriodIncomeTax(
                revenueNet: dayPnl.revenueNet,
                profitBeforeTax: dayPnl.profitBeforeTax,
                taxSettings: cloned.enterprise.settings.tax,
                lossCarryforward: initialLossCarryforward,
              )
        : dayPnl.netProfit;

    final crisis = cloned.enterprise.crisisLevel;
    if (crisis.index > maxCrisis.index) {
      maxCrisis = crisis;
    }
    if (crisis == CrisisLevel.bankruptcy && !bankruptcyOccurred) {
      bankruptcyOccurred = true;
      bankruptcyDate = date;
    }

    trajectory.add(
      ForecastDayPoint(
        date: date,
        dayIndex: cloned.dayIndex,
        cash: cash,
        revenue: dayRev,
        netProfit: profit,
        crisisLevel: crisis,
      ),
    );
  }

  final endCash = cloned.enterprise.totalCash;
  final lastStepDate = days > 0 ? cloned.currentDate.addDays(-1) : startDate;
  final pnl = days > 0
      ? generateIncomeStatement(
          cloned.enterprise.ledger,
          from: startDate,
          to: lastStepDate,
        )
      : null;
  final marginal = days > 0
      ? generateMarginalStatement(
          cloned.enterprise.ledger,
          from: startDate,
          to: lastStepDate,
        )
      : null;
  final netProfitForPeriod = pnl == null
      ? Money.zero
      : (normalizePeriodTax
            ? pnl.profitBeforeTax -
                  computePeriodIncomeTax(
                    revenueNet: pnl.revenueNet,
                    profitBeforeTax: pnl.profitBeforeTax,
                    taxSettings: cloned.enterprise.settings.tax,
                    lossCarryforward: initialLossCarryforward,
                  )
            : pnl.netProfit);

  double? operatingRosPct;
  double? productProfitabilityPct;
  double? roaAnnualizedPct;
  double? roeAnnualizedPct;
  double? capitalProductivityAnnual;
  double? wageProductivityTotal;

  if (days > 0 && pnl != null) {
    final endBalance = generateBalanceSheet(
      cloned.enterprise.ledger,
      asOf: lastStepDate,
    );
    final avgAssets = Money(
      (startBalance.totalAssets.kopecks + endBalance.totalAssets.kopecks) ~/ 2,
    );
    final avgEquity = Money(
      (startBalance.totalEquity.kopecks + endBalance.totalEquity.kopecks) ~/ 2,
    );
    final avgFaGross = Money(
      (startBalance.fixedAssetsGross.kopecks +
              endBalance.fixedAssetsGross.kopecks) ~/
          2,
    );
    final fullCost =
        pnl.costOfGoodsSold + pnl.administrativeExpenses + pnl.sellingExpenses;
    final annualFactor = 365.0 / days;
    final annualNetProfit = netProfitForPeriod.multiplyRate(annualFactor);
    final annualRevenue = pnl.revenueNet.multiplyRate(annualFactor);

    operatingRosPct = returnOnSales(
      operatingProfit: pnl.operatingProfit,
      revenue: pnl.revenueNet,
    ).valueOrNull;
    productProfitabilityPct = productProfitability(
      operatingProfit: pnl.operatingProfit,
      fullCost: fullCost,
    ).valueOrNull;
    roaAnnualizedPct = returnOnAssets(
      netProfit: annualNetProfit,
      averageAssets: avgAssets,
    ).valueOrNull;
    roeAnnualizedPct = returnOnEquity(
      netProfit: annualNetProfit,
      averageEquity: avgEquity,
    ).valueOrNull;
    capitalProductivityAnnual = capitalProductivity(
      outputOrRevenue: annualRevenue,
      averageFixedAssets: avgFaGross,
    ).valueOrNull;

    var payrollCostKopecks = 0;
    for (final p in cloned.enterprise.ledger.postings) {
      if (p.date.compareTo(startDate) < 0 ||
          p.date.compareTo(lastStepDate) > 0) {
        continue;
      }
      if (p.credit == Account.a70) {
        payrollCostKopecks += p.amount.kopecks;
      }
      if ((p.credit == Account.a69 && p.debit != Account.a70) ||
          p.credit == Account.a76Insurance) {
        payrollCostKopecks += p.amount.kopecks;
      }
    }
    var periodPayrollTotal = Money(payrollCostKopecks);
    if (periodPayrollTotal <= Money.zero) {
      final monthlyGross = cloned.enterprise.employees.fold<Money>(
        Money.zero,
        (sum, e) => sum + e.monthlySalary,
      );
      final contribBp =
          cloned.enterprise.settings.payroll.fsznEmployerPensionBp +
          cloned.enterprise.settings.payroll.fsznEmployerSocialBp +
          cloned.enterprise.settings.payroll.belgosstrakhBp;
      final monthlyTotal = monthlyGross + monthlyGross.percentBp(contribBp);
      periodPayrollTotal = monthlyTotal.multiplyRate(days / 30.0);
    }
    wageProductivityTotal = wageProductivity(
      revenue: pnl.revenueNet,
      payrollCosts: periodPayrollTotal,
    ).valueOrNull;
  }

  return ForecastReport(
    forecastDays: days,
    startDate: startDate,
    endDate: cloned.currentDate,
    dailyTrajectory: trajectory,
    startCash: startCash,
    endCash: endCash,
    totalRevenue: totalRevenue,
    totalRevenueNet: totalRevenueNet,
    contributionMargin: marginal?.contributionMargin,
    totalNetProfit: netProfitForPeriod,
    bankruptcyOccurred: bankruptcyOccurred,
    bankruptcyDate: bankruptcyDate,
    maxCrisisLevel: maxCrisis,
    operatingRosPct: operatingRosPct,
    productProfitabilityPct: productProfitabilityPct,
    roaAnnualizedPct: roaAnnualizedPct,
    roeAnnualizedPct: roeAnnualizedPct,
    capitalProductivityAnnual: capitalProductivityAnnual,
    wageProductivityTotal: wageProductivityTotal,
  );
}

/// Выполняет сравнительный прогноз сценария «без изменений» против «с решениями».
///
/// Исходный объект [simulation] остаётся неизменным.
DecisionComparison compareForecast({
  required Simulation simulation,
  int days = 30,
  required List<Decision> proposedDecisions,
  bool allowRandomBreakdowns = true,
  bool normalizePeriodTax = false,
}) {
  final baseline = runForecast(
    simulation: simulation,
    days: days,
    allowRandomBreakdowns: allowRandomBreakdowns,
    normalizePeriodTax: normalizePeriodTax,
  );
  final withDecisions = runForecast(
    simulation: simulation,
    days: days,
    proposedDecisions: proposedDecisions,
    allowRandomBreakdowns: allowRandomBreakdowns,
    normalizePeriodTax: normalizePeriodTax,
  );

  return DecisionComparison(
    baseline: baseline,
    withDecisions: withDecisions,
    deltaCash: withDecisions.endCash - baseline.endCash,
    deltaNetProfit: withDecisions.totalNetProfit - baseline.totalNetProfit,
    deltaRevenue: withDecisions.totalRevenue - baseline.totalRevenue,
  );
}
