import '../money.dart';

/// Настройки оплаты труда, ФОТ и отчислений (§5, §10).
class PayrollSettings {
  /// День выплаты аванса (20-е число).
  final int advanceDay;

  /// Доля оклада, выплачиваемая в качестве аванса (40% = 0.40).
  final double advanceShare;

  /// День окончательного расчёта по заработной плате за прошлый месяц (5-е число).
  final int settlementDay;

  /// Доплата за работу в ночное время (20% = 0.20).
  final double nightShiftBonus;

  /// Коэффициент оплаты за работу в праздничные дни (двойная оплата = 2.0).
  final double holidayMultiplier;

  /// Минимальная заработная плата в РБ с 01.01.2026 (858.00 Br).
  final Money minSalary;

  /// Взнос в ФСЗН нанимателя: пенсионное страхование (28% = 2800 bp).
  final int fsznEmployerPensionBp;

  /// Взнос в ФСЗН нанимателя: социальное страхование (6% = 600 bp).
  final int fsznEmployerSocialBp;

  /// Взнос в ФСЗН, удерживаемый с работника: пенсионное страхование (1% = 100 bp).
  final int fsznEmployeeBp;

  /// Страховой взнос в Белгосстрах от несчастных случаев (0,6% = 60 bp).
  final int belgosstrakhBp;

  /// Первый порог прогрессивной шкалы подоходного налога (350 000 Br в год).
  final Money pitThreshold1;

  /// Второй порог прогрессивной шкалы подоходного налога (600 000 Br в год).
  final Money pitThreshold2;

  /// Базовая ставка подоходного налога до 350 000 Br (13% = 1300 bp).
  final int pitRateBaseBp;

  /// Промежуточная ставка подоходного налога от 350 000 до 600 000 Br (25% = 2500 bp).
  final int pitRateMidBp;

  /// Повышенная ставка подоходного налога свыше 600 000 Br (30% = 3000 bp).
  final int pitRateHighBp;

  /// Включён ли стандартный налоговый вычет.
  final bool standardDeductionEnabled;

  const PayrollSettings({
    this.advanceDay = 20,
    this.advanceShare = 0.40,
    this.settlementDay = 5,
    this.nightShiftBonus = 0.20,
    this.holidayMultiplier = 2.0,
    this.minSalary = const Money(85800),
    this.fsznEmployerPensionBp = 2800,
    this.fsznEmployerSocialBp = 600,
    this.fsznEmployeeBp = 100,
    this.belgosstrakhBp = 60,
    this.pitThreshold1 = const Money(35000000),
    this.pitThreshold2 = const Money(60000000),
    this.pitRateBaseBp = 1300,
    this.pitRateMidBp = 2500,
    this.pitRateHighBp = 3000,
    this.standardDeductionEnabled = false,
  });

  PayrollSettings copyWith({
    int? advanceDay,
    double? advanceShare,
    int? settlementDay,
    double? nightShiftBonus,
    double? holidayMultiplier,
    Money? minSalary,
    int? fsznEmployerPensionBp,
    int? fsznEmployerSocialBp,
    int? fsznEmployeeBp,
    int? belgosstrakhBp,
    Money? pitThreshold1,
    Money? pitThreshold2,
    int? pitRateBaseBp,
    int? pitRateMidBp,
    int? pitRateHighBp,
    bool? standardDeductionEnabled,
  }) => PayrollSettings(
    advanceDay: advanceDay ?? this.advanceDay,
    advanceShare: advanceShare ?? this.advanceShare,
    settlementDay: settlementDay ?? this.settlementDay,
    nightShiftBonus: nightShiftBonus ?? this.nightShiftBonus,
    holidayMultiplier: holidayMultiplier ?? this.holidayMultiplier,
    minSalary: minSalary ?? this.minSalary,
    fsznEmployerPensionBp: fsznEmployerPensionBp ?? this.fsznEmployerPensionBp,
    fsznEmployerSocialBp: fsznEmployerSocialBp ?? this.fsznEmployerSocialBp,
    fsznEmployeeBp: fsznEmployeeBp ?? this.fsznEmployeeBp,
    belgosstrakhBp: belgosstrakhBp ?? this.belgosstrakhBp,
    pitThreshold1: pitThreshold1 ?? this.pitThreshold1,
    pitThreshold2: pitThreshold2 ?? this.pitThreshold2,
    pitRateBaseBp: pitRateBaseBp ?? this.pitRateBaseBp,
    pitRateMidBp: pitRateMidBp ?? this.pitRateMidBp,
    pitRateHighBp: pitRateHighBp ?? this.pitRateHighBp,
    standardDeductionEnabled:
        standardDeductionEnabled ?? this.standardDeductionEnabled,
  );

  Map<String, dynamic> toJson() => {
    'advanceDay': advanceDay,
    'advanceShare': advanceShare,
    'settlementDay': settlementDay,
    'nightShiftBonus': nightShiftBonus,
    'holidayMultiplier': holidayMultiplier,
    'minSalary': minSalary.kopecks,
    'fsznEmployerPensionBp': fsznEmployerPensionBp,
    'fsznEmployerSocialBp': fsznEmployerSocialBp,
    'fsznEmployeeBp': fsznEmployeeBp,
    'belgosstrakhBp': belgosstrakhBp,
    'pitThreshold1': pitThreshold1.kopecks,
    'pitThreshold2': pitThreshold2.kopecks,
    'pitRateBaseBp': pitRateBaseBp,
    'pitRateMidBp': pitRateMidBp,
    'pitRateHighBp': pitRateHighBp,
    'standardDeductionEnabled': standardDeductionEnabled,
  };

  factory PayrollSettings.fromJson(Map<String, dynamic> json) {
    return PayrollSettings(
      advanceDay: json['advanceDay'] as int? ?? 20,
      advanceShare: (json['advanceShare'] as num?)?.toDouble() ?? 0.40,
      settlementDay: json['settlementDay'] as int? ?? 5,
      nightShiftBonus: (json['nightShiftBonus'] as num?)?.toDouble() ?? 0.20,
      holidayMultiplier: (json['holidayMultiplier'] as num?)?.toDouble() ?? 2.0,
      minSalary: Money(json['minSalary'] as int? ?? 85800),
      fsznEmployerPensionBp: json['fsznEmployerPensionBp'] as int? ?? 2800,
      fsznEmployerSocialBp: json['fsznEmployerSocialBp'] as int? ?? 600,
      fsznEmployeeBp: json['fsznEmployeeBp'] as int? ?? 100,
      belgosstrakhBp: json['belgosstrakhBp'] as int? ?? 60,
      pitThreshold1: Money(json['pitThreshold1'] as int? ?? 35000000),
      pitThreshold2: Money(json['pitThreshold2'] as int? ?? 60000000),
      pitRateBaseBp: json['pitRateBaseBp'] as int? ?? 1300,
      pitRateMidBp: json['pitRateMidBp'] as int? ?? 2500,
      pitRateHighBp: json['pitRateHighBp'] as int? ?? 3000,
      standardDeductionEnabled:
          json['standardDeductionEnabled'] as bool? ?? false,
    );
  }
}
