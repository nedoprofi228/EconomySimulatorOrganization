import '../money.dart';
import 'result.dart';

/// Элемент графика амортизации за период.
class DepreciationScheduleItem {
  /// Номер периода (начиная с 1).
  final int periodIndex;

  /// Сумма амортизации, начисленная за период.
  final Money depreciation;

  /// Накопленная амортизация на конец периода.
  final Money accumulatedDepreciation;

  /// Остаточная стоимость на конец периода.
  final Money residualValue;

  const DepreciationScheduleItem({
    required this.periodIndex,
    required this.depreciation,
    required this.accumulatedDepreciation,
    required this.residualValue,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DepreciationScheduleItem &&
          runtimeType == other.runtimeType &&
          periodIndex == other.periodIndex &&
          depreciation == other.depreciation &&
          accumulatedDepreciation == other.accumulatedDepreciation &&
          residualValue == other.residualValue;

  @override
  int get hashCode => Object.hash(
    periodIndex,
    depreciation,
    accumulatedDepreciation,
    residualValue,
  );

  @override
  String toString() =>
      'DepreciationScheduleItem(period: $periodIndex, dep: $depreciation, '
      'accum: $accumulatedDepreciation, residual: $residualValue)';
}

/// F055: Первоначальная стоимость основных средств: Фперв = Цена + Доставка + Монтаж + Прочее.
Money initialCost({
  required Money purchasePrice,
  required Money deliveryCost,
  required Money installationCost,
  Money otherCosts = Money.zero,
}) {
  return purchasePrice + deliveryCost + installationCost + otherCosts;
}

/// F056: Остаточная стоимость: Фост = Фперв - Накопленный_износ.
Money residualValue({
  required Money initialCost,
  required Money accumulatedDepreciation,
}) {
  final res = initialCost - accumulatedDepreciation;
  return res < Money.zero ? Money.zero : res;
}

/// F057: Основные средства на конец периода: Фк = Фн + Фвв - Фвыб.
Money closingFixedAssets({
  required Money openingAssets,
  required Money introducedAssets,
  required Money disposedAssets,
}) {
  return openingAssets + introducedAssets - disposedAssets;
}

/// F058: Среднегодовая стоимость основных средств:
/// Фср = Фн + Σ(Фвв * m_работы / 12) - Σ(Фвыб * (12 - m_выбытия) / 12).
FormulaResult<Money> averageAnnualFixedAssets({
  required Money openingAssets,
  required List<({Money amount, int monthsInOperation})> introduced,
  required List<({Money amount, int monthsOutOfOperation})> disposed,
}) {
  var introducedWeighted = Money.zero;
  for (final item in introduced) {
    if (item.monthsInOperation < 0 || item.monthsInOperation > 12) {
      return const FormulaResult.undefined(
        'Месяцы работы введённых ОС должны быть в диапазоне от 0 до 12',
      );
    }
    introducedWeighted += item.amount.multiplyRate(
      item.monthsInOperation / 12.0,
    );
  }

  var disposedWeighted = Money.zero;
  for (final item in disposed) {
    if (item.monthsOutOfOperation < 0 || item.monthsOutOfOperation > 12) {
      return const FormulaResult.undefined(
        'Месяцы неработы выбывших ОС должны быть в диапазоне от 0 до 12',
      );
    }
    disposedWeighted += item.amount.multiplyRate(
      item.monthsOutOfOperation / 12.0,
    );
  }

  return FormulaResult.value(
    openingAssets + introducedWeighted - disposedWeighted,
  );
}

/// F059: Доля группы основных средств: Доля_i = Стоимость_группы_i / Стоимость_всех_ОС * 100%.
FormulaResult<double> fixedAssetGroupShare({
  required Money groupCost,
  required Money totalCost,
}) {
  if (totalCost <= Money.zero) {
    return const FormulaResult.undefined(
      'Общая стоимость основных средств должна быть строго больше 0',
    );
  }
  return FormulaResult.value(groupCost.kopecks / totalCost.kopecks * 100.0);
}

/// F060: Коэффициент обновления: Кобн = Стоимость_новых_ОС / Стоимость_ОС_на_конец.
FormulaResult<double> renewalRatio({
  required Money newAssetsCost,
  required Money closingAssetsCost,
}) {
  if (closingAssetsCost <= Money.zero) {
    return const FormulaResult.undefined(
      'Стоимость основных средств на конец периода должна быть строго больше 0',
    );
  }
  return FormulaResult.value(newAssetsCost.kopecks / closingAssetsCost.kopecks);
}

/// F061: Коэффициент выбытия: Квыб = Стоимость_выбывших_ОС / Стоимость_ОС_на_начало.
FormulaResult<double> disposalRatio({
  required Money disposedAssetsCost,
  required Money openingAssetsCost,
}) {
  if (openingAssetsCost <= Money.zero) {
    return const FormulaResult.undefined(
      'Стоимость основных средств на начало периода должна быть строго больше 0',
    );
  }
  return FormulaResult.value(
    disposedAssetsCost.kopecks / openingAssetsCost.kopecks,
  );
}

/// F062: Коэффициент ввода: Квв = Стоимость_введённых_ОС / Стоимость_ОС_на_конец.
FormulaResult<double> introductionRatio({
  required Money introducedAssetsCost,
  required Money closingAssetsCost,
}) {
  if (closingAssetsCost <= Money.zero) {
    return const FormulaResult.undefined(
      'Стоимость основных средств на конец периода должна быть строго больше 0',
    );
  }
  return FormulaResult.value(
    introducedAssetsCost.kopecks / closingAssetsCost.kopecks,
  );
}

/// F063: Коэффициент износа: Киз = Накопленный_износ / Первоначальная_стоимость.
FormulaResult<double> wearRatio({
  required Money accumulatedDepreciation,
  required Money initialCost,
}) {
  if (initialCost <= Money.zero) {
    return const FormulaResult.undefined(
      'Первоначальная стоимость должна быть строго больше 0',
    );
  }
  return FormulaResult.value(
    accumulatedDepreciation.kopecks / initialCost.kopecks,
  );
}

/// F064: Коэффициент годности: Кгодн = Остаточная_стоимость / Первоначальная_стоимость = 1 - Киз.
FormulaResult<double> fitnessRatio({
  required Money residualValue,
  required Money initialCost,
}) {
  if (initialCost <= Money.zero) {
    return const FormulaResult.undefined(
      'Первоначальная стоимость должна быть строго больше 0',
    );
  }
  return FormulaResult.value(residualValue.kopecks / initialCost.kopecks);
}

/// F065: Условная оценка выработанного срока: Кфиз_% = Тфакт / Тнорм * 100.
FormulaResult<double> serviceLifeUsagePercent({
  required int actualServiceMonths,
  required int normalServiceMonths,
}) {
  if (normalServiceMonths <= 0) {
    return const FormulaResult.undefined(
      'Нормативный срок службы должен быть строго больше 0',
    );
  }
  return FormulaResult.value(actualServiceMonths / normalServiceMonths * 100.0);
}

/// F066: Моральный износ I формы: Им1_% = (Фстар - Фвосст) / Фстар * 100.
FormulaResult<double> obsolescenceForm1({
  required Money originalCost,
  required Money replacementCost,
}) {
  if (originalCost <= Money.zero) {
    return const FormulaResult.undefined(
      'Исходная стоимость оборудования должна быть строго больше 0',
    );
  }
  return FormulaResult.value(
    (originalCost.kopecks - replacementCost.kopecks) /
        originalCost.kopecks *
        100.0,
  );
}

/// F067: Моральный износ II формы: Им2_% = (Пнов - Пстар) / Пнов * 100.
FormulaResult<double> obsolescenceForm2({
  required double newProductivity,
  required double oldProductivity,
}) {
  if (newProductivity <= 0.0) {
    return const FormulaResult.undefined(
      'Производительность нового оборудования должна быть строго больше 0',
    );
  }
  return FormulaResult.value(
    (newProductivity - oldProductivity) / newProductivity * 100.0,
  );
}

/// F068: Линейная годовая норма амортизации: На_% = 100 / Tполезного_использования_лет.
FormulaResult<double> linearDepreciationRatePercent(int usefulLifeYears) {
  if (usefulLifeYears <= 0) {
    return const FormulaResult.undefined(
      'Срок полезного использования должен быть строго больше 0 лет',
    );
  }
  return FormulaResult.value(100.0 / usefulLifeYears);
}

/// F069: Линейная амортизация (годовая сумма): АОгод = (Фперв - Фликв) / Tлет.
FormulaResult<Money> linearDepreciationAnnualAmount({
  required Money initialCost,
  Money salvageValue = Money.zero,
  required int usefulLifeYears,
}) {
  if (usefulLifeYears <= 0) {
    return const FormulaResult.undefined(
      'Срок полезного использования должен быть строго больше 0 лет',
    );
  }
  if (initialCost < salvageValue) {
    return const FormulaResult.undefined(
      'Первоначальная стоимость не может быть меньше ликвидационной',
    );
  }
  final depreciable = initialCost - salvageValue;
  final kopecks =
      (depreciable.kopecks + usefulLifeYears ~/ 2) ~/ usefulLifeYears;
  return FormulaResult.value(Money(kopecks));
}

/// F069: Полный график линейной амортизации по годам.
///
/// Гарантирует:
/// - сумма амортизаций за весь срок ровно равна амортизируемой стоимости до копейки;
/// - остаточная стоимость в конце срока ровно равна ликвидационной стоимости.
FormulaResult<List<DepreciationScheduleItem>> linearDepreciationAnnualSchedule({
  required Money initialCost,
  Money salvageValue = Money.zero,
  required int usefulLifeYears,
}) {
  if (usefulLifeYears <= 0) {
    return const FormulaResult.undefined(
      'Срок полезного использования должен быть строго больше 0 лет',
    );
  }
  if (initialCost < salvageValue) {
    return const FormulaResult.undefined(
      'Первоначальная стоимость не может быть меньше ликвидационной',
    );
  }

  final depreciable = initialCost - salvageValue;
  final parts = depreciable.allocate(List.filled(usefulLifeYears, 1));

  final schedule = <DepreciationScheduleItem>[];
  var accumulated = Money.zero;

  for (var i = 0; i < usefulLifeYears; i++) {
    final dep = parts[i];
    accumulated += dep;
    final residual = initialCost - accumulated;
    schedule.add(
      DepreciationScheduleItem(
        periodIndex: i + 1,
        depreciation: dep,
        accumulatedDepreciation: accumulated,
        residualValue: residual,
      ),
    );
  }

  return FormulaResult.value(schedule);
}

/// F069: Полный график линейной амортизации по месяцам.
FormulaResult<List<DepreciationScheduleItem>>
linearDepreciationMonthlySchedule({
  required Money initialCost,
  Money salvageValue = Money.zero,
  required int usefulLifeMonths,
}) {
  if (usefulLifeMonths <= 0) {
    return const FormulaResult.undefined(
      'Срок полезного использования должен быть строго больше 0 месяцев',
    );
  }
  if (initialCost < salvageValue) {
    return const FormulaResult.undefined(
      'Первоначальная стоимость не может быть меньше ликвидационной',
    );
  }

  final depreciable = initialCost - salvageValue;
  final parts = depreciable.allocate(List.filled(usefulLifeMonths, 1));

  final schedule = <DepreciationScheduleItem>[];
  var accumulated = Money.zero;

  for (var i = 0; i < usefulLifeMonths; i++) {
    final dep = parts[i];
    accumulated += dep;
    final residual = initialCost - accumulated;
    schedule.add(
      DepreciationScheduleItem(
        periodIndex: i + 1,
        depreciation: dep,
        accumulatedDepreciation: accumulated,
        residualValue: residual,
      ),
    );
  }

  return FormulaResult.value(schedule);
}

/// F070: Фактическая норма амортизации: На_% = АОгод / Амортизируемая_стоимость * 100.
FormulaResult<double> effectiveDepreciationRatePercent({
  required Money annualDepreciation,
  required Money depreciableCost,
}) {
  if (depreciableCost <= Money.zero) {
    return const FormulaResult.undefined(
      'Амортизируемая стоимость должна быть строго больше 0',
    );
  }
  return FormulaResult.value(
    annualDepreciation.kopecks / depreciableCost.kopecks * 100.0,
  );
}

/// F071: Сумма чисел лет: СЧЛ = T * (T + 1) / 2.
int sumOfYearsDigits(int usefulLifeYears) {
  if (usefulLifeYears <= 0) return 0;
  return usefulLifeYears * (usefulLifeYears + 1) ~/ 2;
}

/// F072: Полный график амортизации по сумме чисел лет (кумулятивный метод).
///
/// В год t (1..T) коэффициент равен (T - t + 1) / СЧЛ.
/// Гарантирует:
/// - сумма амортизаций за срок ровно равна амортизируемой стоимости до копейки;
/// - остаточная стоимость не опускается ниже ликвидационной и в конце ровно равна ей.
FormulaResult<List<DepreciationScheduleItem>> sumOfYearsDigitsSchedule({
  required Money initialCost,
  Money salvageValue = Money.zero,
  required int usefulLifeYears,
}) {
  if (usefulLifeYears <= 0) {
    return const FormulaResult.undefined(
      'Срок полезного использования должен быть строго больше 0 лет',
    );
  }
  if (initialCost < salvageValue) {
    return const FormulaResult.undefined(
      'Первоначальная стоимость не может быть меньше ликвидационной',
    );
  }

  final depreciable = initialCost - salvageValue;
  // Веса лет: T, T-1, ..., 1
  final weights = List<int>.generate(
    usefulLifeYears,
    (i) => usefulLifeYears - i,
  );

  final parts = depreciable.allocate(weights);

  final schedule = <DepreciationScheduleItem>[];
  var accumulated = Money.zero;

  for (var i = 0; i < usefulLifeYears; i++) {
    final dep = parts[i];
    accumulated += dep;
    final residual = initialCost - accumulated;
    schedule.add(
      DepreciationScheduleItem(
        periodIndex: i + 1,
        depreciation: dep,
        accumulatedDepreciation: accumulated,
        residualValue: residual,
      ),
    );
  }

  return FormulaResult.value(schedule);
}

/// F073: Годовая норма амортизации уменьшаемого остатка: На_% = (100 / T) * Куск.
FormulaResult<double> decliningBalanceRatePercent({
  required int usefulLifeYears,
  double accelerationFactor = 2.0,
}) {
  if (usefulLifeYears <= 0) {
    return const FormulaResult.undefined(
      'Срок полезного использования должен быть строго больше 0 лет',
    );
  }
  if (accelerationFactor <= 0.0) {
    return const FormulaResult.undefined(
      'Коэффициент ускорения должен быть строго больше 0',
    );
  }
  return FormulaResult.value((100.0 / usefulLifeYears) * accelerationFactor);
}

/// F074: Полный график амортизации способом уменьшаемого остатка.
///
/// Условия и правила:
/// 1. В годы 1..(T-1): АО_t = min(max(0, Фост_нач - Фликв), Фост_нач * На / 100);
/// 2. Правило последнего года (T): списывается весь оставшийся амортизируемый остаток:
///    АО_T = max(0, Фост_Tнач - Фликв);
/// 3. Остаточная стоимость строго не опускается ниже ликвидационной;
/// 4. Сумма начисленной амортизации ровно равна амортизируемой стоимости до копейки.
FormulaResult<List<DepreciationScheduleItem>> decliningBalanceSchedule({
  required Money initialCost,
  Money salvageValue = Money.zero,
  required int usefulLifeYears,
  double accelerationFactor = 2.0,
}) {
  if (usefulLifeYears <= 0) {
    return const FormulaResult.undefined(
      'Срок полезного использования должен быть строго больше 0 лет',
    );
  }
  if (accelerationFactor <= 0.0) {
    return const FormulaResult.undefined(
      'Коэффициент ускорения должен быть строго больше 0',
    );
  }
  if (initialCost < salvageValue) {
    return const FormulaResult.undefined(
      'Первоначальная стоимость не может быть меньше ликвидационной',
    );
  }

  final rate = (1.0 / usefulLifeYears) * accelerationFactor;
  final schedule = <DepreciationScheduleItem>[];
  var accumulated = Money.zero;
  var currentResidual = initialCost;

  for (var year = 1; year <= usefulLifeYears; year++) {
    final maxAvailableToDepreciate = currentResidual - salvageValue;
    final Money dep;

    if (year == usefulLifeYears) {
      // Правило последнего года: списать оставшийся амортизируемый остаток до копейки
      dep = maxAvailableToDepreciate > Money.zero
          ? maxAvailableToDepreciate
          : Money.zero;
    } else {
      if (maxAvailableToDepreciate <= Money.zero) {
        dep = Money.zero;
      } else {
        final candidate = currentResidual.multiplyRate(rate);
        dep = candidate > maxAvailableToDepreciate
            ? maxAvailableToDepreciate
            : candidate;
      }
    }

    accumulated += dep;
    currentResidual -= dep;

    schedule.add(
      DepreciationScheduleItem(
        periodIndex: year,
        depreciation: dep,
        accumulatedDepreciation: accumulated,
        residualValue: currentResidual,
      ),
    );
  }

  return FormulaResult.value(schedule);
}

/// F075: Производительный метод амортизации за период:
/// АО = (Фперв - Фликв) / Плановый_ресурс * Фактическая_выработка_периода.
///
/// Ограничивается оставшейся амортизируемой стоимостью: остаток не может быть
/// ниже ликвидационной стоимости.
FormulaResult<Money> productiveDepreciation({
  required Money initialCost,
  Money salvageValue = Money.zero,
  required int totalPlannedResource,
  required int actualProduction,
  Money accumulatedDepreciation = Money.zero,
}) {
  if (totalPlannedResource <= 0) {
    return const FormulaResult.undefined(
      'Плановый ресурс должен быть строго больше 0',
    );
  }
  if (actualProduction < 0) {
    return const FormulaResult.undefined(
      'Фактическая выработка периода не может быть отрицательной',
    );
  }
  if (initialCost < salvageValue) {
    return const FormulaResult.undefined(
      'Первоначальная стоимость не может быть меньше ликвидационной',
    );
  }

  final depreciable = initialCost - salvageValue;
  final maxAllowed = depreciable - accumulatedDepreciation;
  if (maxAllowed <= Money.zero) {
    return const FormulaResult.value(Money.zero);
  }

  final candidate = depreciable.multiplyRate(
    actualProduction / totalPlannedResource,
  );

  return FormulaResult.value(candidate > maxAllowed ? maxAllowed : candidate);
}

/// F075: Полный график производительной амортизации по фактическим периодам выработки.
FormulaResult<List<DepreciationScheduleItem>> productiveDepreciationSchedule({
  required Money initialCost,
  Money salvageValue = Money.zero,
  required int totalPlannedResource,
  required List<int> productionByPeriod,
}) {
  if (totalPlannedResource <= 0) {
    return const FormulaResult.undefined(
      'Плановый ресурс должен быть строго больше 0',
    );
  }
  if (initialCost < salvageValue) {
    return const FormulaResult.undefined(
      'Первоначальная стоимость не может быть меньше ликвидационной',
    );
  }

  final totalActual = productionByPeriod.fold<int>(0, (sum, p) => sum + p);
  final depreciable = initialCost - salvageValue;

  // Если суммарная выработка точно равна плановому ресурсу — используем точное
  // распределение allocate (без потерь копеек от промежуточных округлений)
  if (totalActual == totalPlannedResource) {
    final parts = depreciable.allocate(productionByPeriod);
    final schedule = <DepreciationScheduleItem>[];
    var accumulated = Money.zero;

    for (var i = 0; i < productionByPeriod.length; i++) {
      final dep = parts[i];
      accumulated += dep;
      schedule.add(
        DepreciationScheduleItem(
          periodIndex: i + 1,
          depreciation: dep,
          accumulatedDepreciation: accumulated,
          residualValue: initialCost - accumulated,
        ),
      );
    }
    return FormulaResult.value(schedule);
  }

  // Общий случай (выработка может быть меньше или больше планового ресурса)
  final schedule = <DepreciationScheduleItem>[];
  var accumulated = Money.zero;

  for (var i = 0; i < productionByPeriod.length; i++) {
    final depResult = productiveDepreciation(
      initialCost: initialCost,
      salvageValue: salvageValue,
      totalPlannedResource: totalPlannedResource,
      actualProduction: productionByPeriod[i],
      accumulatedDepreciation: accumulated,
    );
    final dep = depResult.valueOrThrow;
    accumulated += dep;
    schedule.add(
      DepreciationScheduleItem(
        periodIndex: i + 1,
        depreciation: dep,
        accumulatedDepreciation: accumulated,
        residualValue: initialCost - accumulated,
      ),
    );
  }

  return FormulaResult.value(schedule);
}

/// F076: Накопленная амортизация за период: АОнакопл = Σ АО_k.
Money accumulatedDepreciation(Iterable<Money> periodicDepreciations) {
  var total = Money.zero;
  for (final dep in periodicDepreciations) {
    total += dep;
  }
  return total;
}

/// F077: Фондоотдача: Фо = ВП / Фср (или РП / Фср).
FormulaResult<double> capitalProductivity({
  required Money outputOrRevenue,
  required Money averageFixedAssets,
}) {
  if (averageFixedAssets <= Money.zero) {
    return const FormulaResult.undefined(
      'Среднегодовая стоимость основных средств должна быть строго больше 0',
    );
  }
  return FormulaResult.value(
    outputOrRevenue.kopecks / averageFixedAssets.kopecks,
  );
}

/// F078: Фондоёмкость: Фе = Фср / ВП = 1 / Фо.
FormulaResult<double> capitalIntensity({
  required Money averageFixedAssets,
  required Money outputOrRevenue,
}) {
  if (outputOrRevenue <= Money.zero) {
    return const FormulaResult.undefined(
      'Стоимость продукции должна быть строго больше 0',
    );
  }
  return FormulaResult.value(
    averageFixedAssets.kopecks / outputOrRevenue.kopecks,
  );
}

/// F079: Фондовооружённость труда: Фв = Фср / Чраб.
FormulaResult<Money> capitalLaborRatio({
  required Money averageFixedAssets,
  required int workerCount,
}) {
  if (workerCount <= 0) {
    return const FormulaResult.undefined(
      'Численность работников должна быть строго больше 0',
    );
  }
  final kopecks =
      (averageFixedAssets.kopecks + workerCount ~/ 2) ~/ workerCount;
  return FormulaResult.value(Money(kopecks));
}

/// F080: Связь фондоотдачи и производительности труда: Фо = ПТ / Фв.
FormulaResult<double> capitalProductivityFromLabor({
  required Money laborProductivity,
  required Money capitalLaborRatio,
}) {
  if (capitalLaborRatio <= Money.zero) {
    return const FormulaResult.undefined(
      'Фондовооружённость труда должна быть строго больше 0',
    );
  }
  return FormulaResult.value(
    laborProductivity.kopecks / capitalLaborRatio.kopecks,
  );
}

/// F081: Рентабельность основных фондов: Rоф_% = П / Фср * 100.
FormulaResult<double> returnOnFixedAssets({
  required Money profit,
  required Money averageFixedAssets,
}) {
  if (averageFixedAssets <= Money.zero) {
    return const FormulaResult.undefined(
      'Среднегодовая стоимость основных фондов должна быть строго больше 0',
    );
  }
  return FormulaResult.value(
    profit.kopecks / averageFixedAssets.kopecks * 100.0,
  );
}

/// F082: Рентабельность производственных фондов: Rпф_% = П / (Фср + ОбСср) * 100.
FormulaResult<double> returnOnProductiveFunds({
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

/// F083: Амортоотдача: Аотд = ВП / АО.
FormulaResult<double> amortizationProductivity({
  required Money grossOutput,
  required Money depreciation,
}) {
  if (depreciation <= Money.zero) {
    return const FormulaResult.undefined(
      'Амортизационные отчисления должны быть строго больше 0',
    );
  }
  return FormulaResult.value(grossOutput.kopecks / depreciation.kopecks);
}

/// F084: Амортоёмкость: Аёмк = АО / ВП = 1 / Аотд.
FormulaResult<double> amortizationIntensity({
  required Money depreciation,
  required Money grossOutput,
}) {
  if (grossOutput <= Money.zero) {
    return const FormulaResult.undefined(
      'Стоимость произведённой продукции должна быть строго больше 0',
    );
  }
  return FormulaResult.value(depreciation.kopecks / grossOutput.kopecks);
}

/// F085: Рентабельность амортизационных отчислений: Rао_% = П / АО * 100.
FormulaResult<double> returnOnDepreciation({
  required Money profit,
  required Money depreciation,
}) {
  if (depreciation <= Money.zero) {
    return const FormulaResult.undefined(
      'Амортизационные отчисления должны быть строго больше 0',
    );
  }
  return FormulaResult.value(profit.kopecks / depreciation.kopecks * 100.0);
}

/// F215: Обновление износа/состояния оборудования:
/// Состояние_кон = clamp(Состояние_нач − Нормальный_износ_за_день + Восстановление_от_ремонта, 0.0, 1.0)
FormulaResult<double> updateEquipmentCondition({
  required double initialCondition,
  required double dailyWear,
  double repairRestoration = 0.0,
}) {
  final raw = initialCondition - dailyWear + repairRestoration;
  final clamped = raw.clamp(0.0, 1.0);
  final rounded = (clamped * 1000000).round() / 1000000.0;
  return FormulaResult.value(rounded);
}

/// Расчёт дневного нормального износа оборудования в зависимости от загрузки (§6):
/// 0.0015 при загрузке ≤ 80%, ×1.5 (0.00225) при загрузке > 90%.
double calculateDailyEquipmentWear({required double loadRatio}) {
  if (loadRatio > 0.90) {
    return 0.0015 * 1.5; // 0.00225
  }
  return 0.0015;
}

/// F216: Вероятность поломки оборудования за день:
/// p = clamp(0.001 + 0.02 * (1 - condition)^2, 0.0, 1.0)
FormulaResult<double> equipmentBreakdownProbability({
  required double condition,
}) {
  final clampedCond = condition.clamp(0.0, 1.0);
  final diff = 1.0 - clampedCond;
  final prob = 0.001 + 0.02 * diff * diff;
  return FormulaResult.value(prob.clamp(0.0, 1.0));
}

/// Курс ЭО / методика РБ: Фондоотдача активной части основных средств: Фо.акт = ВП / Фср.акт.
FormulaResult<double> activeFixedAssetsProductivity({
  required Money outputOrRevenue,
  required Money averageActiveFixedAssets,
}) {
  if (averageActiveFixedAssets <= Money.zero) {
    return const FormulaResult.undefined(
      'Средняя стоимость активной части ОС должна быть строго больше 0',
    );
  }
  return FormulaResult.value(
    outputOrRevenue.kopecks / averageActiveFixedAssets.kopecks,
  );
}
