import '../money.dart';

/// Состояние работника в симуляции (§5, §11.5).
class EmployeeState {
  /// Идентификатор сотрудника (например, 'baker_1', 'technologist_1').
  final String id;

  /// Должность сотрудника (например, 'Пекарь', 'Продавец-кассир').
  final String position;

  /// Месячный оклад.
  Money monthlySalary;

  /// График работы (например, '2/2, по 2 на смене, 06:00–17:00').
  final String schedule;

  /// Код счёта затрат подразделения ('20' — производство, '44' — реализация, '26' — общехозяйственные).
  final String departmentAccountCode;

  /// Совокупный годовой доход нарастающим итогом (для расчёта шкалы подоходного налога 13%/25%/30%).
  Money cumulativeYearlyIncome;

  /// Сумма подоходного налога, уплаченная с начала года (для зачёта нарастающим итогом).
  Money cumulativeYearlyPitPaid;

  /// Выданный аванс за текущий месяц (до окончательного начисления и удержаний в конце месяца).
  Money pendingAdvance;

  /// Индекс дня симуляции, когда сотрудник вышел на работу (-30 для стартового штата, §3.4).
  int hiredDayIndex;

  /// Оставшееся число дней больничного (0 = на смене, §3.4).
  int sickDaysRemaining;

  EmployeeState({
    required this.id,
    required this.position,
    required this.monthlySalary,
    required this.schedule,
    required this.departmentAccountCode,
    this.cumulativeYearlyIncome = Money.zero,
    this.cumulativeYearlyPitPaid = Money.zero,
    this.pendingAdvance = Money.zero,
    this.hiredDayIndex = -30,
    this.sickDaysRemaining = 0,
  });

  EmployeeState copyWith({
    String? id,
    String? position,
    Money? monthlySalary,
    String? schedule,
    String? departmentAccountCode,
    Money? cumulativeYearlyIncome,
    Money? cumulativeYearlyPitPaid,
    Money? pendingAdvance,
    int? hiredDayIndex,
    int? sickDaysRemaining,
  }) {
    return EmployeeState(
      id: id ?? this.id,
      position: position ?? this.position,
      monthlySalary: monthlySalary ?? this.monthlySalary,
      schedule: schedule ?? this.schedule,
      departmentAccountCode:
          departmentAccountCode ?? this.departmentAccountCode,
      cumulativeYearlyIncome:
          cumulativeYearlyIncome ?? this.cumulativeYearlyIncome,
      cumulativeYearlyPitPaid:
          cumulativeYearlyPitPaid ?? this.cumulativeYearlyPitPaid,
      pendingAdvance: pendingAdvance ?? this.pendingAdvance,
      hiredDayIndex: hiredDayIndex ?? this.hiredDayIndex,
      sickDaysRemaining: sickDaysRemaining ?? this.sickDaysRemaining,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'position': position,
    'monthlySalary': monthlySalary.kopecks,
    'schedule': schedule,
    'departmentAccountCode': departmentAccountCode,
    'cumulativeYearlyIncome': cumulativeYearlyIncome.kopecks,
    'cumulativeYearlyPitPaid': cumulativeYearlyPitPaid.kopecks,
    'pendingAdvance': pendingAdvance.kopecks,
    if (hiredDayIndex != -30) 'hiredDayIndex': hiredDayIndex,
    if (sickDaysRemaining != 0) 'sickDaysRemaining': sickDaysRemaining,
  };

  factory EmployeeState.fromJson(Map<String, dynamic> json) {
    return EmployeeState(
      id: json['id'] as String,
      position: json['position'] as String,
      monthlySalary: Money(json['monthlySalary'] as int),
      schedule: json['schedule'] as String,
      departmentAccountCode: json['departmentAccountCode'] as String,
      cumulativeYearlyIncome: Money(
        json['cumulativeYearlyIncome'] as int? ?? 0,
      ),
      cumulativeYearlyPitPaid: Money(
        json['cumulativeYearlyPitPaid'] as int? ?? 0,
      ),
      pendingAdvance: Money(json['pendingAdvance'] as int? ?? 0),
      hiredDayIndex: json['hiredDayIndex'] as int? ?? -30,
      sickDaysRemaining: json['sickDaysRemaining'] as int? ?? 0,
    );
  }

  @override
  String toString() =>
      'EmployeeState($id, $position, оклад: $monthlySalary, сч. $departmentAccountCode)';
}
