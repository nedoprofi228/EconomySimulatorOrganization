import 'package:flutter/material.dart' hide Simulation;
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/format/date_format.dart';
import '../../../core/format/money_format.dart';
import '../../../core/widgets/app_bottom_sheet.dart';
import '../../../core/widgets/forecast_badge.dart';
import '../../../engine/decisions/decision.dart';
import '../../../engine/model/employee.dart';
import '../../../engine/reports/staff_shift_forecast.dart';
import '../../../engine/simulation.dart';
import '../../simulation/bloc/simulation_bloc.dart';
import 'shift_schedule_card.dart';

/// Диалог увольнения сотрудника (T36, макет N06_staff).
class FireEmployeeSheet extends StatefulWidget {
  final Simulation simulation;

  const FireEmployeeSheet({super.key, required this.simulation});

  @override
  State<FireEmployeeSheet> createState() => _FireEmployeeSheetState();
}

class _FireEmployeeSheetState extends State<FireEmployeeSheet> {
  late String _selectedEmployeeId;

  @override
  void initState() {
    super.initState();
    final employees = widget.simulation.enterprise.employees;
    _selectedEmployeeId = employees.isNotEmpty ? employees.first.id : '';
  }

  EmployeeState? get _selectedEmployee {
    final employees = widget.simulation.enterprise.employees;
    try {
      return employees.firstWhere((e) => e.id == _selectedEmployeeId);
    } catch (_) {
      return employees.isNotEmpty ? employees.first : null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final enterprise = widget.simulation.enterprise;
    final employees = enterprise.employees;
    final emp = _selectedEmployee;

    if (emp == null) {
      return const AppBottomSheet(
        title: 'Уволить сотрудника',
        child: Padding(
          padding: EdgeInsets.all(AppSpacing.md),
          child: Text('Нет сотрудников для увольнения'),
        ),
      );
    }

    final salary = emp.monthlySalary;
    final employerContributions = salary.percentBp(3460);
    final totalMonthlySavings = salary + employerContributions;

    final samePositionCount = employees
        .where((e) => e.position == emp.position)
        .length;

    final impact = analyzeFireImpact(enterprise, emp.id);
    final posLower = emp.position.toLowerCase();
    final idLower = emp.id.toLowerCase();
    final isBaker =
        posLower.contains('пекарь') ||
        posLower.contains('baker') ||
        idLower.contains('baker');
    final isCashier =
        posLower.contains('продавец') ||
        posLower.contains('кассир') ||
        idLower.contains('cashier');

    return AppBottomSheet(
      title: 'Уволить сотрудника',
      subtitle:
          '${enterprise.preset.enterpriseName} · ${formatSimDate(enterprise.currentDate)}',
      primaryActionLabel: 'Уволить',
      onPrimaryAction: () {
        final simBloc = context.read<SimulationBloc>();
        simBloc.add(
          DecisionSubmitted(
            FireEmployee(date: enterprise.currentDate, employeeId: emp.id),
          ),
        );
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Сотрудник ${emp.position} (${emp.id}) уволен'),
            duration: const Duration(seconds: 2),
          ),
        );
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Выбор сотрудника
          const Text('Сотрудник', style: AppTextStyles.labelMedium),
          const SizedBox(height: AppSpacing.xs),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _selectedEmployeeId,
                isExpanded: true,
                items: employees.map((e) {
                  return DropdownMenuItem<String>(
                    value: e.id,
                    child: Text(
                      '${e.position} (${e.id}) · ${formatMoney(e.monthlySalary)}',
                      style: AppTextStyles.bodyMedium,
                      overflow: TextOverflow.ellipsis,
                    ),
                  );
                }).toList(),
                onChanged: (newId) {
                  if (newId != null) {
                    setState(() => _selectedEmployeeId = newId);
                  }
                },
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),

          // Экономия на ФОТ
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Экономия затрат предприятия',
                  style: AppTextStyles.titleMedium,
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'Оклад',
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                    Text(formatMoney(salary), style: AppTextStyles.bodyMedium),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'Взносы нанимателя · 34,6%',
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: AppColors.textSecondary,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(
                      formatMoney(employerContributions),
                      style: AppTextStyles.bodyMedium,
                    ),
                  ],
                ),
                const Divider(height: AppSpacing.md, color: AppColors.divider),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'Итоговая экономия',
                        style: AppTextStyles.titleMedium.copyWith(
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    Text(
                      '${formatMoney(totalMonthlySavings)}/мес.',
                      style: AppTextStyles.titleMedium.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),

          // Влияние на производство и смены (U03)
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Влияние на производство и смены',
                        style: AppTextStyles.titleMedium,
                      ),
                    ),
                    ForecastBadge.forecast(isCompact: true),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),

                if (isBaker) ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'Фонд труда пекарей',
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Text(
                        '${impact.laborMinutesBefore.round()} → ${impact.laborMinutesAfter.round()} мин/день',
                        style: AppTextStyles.bodyMedium.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'Нужно по плану',
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Text(
                        '${impact.requiredLaborMinutes.round()} мин/день',
                        style: AppTextStyles.bodyMedium,
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'Загрузка пекарей',
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Text(
                        '${impact.utilizationBeforePct.round()}% → ${impact.utilizationAfterPct.round()}%',
                        style: AppTextStyles.bodyMedium.copyWith(
                          fontWeight: FontWeight.bold,
                          color: impact.utilizationAfterPct > 100
                              ? AppColors.danger
                              : AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'Снижение выпуска',
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Text(
                        impact.estimatedOutputCutPct > 0
                            ? '~${impact.estimatedOutputCutPct.toStringAsFixed(1)}%'
                            : '0% (в норме)',
                        style: AppTextStyles.bodyMedium.copyWith(
                          fontWeight: FontWeight.bold,
                          color: impact.estimatedOutputCutPct > 0
                              ? AppColors.danger
                              : AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                  if (impact.estimatedOutputCutPct > 0) ...[
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            'Оценка потери маржи',
                            style: AppTextStyles.bodyMedium.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Text(
                          '−${formatMoney(impact.estimatedMonthlyMarginLoss)}/мес.',
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: AppColors.danger,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                  const Divider(
                    height: AppSpacing.md,
                    color: AppColors.divider,
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'Итоговый эффект на прибыль',
                          style: AppTextStyles.titleSmall.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Text(
                        '${impact.netMonthlyProfitEffect.isNegative ? '−' : '+'}${formatMoney(impact.netMonthlyProfitEffect.abs())}/мес.',
                        style: AppTextStyles.titleSmall.copyWith(
                          fontWeight: FontWeight.bold,
                          color: impact.netMonthlyProfitEffect.isNegative
                              ? AppColors.danger
                              : AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ] else if (isCashier && samePositionCount <= 2) ...[
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    decoration: BoxDecoration(
                      color: AppColors.dangerLight,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: AppColors.danger.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.warning_amber_rounded,
                          color: AppColors.danger,
                          size: 20,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            'Внимание: график 2/2 будет нарушен! Из 14 дней в 7 днях смена будет пустой (простой торговой точки).',
                            style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.danger,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'Итоговый эффект на прибыль',
                          style: AppTextStyles.titleSmall.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Text(
                        '+${formatMoney(impact.netMonthlyProfitEffect)}/мес.',
                        style: AppTextStyles.titleSmall.copyWith(
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ] else ...[
                  if (samePositionCount <= 1) ...[
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      decoration: BoxDecoration(
                        color: AppColors.dangerLight,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: AppColors.danger.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.warning_amber_rounded,
                            color: AppColors.danger,
                            size: 20,
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Text(
                              'Внимание! Это единственный сотрудник на должности «${emp.position}».',
                              style: AppTextStyles.bodySmall.copyWith(
                                color: AppColors.danger,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'Итоговый эффект на прибыль',
                          style: AppTextStyles.titleSmall.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Text(
                        '+${formatMoney(impact.netMonthlyProfitEffect)}/мес.',
                        style: AppTextStyles.titleSmall.copyWith(
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ],

                const SizedBox(height: AppSpacing.md),

                // Мини-шахматка смен после увольнения
                ShiftScheduleCard(
                  schedules: [impact.roleScheduleAfter],
                  compact: true,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
