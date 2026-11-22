import '../money.dart';

/// Настройки кризисных условий и неплатёжеспособности (§9, §10).
class CrisisSettings {
  /// Число дней непрерывной просрочки обязательных платежей до финансового краха (90 дней).
  final int daysOverdueBeforeCrash;

  /// Порог накопленной суммы просрочки (10 000 Br).
  final Money overdueThresholdAmount;

  /// Дневная пеня за просрочку платежей как доля ставки рефинансирования (1/360).
  final double penaltyDailyRateFraction;

  const CrisisSettings({
    this.daysOverdueBeforeCrash = 90,
    this.overdueThresholdAmount = const Money(1000000),
    this.penaltyDailyRateFraction = 1.0 / 360.0,
  });

  CrisisSettings copyWith({
    int? daysOverdueBeforeCrash,
    Money? overdueThresholdAmount,
    double? penaltyDailyRateFraction,
  }) => CrisisSettings(
    daysOverdueBeforeCrash:
        daysOverdueBeforeCrash ?? this.daysOverdueBeforeCrash,
    overdueThresholdAmount:
        overdueThresholdAmount ?? this.overdueThresholdAmount,
    penaltyDailyRateFraction:
        penaltyDailyRateFraction ?? this.penaltyDailyRateFraction,
  );

  Map<String, dynamic> toJson() => {
    'daysOverdueBeforeCrash': daysOverdueBeforeCrash,
    'overdueThresholdAmount': overdueThresholdAmount.kopecks,
    'penaltyDailyRateFraction': penaltyDailyRateFraction,
  };

  factory CrisisSettings.fromJson(Map<String, dynamic> json) {
    return CrisisSettings(
      daysOverdueBeforeCrash: json['daysOverdueBeforeCrash'] as int? ?? 90,
      overdueThresholdAmount: Money(
        json['overdueThresholdAmount'] as int? ?? 1000000,
      ),
      penaltyDailyRateFraction:
          (json['penaltyDailyRateFraction'] as num?)?.toDouble() ??
          (1.0 / 360.0),
    );
  }
}
