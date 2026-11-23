import 'dart:math' as math;

import '../calendar.dart';
import '../model/employee.dart';
import '../model/enterprise.dart';
import '../money.dart';

/// Статус укомплектованности смены персонала (U03).
enum ShiftCoverageStatus {
  /// Смена укомплектована полностью по нормативу (все вышли).
  full,

  /// Неполная смена (не хватает людей до целевого норматива).
  partial,

  /// Смена пуста (0 человек), простой производственного узла или точки продаж.
  empty,
}

/// Слот рабочего дня в шахматке смен (U03).
class ShiftDaySlot {
  /// Календарная дата.
  final SimDate date;

  /// Смещение дня (0..horizonDays-1).
  final int dayOffset;

  /// Фактическое количество работников на смене в этот день.
  final int workersOnShift;

  /// Целевой норматив работников на смене.
  final int targetWorkersPerShift;

  /// Статус покрытия смены.
  final ShiftCoverageStatus status;

  const ShiftDaySlot({
    required this.date,
    required this.dayOffset,
    required this.workersOnShift,
    required this.targetWorkersPerShift,
    required this.status,
  });

  @override
  String toString() =>
      'ShiftDaySlot(+$dayOffset d: ${date.day}.${date.month}, workers: $workersOnShift/$targetWorkersPerShift, $status)';
}

/// График сменности конкретной должности на горизонте прогноза (U03).
class RoleShiftSchedule {
  /// Читаемое название роли и графика (например, «Пекари · 2/2», «Продавцы · 2/2», «Управление · 5/2»).
  final String roleLabel;

  /// Общая численность сотрудников на должности.
  final int headcount;

  /// Норматив людей на одной смене.
  final int targetPerShift;

  /// Посуточная шахматка на весь горизонт.
  final List<ShiftDaySlot> days;

  /// Количество дней с неполной сменой (дефицит мощности).
  final int partialDaysCount;

  /// Количество дней с пустыми сменами (полный простой).
  final int emptyDaysCount;

  const RoleShiftSchedule({
    required this.roleLabel,
    required this.headcount,
    required this.targetPerShift,
    required this.days,
    required this.partialDaysCount,
    required this.emptyDaysCount,
  });

  @override
  String toString() =>
      'RoleShiftSchedule($roleLabel: $headcount чел., partial: $partialDaysCount, empty: $emptyDaysCount)';
}

/// Анализ экономических и производственных последствий увольнения сотрудника (U03).
class FireImpactAnalysis {
  /// Увольняемый сотрудник.
  final EmployeeState employee;

  /// Месячная экономия затрат на оплату труда (оклад + 34,6% взносов нанимателя).
  final Money monthlyPayrollSavings;

  /// Суточный фонд рабочего времени пекарей до увольнения (в минутах).
  final double laborMinutesBefore;

  /// Суточный фонд рабочего времени пекарей после увольнения (в минутах).
  final double laborMinutesAfter;

  /// Суточная потребность в труде пекарей по текущему плану выпуска (в минутах).
  final double requiredLaborMinutes;

  /// Процент загрузки пекарей до увольнения.
  final double utilizationBeforePct;

  /// Процент загрузки пекарей после увольнения.
  final double utilizationAfterPct;

  /// Процент вынужденного снижения объёма выпуска продукции из-за дефицита фонда времени.
  final double estimatedOutputCutPct;

  /// Оценка месячной потери маржинального дохода из-за снижения выпуска.
  final Money estimatedMonthlyMarginLoss;

  /// Чистый экономический эффект на прибыль в месяц (экономия ФОТ − потеря маржи).
  final Money netMonthlyProfitEffect;

  /// Шахматка сменности данной должности ПОСЛЕ увольнения на 14 дней.
  final RoleShiftSchedule roleScheduleAfter;

  /// Краткий вывод/предупреждение на русском языке.
  final String impactSummary;

  const FireImpactAnalysis({
    required this.employee,
    required this.monthlyPayrollSavings,
    required this.laborMinutesBefore,
    required this.laborMinutesAfter,
    required this.requiredLaborMinutes,
    required this.utilizationBeforePct,
    required this.utilizationAfterPct,
    required this.estimatedOutputCutPct,
    required this.estimatedMonthlyMarginLoss,
    required this.netMonthlyProfitEffect,
    required this.roleScheduleAfter,
    required this.impactSummary,
  });
}

/// Строит 14-дневную шахматку смен по ключевым ролям предприятия (U03).
List<RoleShiftSchedule> buildStaffShiftSchedule(
  Enterprise enterprise, {
  int horizonDays = 14,
}) {
  final result = <RoleShiftSchedule>[];

  // 1. Пекари (график 2/2, норматив 2 человека на смене)
  final bakersCount = enterprise.employees.where((e) {
    final pos = e.position.toLowerCase();
    final id = e.id.toLowerCase();
    return pos.contains('пекарь') ||
        pos.contains('baker') ||
        id.contains('baker');
  }).length;
  result.add(
    _build2x2Schedule(
      startDate: enterprise.currentDate,
      roleLabel: 'Пекари · 2/2',
      headcount: bakersCount,
      targetPerShift: 2,
      horizonDays: horizonDays,
    ),
  );

  // 2. Продавцы-кассиры (график 2/2, норматив 1 человек на смене)
  final cashiersCount = enterprise.employees.where((e) {
    final pos = e.position.toLowerCase();
    final id = e.id.toLowerCase();
    return pos.contains('продавец') ||
        pos.contains('кассир') ||
        id.contains('cashier');
  }).length;
  result.add(
    _build2x2Schedule(
      startDate: enterprise.currentDate,
      roleLabel: 'Продавцы · 2/2',
      headcount: cashiersCount,
      targetPerShift: 1,
      horizonDays: horizonDays,
    ),
  );

  // 3. Специалисты и управление (график 5/2, пн–пт)
  final officeEmployees = enterprise.employees.where((e) {
    final pos = e.position.toLowerCase();
    final id = e.id.toLowerCase();
    final isBaker =
        pos.contains('пекарь') || pos.contains('baker') || id.contains('baker');
    final isCashier =
        pos.contains('продавец') ||
        pos.contains('кассир') ||
        id.contains('cashier');
    return !isBaker && !isCashier;
  }).toList();
  result.add(
    _build5x2Schedule(
      startDate: enterprise.currentDate,
      roleLabel: 'Специалисты · 5/2',
      headcount: officeEmployees.length,
      horizonDays: horizonDays,
    ),
  );

  return result;
}

/// Анализирует последствия увольнения конкретного сотрудника (U03).
FireImpactAnalysis analyzeFireImpact(
  Enterprise enterprise,
  String employeeId, {
  int horizonDays = 14,
}) {
  final employee = enterprise.employees.firstWhere(
    (e) => e.id == employeeId,
    orElse: () => throw ArgumentError('Сотрудник $employeeId не найден'),
  );

  // Экономия на ФОТ: оклад + 34,6% взносов
  final monthlyPayrollSavings =
      employee.monthlySalary + employee.monthlySalary.percentBp(3460);

  // Расчёт плановой потребности в труде пекарей
  var requiredLaborMinutes = 0.0;
  for (final product in enterprise.preset.products) {
    final plan =
        enterprise.productionPlan[product.id] ?? product.dailyProductionPlan;
    requiredLaborMinutes += plan * product.bakerTimeMinutes;
  }

  final posLower = employee.position.toLowerCase();
  final idLower = employee.id.toLowerCase();
  final isBaker =
      posLower.contains('пекарь') ||
      posLower.contains('baker') ||
      idLower.contains('baker');
  final isCashier =
      posLower.contains('продавец') ||
      posLower.contains('кассир') ||
      idLower.contains('cashier');

  // Бонус производительности пекарей
  final bonus =
      enterprise.laborCapacityBonuses['Пекарь'] ??
      enterprise.laborCapacityBonuses['пекарь'] ??
      enterprise.laborCapacityBonuses['baker'] ??
      enterprise.laborCapacityBonuses['all'] ??
      1.0;
  final productivity = bonus * enterprise.laborProductivityMultiplier;

  // Пекари
  final allBakers = enterprise.employees.where((e) {
    final p = e.position.toLowerCase();
    final i = e.id.toLowerCase();
    return p.contains('пекарь') || p.contains('baker') || i.contains('baker');
  }).toList();
  final bakersBefore = allBakers.length;

  double laborMinutesBefore;
  double laborMinutesAfter;
  double utilizationBeforePct;
  double utilizationAfterPct;
  double estimatedOutputCutPct;
  Money estimatedMonthlyMarginLoss;
  Money netMonthlyProfitEffect;
  RoleShiftSchedule roleScheduleAfter;
  String impactSummary;

  if (isBaker) {
    final bakersAfter = math.max(0, bakersBefore - 1);
    laborMinutesBefore = (bakersBefore / 2.0) * 660.0 * productivity;
    laborMinutesAfter = (bakersAfter / 2.0) * 660.0 * productivity;

    utilizationBeforePct = laborMinutesBefore > 0
        ? (requiredLaborMinutes / laborMinutesBefore * 100.0)
        : 999.0;
    utilizationAfterPct = laborMinutesAfter > 0
        ? (requiredLaborMinutes / laborMinutesAfter * 100.0)
        : 999.0;

    estimatedOutputCutPct = laborMinutesAfter >= requiredLaborMinutes
        ? 0.0
        : math.max(
            0.0,
            (1.0 - laborMinutesAfter / requiredLaborMinutes) * 100.0,
          );

    // Расчёт суточной маржи по всем изделиям
    var dailyMarginByn = 0.0;
    for (final p in enterprise.preset.products) {
      final plan = enterprise.productionPlan[p.id] ?? p.dailyProductionPlan;
      final priceGross = enterprise.retailPrices[p.id] ?? p.retailPriceWithVat;
      final priceNet = enterprise.settings.tax.isVatEnabled
          ? priceGross
                .netFromGross(enterprise.settings.tax.vatRateReducedBp)
                .toByn()
          : priceGross.toByn();
      final unitVarCost = enterprise.preset.directCostPerUnit(p);
      final unitMargin = math.max(0.0, priceNet - unitVarCost);
      dailyMarginByn += plan * unitMargin;
    }

    final monthlyMarginLossByn =
        dailyMarginByn * (estimatedOutputCutPct / 100.0) * 30.4;
    estimatedMonthlyMarginLoss = Money.fromByn(monthlyMarginLossByn);
    netMonthlyProfitEffect = monthlyPayrollSavings - estimatedMonthlyMarginLoss;

    roleScheduleAfter = _build2x2Schedule(
      startDate: enterprise.currentDate,
      roleLabel: 'Пекари · 2/2 (после увольнения)',
      headcount: bakersAfter,
      targetPerShift: 2,
      horizonDays: horizonDays,
    );

    if (estimatedOutputCutPct > 0) {
      impactSummary =
          'Увольнение приведёт к дефициту фонда времени пекарей. Снижение выпуска на ~${estimatedOutputCutPct.toStringAsFixed(1)}% вызовет потерю маржи ~${estimatedMonthlyMarginLoss.toByn().toStringAsFixed(0)} Br/мес.';
    } else {
      impactSummary =
          'Фонда труда оставшихся пекарей достаточно для текущего плана выпуска продукции.';
    }
  } else if (isCashier) {
    final allCashiers = enterprise.employees.where((e) {
      final p = e.position.toLowerCase();
      final i = e.id.toLowerCase();
      return p.contains('продавец') ||
          p.contains('кассир') ||
          i.contains('cashier');
    }).toList();
    final cashiersAfter = math.max(0, allCashiers.length - 1);

    laborMinutesBefore = (bakersBefore / 2.0) * 660.0 * productivity;
    laborMinutesAfter = laborMinutesBefore;
    utilizationBeforePct = laborMinutesBefore > 0
        ? (requiredLaborMinutes / laborMinutesBefore * 100.0)
        : 999.0;
    utilizationAfterPct = utilizationBeforePct;
    estimatedOutputCutPct = 0.0;
    estimatedMonthlyMarginLoss = Money.zero;
    netMonthlyProfitEffect = monthlyPayrollSavings;

    roleScheduleAfter = _build2x2Schedule(
      startDate: enterprise.currentDate,
      roleLabel: 'Продавцы · 2/2 (после увольнения)',
      headcount: cashiersAfter,
      targetPerShift: 1,
      horizonDays: horizonDays,
    );

    if (roleScheduleAfter.emptyDaysCount > 0) {
      impactSummary =
          'Внимание: график 2/2 будет нарушен! Из $horizonDays дней в ${roleScheduleAfter.emptyDaysCount} днях смена будет пустой (простой торговой точки).';
    } else {
      impactSummary =
          'Штат продавцов достаточен для покрытия смен 2/2. Экономия: ${monthlyPayrollSavings.toByn().toStringAsFixed(0)} Br/мес.';
    }
  } else {
    // 5/2 сотрудники (технолог, уборщик и т.д.)
    final sameRoleEmployees = enterprise.employees
        .where((e) => e.position == employee.position)
        .toList();
    final remainingCount = math.max(0, sameRoleEmployees.length - 1);

    laborMinutesBefore = (bakersBefore / 2.0) * 660.0 * productivity;
    laborMinutesAfter = laborMinutesBefore;
    utilizationBeforePct = laborMinutesBefore > 0
        ? (requiredLaborMinutes / laborMinutesBefore * 100.0)
        : 999.0;
    utilizationAfterPct = utilizationBeforePct;
    estimatedOutputCutPct = 0.0;
    estimatedMonthlyMarginLoss = Money.zero;
    netMonthlyProfitEffect = monthlyPayrollSavings;

    roleScheduleAfter = _build5x2Schedule(
      startDate: enterprise.currentDate,
      roleLabel: '${employee.position} · 5/2 (после увольнения)',
      headcount: remainingCount,
      horizonDays: horizonDays,
    );

    if (remainingCount == 0) {
      impactSummary =
          'Внимание! Это единственный сотрудник на должности «${employee.position}».';
    } else {
      impactSummary =
          'Экономия на оплате труда: ${monthlyPayrollSavings.toByn().toStringAsFixed(0)} Br/мес.';
    }
  }

  return FireImpactAnalysis(
    employee: employee,
    monthlyPayrollSavings: monthlyPayrollSavings,
    laborMinutesBefore: laborMinutesBefore,
    laborMinutesAfter: laborMinutesAfter,
    requiredLaborMinutes: requiredLaborMinutes,
    utilizationBeforePct: utilizationBeforePct,
    utilizationAfterPct: utilizationAfterPct,
    estimatedOutputCutPct: estimatedOutputCutPct,
    estimatedMonthlyMarginLoss: estimatedMonthlyMarginLoss,
    netMonthlyProfitEffect: netMonthlyProfitEffect,
    roleScheduleAfter: roleScheduleAfter,
    impactSummary: impactSummary,
  );
}

/// Формирует график 2/2 чередованием двух смен А и Б.
///
/// Смена А работает в дни cycleDay == 1 || cycleDay == 2 (ровно 7 дней из 14).
/// Смена Б работает в дни cycleDay == 0 || cycleDay == 3 (ровно 7 дней из 14).
RoleShiftSchedule _build2x2Schedule({
  required SimDate startDate,
  required String roleLabel,
  required int headcount,
  required int targetPerShift,
  required int horizonDays,
}) {
  final shiftAWorkers = (headcount + 1) ~/ 2;
  final shiftBWorkers = headcount ~/ 2;

  final days = <ShiftDaySlot>[];
  var partialCount = 0;
  var emptyCount = 0;

  for (var offset = 0; offset < horizonDays; offset++) {
    final date = startDate.addDays(offset);
    final isShiftA = (offset % 4 == 1 || offset % 4 == 2);
    final workers = isShiftA ? shiftAWorkers : shiftBWorkers;

    ShiftCoverageStatus status;
    if (workers >= targetPerShift) {
      status = ShiftCoverageStatus.full;
    } else if (workers > 0) {
      status = ShiftCoverageStatus.partial;
      partialCount++;
    } else {
      status = ShiftCoverageStatus.empty;
      emptyCount++;
    }

    days.add(
      ShiftDaySlot(
        date: date,
        dayOffset: offset,
        workersOnShift: workers,
        targetWorkersPerShift: targetPerShift,
        status: status,
      ),
    );
  }

  return RoleShiftSchedule(
    roleLabel: roleLabel,
    headcount: headcount,
    targetPerShift: targetPerShift,
    days: days,
    partialDaysCount: partialCount,
    emptyDaysCount: emptyCount,
  );
}

/// Формирует график 5/2 (пн–пт рабочие, сб–вс выходные).
RoleShiftSchedule _build5x2Schedule({
  required SimDate startDate,
  required String roleLabel,
  required int headcount,
  required int horizonDays,
}) {
  final days = <ShiftDaySlot>[];
  const partialCount = 0;
  var emptyCount = 0;

  for (var offset = 0; offset < horizonDays; offset++) {
    final date = startDate.addDays(offset);
    final isWeekend = date.dayOfWeek >= 6;

    final target = isWeekend ? 0 : 1;
    final workers = isWeekend ? 0 : headcount;

    ShiftCoverageStatus status;
    if (isWeekend) {
      status = ShiftCoverageStatus.full; // запланированный выходной
    } else if (workers >= 1) {
      status = ShiftCoverageStatus.full;
    } else {
      status = ShiftCoverageStatus.empty;
      emptyCount++;
    }

    days.add(
      ShiftDaySlot(
        date: date,
        dayOffset: offset,
        workersOnShift: workers,
        targetWorkersPerShift: target,
        status: status,
      ),
    );
  }

  return RoleShiftSchedule(
    roleLabel: roleLabel,
    headcount: headcount,
    targetPerShift: 1,
    days: days,
    partialDaysCount: partialCount,
    emptyDaysCount: emptyCount,
  );
}
