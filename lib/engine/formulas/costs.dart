import '../money.dart';
import 'result.dart';

/// Результат расчёта точки безубыточности в натуральном выражении (F155).
class BreakEvenUnits {
  /// Теоретический непрерывный порог: Q₀_теор = F / (P - v).
  final double theoretical;

  /// Практический целочисленный порог (штук): Q₀_цел = ceil(Q₀_теор).
  final int discrete;

  const BreakEvenUnits({required this.theoretical, required this.discrete});

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BreakEvenUnits &&
          runtimeType == other.runtimeType &&
          theoretical == other.theoretical &&
          discrete == other.discrete;

  @override
  int get hashCode => Object.hash(theoretical, discrete);

  @override
  String toString() =>
      'BreakEvenUnits(theoretical: $theoretical, discrete: $discrete)';
}

/// Результат расчёта порога безубыточности в денежном выражении / выручке (F159).
class BreakEvenRevenue {
  /// Теоретическая выручка безубыточности: В₀_теор = Q₀_теор * P = F / (1 - v/P).
  final Money theoretical;

  /// Практическая выручка безубыточности: В₀_цел = Q₀_цел * P.
  final Money discrete;

  const BreakEvenRevenue({required this.theoretical, required this.discrete});

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BreakEvenRevenue &&
          runtimeType == other.runtimeType &&
          theoretical == other.theoretical &&
          discrete == other.discrete;

  @override
  int get hashCode => Object.hash(theoretical, discrete);

  @override
  String toString() =>
      'BreakEvenRevenue(theoretical: $theoretical, discrete: $discrete)';
}

/// Запас финансовой прочности (F158).
class MarginOfSafety {
  /// Запас в целых изделиях: Qпрод - Q₀_цел.
  final int units;

  /// Теоретический запас в натуральном выражении: Qпрод - Q₀_теор.
  final double unitsTheoretical;

  /// Запас в процентах от продаж: (Qпрод - Q₀_теор) / Qпрод * 100.
  final double percentage;

  /// Запас в процентах от продаж по дискретному порогу: (Qпрод - Q₀_цел) / Qпрод * 100.
  final double percentageDiscrete;

  /// Запас в выручке по дискретному порогу: Вфакт - В₀_цел.
  final Money revenue;

  /// Запас в выручке по теоретическому порогу: Вфакт - В₀_теор.
  final Money revenueTheoretical;

  const MarginOfSafety({
    required this.units,
    required this.unitsTheoretical,
    required this.percentage,
    required this.percentageDiscrete,
    required this.revenue,
    required this.revenueTheoretical,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MarginOfSafety &&
          runtimeType == other.runtimeType &&
          units == other.units &&
          unitsTheoretical == other.unitsTheoretical &&
          percentage == other.percentage &&
          percentageDiscrete == other.percentageDiscrete &&
          revenue == other.revenue &&
          revenueTheoretical == other.revenueTheoretical;

  @override
  int get hashCode => Object.hash(
    units,
    unitsTheoretical,
    percentage,
    percentageDiscrete,
    revenue,
    revenueTheoretical,
  );

  @override
  String toString() =>
      'MarginOfSafety(units: $units, percentage: $percentage%, revenue: $revenue)';
}

/// F001: Выручка от одного продукта: В = Цед * Qпрод.
Money revenueSingle({required Money unitPrice, required int quantitySold}) {
  return unitPrice * quantitySold;
}

/// F002: Выручка по ассортименту: В = Σ(Ц_i * Qпрод_i).
Money revenueMulti(Iterable<({Money unitPrice, int quantitySold})> items) {
  var total = Money.zero;
  for (final item in items) {
    total += item.unitPrice * item.quantitySold;
  }
  return total;
}

/// F147: Себестоимость единицы: Сед = Собщ / Qвыпуск.
FormulaResult<Money> unitCost({
  required Money totalCost,
  required int quantityProduced,
}) {
  if (quantityProduced <= 0) {
    return const FormulaResult.undefined(
      'Объём выпуска должен быть строго больше 0',
    );
  }
  final kopecks =
      (totalCost.kopecks.isNegative
          ? (totalCost.kopecks * 2 - quantityProduced)
          : (totalCost.kopecks * 2 + quantityProduced)) ~/
      (quantityProduced * 2);
  return FormulaResult.value(Money(kopecks));
}

/// F148: Упрощённая себестоимость единицы: Сед = vед + Fпроизводственные / Qвыпуск.
FormulaResult<Money> unitCostSimplified({
  required Money unitVariableCost,
  required Money fixedProductionCosts,
  required int quantityProduced,
}) {
  if (quantityProduced <= 0) {
    return const FormulaResult.undefined(
      'Объём выпуска должен быть строго больше 0',
    );
  }
  final fixedPerUnit =
      (fixedProductionCosts.kopecks.isNegative
          ? (fixedProductionCosts.kopecks * 2 - quantityProduced)
          : (fixedProductionCosts.kopecks * 2 + quantityProduced)) ~/
      (quantityProduced * 2);
  return FormulaResult.value(unitVariableCost + Money(fixedPerUnit));
}

/// F149: Переменные затраты на выпуск: Зпер_производство = vед * Qвыпуск.
Money variableCostsOfProduction({
  required Money unitVariableCost,
  required int quantityProduced,
}) {
  return unitVariableCost * quantityProduced;
}

/// F150: Общие затраты CVP-модели: С(Q) = F + vед * Q.
Money totalCostsCvp({
  required Money fixedCosts,
  required Money unitVariableCost,
  required int quantity,
}) {
  return fixedCosts + unitVariableCost * quantity;
}

/// F151: Норматив распределения накладных: Нопр_% = ОПРобщ / База_распределения_общ * 100.
FormulaResult<double> overheadRate({
  required Money totalOverhead,
  required Money allocationBase,
}) {
  if (allocationBase <= Money.zero) {
    return const FormulaResult.undefined(
      'База распределения накладных должна быть строго больше 0',
    );
  }
  return FormulaResult.value(
    totalOverhead.kopecks / allocationBase.kopecks * 100.0,
  );
}

/// F152: Накладные по изделию: ОПР_i = База_i * Нопр_% / 100.
Money allocatedOverhead({
  required Money productBase,
  required double overheadRatePercent,
}) {
  return productBase.multiplyRate(overheadRatePercent / 100.0);
}

/// F153: Доля статьи себестоимости: d_i = С_i / Собщ.
FormulaResult<double> costComponentShare({
  required Money componentCost,
  required Money totalCost,
}) {
  if (totalCost <= Money.zero) {
    return const FormulaResult.undefined(
      'Общая себестоимость должна быть строго больше 0',
    );
  }
  return FormulaResult.value(componentCost.kopecks / totalCost.kopecks);
}

/// F153: Процент статьи себестоимости: У_i_% = 100 * d_i.
FormulaResult<double> costComponentPercentage({
  required Money componentCost,
  required Money totalCost,
}) {
  final shareResult = costComponentShare(
    componentCost: componentCost,
    totalCost: totalCost,
  );
  return shareResult.map((share) => share * 100.0);
}

/// F154: Затраты на 1 рубль произведённой продукции: З1руб = Собщ / ВП.
FormulaResult<double> costPerRubleOfOutput({
  required Money totalCost,
  required Money grossOutput,
}) {
  if (grossOutput <= Money.zero) {
    return const FormulaResult.undefined(
      'Стоимость произведённой продукции должна быть строго больше 0',
    );
  }
  return FormulaResult.value(totalCost.kopecks / grossOutput.kopecks);
}

/// F155: Точка безубыточности (натуральная): Q₀_теор = F / (P - v), Q₀_цел = ceil(Q₀_теор).
FormulaResult<BreakEvenUnits> breakEvenUnits({
  required Money fixedCosts,
  required Money unitPrice,
  required Money unitVariableCost,
}) {
  if (unitPrice <= unitVariableCost) {
    return FormulaResult.undefined(
      'Цена (${unitPrice.toByn()} Br) должна быть строго больше '
      'удельных переменных затрат (${unitVariableCost.toByn()} Br)',
    );
  }
  if (fixedCosts < Money.zero) {
    return const FormulaResult.undefined(
      'Постоянные затраты не могут быть отрицательными',
    );
  }
  final unitMargin = unitPrice - unitVariableCost;
  final theoretical = fixedCosts.kopecks / unitMargin.kopecks;
  final discrete = theoretical.ceil();
  return FormulaResult.value(
    BreakEvenUnits(theoretical: theoretical, discrete: discrete),
  );
}

/// F156: Маржинальный доход единицы: МДед = P - v.
Money unitContributionMargin({
  required Money unitPrice,
  required Money unitVariableCost,
}) {
  return unitPrice - unitVariableCost;
}

/// F156: Маржинальный доход общий: МД = В - v * Qпрод = В - Зпер.
Money contributionMargin({
  required Money revenue,
  required Money variableCosts,
}) {
  return revenue - variableCosts;
}

/// F157: Прибыль в CVP-модели: П(Q) = Q * (P - v) - F.
Money cvpProfit({
  required int quantity,
  required Money unitPrice,
  required Money unitVariableCost,
  required Money fixedCosts,
}) {
  return (unitPrice - unitVariableCost) * quantity - fixedCosts;
}

/// F158: Запас финансовой прочности: ЗФПшт = Qпрод - Q₀, ЗФП_% = (Qпрод - Q₀) / Qпрод * 100.
FormulaResult<MarginOfSafety> marginOfSafety({
  required int quantitySold,
  required BreakEvenUnits breakEvenUnits,
  required Money unitPrice,
}) {
  if (quantitySold <= 0) {
    return const FormulaResult.undefined(
      'Фактический объём продаж должен быть строго больше 0',
    );
  }
  final unitsDiscrete = quantitySold - breakEvenUnits.discrete;
  final unitsTheoretical = quantitySold - breakEvenUnits.theoretical;
  final percentage = unitsTheoretical / quantitySold * 100.0;
  final percentageDiscrete = unitsDiscrete / quantitySold * 100.0;
  final revenueDiscrete = unitPrice * unitsDiscrete;
  final revenueTheoretical = unitPrice.multiplyRate(unitsTheoretical);

  return FormulaResult.value(
    MarginOfSafety(
      units: unitsDiscrete,
      unitsTheoretical: unitsTheoretical,
      percentage: percentage,
      percentageDiscrete: percentageDiscrete,
      revenue: revenueDiscrete,
      revenueTheoretical: revenueTheoretical,
    ),
  );
}

/// F159: Выручка в точке безубыточности: В₀_теор = Q₀_теор * P, В₀_цел = Q₀_цел * P.
FormulaResult<BreakEvenRevenue> breakEvenRevenue({
  required Money fixedCosts,
  required Money unitPrice,
  required Money unitVariableCost,
}) {
  final unitsResult = breakEvenUnits(
    fixedCosts: fixedCosts,
    unitPrice: unitPrice,
    unitVariableCost: unitVariableCost,
  );
  return unitsResult.map((units) {
    final theoretical = unitPrice.multiplyRate(units.theoretical);
    final discrete = unitPrice * units.discrete;
    return BreakEvenRevenue(theoretical: theoretical, discrete: discrete);
  });
}

/// F160: Прибыль от продаж: Ппрод = Выручка - Себестоимость_продаж - Расходы_периода.
Money operatingProfit({
  required Money revenue,
  required Money cogs,
  required Money commercialAndAdministrativeExpenses,
}) {
  return revenue - cogs - commercialAndAdministrativeExpenses;
}

/// F161: Прибыль до налогообложения: Пдо_налога = Ппрод + Прочие_доходы - Прочие_расходы - Проценты.
Money profitBeforeTax({
  required Money operatingProfit,
  required Money otherIncome,
  required Money otherExpenses,
  required Money interestExpenses,
}) {
  return operatingProfit + otherIncome - otherExpenses - interestExpenses;
}

/// F162: Чистая прибыль: Пчист = Пдо_налога - Налог_на_прибыль.
Money netProfit({required Money profitBeforeTax, required Money profitTax}) {
  return profitBeforeTax - profitTax;
}

/// F163: Рентабельность продаж: Rпрод_% = Ппрод / Выручка * 100.
FormulaResult<double> returnOnSales({
  required Money operatingProfit,
  required Money revenue,
}) {
  if (revenue <= Money.zero) {
    return const FormulaResult.undefined('Выручка должна быть строго больше 0');
  }
  return FormulaResult.value(operatingProfit.kopecks / revenue.kopecks * 100.0);
}

/// F164: Рентабельность активов (ROA): ROA_% = Пчист / Средние_активы * 100.
FormulaResult<double> returnOnAssets({
  required Money netProfit,
  required Money averageAssets,
}) {
  if (averageAssets <= Money.zero) {
    return const FormulaResult.undefined(
      'Средняя величина активов должна быть строго больше 0',
    );
  }
  return FormulaResult.value(netProfit.kopecks / averageAssets.kopecks * 100.0);
}

/// F165: Рентабельность собственного капитала (ROE): ROE_% = Пчист / Средний_собственный_капитал * 100.
FormulaResult<double> returnOnEquity({
  required Money netProfit,
  required Money averageEquity,
}) {
  if (averageEquity <= Money.zero) {
    return const FormulaResult.undefined(
      'Собственный капитал должен быть строго больше 0',
    );
  }
  return FormulaResult.value(netProfit.kopecks / averageEquity.kopecks * 100.0);
}

/// F166: Рентабельность производственных фондов: Rпф_% = П / (Фср + ОбСср) * 100.
FormulaResult<double> returnOnProductionFunds({
  required Money profit,
  required Money averageFixedAssets,
  required Money averageWorkingCapital,
}) {
  final totalFunds = averageFixedAssets + averageWorkingCapital;
  if (totalFunds <= Money.zero) {
    return const FormulaResult.undefined(
      'Производственные фонды (ОС + ОбС) должны быть строго больше 0',
    );
  }
  return FormulaResult.value(profit.kopecks / totalFunds.kopecks * 100.0);
}

/// F167: Универсальный показатель эффективности: Э = Экономический_результат / Затраты_или_ресурсы.
FormulaResult<double> efficiencyRatio({
  required Money economicResult,
  required Money resourcesOrCosts,
}) {
  if (resourcesOrCosts <= Money.zero) {
    return const FormulaResult.undefined(
      'Затраты или ресурсы должны быть строго больше 0',
    );
  }
  return FormulaResult.value(economicResult.kopecks / resourcesOrCosts.kopecks);
}

/// ECONOMIC_MODEL §12: Коэффициент маржинального дохода: Kмд = МД / В.
FormulaResult<double> contributionMarginRatio({
  required Money contributionMargin,
  required Money revenue,
}) {
  if (revenue <= Money.zero) {
    return const FormulaResult.undefined('Выручка должна быть строго больше 0');
  }
  return FormulaResult.value(contributionMargin.kopecks / revenue.kopecks);
}

/// ECONOMIC_MODEL §12: Безубыточность по выручке через коэффициент маржинального дохода: В₀ = F / Kмд.
FormulaResult<Money> breakEvenRevenueFromRatio({
  required Money fixedCosts,
  required double contributionMarginRatio,
}) {
  if (contributionMarginRatio <= 0.0) {
    return const FormulaResult.undefined(
      'Коэффициент маржинального дохода должен быть строго больше 0',
    );
  }
  if (fixedCosts < Money.zero) {
    return const FormulaResult.undefined(
      'Постоянные затраты не могут быть отрицательными',
    );
  }
  final kopecks = (fixedCosts.kopecks / contributionMarginRatio).round();
  return FormulaResult.value(Money(kopecks));
}

/// ECONOMIC_MODEL §12: Операционный рычаг: DOL = МД / Преал.
FormulaResult<double> operatingLeverage({
  required Money contributionMargin,
  required Money operatingProfit,
}) {
  if (operatingProfit <= Money.zero) {
    return const FormulaResult.undefined(
      'Операционный рычаг определяется только при положительной прибыли от реализации',
    );
  }
  return FormulaResult.value(
    contributionMargin.kopecks / operatingProfit.kopecks,
  );
}

/// ECONOMIC_MODEL §12: Рентабельность продукции (по полной себестоимости): Rпрод = Преал / Сполн * 100%.
FormulaResult<double> productProfitability({
  required Money operatingProfit,
  required Money fullCost,
}) {
  if (fullCost <= Money.zero) {
    return const FormulaResult.undefined(
      'Полная себестоимость должна быть строго больше 0',
    );
  }
  return FormulaResult.value(
    operatingProfit.kopecks / fullCost.kopecks * 100.0,
  );
}

/// Снижение себестоимости за счёт норм и цен сырья, % = (1 - I_нр * I_ц) * d_м * 100
FormulaResult<double> costReductionFromMaterialsPercent({
  required double normIndex,
  required double priceIndex,
  required double materialCostShare,
}) {
  if (normIndex <= 0 ||
      priceIndex <= 0 ||
      materialCostShare < 0 ||
      materialCostShare > 1) {
    return const FormulaResult.undefined(
      'Индексы норм и цен должны быть строго больше 0, а доля затрат — в диапазоне [0..1]',
    );
  }
  return FormulaResult.value(
    (1.0 - normIndex * priceIndex) * materialCostShare * 100.0,
  );
}

/// Снижение себестоимости за счёт производительности и зарплаты, % = (1 - I_зп / I_пт) * d_зп * 100
FormulaResult<double> costReductionFromLaborPercent({
  required double wageIndex,
  required double productivityIndex,
  required double laborCostShare,
}) {
  if (productivityIndex <= 0 ||
      wageIndex <= 0 ||
      laborCostShare < 0 ||
      laborCostShare > 1) {
    return const FormulaResult.undefined(
      'Индексы зарплаты и производительности должны быть строго больше 0, а доля затрат — в диапазоне [0..1]',
    );
  }
  return FormulaResult.value(
    (1.0 - wageIndex / productivityIndex) * laborCostShare * 100.0,
  );
}

/// Снижение себестоимости за счёт роста объёма (эффект масштаба), % = (1 - I_пост / I_Q) * d_пост * 100
FormulaResult<double> costReductionFromVolumePercent({
  required double fixedCostIndex,
  required double volumeIndex,
  required double fixedCostShare,
}) {
  if (volumeIndex <= 0 ||
      fixedCostIndex <= 0 ||
      fixedCostShare < 0 ||
      fixedCostShare > 1) {
    return const FormulaResult.undefined(
      'Индексы постоянных расходов и объёма должны быть строго больше 0, а доля затрат — в диапазоне [0..1]',
    );
  }
  return FormulaResult.value(
    (1.0 - fixedCostIndex / volumeIndex) * fixedCostShare * 100.0,
  );
}

/// Результат факторного разложения рентабельности собственного капитала по модели Дюпона (F165 / Курс ЭО).
class DupontBreakdown {
  /// Чистая рентабельность продаж: Net ROS = Пч / В * 100%.
  final double netRosPercent;

  /// Оборачиваемость активов (ресурсоотдача): В / Аср.
  final double assetTurnover;

  /// Мультипликатор собственного капитала (финансовый рычаг): Аср / СКср.
  final double equityMultiplier;

  /// Итоговая рентабельность собственного капитала: ROE = Net ROS * (В/Аср) * (Аср/СКср), %.
  final double roePercent;

  const DupontBreakdown({
    required this.netRosPercent,
    required this.assetTurnover,
    required this.equityMultiplier,
    required this.roePercent,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DupontBreakdown &&
          runtimeType == other.runtimeType &&
          netRosPercent == other.netRosPercent &&
          assetTurnover == other.assetTurnover &&
          equityMultiplier == other.equityMultiplier &&
          roePercent == other.roePercent;

  @override
  int get hashCode =>
      Object.hash(netRosPercent, assetTurnover, equityMultiplier, roePercent);

  @override
  String toString() =>
      'DupontBreakdown(netRos: $netRosPercent%, turnover: $assetTurnover, '
      'multiplier: $equityMultiplier, roe: $roePercent%)';
}

/// Курс ЭО / методика РБ: Валовая рентабельность продаж (GPM): Пвал / В * 100%.
FormulaResult<double> grossMarginPercent({
  required Money grossProfit,
  required Money revenue,
}) {
  if (revenue <= Money.zero) {
    return const FormulaResult.undefined('Выручка должна быть строго больше 0');
  }
  return FormulaResult.value(grossProfit.kopecks / revenue.kopecks * 100.0);
}

/// Курс ЭО / методика РБ: Чистая рентабельность продаж (Net ROS): Пч / В * 100%.
FormulaResult<double> netReturnOnSales({
  required Money netProfit,
  required Money revenue,
}) {
  if (revenue <= Money.zero) {
    return const FormulaResult.undefined('Выручка должна быть строго больше 0');
  }
  return FormulaResult.value(netProfit.kopecks / revenue.kopecks * 100.0);
}

/// Курс ЭО / методика РБ: Рентабельность инвестированного капитала (ROIC):
/// ROIC = EBIT * (1 - t) / InvestedCapital * 100%.
FormulaResult<double> returnOnInvestedCapital({
  required Money operatingProfit,
  required double incomeTaxRate,
  required Money investedCapital,
}) {
  if (investedCapital <= Money.zero) {
    return const FormulaResult.undefined(
      'Инвестированный капитал должен быть строго больше 0',
    );
  }
  if (incomeTaxRate < 0.0 || incomeTaxRate > 1.0) {
    return const FormulaResult.undefined(
      'Ставка налога на прибыль должна быть в диапазоне [0..1]',
    );
  }
  final nopatKopecks = operatingProfit.kopecks * (1.0 - incomeTaxRate);
  return FormulaResult.value(nopatKopecks / investedCapital.kopecks * 100.0);
}

/// Курс ЭО / методика РБ: Ресурсоотдача (оборачиваемость активов): В / Аср.
FormulaResult<double> assetTurnover({
  required Money revenue,
  required Money averageAssets,
}) {
  if (averageAssets <= Money.zero) {
    return const FormulaResult.undefined(
      'Средняя величина активов должна быть строго больше 0',
    );
  }
  return FormulaResult.value(revenue.kopecks / averageAssets.kopecks);
}

/// Курс ЭО / методика РБ: Затратоотдача: В / Сполн.
FormulaResult<double> costProductivity({
  required Money revenue,
  required Money totalCost,
}) {
  if (totalCost <= Money.zero) {
    return const FormulaResult.undefined(
      'Полная себестоимость должна быть строго больше 0',
    );
  }
  return FormulaResult.value(revenue.kopecks / totalCost.kopecks);
}

/// Курс ЭО / методика РБ: Рентабельность единицы изделия: (Pбез_НДС - Сед) / Сед * 100%.
FormulaResult<double> productUnitProfitability({
  required Money unitPriceNet,
  required Money unitCost,
}) {
  if (unitCost <= Money.zero) {
    return const FormulaResult.undefined(
      'Себестоимость единицы изделия должна быть строго больше 0',
    );
  }
  return FormulaResult.value(
    (unitPriceNet.kopecks - unitCost.kopecks) / unitCost.kopecks * 100.0,
  );
}

/// F165 / Курс ЭО: 3-факторная модель Дюпона (DuPont):
/// ROE = Net ROS × (В / Аср) × (Аср / СКср).
FormulaResult<DupontBreakdown> dupontRoe({
  required Money netProfit,
  required Money revenue,
  required Money averageAssets,
  required Money averageEquity,
}) {
  if (revenue <= Money.zero) {
    return const FormulaResult.undefined('Выручка должна быть строго больше 0');
  }
  if (averageAssets <= Money.zero) {
    return const FormulaResult.undefined(
      'Средняя величина активов должна быть строго больше 0',
    );
  }
  if (averageEquity <= Money.zero) {
    return const FormulaResult.undefined(
      'Средний собственный капитал должен быть строго больше 0',
    );
  }
  final netRosPercent = netProfit.kopecks / revenue.kopecks * 100.0;
  final turnover = revenue.kopecks / averageAssets.kopecks;
  final equityMultiplier = averageAssets.kopecks / averageEquity.kopecks;
  final roePercent = netRosPercent * turnover * equityMultiplier;
  return FormulaResult.value(
    DupontBreakdown(
      netRosPercent: netRosPercent,
      assetTurnover: turnover,
      equityMultiplier: equityMultiplier,
      roePercent: roePercent,
    ),
  );
}
