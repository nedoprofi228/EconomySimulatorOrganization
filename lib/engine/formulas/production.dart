import 'dart:math' as math;
import '../money.dart';
import 'result.dart';

/// Экономические формулы производственной программы, мощностей и ограничений выпуска.
/// Каталог формул: F008–F028, F192.

/// F008: Календарный фонд времени оборудования (Фкал = Календарные дни * 24 ч).
int calendarTimeFundHours(int calendarDays) {
  if (calendarDays < 0) return 0;
  return calendarDays * 24;
}

/// F009: Режимный фонд времени (Фреж = Рабочие дни * Часов за смену * Число смен - Сокращения).
int regimeTimeFundHours({
  required int workingDays,
  required double hoursPerShift,
  required int shiftsCount,
  int preHolidayReductionHours = 0,
}) {
  if (workingDays <= 0 || hoursPerShift <= 0 || shiftsCount <= 0) return 0;
  final total =
      (workingDays * hoursPerShift * shiftsCount).round() -
      preHolidayReductionHours;
  return total > 0 ? total : 0;
}

/// F010: Эффективный фонд времени оборудования (Фэфф = Фреж - Время плановых ремонтов).
int effectiveTimeFundHours({
  required int regimeFundHours,
  required int plannedMaintenanceHours,
}) {
  final eff = regimeFundHours - plannedMaintenanceHours;
  return eff > 0 ? eff : 0;
}

/// F011: Мощность одного станка (М1 = Пчас * Фгод).
double singleMachineCapacity({
  required double hourlyProductivity,
  required double annualFundHours,
}) {
  if (hourlyProductivity < 0 || annualFundHours < 0) return 0.0;
  return hourlyProductivity * annualFundHours;
}

/// F012: Входная мощность однотипных станков (Мвх = Nнач * М1).
double initialTotalCapacity({
  required int initialMachineCount,
  required double singleCapacity,
}) {
  if (initialMachineCount <= 0 || singleCapacity <= 0) return 0.0;
  return initialMachineCount * singleCapacity;
}

/// F013: Количество станков на конец периода (Nкон = Nнач + Nвв - Nвыб).
int endingMachineCount({
  required int initialCount,
  required int addedCount,
  required int retiredCount,
}) {
  final count = initialCount + addedCount - retiredCount;
  return count > 0 ? count : 0;
}

/// F014: Выходная мощность однотипных станков (Мвых = Nкон * М1).
double endingTotalCapacity({
  required int endingMachineCount,
  required double singleCapacity,
}) {
  if (endingMachineCount <= 0 || singleCapacity <= 0) return 0.0;
  return endingMachineCount * singleCapacity;
}

/// F015: Выходная мощность с вводом/выбытием (Мвых = Мвх + Мввед - Мвыб).
double endingCapacityWithFlows({
  required double initialCapacity,
  required double addedCapacity,
  required double retiredCapacity,
}) {
  final cap = initialCapacity + addedCapacity - retiredCapacity;
  return cap > 0 ? cap : 0.0;
}

/// F016: Среднегодовое количество станков (Nср).
double averageAnnualMachineCount({
  required int initialCount,
  required List<({int count, int monthsOperated})> additions,
  required List<({int count, int monthsNotOperated})> retirements,
}) {
  var avg = initialCount.toDouble();
  for (final add in additions) {
    avg += add.count * (add.monthsOperated / 12.0);
  }
  for (final ret in retirements) {
    avg -= ret.count * (ret.monthsNotOperated / 12.0);
  }
  return avg > 0 ? avg : 0.0;
}

/// F017: Среднегодовая производственная мощность (Мср).
double averageAnnualCapacity({
  required double initialCapacity,
  required List<({double capacity, int monthsOperated})> additions,
  required List<({double capacity, int monthsNotOperated})> retirements,
}) {
  var avg = initialCapacity;
  for (final add in additions) {
    avg += add.capacity * (add.monthsOperated / 12.0);
  }
  for (final ret in retirements) {
    avg -= ret.capacity * (ret.monthsNotOperated / 12.0);
  }
  return avg > 0 ? avg : 0.0;
}

/// F018: Коэффициент использования мощности (Кисп = Qфакт / Мср).
FormulaResult<double> capacityUtilizationRate({
  required double actualOutput,
  required double averageCapacity,
}) {
  if (averageCapacity <= 0) {
    return const FormulaResult.undefined('Среднегодовая мощность <= 0');
  }
  if (actualOutput < 0) {
    return const FormulaResult.undefined('Фактический выпуск < 0');
  }
  return FormulaResult.value(actualOutput / averageCapacity);
}

/// F021: Недостаток мощности/выпуска (Qдефицит = max(0, Qзаказ - Qвозможн)).
int capacityDeficit({
  required int orderQuantity,
  required int feasibleCapacity,
}) {
  final diff = orderQuantity - feasibleCapacity;
  return diff > 0 ? diff : 0;
}

/// F022: Требуемое число дополнительных станков (Nдоп).
int requiredAdditionalMachines({
  required int deficitQuantity,
  required double newMachineCapacity,
  required double utilizationCoeff,
  int operatingMonths = 12,
}) {
  if (deficitQuantity <= 0) return 0;
  final denom =
      newMachineCapacity * utilizationCoeff * (operatingMonths / 12.0);
  if (denom <= 0) return 0;
  return (deficitQuantity / denom).ceil();
}

/// F192: Ограничение фактического производства за день.
///
/// Qвыпуск_день = max(0, min(Qплан_день, Мощность_день, min_j floor(Остаток_сырья_j / Норма_j), Лимит_труда_день)).
int calculateDailyProductionLimit({
  required int plan,
  required int capacityLimit,
  required int laborLimit,
  required Map<String, double> availableStock,
  required Map<String, double> consumptionNorms,
}) {
  if (plan <= 0 || capacityLimit <= 0 || laborLimit <= 0) {
    return 0;
  }

  var minFromStock = plan;
  for (final entry in consumptionNorms.entries) {
    final norm = entry.value;
    if (norm <= 0) continue;
    final stock = availableStock[entry.key] ?? 0.0;
    if (stock <= 0) {
      return 0;
    }
    final maxUnits = (stock / norm).floor();
    if (maxUnits < minFromStock) {
      minFromStock = maxUnits;
    }
  }

  final bottleneck = math.min(
    plan,
    math.min(capacityLimit, math.min(laborLimit, minFromStock)),
  );

  return bottleneck > 0 ? bottleneck : 0;
}

/// Вклад (маржинальный доход) на единицу узкого ресурса = (P_без_НДС - v) / норма_ресурса
FormulaResult<Money> marginPerBottleneckUnit({
  required Money unitPriceNet,
  required Money unitVariableCost,
  required double resourcePerUnit,
}) {
  if (resourcePerUnit <= 0) {
    return const FormulaResult.undefined(
      'Норма расхода узкого ресурса на единицу должна быть строго больше 0',
    );
  }
  final marginByn = (unitPriceNet - unitVariableCost).toByn();
  return FormulaResult.value(Money.fromByn(marginByn / resourcePerUnit));
}

/// Коэффициент использования материала = чистый расход / норма
FormulaResult<double> materialUtilizationRatio({
  required double netWeight,
  required double normWeight,
}) {
  if (normWeight <= 0 || netWeight < 0) {
    return const FormulaResult.undefined(
      'Норма расхода должна быть строго больше 0, а чистый вес не может быть отрицательным',
    );
  }
  return FormulaResult.value(netWeight / normWeight);
}

/// Доля отходов = 1 - K_им
FormulaResult<double> wasteShare({
  required double netWeight,
  required double normWeight,
}) {
  return materialUtilizationRatio(
    netWeight: netWeight,
    normWeight: normWeight,
  ).map((kim) => 1.0 - kim);
}

/// Материалоотдача = Выручка / Материальные затраты
FormulaResult<double> materialProductivity({
  required Money revenue,
  required Money materialCosts,
}) {
  if (materialCosts <= Money.zero) {
    return const FormulaResult.undefined(
      'Материальные затраты должны быть строго больше 0',
    );
  }
  return FormulaResult.value(revenue.kopecks / materialCosts.kopecks);
}

/// Материалоёмкость = Материальные затраты / Выручка
FormulaResult<double> materialIntensity({
  required Money materialCosts,
  required Money revenue,
}) {
  if (revenue <= Money.zero) {
    return const FormulaResult.undefined('Выручка должна быть строго больше 0');
  }
  return FormulaResult.value(materialCosts.kopecks / revenue.kopecks);
}

/// F024: Коэффициент экстенсивного использования оборудования: K_э = T_ф / T_реж.
FormulaResult<double> extensiveEquipmentUtilization({
  required double actualOperatingHours,
  required double regimeFundHours,
}) {
  if (regimeFundHours <= 0) {
    return const FormulaResult.undefined(
      'Режимный фонд времени должен быть строго больше 0',
    );
  }
  if (actualOperatingHours < 0) {
    return const FormulaResult.undefined(
      'Фактическое время работы не может быть отрицательным',
    );
  }
  return FormulaResult.value(actualOperatingHours / regimeFundHours);
}

/// F024b: Коэффициент интенсивного использования оборудования: K_и = П_ф / П_пл.
FormulaResult<double> intensiveEquipmentUtilization({
  required double actualProductivity,
  required double plannedProductivity,
}) {
  if (plannedProductivity <= 0) {
    return const FormulaResult.undefined(
      'Плановая производительность должна быть строго больше 0',
    );
  }
  if (actualProductivity < 0) {
    return const FormulaResult.undefined(
      'Фактическая производительность не может быть отрицательной',
    );
  }
  return FormulaResult.value(actualProductivity / plannedProductivity);
}

/// F025: Коэффициент интегрального использования оборудования: K_инт = K_э * K_и.
FormulaResult<double> integralEquipmentUtilization({
  required double extensiveCoeff,
  required double intensiveCoeff,
}) {
  if (extensiveCoeff < 0 || intensiveCoeff < 0) {
    return const FormulaResult.undefined(
      'Коэффициенты использования не могут быть отрицательными',
    );
  }
  return FormulaResult.value(extensiveCoeff * intensiveCoeff);
}

/// Прибыльность (рентабельность) материальных затрат, % = Прибыль / МЗ * 100
FormulaResult<double> returnOnMaterialCosts({
  required Money profit,
  required Money materialCosts,
}) {
  if (materialCosts <= Money.zero) {
    return const FormulaResult.undefined(
      'Материальные затраты должны быть строго больше 0',
    );
  }
  return FormulaResult.value(profit.kopecks / materialCosts.kopecks * 100.0);
}
