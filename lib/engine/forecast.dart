import 'accounting/accounts.dart';
import 'calendar.dart';
import 'decisions/decision.dart';
import 'model/obligation.dart';
import 'money.dart';
import 'presets/bakery_preset.dart';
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

  /// Итоговая прибыль за прогнозный период.
  final Money totalNetProfit;

  /// Наступило ли банкротство в течение прогнозного периода.
  final bool bankruptcyOccurred;

  /// Дата банкротства (если наступило).
  final SimDate? bankruptcyDate;

  /// Максимальный достигнутый уровень кризиса за период.
  final CrisisLevel maxCrisisLevel;

  const ForecastReport({
    required this.forecastDays,
    required this.startDate,
    required this.endDate,
    required this.dailyTrajectory,
    required this.startCash,
    required this.endCash,
    required this.totalRevenue,
    Money? totalRevenueNet,
    required this.totalNetProfit,
    required this.bankruptcyOccurred,
    this.bankruptcyDate,
    required this.maxCrisisLevel,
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
    'totalNetProfit': totalNetProfit.kopecks,
    'bankruptcyOccurred': bankruptcyOccurred,
    if (bankruptcyDate != null) 'bankruptcyDate': bankruptcyDate!.toJson(),
    'maxCrisisLevel': maxCrisisLevel.name,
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
    totalNetProfit: Money(json['totalNetProfit'] as int),
    bankruptcyOccurred: json['bankruptcyOccurred'] as bool? ?? false,
    bankruptcyDate: json['bankruptcyDate'] != null
        ? SimDate.fromJson(json['bankruptcyDate'])
        : null,
    maxCrisisLevel: json['maxCrisisLevel'] != null
        ? CrisisLevel.values.firstWhere((c) => c.name == json['maxCrisisLevel'])
        : CrisisLevel.none,
  );
}

/// Параметры чувствительности и внешних условий для сценарного анализа (T45, макет 10).
class ScenarioModifiers {
  /// Процент изменения спроса (например: +0.15 для +15%, -0.15 для -15%).
  final double demandChange;

  /// Процент изменения закупочных цен на сырьё (например: +0.10 для +10%, -0.05 для -5%).
  final double rawMaterialPriceChange;

  /// Процент изменения розничных отпускных цен (например: +0.05 для +5%).
  final double retailPriceChange;

  /// Процент изменения постоянных расходов (например: +0.10 для +10%).
  final double fixedCostsChange;

  const ScenarioModifiers({
    this.demandChange = 0.0,
    this.rawMaterialPriceChange = 0.0,
    this.retailPriceChange = 0.0,
    this.fixedCostsChange = 0.0,
  });

  bool get isDefault =>
      demandChange == 0.0 &&
      rawMaterialPriceChange == 0.0 &&
      retailPriceChange == 0.0 &&
      fixedCostsChange == 0.0;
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

/// Выполняет изолированный расчёт прогноза на [days] дней вперёд.
///
/// **Важное свойство детерминизма:** исходный объект [simulation] остаётся полностью
/// неизменным (гарантируется сохранением `stateHash`).
ForecastReport runForecast({
  required Simulation simulation,
  int days = 30,
  List<Decision> proposedDecisions = const [],
  ScenarioModifiers? modifiers,
}) {
  // Полное изолированное клонирование состояния симуляции через сериализацию
  final cloned = Simulation.fromJson(simulation.toJson());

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
  }

  final startDate = cloned.currentDate;
  final startCash = cloned.enterprise.totalCash;
  final startProfit = _getProfit(cloned);
  final trajectory = <ForecastDayPoint>[];

  var totalRevenue = Money.zero;
  var totalRevenueNet = Money.zero;
  var maxCrisis = cloned.enterprise.crisisLevel;
  bool bankruptcyOccurred = false;
  SimDate? bankruptcyDate;

  const bakeryVatBp = 1000;

  for (var i = 0; i < days; i++) {
    cloned.step();

    final date = cloned.currentDate;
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
      final vat = gross.vatFromGross(bakeryVatBp);
      dayRevNet += (gross - vat);
    }
    totalRevenue += dayRev;
    totalRevenueNet += dayRevNet;

    final profit = _getProfit(cloned);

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
  final endProfit = _getProfit(cloned);
  final netProfitForPeriod = endProfit - startProfit;

  return ForecastReport(
    forecastDays: days,
    startDate: startDate,
    endDate: cloned.currentDate,
    dailyTrajectory: trajectory,
    startCash: startCash,
    endCash: endCash,
    totalRevenue: totalRevenue,
    totalRevenueNet: totalRevenueNet,
    totalNetProfit: netProfitForPeriod,
    bankruptcyOccurred: bankruptcyOccurred,
    bankruptcyDate: bankruptcyDate,
    maxCrisisLevel: maxCrisis,
  );
}

/// Выполняет сравнительный прогноз сценария «без изменений» против «с решениями».
///
/// Исходный объект [simulation] остаётся неизменным.
DecisionComparison compareForecast({
  required Simulation simulation,
  int days = 30,
  required List<Decision> proposedDecisions,
}) {
  final baseline = runForecast(simulation: simulation, days: days);
  final withDecisions = runForecast(
    simulation: simulation,
    days: days,
    proposedDecisions: proposedDecisions,
  );

  return DecisionComparison(
    baseline: baseline,
    withDecisions: withDecisions,
    deltaCash: withDecisions.endCash - baseline.endCash,
    deltaNetProfit: withDecisions.totalNetProfit - baseline.totalNetProfit,
    deltaRevenue: withDecisions.totalRevenue - baseline.totalRevenue,
  );
}

Money _getProfit(Simulation sim) {
  final bal99 = sim.enterprise.ledger.getBalance(Account.a99);
  final profit99 = bal99.credit - bal99.debit;

  // Обороты счетов 90, 91 и текущих операционных затрат незакрытого периода
  final revNet =
      sim.enterprise.ledger.getCreditTurnover(Account.a90Revenue) -
      sim.enterprise.ledger.getDebitTurnover(Account.a90Vat);
  final cogs =
      sim.enterprise.ledger.getDebitTurnover(Account.a90Cost) +
      sim.enterprise.ledger.getDebitTurnover(Account.a90Spoilage);
  final opex =
      sim.enterprise.ledger.getDebitTurnover(Account.a26) +
      sim.enterprise.ledger.getDebitTurnover(Account.a44);
  final interest = sim.enterprise.ledger.getDebitTurnover(Account.a91Interest);

  final unclosedOperatingProfit = revNet - cogs - opex - interest;
  return profit99 + unclosedOperatingProfit;
}
