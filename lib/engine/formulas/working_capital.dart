import 'dart:math' as math;

import '../money.dart';
import 'result.dart';

/// F126: Коэффициент оборачиваемости оборотных средств: Коб = РП / ОбСср.
FormulaResult<double> turnoverRatio({
  required Money salesRevenue,
  required Money averageWorkingCapital,
}) {
  if (averageWorkingCapital <= Money.zero) {
    return const FormulaResult.undefined(
      'Средняя стоимость оборотных средств должна быть строго больше 0',
    );
  }
  return FormulaResult.value(
    salesRevenue.kopecks / averageWorkingCapital.kopecks,
  );
}

/// F127: Коэффициент закрепления (загрузки) оборотных средств: Кз = ОбСср / РП = 1 / Коб.
FormulaResult<double> capitalFixingRatio({
  required Money averageWorkingCapital,
  required Money salesRevenue,
}) {
  if (salesRevenue <= Money.zero) {
    return const FormulaResult.undefined(
      'Выручка (объём реализации) должна быть строго больше 0',
    );
  }
  return FormulaResult.value(
    averageWorkingCapital.kopecks / salesRevenue.kopecks,
  );
}

/// F128: Длительность одного оборота в днях: Тоб = D / Коб = ОбСср * D / РП.
///
/// В учебных задачах: год = 360 дней, полугодие = 180 дней, квартал = 90 дней,
/// месяц = 30 дней. При календарной модели симулятора — фактические дни периода.
FormulaResult<double> turnoverDurationDays({
  required Money averageWorkingCapital,
  required Money salesRevenue,
  int daysInPeriod = 360,
}) {
  if (salesRevenue <= Money.zero) {
    return const FormulaResult.undefined(
      'Выручка (объём реализации) должна быть строго больше 0',
    );
  }
  if (daysInPeriod <= 0) {
    return const FormulaResult.undefined(
      'Число дней периода должно быть строго больше 0',
    );
  }
  return FormulaResult.value(
    (averageWorkingCapital.kopecks * daysInPeriod) / salesRevenue.kopecks,
  );
}

/// F129: Рентабельность оборотных средств: Rобс_% = П / ОбСср * 100.
FormulaResult<double> returnOnWorkingCapital({
  required Money profit,
  required Money averageWorkingCapital,
}) {
  if (averageWorkingCapital <= Money.zero) {
    return const FormulaResult.undefined(
      'Средняя стоимость оборотных средств должна быть строго больше 0',
    );
  }
  return FormulaResult.value(
    profit.kopecks / averageWorkingCapital.kopecks * 100.0,
  );
}

/// F130: Потребность в оборотных средствах через оборачиваемость:
/// ОбСср = РП / Коб = РП * Тоб / D.
FormulaResult<Money> workingCapitalFromTurnover({
  required Money salesRevenue,
  required double turnoverDurationDays,
  int daysInPeriod = 360,
}) {
  if (daysInPeriod <= 0) {
    return const FormulaResult.undefined(
      'Число дней периода должно быть строго больше 0',
    );
  }
  return FormulaResult.value(
    salesRevenue.multiplyRate(turnoverDurationDays / daysInPeriod),
  );
}

/// F131: Относительное высвобождение оборотных средств:
/// Эотн = (РП2 / D2) * (Тоб1 - Тоб2).
///
/// Положительное значение — высвобождение средств из оборота;
/// отрицательное — дополнительное вовлечение.
FormulaResult<Money> relativeCapitalRelease({
  required Money salesPeriod2,
  required int daysPeriod2,
  required double turnoverDaysPeriod1,
  required double turnoverDaysPeriod2,
}) {
  if (daysPeriod2 <= 0) {
    return const FormulaResult.undefined(
      'Число дней периода 2 должно быть строго больше 0',
    );
  }
  final oneDaySales = salesPeriod2.kopecks / daysPeriod2;
  final diffDays = turnoverDaysPeriod1 - turnoverDaysPeriod2;
  final kopecks = (oneDaySales * diffDays).round();
  return FormulaResult.value(Money(kopecks));
}

/// F132: Относительное высвобождение оборотных средств через остатки:
/// Эотн = ОбС1 * (РП2 / РП1) - ОбС2 (при сопоставимых периодах D1 = D2).
FormulaResult<Money> relativeCapitalReleaseFromBalances({
  required Money workingCapitalPeriod1,
  required Money salesPeriod1,
  required Money salesPeriod2,
  required Money workingCapitalPeriod2,
}) {
  if (salesPeriod1 <= Money.zero) {
    return const FormulaResult.undefined(
      'Выручка периода 1 должна быть строго больше 0',
    );
  }
  final requiredCapital = workingCapitalPeriod1.multiplyRate(
    salesPeriod2.kopecks / salesPeriod1.kopecks,
  );
  return FormulaResult.value(requiredCapital - workingCapitalPeriod2);
}

/// F133: Абсолютное изменение оборотных средств: ΔОбС = ОбС2 - ОбС1.
Money absoluteCapitalChange({
  required Money workingCapitalPeriod1,
  required Money workingCapitalPeriod2,
}) {
  return workingCapitalPeriod2 - workingCapitalPeriod1;
}

/// F134: Однодневный расход сырья в деньгах: Мсут = Qсут * Нр * Цена_материала.
Money dailyRawMaterialCost({
  required int dailyOutputUnits,
  required double consumptionNormPerUnit,
  required Money materialPrice,
}) {
  final totalUnits = dailyOutputUnits * consumptionNormPerUnit;
  return materialPrice.multiplyRate(totalUnits);
}

/// F135: Норма запаса в днях: Nобщ = Nтек + Nподг + Nстрах + Nтр.
double totalStockNormDays({
  required double currentStockDays,
  required double preparatoryStockDays,
  required double safetyStockDays,
  double transitStockDays = 0.0,
}) {
  return currentStockDays +
      preparatoryStockDays +
      safetyStockDays +
      transitStockDays;
}

/// F136: Транспортный запас по разности времени: Nтр = max(0, Tв_пути - Tдокументов).
double transitStockNormDays({
  required double daysInTransit,
  required double documentTurnaroundDays,
}) {
  final diff = daysInTransit - documentTurnaroundDays;
  return diff < 0.0 ? 0.0 : diff;
}

/// F137: Норматив производственных запасов: Нпз = Мсут * Nобщ_дн.
Money stockReserveNormative({
  required Money dailyMaterialCost,
  required double totalStockNormDays,
}) {
  return dailyMaterialCost.multiplyRate(totalStockNormDays);
}

/// F138: Норматив незавершённого производства:
/// Ннп = Затраты_в_день * Длительность_цикла_дней * Кнарастания_затрат.
Money workInProgressNormative({
  required Money dailyProductionCosts,
  required double cycleDurationDays,
  required double costGrowthCoeff,
}) {
  return dailyProductionCosts.multiplyRate(cycleDurationDays * costGrowthCoeff);
}

/// F139: Норматив готовой продукции на складе: Нгп = Однодневный_выпуск * Nхран_дней.
Money finishedGoodsNormative({
  required Money dailyOutputAtCost,
  required double storageDaysNorm,
}) {
  return dailyOutputAtCost.multiplyRate(storageDaysNorm);
}

/// F140: Общий норматив оборотных средств: Нобщ = Нпз + Ннп + Нгп + Нрбп.
Money totalWorkingCapitalNormative({
  required Money stockReserve,
  required Money workInProgress,
  required Money finishedGoods,
  Money prepaidExpenses = Money.zero,
}) {
  return stockReserve + workInProgress + finishedGoods + prepaidExpenses;
}

/// F141: Расчёт по проверенному примеру преподавателя:
/// Н = (250 * 2.4 * 25) * (20 + 10 + 1 + 4) = 15 000 * 35 = 525 000 руб.
Money teacherStockExample({
  int dailyOutput = 250,
  double consumptionNorm = 2.4,
  Money materialPrice = const Money(2500), // 25 руб. = 2500 коп.
  double currentDays = 20.0,
  double preparatoryDays = 10.0,
  double transitDays = 1.0,
  double safetyDays = 4.0,
}) {
  final dailyCost = dailyRawMaterialCost(
    dailyOutputUnits: dailyOutput,
    consumptionNormPerUnit: consumptionNorm,
    materialPrice: materialPrice,
  );
  final totalDays = totalStockNormDays(
    currentStockDays: currentDays,
    preparatoryStockDays: preparatoryDays,
    transitStockDays: transitDays,
    safetyStockDays: safetyDays,
  );
  return stockReserveNormative(
    dailyMaterialCost: dailyCost,
    totalStockNormDays: totalDays,
  );
}

/// ROP: точка заказа = (срок поставки + страховой запас) * дневной расход
FormulaResult<double> reorderPoint({
  required double dailyConsumption,
  required double leadTimeDays,
  double safetyStockDays = 0,
}) {
  if (dailyConsumption <= 0 || leadTimeDays < 0 || safetyStockDays < 0) {
    return const FormulaResult.undefined(
      'Дневной расход должен быть строго больше 0, а сроки не могут быть отрицательными',
    );
  }
  return FormulaResult.value(
    (leadTimeDays + safetyStockDays) * dailyConsumption,
  );
}

/// EOQ (формула Уилсона): оптимальный размер партии = sqrt(2 * D * S / H)
FormulaResult<double> economicOrderQuantity({
  required double periodDemand,
  required Money orderCost,
  required Money holdingCostPerUnit,
}) {
  if (periodDemand <= 0 ||
      orderCost <= Money.zero ||
      holdingCostPerUnit <= Money.zero) {
    return const FormulaResult.undefined(
      'Потребность, стоимость размещения заказа и затраты на хранение должны быть строго больше 0',
    );
  }
  final d = periodDemand;
  final s = orderCost.toByn();
  final h = holdingCostPerUnit.toByn();
  return FormulaResult.value(math.sqrt(2 * d * s / h));
}

/// CCC: продолжительность финансового цикла = DIO + DSO - DPO (в днях)
FormulaResult<double> cashConversionCycleDays({
  required double dioDays,
  required double dsoDays,
  required double dpoDays,
}) {
  if (dioDays < 0 || dsoDays < 0 || dpoDays < 0) {
    return const FormulaResult.undefined(
      'Периоды оборота запасов, дебиторской и кредиторской задолженности не могут быть отрицательными',
    );
  }
  return FormulaResult.value(dioDays + dsoDays - dpoDays);
}

/// Курс ЭО / методика РБ: Чистый оборотный капитал (собственные оборотные средства, СОС / NWC): ОА - КО.
Money netWorkingCapital({
  required Money currentAssets,
  required Money shortTermLiabilities,
}) {
  return currentAssets - shortTermLiabilities;
}

/// Курс ЭО / методика РБ: Оборачиваемость запасов в днях: DIO = Запасы_ср * D / Себестоимость.
FormulaResult<double> inventoryTurnoverDays({
  required Money averageInventory,
  required Money costOfGoodsSold,
  int daysInPeriod = 30,
}) {
  if (costOfGoodsSold <= Money.zero) {
    return const FormulaResult.undefined(
      'Себестоимость реализации должна быть строго больше 0',
    );
  }
  if (daysInPeriod <= 0) {
    return const FormulaResult.undefined(
      'Число дней периода должно быть строго больше 0',
    );
  }
  if (averageInventory < Money.zero) {
    return const FormulaResult.undefined(
      'Средняя стоимость запасов не может быть отрицательной',
    );
  }
  return FormulaResult.value(
    (averageInventory.kopecks * daysInPeriod) / costOfGoodsSold.kopecks,
  );
}

/// Курс ЭО / методика РБ: Оборачиваемость дебиторской задолженности в днях: DSO = ДЗ_ср * D / Выручка.
FormulaResult<double> receivablesTurnoverDays({
  required Money averageReceivables,
  required Money revenue,
  int daysInPeriod = 30,
}) {
  if (revenue <= Money.zero) {
    return const FormulaResult.undefined('Выручка должна быть строго больше 0');
  }
  if (daysInPeriod <= 0) {
    return const FormulaResult.undefined(
      'Число дней периода должно быть строго больше 0',
    );
  }
  if (averageReceivables < Money.zero) {
    return const FormulaResult.undefined(
      'Средняя дебиторская задолженность не может быть отрицательной',
    );
  }
  return FormulaResult.value(
    (averageReceivables.kopecks * daysInPeriod) / revenue.kopecks,
  );
}

/// Курс ЭО / методика РБ: Оборачиваемость кредиторской задолженности в днях: DPO = КЗ_ср * D / Себестоимость.
FormulaResult<double> payablesTurnoverDays({
  required Money averagePayables,
  required Money costOfGoodsSold,
  int daysInPeriod = 30,
}) {
  if (costOfGoodsSold <= Money.zero) {
    return const FormulaResult.undefined(
      'Себестоимость реализации должна быть строго больше 0',
    );
  }
  if (daysInPeriod <= 0) {
    return const FormulaResult.undefined(
      'Число дней периода должно быть строго больше 0',
    );
  }
  if (averagePayables < Money.zero) {
    return const FormulaResult.undefined(
      'Средняя кредиторская задолженность не может быть отрицательной',
    );
  }
  return FormulaResult.value(
    (averagePayables.kopecks * daysInPeriod) / costOfGoodsSold.kopecks,
  );
}

/// Курс ЭО / методика РБ: Длительность операционного цикла: DIO + DSO.
FormulaResult<double> operatingCycleDays({
  required double dioDays,
  required double dsoDays,
}) {
  if (dioDays < 0 || dsoDays < 0) {
    return const FormulaResult.undefined(
      'Периоды оборота запасов и дебиторской задолженности не могут быть отрицательными',
    );
  }
  return FormulaResult.value(dioDays + dsoDays);
}
