import '../money.dart';
import 'result.dart';

/// F086: Выработка на одного работника:
/// натуральная: ПТ = Q / Чср (шт./чел.);
/// стоимостная: ПТ = ВП / Чср (руб./чел.).
FormulaResult<double> laborProductivity({
  required num outputOrGrossValue,
  required int averageHeadcount,
}) {
  if (averageHeadcount <= 0) {
    return const FormulaResult.undefined(
      'Среднесписочная численность должна быть строго больше 0',
    );
  }
  return FormulaResult.value(outputOrGrossValue.toDouble() / averageHeadcount);
}

/// F086: Стоимостная выработка на одного работника через [Money]: ПТ = ВП / Чср.
FormulaResult<Money> laborProductivityMoney({
  required Money grossOutput,
  required int averageHeadcount,
}) {
  if (averageHeadcount <= 0) {
    return const FormulaResult.undefined(
      'Среднесписочная численность должна быть строго больше 0',
    );
  }
  final kopecks =
      (grossOutput.kopecks + averageHeadcount ~/ 2) ~/ averageHeadcount;
  return FormulaResult.value(Money(kopecks));
}

/// F087: Обратная выработка (в конспекте названа «трудоёмкость»):
/// Те = Чср / Q (чел./шт.).
///
/// ВАЖНО: это затраты численности персонала на единицу выпуска (чел./шт.),
/// а не нормо-/человеко-часы на изделие (см. F088).
FormulaResult<double> inverseProductivity({
  required int averageHeadcount,
  required int quantityProduced,
}) {
  if (quantityProduced <= 0) {
    return const FormulaResult.undefined(
      'Объём выпуска должен быть строго больше 0',
    );
  }
  return FormulaResult.value(averageHeadcount / quantityProduced);
}

/// F088: Трудоёмкость в человеко-часах: Тр = Человеко_часы / Q (чел.-ч/шт.).
FormulaResult<double> laborIntensityHours({
  required double personHoursWorked,
  required int quantityProduced,
}) {
  if (quantityProduced <= 0) {
    return const FormulaResult.undefined(
      'Объём выпуска должен быть строго больше 0',
    );
  }
  return FormulaResult.value(personHoursWorked / quantityProduced);
}

/// F089: Среднегодовая выработка: ПТгод = Q / Чср.
FormulaResult<double> annualLaborProductivity({
  required num quantityProduced,
  required int averageHeadcount,
}) {
  return laborProductivity(
    outputOrGrossValue: quantityProduced,
    averageHeadcount: averageHeadcount,
  );
}

/// F090: Среднедневная выработка: ПТдн = Q / (Чср * Dраб).
FormulaResult<double> dailyLaborProductivity({
  required num quantityProduced,
  required int averageHeadcount,
  required int workingDays,
}) {
  if (averageHeadcount <= 0) {
    return const FormulaResult.undefined(
      'Среднесписочная численность должна быть строго больше 0',
    );
  }
  if (workingDays <= 0) {
    return const FormulaResult.undefined(
      'Число рабочих дней должно быть строго больше 0',
    );
  }
  return FormulaResult.value(
    quantityProduced.toDouble() / (averageHeadcount * workingDays),
  );
}

/// F091: Среднечасовая выработка: ПТчас = Q / (Чср * Dраб * Часов_в_смену).
FormulaResult<double> hourlyLaborProductivity({
  required num quantityProduced,
  required int averageHeadcount,
  required int workingDays,
  required double hoursPerShift,
}) {
  if (averageHeadcount <= 0) {
    return const FormulaResult.undefined(
      'Среднесписочная численность должна быть строго больше 0',
    );
  }
  if (workingDays <= 0) {
    return const FormulaResult.undefined(
      'Число рабочих дней должно быть строго больше 0',
    );
  }
  if (hoursPerShift <= 0.0) {
    return const FormulaResult.undefined(
      'Продолжительность смены должна быть строго больше 0',
    );
  }
  return FormulaResult.value(
    quantityProduced.toDouble() /
        (averageHeadcount * workingDays * hoursPerShift),
  );
}

/// F092: Рост производительности из снижения трудоёмкости:
/// РостПТ_% = 100 * СнижениеТр_% / (100 - СнижениеТр_%).
FormulaResult<double> productivityGrowthFromIntensityReduction(
  double reductionPercent,
) {
  if (reductionPercent >= 100.0) {
    return const FormulaResult.undefined(
      'Снижение трудоёмкости должно быть строго меньше 100%',
    );
  }
  return FormulaResult.value(
    100.0 * reductionPercent / (100.0 - reductionPercent),
  );
}

/// F093: Индекс производительности труда: Iпт = ПТфакт / ПТбаза.
FormulaResult<double> productivityIndex({
  required double actualProductivity,
  required double baseProductivity,
}) {
  if (baseProductivity <= 0.0) {
    return const FormulaResult.undefined(
      'Базовая производительность труда должна быть строго больше 0',
    );
  }
  return FormulaResult.value(actualProductivity / baseProductivity);
}

/// F094: Фонд рабочего времени одного работника в часах: Фн = Dраб * tсмены.
double workerTimeFundHours({
  required int workingDays,
  required double shiftDurationHours,
}) {
  return workingDays * shiftDurationHours;
}

/// F095: Трудоёмкость производственной программы: Тпл = Qплан * Норма_времени.
double productionProgramLaborIntensity({
  required int plannedQuantity,
  required double standardHoursPerUnit,
}) {
  return plannedQuantity * standardHoursPerUnit;
}

/// F096: Численность по трудоёмкости (с округлением вверх):
/// Чтр = ceil(Тпл / (Фн * Квыполнения_норм)).
FormulaResult<int> requiredHeadcountByLaborIntensity({
  required double totalLaborHours,
  required double effectiveTimeFundHours,
  double normFulfillmentCoeff = 1.0,
}) {
  if (effectiveTimeFundHours <= 0.0) {
    return const FormulaResult.undefined(
      'Эффективный фонд рабочего времени должен быть строго больше 0',
    );
  }
  if (normFulfillmentCoeff <= 0.0) {
    return const FormulaResult.undefined(
      'Коэффициент выполнения норм должен быть строго больше 0',
    );
  }
  final exact =
      totalLaborHours / (effectiveTimeFundHours * normFulfillmentCoeff);
  return FormulaResult.value(exact.ceil());
}

/// F097: Численность по нормам выработки (с округлением вверх):
/// Чвыр = ceil(Qпл / (Норма_выработки * Квыполнения_норм)).
FormulaResult<int> requiredHeadcountByOutputNorm({
  required int plannedQuantity,
  required double outputNormPerWorker,
  double normFulfillmentCoeff = 1.0,
}) {
  if (outputNormPerWorker <= 0.0) {
    return const FormulaResult.undefined(
      'Норма выработки на работника должна быть строго больше 0',
    );
  }
  if (normFulfillmentCoeff <= 0.0) {
    return const FormulaResult.undefined(
      'Коэффициент выполнения норм должен быть строго больше 0',
    );
  }
  final exact = plannedQuantity / (outputNormPerWorker * normFulfillmentCoeff);
  return FormulaResult.value(exact.ceil());
}

/// F098: Численность по нормам обслуживания (с округлением вверх):
/// Чобсл = ceil((Nоборудования / Норма_обслуживания) * Число_смен * Ксписочного_состава).
FormulaResult<int> requiredHeadcountByServiceNorm({
  required int equipmentCount,
  required double serviceNormPerWorker,
  required int shiftCount,
  double payrollRatio = 1.0,
}) {
  if (serviceNormPerWorker <= 0.0) {
    return const FormulaResult.undefined(
      'Норма обслуживания должна быть строго больше 0',
    );
  }
  if (shiftCount <= 0) {
    return const FormulaResult.undefined(
      'Число смен должно быть строго больше 0',
    );
  }
  final exact =
      (equipmentCount / serviceNormPerWorker) * shiftCount * payrollRatio;
  return FormulaResult.value(exact.ceil());
}

/// F099: Плановая численность от базовой:
/// Чпл = Чбаз * Iобъёма ± Изменение_численности_от_ПТ.
FormulaResult<int> plannedHeadcountFromBase({
  required int baseHeadcount,
  required double volumeIndex,
  int deltaHeadcount = 0,
}) {
  final count = (baseHeadcount * volumeIndex).round() + deltaHeadcount;
  return FormulaResult.value(count < 0 ? 0 : count);
}

/// F100: Плановая численность из объёма и выработки (с округлением вверх):
/// Чпл = ceil(Qпл / ПТпл).
FormulaResult<int> plannedHeadcountFromOutputAndProductivity({
  required int plannedQuantity,
  required double plannedProductivity,
}) {
  if (plannedProductivity <= 0.0) {
    return const FormulaResult.undefined(
      'Плановая выработка должна быть строго больше 0',
    );
  }
  final exact = plannedQuantity / plannedProductivity;
  return FormulaResult.value(exact.ceil());
}

/// F101: Коэффициент приёма кадров: Кприёма_% = Принято / Чср * 100.
FormulaResult<double> hiringRatio({
  required int hiredCount,
  required int averageHeadcount,
}) {
  if (averageHeadcount <= 0) {
    return const FormulaResult.undefined(
      'Среднесписочная численность должна быть строго больше 0',
    );
  }
  return FormulaResult.value(hiredCount / averageHeadcount * 100.0);
}

/// F102: Коэффициент выбытия: Квыбытия_% = Уволено / Чср * 100.
FormulaResult<double> turnoverDisposalRatio({
  required int dismissedCount,
  required int averageHeadcount,
}) {
  if (averageHeadcount <= 0) {
    return const FormulaResult.undefined(
      'Среднесписочная численность должна быть строго больше 0',
    );
  }
  return FormulaResult.value(dismissedCount / averageHeadcount * 100.0);
}

/// F103: Общий оборот кадров: Коборота_% = (Принято + Уволено) / Чср * 100.
FormulaResult<double> totalLaborTurnoverRatio({
  required int hiredCount,
  required int dismissedCount,
  required int averageHeadcount,
}) {
  if (averageHeadcount <= 0) {
    return const FormulaResult.undefined(
      'Среднесписочная численность должна быть строго больше 0',
    );
  }
  return FormulaResult.value(
    (hiredCount + dismissedCount) / averageHeadcount * 100.0,
  );
}

/// F104: Текучесть кадров: Ктекуч_% = (По_желанию + За_нарушения) / Чср * 100.
FormulaResult<double> churnRate({
  required int voluntaryDismissed,
  required int disciplinaryDismissed,
  required int averageHeadcount,
}) {
  if (averageHeadcount <= 0) {
    return const FormulaResult.undefined(
      'Среднесписочная численность должна быть строго больше 0',
    );
  }
  return FormulaResult.value(
    (voluntaryDismissed + disciplinaryDismissed) / averageHeadcount * 100.0,
  );
}

/// F105: Постоянство кадров: Кпост_% = Работали_весь_период / Чср * 100.
FormulaResult<double> staffStabilityRatio({
  required int workedWholePeriodCount,
  required int averageHeadcount,
}) {
  if (averageHeadcount <= 0) {
    return const FormulaResult.undefined(
      'Среднесписочная численность должна быть строго больше 0',
    );
  }
  return FormulaResult.value(workedWholePeriodCount / averageHeadcount * 100.0);
}

/// F106: Восполнение кадров: Квосп_% = Принято / Уволено * 100.
FormulaResult<double> replacementRatio({
  required int hiredCount,
  required int dismissedCount,
}) {
  if (dismissedCount <= 0) {
    return const FormulaResult.undefined(
      'Число уволенных должно быть строго больше 0',
    );
  }
  return FormulaResult.value(hiredCount / dismissedCount * 100.0);
}

/// F107: Замещение кадров: Кзам_% = (Принято - Уволено) / Чср * 100.
FormulaResult<double> netLaborReplacementRatio({
  required int hiredCount,
  required int dismissedCount,
  required int averageHeadcount,
}) {
  if (averageHeadcount <= 0) {
    return const FormulaResult.undefined(
      'Среднесписочная численность должна быть строго больше 0',
    );
  }
  return FormulaResult.value(
    (hiredCount - dismissedCount) / averageHeadcount * 100.0,
  );
}

/// Курс ЭО / методика РБ: Зарплатоотдача: Зо = В / ФОТ (или В / ФОТ с взносами).
FormulaResult<double> wageProductivity({
  required Money revenue,
  required Money payrollCosts,
}) {
  if (payrollCosts <= Money.zero) {
    return const FormulaResult.undefined(
      'Затраты на оплату труда должны быть строго больше 0',
    );
  }
  return FormulaResult.value(revenue.kopecks / payrollCosts.kopecks);
}

/// Курс ЭО / методика РБ: Зарплатоёмкость: Зе = ФОТ / В.
FormulaResult<double> wageIntensity({
  required Money payrollCosts,
  required Money revenue,
}) {
  if (revenue <= Money.zero) {
    return const FormulaResult.undefined('Выручка должна быть строго больше 0');
  }
  return FormulaResult.value(payrollCosts.kopecks / revenue.kopecks);
}

/// Курс ЭО / методика РБ: Прибыль на одного работника: П / Чср.
FormulaResult<Money> profitPerEmployee({
  required Money profit,
  required int averageHeadcount,
}) {
  if (averageHeadcount <= 0) {
    return const FormulaResult.undefined(
      'Среднесписочная численность должна быть строго больше 0',
    );
  }
  final kopecks =
      (profit.kopecks.isNegative
          ? (profit.kopecks * 2 - averageHeadcount)
          : (profit.kopecks * 2 + averageHeadcount)) ~/
      (averageHeadcount * 2);
  return FormulaResult.value(Money(kopecks));
}

/// Курс ЭО / методика РБ: Рентабельность затрат на оплату труда: Rфот = П / ФОТ * 100%.
FormulaResult<double> returnOnPayroll({
  required Money profit,
  required Money payrollCosts,
}) {
  if (payrollCosts <= Money.zero) {
    return const FormulaResult.undefined(
      'Затраты на оплату труда должны быть строго больше 0',
    );
  }
  return FormulaResult.value(profit.kopecks / payrollCosts.kopecks * 100.0);
}

/// Курс ЭО / методика РБ: Коэффициент опережения производительности труда над зарплатой: Коп = Iпт / Iзп.
FormulaResult<double> productivityWageAdvanceRatio({
  required double productivityIndex,
  required double wageIndex,
}) {
  if (productivityIndex <= 0.0 || wageIndex <= 0.0) {
    return const FormulaResult.undefined(
      'Индексы производительности труда и заработной платы должны быть строго больше 0',
    );
  }
  return FormulaResult.value(productivityIndex / wageIndex);
}

/// F125: Относительная экономия ФЗП через индексы: ЭФЗП = ФЗПплан * (1 - Iзп / Iпт).
FormulaResult<Money> relativePayrollSaving({
  required Money plannedPayroll,
  required double wageIndex,
  required double productivityIndex,
}) {
  if (productivityIndex <= 0.0 || wageIndex <= 0.0) {
    return const FormulaResult.undefined(
      'Индексы производительности труда и заработной платы должны быть строго больше 0',
    );
  }
  if (plannedPayroll < Money.zero) {
    return const FormulaResult.undefined(
      'Плановый фонд оплаты труда не может быть отрицательным',
    );
  }
  return FormulaResult.value(
    plannedPayroll.multiplyRate(1.0 - wageIndex / productivityIndex),
  );
}
