import '../money.dart';

/// Настройки амортизации основных средств (§6, §10).
class DepreciationSettings {
  /// Порог стоимости для признания объекта основным средством (2 000 Br по умолчанию).
  /// Дешевле — материалы, списываемые в расходы при вводе.
  final Money fixedAssetThreshold;

  /// Метод амортизации по умолчанию ('linear', 'syd', 'declining_balance', 'productive').
  final String defaultMethod;

  /// Коэффициент ускорения для метода уменьшаемого остатка (Куск по умолчанию 2.0).
  final double acceleratedCoefficient;

  const DepreciationSettings({
    this.fixedAssetThreshold = const Money(200000),
    this.defaultMethod = 'linear',
    this.acceleratedCoefficient = 2.0,
  });

  DepreciationSettings copyWith({
    Money? fixedAssetThreshold,
    String? defaultMethod,
    double? acceleratedCoefficient,
  }) => DepreciationSettings(
    fixedAssetThreshold: fixedAssetThreshold ?? this.fixedAssetThreshold,
    defaultMethod: defaultMethod ?? this.defaultMethod,
    acceleratedCoefficient:
        acceleratedCoefficient ?? this.acceleratedCoefficient,
  );

  Map<String, dynamic> toJson() => {
    'fixedAssetThreshold': fixedAssetThreshold.kopecks,
    'defaultMethod': defaultMethod,
    'acceleratedCoefficient': acceleratedCoefficient,
  };

  factory DepreciationSettings.fromJson(Map<String, dynamic> json) {
    return DepreciationSettings(
      fixedAssetThreshold: Money(json['fixedAssetThreshold'] as int? ?? 200000),
      defaultMethod: json['defaultMethod'] as String? ?? 'linear',
      acceleratedCoefficient:
          (json['acceleratedCoefficient'] as num?)?.toDouble() ?? 2.0,
    );
  }
}
