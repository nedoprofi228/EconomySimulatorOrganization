import '../calendar.dart';
import '../money.dart';

/// Состояние единицы основных средств (оборудования) (§6, §11.4, F04).
class EquipmentState {
  final String id;
  final String name;
  final Money cost;
  final int usefulLifeYears;
  final SimDate commissionedDate;
  final String method; // 'linear', 'syd', 'declining_balance', 'productive'
  final Money monthlyDepreciation;
  Money residualValue;
  final String debitAccountCode; // '26' или '44'

  /// Бонус суточной мощности ключевого станка (у.е./день) для доп. оборудования.
  final double capacityBonusUnits;

  /// Бонус к производительности труда (доля, напр. 0.15 = +15%).
  final double laborProductivityBonus;

  /// Бонус к розничному спросу (доля, напр. 0.10 = +10%).
  final double demandBonus;

  /// Бонус к ёмкости склада (доля, напр. 0.50 = +50%).
  final double warehouseBonus;

  EquipmentState({
    required this.id,
    required this.name,
    required this.cost,
    required this.usefulLifeYears,
    required this.commissionedDate,
    this.method = 'linear',
    required this.monthlyDepreciation,
    required this.residualValue,
    required this.debitAccountCode,
    this.capacityBonusUnits = 0.0,
    this.laborProductivityBonus = 0.0,
    this.demandBonus = 0.0,
    this.warehouseBonus = 0.0,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'cost': cost.kopecks,
    'usefulLifeYears': usefulLifeYears,
    'commissionedDate': commissionedDate.toJson(),
    'method': method,
    'monthlyDepreciation': monthlyDepreciation.kopecks,
    'residualValue': residualValue.kopecks,
    'debitAccountCode': debitAccountCode,
    if (capacityBonusUnits != 0.0) 'capacityBonusUnits': capacityBonusUnits,
    if (laborProductivityBonus != 0.0)
      'laborProductivityBonus': laborProductivityBonus,
    if (demandBonus != 0.0) 'demandBonus': demandBonus,
    if (warehouseBonus != 0.0) 'warehouseBonus': warehouseBonus,
  };

  factory EquipmentState.fromJson(Map<String, dynamic> json) => EquipmentState(
    id: json['id'] as String,
    name: json['name'] as String,
    cost: Money(json['cost'] as int),
    usefulLifeYears: json['usefulLifeYears'] as int,
    commissionedDate: SimDate.fromJson(json['commissionedDate']),
    method: json['method'] as String? ?? 'linear',
    monthlyDepreciation: Money(json['monthlyDepreciation'] as int),
    residualValue: Money(json['residualValue'] as int),
    debitAccountCode: json['debitAccountCode'] as String? ?? '26',
    capacityBonusUnits: (json['capacityBonusUnits'] as num?)?.toDouble() ?? 0.0,
    laborProductivityBonus:
        (json['laborProductivityBonus'] as num?)?.toDouble() ?? 0.0,
    demandBonus: (json['demandBonus'] as num?)?.toDouble() ?? 0.0,
    warehouseBonus: (json['warehouseBonus'] as num?)?.toDouble() ?? 0.0,
  );

  EquipmentState copyWith({
    String? id,
    String? name,
    Money? cost,
    int? usefulLifeYears,
    SimDate? commissionedDate,
    String? method,
    Money? monthlyDepreciation,
    Money? residualValue,
    String? debitAccountCode,
    double? capacityBonusUnits,
    double? laborProductivityBonus,
    double? demandBonus,
    double? warehouseBonus,
  }) => EquipmentState(
    id: id ?? this.id,
    name: name ?? this.name,
    cost: cost ?? this.cost,
    usefulLifeYears: usefulLifeYears ?? this.usefulLifeYears,
    commissionedDate: commissionedDate ?? this.commissionedDate,
    method: method ?? this.method,
    monthlyDepreciation: monthlyDepreciation ?? this.monthlyDepreciation,
    residualValue: residualValue ?? this.residualValue,
    debitAccountCode: debitAccountCode ?? this.debitAccountCode,
    capacityBonusUnits: capacityBonusUnits ?? this.capacityBonusUnits,
    laborProductivityBonus:
        laborProductivityBonus ?? this.laborProductivityBonus,
    demandBonus: demandBonus ?? this.demandBonus,
    warehouseBonus: warehouseBonus ?? this.warehouseBonus,
  );
}
