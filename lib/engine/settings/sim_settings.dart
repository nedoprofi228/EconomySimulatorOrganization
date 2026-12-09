import '../money.dart';
import 'crisis_settings.dart';
import 'depreciation_settings.dart';
import 'payroll_settings.dart';
import 'realism_settings.dart';
import 'tax_settings.dart';

/// Настройки времени и скорости симуляции (§10).
class TimeSettings {
  final int dayDurationSeconds;
  final bool pauseOnEvents;
  final bool pauseOnCashGap;
  final bool pauseOnOverdue;
  final bool restoreSpeedAfterDecision;

  const TimeSettings({
    this.dayDurationSeconds = 8,
    this.pauseOnEvents = true,
    this.pauseOnCashGap = true,
    this.pauseOnOverdue = true,
    this.restoreSpeedAfterDecision = true,
  });

  TimeSettings copyWith({
    int? dayDurationSeconds,
    bool? pauseOnEvents,
    bool? pauseOnCashGap,
    bool? pauseOnOverdue,
    bool? restoreSpeedAfterDecision,
  }) => TimeSettings(
    dayDurationSeconds: dayDurationSeconds ?? this.dayDurationSeconds,
    pauseOnEvents: pauseOnEvents ?? this.pauseOnEvents,
    pauseOnCashGap: pauseOnCashGap ?? this.pauseOnCashGap,
    pauseOnOverdue: pauseOnOverdue ?? this.pauseOnOverdue,
    restoreSpeedAfterDecision:
        restoreSpeedAfterDecision ?? this.restoreSpeedAfterDecision,
  );

  Map<String, dynamic> toJson() => {
    'dayDurationSeconds': dayDurationSeconds,
    'pauseOnEvents': pauseOnEvents,
    'pauseOnCashGap': pauseOnCashGap,
    'pauseOnOverdue': pauseOnOverdue,
    'restoreSpeedAfterDecision': restoreSpeedAfterDecision,
  };

  factory TimeSettings.fromJson(Map<String, dynamic> json) => TimeSettings(
    dayDurationSeconds: json['dayDurationSeconds'] as int? ?? 8,
    pauseOnEvents: json['pauseOnEvents'] as bool? ?? true,
    pauseOnCashGap: json['pauseOnCashGap'] as bool? ?? true,
    pauseOnOverdue: json['pauseOnOverdue'] as bool? ?? true,
    restoreSpeedAfterDecision:
        json['restoreSpeedAfterDecision'] as bool? ?? true,
  );
}

/// Настройки среды симуляции: случайность, инфляция, шум (§10).
class SimulationEnvSettings {
  final int? seed;
  final double demandNoise;
  final double eventFrequency;
  final double purchaseInflationYearly;

  const SimulationEnvSettings({
    this.seed = 42,
    this.demandNoise = 0.08,
    this.eventFrequency = 1.0,
    this.purchaseInflationYearly = 0.06,
  });

  Map<String, dynamic> toJson() => {
    'seed': seed,
    'demandNoise': demandNoise,
    'eventFrequency': eventFrequency,
    'purchaseInflationYearly': purchaseInflationYearly,
  };

  SimulationEnvSettings copyWith({
    int? seed,
    double? demandNoise,
    double? eventFrequency,
    double? purchaseInflationYearly,
  }) => SimulationEnvSettings(
    seed: seed ?? this.seed,
    demandNoise: demandNoise ?? this.demandNoise,
    eventFrequency: eventFrequency ?? this.eventFrequency,
    purchaseInflationYearly:
        purchaseInflationYearly ?? this.purchaseInflationYearly,
  );

  factory SimulationEnvSettings.fromJson(Map<String, dynamic> json) =>
      SimulationEnvSettings(
        seed: json['seed'] as int?,
        demandNoise: (json['demandNoise'] as num?)?.toDouble() ?? 0.08,
        eventFrequency: (json['eventFrequency'] as num?)?.toDouble() ?? 1.0,
        purchaseInflationYearly:
            (json['purchaseInflationYearly'] as num?)?.toDouble() ?? 0.06,
      );
}

/// Настройки отображения валюты (§10).
class CurrencySettings {
  final String symbol;

  const CurrencySettings({this.symbol = 'Br'});

  CurrencySettings copyWith({String? symbol}) =>
      CurrencySettings(symbol: symbol ?? this.symbol);

  Map<String, dynamic> toJson() => {'symbol': symbol};

  factory CurrencySettings.fromJson(Map<String, dynamic> json) =>
      CurrencySettings(symbol: json['symbol'] as String? ?? 'Br');
}

/// Настройки учётной политики (§10).
class AccountingSettings {
  final String inventoryValuation;
  final String costingMethod;

  const AccountingSettings({
    this.inventoryValuation = 'average',
    this.costingMethod = 'direct_costing',
  });

  AccountingSettings copyWith({
    String? inventoryValuation,
    String? costingMethod,
  }) => AccountingSettings(
    inventoryValuation: inventoryValuation ?? this.inventoryValuation,
    costingMethod: costingMethod ?? this.costingMethod,
  );

  Map<String, dynamic> toJson() => {
    'inventoryValuation': inventoryValuation,
    'costingMethod': costingMethod,
  };

  factory AccountingSettings.fromJson(Map<String, dynamic> json) =>
      AccountingSettings(
        inventoryValuation: json['inventoryValuation'] as String? ?? 'average',
        costingMethod: json['costingMethod'] as String? ?? 'direct_costing',
      );
}

/// Настройки финансовых параметров предприятия (§10).
class FinanceSettings {
  final double refinancingRate;
  final Money overdraftLimit;
  final double overdraftRate;

  const FinanceSettings({
    this.refinancingRate = 0.0925,
    this.overdraftLimit = const Money(1000000),
    this.overdraftRate = 0.16,
  });

  FinanceSettings copyWith({
    double? refinancingRate,
    Money? overdraftLimit,
    double? overdraftRate,
  }) => FinanceSettings(
    refinancingRate: refinancingRate ?? this.refinancingRate,
    overdraftLimit: overdraftLimit ?? this.overdraftLimit,
    overdraftRate: overdraftRate ?? this.overdraftRate,
  );

  Map<String, dynamic> toJson() => {
    'refinancingRate': refinancingRate,
    'overdraftLimit': overdraftLimit.kopecks,
    'overdraftRate': overdraftRate,
  };

  factory FinanceSettings.fromJson(Map<String, dynamic> json) =>
      FinanceSettings(
        refinancingRate:
            (json['refinancingRate'] as num?)?.toDouble() ?? 0.0925,
        overdraftLimit: Money(json['overdraftLimit'] as int? ?? 1000000),
        overdraftRate: (json['overdraftRate'] as num?)?.toDouble() ?? 0.16,
      );
}

/// Корневой объект конфигурации и настроек модели (§10).
class SimSettings {
  final TimeSettings time;
  final SimulationEnvSettings simulation;
  final CurrencySettings currency;
  final TaxSettings tax;
  final PayrollSettings payroll;
  final DepreciationSettings depreciation;
  final AccountingSettings accounting;
  final FinanceSettings finance;
  final CrisisSettings crisis;
  final RealismSettings realism;

  const SimSettings({
    required this.time,
    required this.simulation,
    required this.currency,
    required this.tax,
    required this.payroll,
    required this.depreciation,
    required this.accounting,
    required this.finance,
    required this.crisis,
    this.realism = const RealismSettings.textbook(),
  });

  /// Создаёт конфигурацию по умолчанию со всеми параметрами из ECONOMIC_MODEL.md §10.
  factory SimSettings.defaults() {
    return const SimSettings(
      time: TimeSettings(),
      simulation: SimulationEnvSettings(),
      currency: CurrencySettings(),
      tax: TaxSettings(),
      payroll: PayrollSettings(),
      depreciation: DepreciationSettings(),
      accounting: AccountingSettings(),
      finance: FinanceSettings(),
      crisis: CrisisSettings(),
      realism: RealismSettings.textbook(),
    );
  }

  /// Создаёт конфигурацию режима «Живое предприятие» (§1).
  factory SimSettings.realistic() {
    return const SimSettings(
      time: TimeSettings(),
      simulation: SimulationEnvSettings(eventFrequency: 1.5),
      currency: CurrencySettings(),
      tax: TaxSettings(),
      payroll: PayrollSettings(),
      depreciation: DepreciationSettings(),
      accounting: AccountingSettings(),
      finance: FinanceSettings(),
      crisis: CrisisSettings(),
      realism: RealismSettings.realistic(),
    );
  }

  /// Создаёт конфигурацию режима «Жёсткий» (§1).
  factory SimSettings.hard() {
    return const SimSettings(
      time: TimeSettings(),
      simulation: SimulationEnvSettings(
        demandNoise: 0.12,
        eventFrequency: 1.8,
        purchaseInflationYearly: 0.12,
      ),
      currency: CurrencySettings(),
      tax: TaxSettings(),
      payroll: PayrollSettings(),
      depreciation: DepreciationSettings(),
      accounting: AccountingSettings(),
      finance: FinanceSettings(),
      crisis: CrisisSettings(),
      realism: RealismSettings.hard(),
    );
  }

  SimSettings copyWith({
    TimeSettings? time,
    SimulationEnvSettings? simulation,
    CurrencySettings? currency,
    TaxSettings? tax,
    PayrollSettings? payroll,
    DepreciationSettings? depreciation,
    AccountingSettings? accounting,
    FinanceSettings? finance,
    CrisisSettings? crisis,
    RealismSettings? realism,
  }) => SimSettings(
    time: time ?? this.time,
    simulation: simulation ?? this.simulation,
    currency: currency ?? this.currency,
    tax: tax ?? this.tax,
    payroll: payroll ?? this.payroll,
    depreciation: depreciation ?? this.depreciation,
    accounting: accounting ?? this.accounting,
    finance: finance ?? this.finance,
    crisis: crisis ?? this.crisis,
    realism: realism ?? this.realism,
  );

  Map<String, dynamic> toJson() => {
    'time': time.toJson(),
    'simulation': simulation.toJson(),
    'currency': currency.toJson(),
    'tax': tax.toJson(),
    'payroll': payroll.toJson(),
    'depreciation': depreciation.toJson(),
    'accounting': accounting.toJson(),
    'finance': finance.toJson(),
    'crisis': crisis.toJson(),
    'realism': realism.toJson(),
  };

  factory SimSettings.fromJson(Map<String, dynamic> json) {
    return SimSettings(
      time: TimeSettings.fromJson(
        json['time'] as Map<String, dynamic>? ?? const {},
      ),
      simulation: SimulationEnvSettings.fromJson(
        json['simulation'] as Map<String, dynamic>? ?? const {},
      ),
      currency: CurrencySettings.fromJson(
        json['currency'] as Map<String, dynamic>? ?? const {},
      ),
      tax: TaxSettings.fromJson(
        json['tax'] as Map<String, dynamic>? ?? const {},
      ),
      payroll: PayrollSettings.fromJson(
        json['payroll'] as Map<String, dynamic>? ?? const {},
      ),
      depreciation: DepreciationSettings.fromJson(
        json['depreciation'] as Map<String, dynamic>? ?? const {},
      ),
      accounting: AccountingSettings.fromJson(
        json['accounting'] as Map<String, dynamic>? ?? const {},
      ),
      finance: FinanceSettings.fromJson(
        json['finance'] as Map<String, dynamic>? ?? const {},
      ),
      crisis: CrisisSettings.fromJson(
        json['crisis'] as Map<String, dynamic>? ?? const {},
      ),
      realism: json['realism'] is Map<String, dynamic>
          ? RealismSettings.fromJson(json['realism'] as Map<String, dynamic>)
          : const RealismSettings.textbook(),
    );
  }
}
