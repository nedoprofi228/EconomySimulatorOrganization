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
  );
}
