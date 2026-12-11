import 'package:flutter/material.dart' hide Simulation;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/format/date_format.dart';
import '../../../core/format/money_format.dart';
import '../../../core/layout/breakpoints.dart';
import '../../../core/widgets/app_bottom_sheet.dart';
import '../../../core/widgets/status_banner.dart';
import '../../../engine/model/employee.dart';
import '../../../engine/model/enterprise.dart';
import '../../../engine/money.dart';
import '../../../engine/reports/staff_shift_forecast.dart';
import '../../../engine/simulation.dart';
import '../../simulation/bloc/simulation_bloc.dart';
import '../cubit/management_cubit.dart';
import '../cubit/management_state.dart';
import 'decision_preview_card.dart';
import 'fire_employee_sheet.dart';
import 'hire_sheet.dart';
import 'shift_schedule_card.dart';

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
          if (!isDesktopLayout(context) &&
              state.hasChanges &&
              state.comparison != null) ...[
            DecisionPreviewCard(
              comparison: state.comparison,
              isPricesTab: false,
              preset: enterprise.preset,
              draftPlans: state.draftPlans,
              draftPrices: state.draftPrices,
            ),
            const SizedBox(height: AppSpacing.md),
          ],

          _buildRoleHealthStrip(enterprise),
          const SizedBox(height: AppSpacing.md),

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

          // 1. Секция «Штат» с бейджем количества сотрудников и кнопкой справки
          Row(
            children: [
              const Text('Штат', style: AppTextStyles.headlineMedium),
              const SizedBox(width: AppSpacing.xs),
              IconButton(
                icon: const Icon(
                  Icons.help_outline,
                  size: 20,
                  color: AppColors.textSecondary,
                ),
                tooltip: 'Теория: персонал предприятия (урок 4.1)',
                onPressed: () => context.push('/book/lesson?id=4.1'),
              ),
              const Spacer(),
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
              const SizedBox(width: AppSpacing.xs),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: enterprise.usedStaffSlots >= enterprise.maxStaffSlots
                      ? AppColors.warningLight
                      : AppColors.surfaceSubtle,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.cardBorder),
                ),
                child: Text(
                  'до ${enterprise.maxStaffSlots} (${enterprise.totalAreaSqm} м²)',
                  style: AppTextStyles.labelSmall.copyWith(
                    color: enterprise.usedStaffSlots >= enterprise.maxStaffSlots
                        ? AppColors.warning
                        : AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),

          // Быстрые кнопки управления штатом (сразу на виду сверху)
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  key: const Key('fire_staff_button'),
                  onPressed: () {
                    final simBloc = context.read<SimulationBloc>();
                    showAdaptiveActionSheet<void>(
                      context: context,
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
                    minimumSize: const Size.fromHeight(44),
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
                    showAdaptiveActionSheet<void>(
                      context: context,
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
                    minimumSize: const Size.fromHeight(44),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),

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

          // Блок «Ожидают выхода на работу» (если есть pendingHires)
          if (enterprise.pendingHires.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            const Text(
              'Ожидают выхода на работу',
              style: AppTextStyles.titleMedium,
            ),
            const SizedBox(height: AppSpacing.sm),
            ...enterprise.pendingHires.map((hire) {
              final daysLeft =
                  hire.startDate.dayIndex - enterprise.currentDate.dayIndex;
              return Container(
                margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.cardBorder),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.xs),
                      decoration: BoxDecoration(
                        color: AppColors.warningLight,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.schedule,
                        color: AppColors.warning,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(hire.position, style: AppTextStyles.titleMedium),
                          const SizedBox(height: 2),
                          Text(
                            'Оклад ${formatMoney(hire.monthlySalary)} · Выход: ${formatSimDate(hire.startDate)}',
                            style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.warningLight,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: AppColors.warning.withValues(alpha: 0.5),
                        ),
                      ),
                      child: Text(
                        'через $daysLeft дн.',
                        style: AppTextStyles.labelSmall.copyWith(
                          color: AppColors.warning,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],

          const SizedBox(height: AppSpacing.md),

          // Шахматка смен на 14 дней
          ShiftScheduleCard(schedules: buildStaffShiftSchedule(enterprise)),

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
        ],
      ),
    );
  }

  Widget _buildRoleHealthStrip(Enterprise enterprise) {
    final activeCashiers = enterprise.employees
        .where(
          (e) =>
              (e.position.toLowerCase().contains('кассир') ||
                  e.position.toLowerCase().contains('продавец')) &&
              e.sickDaysRemaining <= 0,
        )
        .length;
    final throughputPct = enterprise.settings.realism.activeStaffRoles
        ? (activeCashiers >= 2
              ? 100
              : activeCashiers == 1
              ? 75
              : 20)
        : 100;
    final fatiguePct = (enterprise.bakerFatigue * 100).round();
    final sanitationPct = (enterprise.sanitationScore * 100).round();
    final internsCount = enterprise.settings.realism.activeStaffRoles
        ? enterprise.employees
              .where((e) => (enterprise.dayIndex - e.hiredDayIndex) < 14)
              .length
        : 0;
    final sickCount = enterprise.employees
        .where((e) => e.sickDaysRemaining > 0)
        .length;

    return Container(
      key: const Key('staff_role_health_strip'),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Роли и состояние команды',
            style: AppTextStyles.titleSmall.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              _RoleBadgePill(
                label: 'Кассиры: $activeCashiers · пропуск $throughputPct%',
                isWarning: throughputPct < 100,
              ),
              _RoleBadgePill(
                label: 'Санитария: $sanitationPct%',
                isWarning: sanitationPct < 80,
              ),
              _RoleBadgePill(
                label: 'Усталость пекарей: $fatiguePct%',
                isWarning: fatiguePct >= 50,
              ),
              if (internsCount > 0)
                _RoleBadgePill(
                  label: 'Адаптация (×0,75): $internsCount',
                  isWarning: true,
                ),
              if (sickCount > 0)
                _RoleBadgePill(
                  label: 'На больничном: $sickCount',
                  isWarning: true,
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

class _RoleBadgePill extends StatelessWidget {
  const _RoleBadgePill({required this.label, this.isWarning = false});

  final String label;
  final bool isWarning;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isWarning ? AppColors.warningLight : AppColors.primarySurface,
        borderRadius: AppSpacing.borderRadiusPill,
        border: Border.all(
          color: isWarning ? AppColors.warning : AppColors.cardBorder,
        ),
      ),
      child: Text(
        label,
        style: AppTextStyles.labelSmall.copyWith(
          color: isWarning ? AppColors.warningDark : AppColors.primaryDark,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
