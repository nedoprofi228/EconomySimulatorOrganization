import '../calendar.dart';
import '../money.dart';

/// Заявка на наём сотрудника с задержкой выхода 7 дней (§5.4, F04).
class PendingHire {
  final String id;
  final String position;
  final Money monthlySalary;
  final String schedule;
  final String departmentAccountCode;
  final SimDate startDate;

  PendingHire({
    required this.id,
    required this.position,
    required this.monthlySalary,
    required this.schedule,
    required this.departmentAccountCode,
    required this.startDate,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'position': position,
    'monthlySalary': monthlySalary.kopecks,
    'schedule': schedule,
    'departmentAccountCode': departmentAccountCode,
    'startDate': startDate.toJson(),
  };

  factory PendingHire.fromJson(Map<String, dynamic> json) => PendingHire(
    id: json['id'] as String,
    position: json['position'] as String,
    monthlySalary: Money(json['monthlySalary'] as int),
    schedule: json['schedule'] as String,
    departmentAccountCode: json['departmentAccountCode'] as String,
    startDate: SimDate.fromJson(json['startDate']),
  );

  PendingHire copyWith({
    String? id,
    String? position,
    Money? monthlySalary,
    String? schedule,
    String? departmentAccountCode,
    SimDate? startDate,
  }) => PendingHire(
    id: id ?? this.id,
    position: position ?? this.position,
    monthlySalary: monthlySalary ?? this.monthlySalary,
    schedule: schedule ?? this.schedule,
    departmentAccountCode: departmentAccountCode ?? this.departmentAccountCode,
    startDate: startDate ?? this.startDate,
  );
}
