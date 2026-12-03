import '../money.dart';
import 'result.dart';

/// Результат анализа прогноза кассовых разрывов (F214).
class CashGapForecast {
  /// Имеется ли дефицит денежных средств в течение прогнозируемого периода.
  final bool hasShortfall;

  /// Максимальный размер кассового разрыва: max(0, -min(Баланс(t))).
  final Money maximumShortfall;

  /// Номер дня первого возникновения дефицита (1-based), либо null при отсутствии разрыва.
  final int? firstShortfallDayIndex;

  /// Наименьший остаток денежных средств на счетах за прогнозный период (может быть отрицательным).
  final Money lowestBalance;

  /// Конечный остаток денежных средств на конец прогнозного периода.
  final Money endingBalance;

  /// Посуточная траектория остатков денежных средств.
  final List<Money> dailyBalances;

  const CashGapForecast({
    required this.hasShortfall,
    required this.maximumShortfall,
    required this.firstShortfallDayIndex,
    required this.lowestBalance,
    required this.endingBalance,
    required this.dailyBalances,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CashGapForecast &&
          runtimeType == other.runtimeType &&
          hasShortfall == other.hasShortfall &&
          maximumShortfall == other.maximumShortfall &&
          firstShortfallDayIndex == other.firstShortfallDayIndex &&
          lowestBalance == other.lowestBalance &&
          endingBalance == other.endingBalance;

  @override
  int get hashCode => Object.hash(
    hasShortfall,
    maximumShortfall,
    firstShortfallDayIndex,
    lowestBalance,
    endingBalance,
  );

  @override
  String toString() =>
      'CashGapForecast(hasShortfall: $hasShortfall, maxGap: $maximumShortfall, '
      'firstDay: $firstShortfallDayIndex, minBalance: $lowestBalance, endBalance: $endingBalance)';
}

/// F207: Простой процент по кредиту за период:
/// Проценты = Остаток_долга * Годовая_ставка * (Дней_периода / База_дней).
///
/// Для одного виртуального дня [daysInPeriod] = 1, [baseDays] = 365 (по умолчанию в §11.7).
Money interestForPeriod({
  required Money remainingPrincipal,
  required double annualInterestRate,
  int daysInPeriod = 1,
  int baseDays = 365,
}) {
  if (remainingPrincipal <= Money.zero ||
      annualInterestRate <= 0.0 ||
      daysInPeriod <= 0 ||
      baseDays <= 0) {
    return Money.zero;
  }
  final rate = annualInterestRate * (daysInPeriod / baseDays);
  return remainingPrincipal.multiplyRate(rate);
}

/// F208: Остаток кредита: Долг_кон = Долг_нач + Новые_выдачи - Погашение_основного_долга.
Money creditEndingBalance({
  required Money openingDebt,
  Money newDisbursements = Money.zero,
  Money principalRepayments = Money.zero,
}) {
  final balance = openingDebt + newDisbursements - principalRepayments;
  return balance < Money.zero ? Money.zero : balance;
}

/// F210: Коэффициент текущей ликвидности: Ктек = Оборотные_активы / Краткосрочные_обязательства.
FormulaResult<double> currentLiquidityRatio({
  required Money currentAssets,
  required Money shortTermLiabilities,
}) {
  if (shortTermLiabilities <= Money.zero) {
    return const FormulaResult.undefined(
      'Краткосрочные обязательства должны быть строго больше 0',
    );
  }
  return FormulaResult.value(
    currentAssets.kopecks / shortTermLiabilities.kopecks,
  );
}

/// ECONOMIC_MODEL §12: Коэффициент быстрой (срочной) ликвидности:
/// Кбыстр = (Оборотные_активы - Запасы) / Краткосрочные_обязательства.
FormulaResult<double> quickLiquidityRatio({
  required Money currentAssets,
  required Money inventory,
  required Money shortTermLiabilities,
}) {
  if (shortTermLiabilities <= Money.zero) {
    return const FormulaResult.undefined(
      'Краткосрочные обязательства должны быть строго больше 0',
    );
  }
  final quickAssets = currentAssets - inventory;
  return FormulaResult.value(
    quickAssets.kopecks / shortTermLiabilities.kopecks,
  );
}

/// ECONOMIC_MODEL §12: Коэффициент абсолютной ликвидности:
/// Кабс = (Деньги + Краткосрочные_финвложения) / Краткосрочные_обязательства.
FormulaResult<double> absoluteLiquidityRatio({
  required Money cashAndEquivalents,
  Money shortTermFinancialInvestments = Money.zero,
  required Money shortTermLiabilities,
}) {
  if (shortTermLiabilities <= Money.zero) {
    return const FormulaResult.undefined(
      'Краткосрочные обязательства должны быть строго больше 0',
    );
  }
  final totalLiquid = cashAndEquivalents + shortTermFinancialInvestments;
  return FormulaResult.value(
    totalLiquid.kopecks / shortTermLiabilities.kopecks,
  );
}

/// F211: Коэффициент автономии (финансовой независимости):
/// Кавт = Собственный_капитал / Активы.
FormulaResult<double> autonomyRatio({
  required Money equity,
  required Money totalAssets,
}) {
  if (totalAssets <= Money.zero) {
    return const FormulaResult.undefined(
      'Совокупные активы должны быть строго больше 0',
    );
  }
  return FormulaResult.value(equity.kopecks / totalAssets.kopecks);
}

/// F212: Долговая нагрузка (Debt-to-Equity):
/// DebtToEquity = Общий_долг / Собственный_капитал.
FormulaResult<double> debtToEquityRatio({
  required Money totalDebt,
  required Money equity,
}) {
  if (equity <= Money.zero) {
    return const FormulaResult.undefined(
      'Собственный капитал должен быть строго больше 0 для расчёта долговой нагрузки',
    );
  }
  return FormulaResult.value(totalDebt.kopecks / equity.kopecks);
}

/// F213: Денежный запас прочности (Runway в днях):
/// Runway = Доступные_денежные_средства / Среднедневной_чистый_отток.
///
/// Определяется только при положительном чистом денежном оттоке (отрицательном денежном потоке).
FormulaResult<double> runwayDays({
  required Money availableCash,
  required Money averageDailyNetCashOutflow,
}) {
  if (averageDailyNetCashOutflow <= Money.zero) {
    return const FormulaResult.undefined(
      'Денежный запас прочности вычисляется только при чистом отрицательном денежном потоке (оттоке)',
    );
  }
  return FormulaResult.value(
    availableCash.kopecks / averageDailyNetCashOutflow.kopecks,
  );
}

/// F214, FORMULAS_AUDIT Контрпример №2: Прогноз кассового разрыва по траектории.
///
/// Баланс(0) = Деньги_сейчас;
/// Для каждого дня τ: Баланс(τ) = Баланс(τ-1) + Поступления_τ - Выплаты_τ;
/// Макс_разрыв = max(0, -min_{τ<=T} Баланс(τ)).
///
/// Проверка по КАЖДОЙ дате траектории исключает пропуск промежуточных дефицитов,
/// даже если к концу горизонта планирования средства снова поступят.
CashGapForecast forecastCashGap({
  required Money startingCash,
  required List<({Money inflow, Money outflow})> dailyCashFlows,
}) {
  var runningBalance = startingCash;
  var minBalance = startingCash;
  int? firstGapDay;
  final balances = <Money>[];

  for (var i = 0; i < dailyCashFlows.length; i++) {
    final flow = dailyCashFlows[i];
    runningBalance = runningBalance + flow.inflow - flow.outflow;
    balances.add(runningBalance);

    if (runningBalance < minBalance) {
      minBalance = runningBalance;
    }
    if (runningBalance < Money.zero && firstGapDay == null) {
      firstGapDay = i + 1; // 1-based index
    }
  }

  final maxShortfall = minBalance < Money.zero ? -minBalance : Money.zero;
  final hasGap = maxShortfall > Money.zero;

  return CashGapForecast(
    hasShortfall: hasGap,
    maximumShortfall: maxShortfall,
    firstShortfallDayIndex: firstGapDay,
    lowestBalance: minBalance,
    endingBalance: runningBalance,
    dailyBalances: balances,
  );
}

/// Курс ЭО / методика РБ (Постановление Совмина РБ № 1672):
/// Коэффициент обеспеченности собственными оборотными средствами (К2): (СК - ДА) / ОА.
FormulaResult<double> ownWorkingCapitalRatio({
  required Money equity,
  required Money nonCurrentAssets,
  required Money currentAssets,
}) {
  if (currentAssets <= Money.zero) {
    return const FormulaResult.undefined(
      'Оборотные активы должны быть строго больше 0',
    );
  }
  return FormulaResult.value(
    (equity.kopecks - nonCurrentAssets.kopecks) / currentAssets.kopecks,
  );
}

/// Курс ЭО / методика РБ (Постановление Совмина РБ № 1672):
/// Коэффициент обеспеченности обязательств активами (К3): (ДО + КО) / Активы.
FormulaResult<double> liabilitiesToAssetsRatio({
  required Money longTermLiabilities,
  required Money currentLiabilities,
  required Money totalAssets,
}) {
  if (totalAssets <= Money.zero) {
    return const FormulaResult.undefined(
      'Совокупные активы должны быть строго больше 0',
    );
  }
  return FormulaResult.value(
    (longTermLiabilities.kopecks + currentLiabilities.kopecks) /
        totalAssets.kopecks,
  );
}

/// Курс ЭО / методика РБ: Коэффициент манёвренности собственного капитала: (СК - ДА) / СК.
FormulaResult<double> equityManeuverabilityRatio({
  required Money equity,
  required Money nonCurrentAssets,
}) {
  if (equity <= Money.zero) {
    return const FormulaResult.undefined(
      'Собственный капитал должен быть строго больше 0',
    );
  }
  return FormulaResult.value(
    (equity.kopecks - nonCurrentAssets.kopecks) / equity.kopecks,
  );
}

/// Курс ЭО / методика РБ: Эффект финансового рычага (ЭФР, в процентных пунктах):
/// ЭФР = (1 - t) * (ROA_EBIT - r) * (ЗК / СК).
FormulaResult<double> financialLeverageEffect({
  required double economicReturnOnAssetsAnnualPercent,
  required double averageDebtInterestRateAnnualPercent,
  required double incomeTaxRate,
  required Money totalDebt,
  required Money equity,
}) {
  if (equity <= Money.zero) {
    return const FormulaResult.undefined(
      'Собственный капитал должен быть строго больше 0 для расчёта ЭФР',
    );
  }
  if (incomeTaxRate < 0.0 || incomeTaxRate > 1.0) {
    return const FormulaResult.undefined(
      'Ставка налога на прибыль должна быть в диапазоне [0..1]',
    );
  }
  final taxShield = 1.0 - incomeTaxRate;
  final differential =
      economicReturnOnAssetsAnnualPercent -
      averageDebtInterestRateAnnualPercent;
  final leverageArm = totalDebt.kopecks / equity.kopecks;
  return FormulaResult.value(taxShield * differential * leverageArm);
}

/// Курс ЭО / методика РБ: Коэффициент покрытия процентов (ICR): EBIT / Проценты.
FormulaResult<double> interestCoverageRatio({
  required Money operatingProfit,
  required Money interestExpense,
}) {
  if (interestExpense <= Money.zero) {
    return const FormulaResult.undefined(
      'Процентные расходы должны быть строго больше 0',
    );
  }
  return FormulaResult.value(operatingProfit.kopecks / interestExpense.kopecks);
}
