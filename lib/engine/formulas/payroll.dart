import '../money.dart';
import 'result.dart';

/// F108: Тарифная ставка разряда: ТСразр = ТС1 * Ктариф * Ктехнолог.
Money tariffRateByGrade({
  required Money baseRate,
  required double gradeCoeff,
  double techCoeff = 1.0,
}) {
  return baseRate.multiplyRate(gradeCoeff * techCoeff);
}

/// F109: Часовая тарифная ставка: ТСчас = Оклад / Нормативные_часы.
FormulaResult<Money> hourlyTariffRate({
  required Money monthlySalary,
  required double standardMonthlyHours,
}) {
  if (standardMonthlyHours <= 0.0) {
    return const FormulaResult.undefined(
      'Нормативные часы периода должны быть строго больше 0',
    );
  }
  final kopecks = (monthlySalary.kopecks / standardMonthlyHours).round();
  return FormulaResult.value(Money(kopecks));
}

/// F110: Простая повременная оплата по часам: ЗПпов = ТСчас * Часы_факт.
Money simpleTimeBasedWage({
  required Money hourlyRate,
  required double actualHours,
}) {
  return hourlyRate.multiplyRate(actualHours);
}

/// F110: Простая повременная оплата по дням: ЗПпов = Оклад * Dфакт / Dплан.
FormulaResult<Money> simpleTimeBasedWageByDays({
  required Money monthlySalary,
  required int actualDays,
  required int plannedDays,
}) {
  if (plannedDays <= 0) {
    return const FormulaResult.undefined(
      'Плановое число дней периода должно быть строго больше 0',
    );
  }
  final kopecks =
      (monthlySalary.kopecks * actualDays + plannedDays ~/ 2) ~/ plannedDays;
  return FormulaResult.value(Money(kopecks));
}

/// F111: Повременно-премиальная оплата: ЗПпов.прем = ЗПпов * (1 + pпремия).
Money timeBasedBonusWage({
  required Money baseTimeWage,
  required double bonusRate,
}) {
  return baseTimeWage.multiplyRate(1.0 + bonusRate);
}

/// F112: Сдельная расценка: Рсд = ТСчас * Норма_времени_на_изделие.
Money pieceRate({
  required Money hourlyRate,
  required double standardHoursPerUnit,
}) {
  return hourlyRate.multiplyRate(standardHoursPerUnit);
}

/// F113: Прямая сдельная зарплата: ЗПсд = Рсд * Qфакт.
Money directPieceWage({required Money pieceRate, required int actualQuantity}) {
  return pieceRate * actualQuantity;
}

/// F114: Сдельно-премиальная оплата: ЗПсд.прем = ЗПсд + Премия.
Money pieceBonusWage({required Money pieceWage, required Money bonusAmount}) {
  return pieceWage + bonusAmount;
}

/// F115: Процент перевыполнения норм: Перевыполнение_% = 100 * Qфакт / Qнорма - 100.
FormulaResult<double> overfulfillmentPercent({
  required int actualQuantity,
  required int normQuantity,
}) {
  if (normQuantity <= 0) {
    return const FormulaResult.undefined(
      'Нормативный выпуск должен быть строго больше 0',
    );
  }
  return FormulaResult.value(100.0 * actualQuantity / normQuantity - 100.0);
}

/// F116: Процент премии за перевыполнение: pпремии_% = Превышение_в_п.п. * p_за_1пп.
double bonusRateFromOverfulfillment({
  required double overfulfillmentPercent,
  required double ratePerPercentPoint,
}) {
  if (overfulfillmentPercent <= 0.0) return 0.0;
  return overfulfillmentPercent * ratePerPercentPoint;
}

/// F117: Сдельно-прогрессивная оплата по интервалам:
/// ЗПпрог = Рсд * Σ(Qинтервал_k * Множитель_k).
Money pieceRateProgressive({
  required Money basePieceRate,
  required List<({int quantity, double multiplier})> tiers,
}) {
  var total = Money.zero;
  for (final tier in tiers) {
    final effectiveRate = basePieceRate.multiplyRate(tier.multiplier);
    total += effectiveRate * tier.quantity;
  }
  return total;
}

/// F118: Норма выпуска за фактическое время: Qнорма = Часы_факт / Норма_времени.
FormulaResult<double> standardOutputForHours({
  required double actualHours,
  required double standardHoursPerUnit,
}) {
  if (standardHoursPerUnit <= 0.0) {
    return const FormulaResult.undefined(
      'Норма времени на единицу продукции должна быть строго больше 0',
    );
  }
  return FormulaResult.value(actualHours / standardHoursPerUnit);
}

/// F119: Бестарифная зарплата коллектива: ЗП_i = ФЗП * КТУ_i / Σ(КТУ_j).
///
/// Гарантирует точное распределение фонда ФЗП до единой копейки (метод Hare-Niemeyer).
FormulaResult<List<Money>> tariffFreeWage({
  required Money totalPayrollFund,
  required List<int> ktuWeights,
}) {
  if (ktuWeights.isEmpty) {
    return const FormulaResult.undefined(
      'Список коэффициентов КТУ не может быть пустым',
    );
  }
  final totalWeight = ktuWeights.fold<int>(0, (sum, w) => sum + w);
  if (totalWeight <= 0) {
    return const FormulaResult.undefined(
      'Сумма коэффициентов КТУ должна быть строго больше 0',
    );
  }
  return FormulaResult.value(totalPayrollFund.allocate(ktuWeights));
}

/// F120: Фонд заработной платы по средней зарплате: ФЗП = СредняяЗП * Чср.
Money totalPayrollFromAverageWage({
  required Money averageWage,
  required int averageHeadcount,
}) {
  return averageWage * averageHeadcount;
}

/// F121: Нормативный ФЗП: ФЗП = Объём_продукции * Норматив_ЗП_на_1_рубль.
Money normativePayroll({
  required Money productionValue,
  required double wageRatePerRuble,
}) {
  return productionValue.multiplyRate(wageRatePerRuble);
}

/// F122: Приростной ФЗП: ФЗПпл = ФЗПб * Iвыпуска - Экономия_численности * СредняяЗП.
Money incrementalPayroll({
  required Money basePayroll,
  required double volumeIndex,
  required int headcountSavings,
  required Money averageWage,
}) {
  final scaled = basePayroll.multiplyRate(volumeIndex);
  final savings = averageWage * headcountSavings;
  final res = scaled - savings;
  return res < Money.zero ? Money.zero : res;
}

/// F123 & F205: Поэлементный ФОТ сотрудника:
/// ФОТ = Тарифная_ЗП + Премия + Доплаты (ночные, праздничные и др.).
Money itemizedPayroll({
  required Money baseSalary,
  Money bonus = Money.zero,
  Money nightAllowance = Money.zero,
  Money holidayAllowance = Money.zero,
  Money otherAllowances = Money.zero,
}) {
  return baseSalary +
      bonus +
      nightAllowance +
      holidayAllowance +
      otherAllowances;
}

/// F124: Годовой ФЗП основных рабочих:
/// ФЗПгод = Трудоёмкость_программы * Часовая_ставка * (1 + Коэф_доплат).
Money annualWorkersPayroll({
  required double annualProgramLaborHours,
  required Money averageHourlyRate,
  double allowanceCoeff = 0.0,
}) {
  final base = averageHourlyRate.multiplyRate(annualProgramLaborHours);
  return base.multiplyRate(1.0 + allowanceCoeff);
}

/// F125: Относительная экономия ФЗП через индексы:
/// ЭФЗП = ФЗПплан * (1 - Iзп / Iпт).
FormulaResult<Money> relativePayrollSavings({
  required Money plannedPayroll,
  required double wageIndex,
  required double productivityIndex,
}) {
  if (productivityIndex <= 0.0) {
    return const FormulaResult.undefined(
      'Индекс производительности труда должен быть строго больше 0',
    );
  }
  final savingRate = 1.0 - (wageIndex / productivityIndex);
  return FormulaResult.value(plannedPayroll.multiplyRate(savingRate));
}

/// ECONOMIC_MODEL §5.2: Подоходный налог (шкала Республики Беларусь 2026 года).
///
/// Нарастающим итогом с начала года по каждому работнику:
/// - до 350 000 Br: ставка 13% (1300 bp)
/// - от 350 000 до 600 000 Br: ставка 25% (2500 bp)
/// - свыше 600 000 Br: ставка 30% (3000 bp)
///
/// Возвращает налог к уплате за текущий месяц с зачётом [previousTaxPaid].
Money calculatePersonalIncomeTaxYearly({
  required Money cumulativeYearlyIncome,
  Money previousTaxPaid = Money.zero,
  Money standardDeduction = Money.zero,
}) {
  final taxableIncome = cumulativeYearlyIncome > standardDeduction
      ? cumulativeYearlyIncome - standardDeduction
      : Money.zero;

  if (taxableIncome <= Money.zero) {
    return Money.zero;
  }

  const threshold1 = Money(35000000); // 350 000 Br
  const threshold2 = Money(60000000); // 600 000 Br

  final Money totalTax;

  if (taxableIncome <= threshold1) {
    // Весь доход облагается по ставке 13%
    totalTax = taxableIncome.percentBp(1300);
  } else if (taxableIncome <= threshold2) {
    // Первые 350 000 Br по 13%, остаток по 25%
    final tax1 = threshold1.percentBp(1300);
    final tax2 = (taxableIncome - threshold1).percentBp(2500);
    totalTax = tax1 + tax2;
  } else {
    // Первые 350 000 Br по 13%, следующие 250 000 Br по 25%, свыше 600 000 Br по 30%
    final tax1 = threshold1.percentBp(1300);
    final tax2 = (threshold2 - threshold1).percentBp(2500);
    final tax3 = (taxableIncome - threshold2).percentBp(3000);
    totalTax = tax1 + tax2 + tax3;
  }

  final taxDue = totalTax - previousTaxPaid;
  return taxDue < Money.zero ? Money.zero : taxDue;
}

/// ECONOMIC_MODEL §5.2: Подоходный налог за месяц (без перехода порога 350 000 Br).
Money calculatePersonalIncomeTaxMonthly({
  required Money monthlyIncome,
  Money standardDeduction = Money.zero,
}) {
  return calculatePersonalIncomeTaxYearly(
    cumulativeYearlyIncome: monthlyIncome,
    previousTaxPaid: Money.zero,
    standardDeduction: standardDeduction,
  );
}

/// ECONOMIC_MODEL §5.3: Взнос в ФСЗН нанимателя: 28% пенсионное + 6% социальное = 34% (3400 bp).
Money employerFszn(Money grossSalary, {int rateBp = 3400}) {
  return grossSalary.percentBp(rateBp);
}

/// ECONOMIC_MODEL §5.3: Взнос в ФСЗН работника (удерживается из зарплаты): 1% (100 bp).
Money employeeFszn(Money grossSalary, {int rateBp = 100}) {
  return grossSalary.percentBp(rateBp);
}

/// ECONOMIC_MODEL §5.3: Взнос Белгосстрах (от несчастных случаев): по умолчанию 0.6% (60 bp).
Money belgosstrakh(Money grossSalary, {int rateBp = 60}) {
  return grossSalary.percentBp(rateBp);
}

/// ECONOMIC_MODEL §5.3: Итого обязательные страховые взносы нанимателя сверх ФОТ:
/// ФСЗН (34%) + Белгосстрах (0.6%) = 34.6% (3460 bp).
Money totalEmployerSocialCharges(
  Money grossSalary, {
  int fsznRateBp = 3400,
  int belgosstrakhRateBp = 60,
}) {
  return grossSalary.percentBp(fsznRateBp + belgosstrakhRateBp);
}

/// ECONOMIC_MODEL §5.3: Полная стоимость работника для нанимателя:
/// ФОТ + 34.6% (ФСЗН 34% + Белгосстрах 0.6%).
Money totalEmployeeCost(
  Money grossSalary, {
  int fsznRateBp = 3400,
  int belgosstrakhRateBp = 60,
}) {
  return grossSalary +
      totalEmployerSocialCharges(
        grossSalary,
        fsznRateBp: fsznRateBp,
        belgosstrakhRateBp: belgosstrakhRateBp,
      );
}

/// ECONOMIC_MODEL §5.1, §5.4: Сумма к выплате работнику «на руки» (окончательный расчёт):
/// ЗП_к_выплате = Начислено - Подоходный_налог - ФСЗН_1% - Ранее_выплаченный_аванс.
Money netSalaryPayout({
  required Money grossSalary,
  required Money personalIncomeTax,
  required Money employeeFsznAmount,
  Money previousAdvance = Money.zero,
}) {
  final net =
      grossSalary - personalIncomeTax - employeeFsznAmount - previousAdvance;
  return net < Money.zero ? Money.zero : net;
}

/// ECONOMIC_MODEL §5.4: Аванс (20-го числа, по умолчанию 40% оклада).
Money advanceSalary(Money baseSalary, {int advanceRateBp = 4000}) {
  return baseSalary.percentBp(advanceRateBp);
}
