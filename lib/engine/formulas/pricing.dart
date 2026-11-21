import '../money.dart';
import 'result.dart';

/// ECONOMIC_MODEL §12: Затратная цена: Ц = С * (1 + R).
///
/// [unitCost] — себестоимость единицы продукции (C).
/// [markupRate] — норма рентабельности к затратам (R в долях, например 0.25 для 25%).
Money costPlusPrice({required Money unitCost, required double markupRate}) {
  return unitCost.multiplyRate(1.0 + markupRate);
}

/// ECONOMIC_MODEL §12: Наценка к себестоимости: Наценка_% = (Ц - С) / С * 100.
FormulaResult<double> markupPercentage({
  required Money price,
  required Money unitCost,
}) {
  if (unitCost <= Money.zero) {
    return const FormulaResult.undefined(
      'Себестоимость должна быть строго больше 0',
    );
  }
  return FormulaResult.value(
    (price.kopecks - unitCost.kopecks) / unitCost.kopecks * 100.0,
  );
}

/// F197: Точечная эластичность спроса по цене (приближение):
/// Ep = (ΔQ / Q) / (ΔP / P).
FormulaResult<double> pointElasticity({
  required double deltaQ,
  required double baseQ,
  required Money deltaP,
  required Money baseP,
}) {
  if (baseQ <= 0) {
    return const FormulaResult.undefined(
      'Базовый спрос должен быть строго больше 0',
    );
  }
  if (baseP <= Money.zero) {
    return const FormulaResult.undefined(
      'Базовая цена должна быть строго больше 0',
    );
  }
  if (deltaP == Money.zero) {
    return const FormulaResult.undefined(
      'Изменение цены ΔP не должно быть равно 0',
    );
  }
  final relQ = deltaQ / baseQ;
  final relP = deltaP.kopecks / baseP.kopecks;
  return FormulaResult.value(relQ / relP);
}

/// ECONOMIC_MODEL §12: Дуговая эластичность спроса:
/// E = ((Q₂ - Q₁) / (Q₂ + Q₁)) / ((Ц₂ - Ц₁) / (Ц₂ + Ц₁)).
FormulaResult<double> arcElasticity({
  required int q1,
  required int q2,
  required Money p1,
  required Money p2,
}) {
  final sumQ = q1 + q2;
  if (sumQ <= 0) {
    return const FormulaResult.undefined(
      'Суммарный объём спроса (Q1 + Q2) должен быть больше 0',
    );
  }
  final sumP = p1 + p2;
  if (sumP <= Money.zero) {
    return const FormulaResult.undefined(
      'Сумма цен (P1 + P2) должна быть больше 0',
    );
  }
  final diffP = p2 - p1;
  if (diffP == Money.zero) {
    return const FormulaResult.undefined('Цены P1 и P2 должны различаться');
  }

  final numQ = (q2 - q1) / sumQ;
  final denP = diffP.kopecks / sumP.kopecks;
  return FormulaResult.value(numQ / denP);
}

/// F196, F197, ECONOMIC_MODEL §7: Модель линейной кривой спроса Q(Ц) = a - b * Ц.
///
/// Калибруется через опорную точку (Q₀, Ц₀) и эластичность E:
/// b = -E * Q₀ / Ц₀, a = Q₀ + b * Ц₀.
class LinearDemandCurve {
  /// Коэффициент сдвига (максимальный гипотетический спрос при нулевой цене).
  final double a;

  /// Чувствительность спроса к цене (штук на рубль цены).
  final double b;

  const LinearDemandCurve({required this.a, required this.b});

  /// Калибровка параметров линейного спроса через опорную точку (Q₀, Ц₀) и эластичность E.
  static FormulaResult<LinearDemandCurve> fromReferencePoint({
    required int q0,
    required Money p0,
    required double elasticity,
  }) {
    if (q0 <= 0) {
      return const FormulaResult.undefined(
        'Опорный объём спроса Q0 должен быть строго больше 0',
      );
    }
    if (p0 <= Money.zero) {
      return const FormulaResult.undefined(
        'Опорная цена P0 должна быть строго больше 0',
      );
    }

    final p0Byn = p0.toByn();
    final bParam = -elasticity * q0 / p0Byn;
    final aParam = q0 + bParam * p0Byn;

    return FormulaResult.value(LinearDemandCurve(a: aParam, b: bParam));
  }

  /// Непрерывный спрос при заданной цене (без ограничений).
  double rawDemand(Money price) {
    return a - b * price.toByn();
  }

  /// Целочисленный неотрицательный спрос при заданной цене.
  int discreteDemand(Money price) {
    final d = rawDemand(price).round();
    return d < 0 ? 0 : d;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LinearDemandCurve &&
          runtimeType == other.runtimeType &&
          a == other.a &&
          b == other.b;

  @override
  int get hashCode => Object.hash(a, b);

  @override
  String toString() => 'LinearDemandCurve(a: $a, b: $b)';
}

/// F218: Индекс экономического показателя: I_x = Xтек / Xбаз.
FormulaResult<double> economicIndex({
  required Money current,
  required Money base,
}) {
  if (base <= Money.zero) {
    return const FormulaResult.undefined(
      'Базовое значение должно быть строго больше 0',
    );
  }
  return FormulaResult.value(current.kopecks / base.kopecks);
}

/// F218: Темп роста показателя: Темп_роста_% = I_x * 100.
FormulaResult<double> growthRate({
  required Money current,
  required Money base,
}) {
  final idx = economicIndex(current: current, base: base);
  return idx.map((i) => i * 100.0);
}

/// F218: Темп прироста показателя: Темп_прироста_% = (I_x - 1) * 100.
FormulaResult<double> increaseRate({
  required Money current,
  required Money base,
}) {
  final idx = economicIndex(current: current, base: base);
  return idx.map((i) => (i - 1.0) * 100.0);
}

/// F218: Индекс числового (неденежного) показателя: I_x = Xтек / Xбаз.
FormulaResult<double> economicIndexNum({
  required num current,
  required num base,
}) {
  if (base <= 0) {
    return const FormulaResult.undefined(
      'Базовое значение должно быть строго больше 0',
    );
  }
  return FormulaResult.value(current.toDouble() / base.toDouble());
}

/// F218: Темп роста числового показателя: Темп_роста_% = (Xтек / Xбаз) * 100.
FormulaResult<double> growthRateNum({required num current, required num base}) {
  final idx = economicIndexNum(current: current, base: base);
  return idx.map((i) => i * 100.0);
}

/// F218: Темп прироста числового показателя: Темп_прироста_% = (Xтек / Xбаз - 1) * 100.
FormulaResult<double> increaseRateNum({
  required num current,
  required num base,
}) {
  final idx = economicIndexNum(current: current, base: base);
  return idx.map((i) => (i - 1.0) * 100.0);
}

/// F196: Учебная функция суточного спроса с учётом факторов календаря, репутации и шума (§7).
///
/// Q = max(0, round((a - b * Price) * K_dow * K_season * K_holiday * K_reputation * (1 + noise)))
int calculateDailyDemand({
  required LinearDemandCurve demandCurve,
  required Money price,
  required double dayOfWeekCoeff,
  required double seasonCoeff,
  required double holidayCoeff,
  double reputationCoeff = 1.0,
  double noise = 0.0,
}) {
  final base = demandCurve.rawDemand(price);
  if (base <= 0.0) return 0;

  final totalCoeff =
      dayOfWeekCoeff *
      seasonCoeff *
      holidayCoeff *
      reputationCoeff *
      (1.0 + noise);

  final result = (base * totalCoeff).round();
  return result > 0 ? result : 0;
}

/// Коэффициенты спроса по дням недели (§7):
/// Пн 0,90 · Вт 0,95 · Ср 0,95 · Чт 1,00 · Пт 1,10 · Сб 1,15 · Вс 1,00.
double dayOfWeekDemandCoeff(int dayOfWeek) {
  switch (dayOfWeek) {
    case 1:
      return 0.90;
    case 2:
    case 3:
      return 0.95;
    case 4:
      return 1.00;
    case 5:
      return 1.10;
    case 6:
      return 1.15;
    case 7:
      return 1.00;
    default:
      return 1.00;
  }
}

/// Коэффициенты спроса по сезонам (§7):
/// Январь 0,95, июль–август 0,92, декабрь 1,08, остальные месяцы 1,00.
double seasonDemandCoeff(int month) {
  switch (month) {
    case 1:
      return 0.95;
    case 7:
    case 8:
      return 0.92;
    case 12:
      return 1.08;
    default:
      return 1.00;
  }
}

/// Коэффициент спроса накануне праздников (§7): x1.2 при isPreHoliday.
double holidayDemandCoeff(bool isPreHoliday) {
  return isPreHoliday ? 1.2 : 1.0;
}
