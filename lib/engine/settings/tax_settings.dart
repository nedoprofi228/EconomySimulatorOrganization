import '../money.dart';

/// Настройки налогообложения предприятия (§3, §4, §10).
class TaxSettings {
  /// Включён ли НДС (false = цены без НДС, налога нет).
  final bool isVatEnabled;

  /// Пониженная ставка НДС на базовые продукты (хлеб, мука, масло) в базисных пунктах (10% = 1000 bp).
  final int vatRateReducedBp;

  /// Стандартная ставка НДС (20% = 2000 bp).
  final int vatRateStandardBp;

  /// День уплаты НДС в месяце, следующем за налоговым периодом (22-е число).
  final int vatPaymentDay;

  /// Отчётный период по НДС: квартал (true) или месяц (false).
  final bool vatPeriodQuarter;

  /// Стандартная ставка налога на прибыль в базисных пунктах (20% = 2000 bp).
  final int incomeTaxRateBp;

  /// Повышенная ставка налога на прибыль (25% = 2500 bp) для базы свыше 25 млн Br.
  final int incomeTaxHighRateBp;

  /// Порог для применения повышенной ставки налога на прибыль (25 000 000 Br).
  final Money incomeTaxHighThreshold;

  /// Включён ли перенос убытков прошлых лет.
  final bool lossCarryforward;

  /// Налоговый режим ('general' — общий, 'usn' — УСН).
  final String taxSystem;

  const TaxSettings({
    this.isVatEnabled = true,
    this.vatRateReducedBp = 1000,
    this.vatRateStandardBp = 2000,
    this.vatPaymentDay = 22,
    this.vatPeriodQuarter = true,
    this.incomeTaxRateBp = 2000,
    this.incomeTaxHighRateBp = 2500,
    this.incomeTaxHighThreshold = const Money(2500000000),
    this.lossCarryforward = true,
    this.taxSystem = 'general',
  });

  TaxSettings copyWith({
    bool? isVatEnabled,
    int? vatRateReducedBp,
    int? vatRateStandardBp,
    int? vatPaymentDay,
    bool? vatPeriodQuarter,
    int? incomeTaxRateBp,
    int? incomeTaxHighRateBp,
    Money? incomeTaxHighThreshold,
    bool? lossCarryforward,
    String? taxSystem,
  }) => TaxSettings(
    isVatEnabled: isVatEnabled ?? this.isVatEnabled,
    vatRateReducedBp: vatRateReducedBp ?? this.vatRateReducedBp,
    vatRateStandardBp: vatRateStandardBp ?? this.vatRateStandardBp,
    vatPaymentDay: vatPaymentDay ?? this.vatPaymentDay,
    vatPeriodQuarter: vatPeriodQuarter ?? this.vatPeriodQuarter,
    incomeTaxRateBp: incomeTaxRateBp ?? this.incomeTaxRateBp,
    incomeTaxHighRateBp: incomeTaxHighRateBp ?? this.incomeTaxHighRateBp,
    incomeTaxHighThreshold:
        incomeTaxHighThreshold ?? this.incomeTaxHighThreshold,
    lossCarryforward: lossCarryforward ?? this.lossCarryforward,
    taxSystem: taxSystem ?? this.taxSystem,
  );

  Map<String, dynamic> toJson() => {
    'isVatEnabled': isVatEnabled,
    'vatRateReducedBp': vatRateReducedBp,
    'vatRateStandardBp': vatRateStandardBp,
    'vatPaymentDay': vatPaymentDay,
    'vatPeriodQuarter': vatPeriodQuarter,
    'incomeTaxRateBp': incomeTaxRateBp,
    'incomeTaxHighRateBp': incomeTaxHighRateBp,
    'incomeTaxHighThreshold': incomeTaxHighThreshold.kopecks,
    'lossCarryforward': lossCarryforward,
    'taxSystem': taxSystem,
  };

  factory TaxSettings.fromJson(Map<String, dynamic> json) {
    return TaxSettings(
      isVatEnabled: json['isVatEnabled'] as bool? ?? true,
      vatRateReducedBp: json['vatRateReducedBp'] as int? ?? 1000,
      vatRateStandardBp: json['vatRateStandardBp'] as int? ?? 2000,
      vatPaymentDay: json['vatPaymentDay'] as int? ?? 22,
      vatPeriodQuarter: json['vatPeriodQuarter'] as bool? ?? true,
      incomeTaxRateBp: json['incomeTaxRateBp'] as int? ?? 2000,
      incomeTaxHighRateBp: json['incomeTaxHighRateBp'] as int? ?? 2500,
      incomeTaxHighThreshold: Money(
        json['incomeTaxHighThreshold'] as int? ?? 2500000000,
      ),
      lossCarryforward: json['lossCarryforward'] as bool? ?? true,
      taxSystem: json['taxSystem'] as String? ?? 'general',
    );
  }
}
