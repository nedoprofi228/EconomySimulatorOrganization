import 'package:flutter/material.dart' hide Simulation;
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/format/date_format.dart';
import '../../../core/format/money_format.dart';
import '../../../core/widgets/status_banner.dart';
import '../../../engine/model/employee.dart';
import '../../../engine/money.dart';
import '../../../engine/simulation.dart';
import '../../simulation/bloc/simulation_bloc.dart';
import '../cubit/management_cubit.dart';
import '../cubit/management_state.dart';
import 'decision_preview_card.dart';
import 'fire_employee_sheet.dart';
import 'hire_sheet.dart';

/// Вкладка «Персонал и оплата труда» (макет N06_staff, SCREENS.md §24).
class StaffTab extends StatelessWidget {
  final Simulation simulation;
  final ManagementState state;
  final ManagementCubit cubit;

  const StaffTab({
    super.key,
    required this.simulation,
    required this.state,
    required this.cubit,
  });

  @override
  Widget build(BuildContext context) {
    final enterprise = simulation.enterprise;
    final employees = enterprise.employees;

    // Группировка сотрудников по должностям
    final Map<String, List<EmployeeState>> grouped = {};
    for (final emp in employees) {
      grouped.putIfAbsent(emp.position, () => []).add(emp);
    }

    // Расчёт суммарного ФОТ и взносов нанимателя (ФСЗН 34% + Белгосстрах 0.6% = 34.6% = 3460 bp)
    var fot = Money.zero;
    for (final emp in employees) {
      fot += emp.monthlySalary;
    }
    final employerContributions = fot.percentBp(3460);
    final totalCost = fot + employerContributions;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        100,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Карточка предпросмотра эффекта решений на 30 дней (если есть изменения)
          if (state.hasChanges && state.comparison != null) ...[
            DecisionPreviewCard(
              comparison: state.comparison,
              isPricesTab: false,
              preset: enterprise.preset,
              draftPlans: state.draftPlans,
              draftPrices: state.draftPrices,
            ),
            const SizedBox(height: AppSpacing.md),
          ],

          // Предупреждение о МЗП (ECONOMIC_MODEL.md §5.1)
          if (employees.any(
            (e) =>
                !e.position.contains('0,5') &&
                e.monthlySalary < enterprise.settings.payroll.minSalary,
          )) ...[
            StatusBanner(
              type: StatusBannerType.warning,
              title: 'Предупреждение о МЗП',
              message:
                  'Оклад сотрудников на полную ставку ниже минимальной заработной платы в РБ (${formatMoney(enterprise.settings.payroll.minSalary)}). По законодательству требуется доплата до МЗП.',
            ),
            const SizedBox(height: AppSpacing.md),
          ],

          // 1. Секция «Штат» с бейджем количества сотрудников
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Штат', style: AppTextStyles.headlineMedium),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${employees.length} ${_formatStaffCount(employees.length)}',
                  style: AppTextStyles.labelSmall.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),

          // Карточки должностей
          ...grouped.entries.map((entry) {
            final position = entry.key;
            final staffList = entry.value;
            final count = staffList.length;
            final sample = staffList.first;
            final isHalfRate = sample.monthlySalary.kopecks <= 60000;

            return Container(
              margin: const EdgeInsets.only(bottom: AppSpacing.sm),
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.xs),
                        decoration: BoxDecoration(
                          color: AppColors.primaryLight,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(
                          Icons.person_outline,
                          color: AppColors.primary,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(position, style: AppTextStyles.titleMedium),
                            Text(
                              '$count чел. · Оклад${isHalfRate ? ' · 0,5 ставки' : ''}',
                              style: AppTextStyles.bodySmall.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            formatMoney(sample.monthlySalary),
                            style: AppTextStyles.titleMedium.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            'в месяц',
                            style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.textSecondary,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const Divider(
                    height: AppSpacing.md,
                    color: AppColors.divider,
                  ),
                  Text(
                    'График  ${sample.schedule}',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            );
          }),

          const SizedBox(height: AppSpacing.md),

          // 2. Секция «Стоимость персонала»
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
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Стоимость персонала',
                      style: AppTextStyles.titleMedium,
                    ),
                    Text(
                      formatSimDate(enterprise.currentDate),
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'ФОТ',
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    Text(formatMoney(fot), style: AppTextStyles.bodyMedium),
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
                    Text(
                      'ФОТ + взносы',
                      style: AppTextStyles.titleMedium.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                    Text(
                      formatMoney(totalCost),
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

          const SizedBox(height: AppSpacing.sm),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
            child: Text(
              'Новый сотрудник выходит через 7 дней.',
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),

          const SizedBox(height: AppSpacing.lg),

          // 3. Кнопки управления: «— Уволить» и «+ Нанять»
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  key: const Key('fire_staff_button'),
                  onPressed: () {
                    final simBloc = context.read<SimulationBloc>();
                    showModalBottomSheet<void>(
                      context: context,
                      isScrollControlled: true,
                      backgroundColor: Colors.transparent,
                      builder: (ctx) => BlocProvider<SimulationBloc>.value(
                        value: simBloc,
                        child: FireEmployeeSheet(simulation: simulation),
                      ),
                    );
                  },
                  icon: const Icon(Icons.remove, color: AppColors.danger),
                  label: Text(
                    'Уволить',
                    style: AppTextStyles.titleMedium.copyWith(
                      color: AppColors.danger,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppColors.danger, width: 1.5),
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: FilledButton.icon(
                  key: const Key('hire_staff_button'),
                  onPressed: () {
                    final simBloc = context.read<SimulationBloc>();
                    showModalBottomSheet<void>(
                      context: context,
                      isScrollControlled: true,
                      backgroundColor: Colors.transparent,
                      builder: (ctx) => BlocProvider<SimulationBloc>.value(
                        value: simBloc,
                        child: HireSheet(simulation: simulation),
                      ),
                    );
                  },
                  icon: const Icon(Icons.add, color: Colors.white),
                  label: Text(
                    'Нанять',
                    style: AppTextStyles.titleMedium.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _formatStaffCount(int count) {
    if (count % 10 == 1 && count % 100 != 11) return 'сотрудник';
    if (count % 10 >= 2 &&
        count % 10 <= 4 &&
        (count % 100 < 10 || count % 100 >= 20)) {
      return 'сотрудника';
    }
    return 'сотрудников';
  }
}
