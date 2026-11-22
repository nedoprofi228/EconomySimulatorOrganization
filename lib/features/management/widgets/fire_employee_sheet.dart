import 'package:flutter/material.dart' hide Simulation;
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/format/date_format.dart';
import '../../../core/format/money_format.dart';
import '../../../core/widgets/app_bottom_sheet.dart';
import '../../../engine/decisions/decision.dart';
import '../../../engine/model/employee.dart';
import '../../../engine/simulation.dart';
import '../../simulation/bloc/simulation_bloc.dart';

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

          // Предупреждение о последствиях
          Container(
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: AppColors.danger.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: AppColors.danger.withValues(alpha: 0.3),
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
                    samePositionCount <= 1
                        ? 'Внимание! Это единственный сотрудник на должности «${emp.position}». Его увольнение может парализовать соответствующий процесс.'
                        : 'После увольнения на должности «${emp.position}» останется ${samePositionCount - 1} чел.',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
