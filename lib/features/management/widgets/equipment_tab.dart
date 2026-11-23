import 'package:flutter/material.dart' hide Simulation;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/format/money_format.dart';
import '../../../core/widgets/section_card.dart';
import '../../../core/widgets/value_row.dart';
import '../../../engine/accounting/accounts.dart';
import '../../../engine/model/enterprise.dart';
import '../../../engine/money.dart';
import '../../../engine/presets/bakery_preset.dart';
import '../../../engine/simulation.dart';
import '../../simulation/bloc/simulation_bloc.dart';
import '../cubit/management_cubit.dart';
import '../cubit/management_state.dart';
import 'repair_equipment_sheet.dart';

/// Вкладка «Оборудование» экрана управления (макет N07_equipment, SCREENS.md §26).
class EquipmentTab extends StatelessWidget {
  final Simulation simulation;
  final ManagementState state;
  final ManagementCubit cubit;

  const EquipmentTab({
    super.key,
    required this.simulation,
    required this.state,
    required this.cubit,
  });

  @override
  Widget build(BuildContext context) {
    final enterprise = simulation.enterprise;
    final equipmentList = enterprise.preset.equipment;

    // Расчёт общей первоначальной стоимости, накопленной амортизации и остаточной стоимости
    final totalInitialCost = equipmentList.fold<Money>(
      Money.zero,
      (sum, eq) => sum + eq.cost,
    );

    final totalMonthlyDepreciation = equipmentList.fold<Money>(
      Money.zero,
      (sum, eq) => sum + eq.monthlyDepreciation,
    );

    // Накопленная амортизация по счёту 02
    final bal02 = enterprise.ledger.getBalance(Account.a02);
    final totalAccumulatedDepr = bal02.credit;
    final totalResidualValue = totalInitialCost - totalAccumulatedDepr;

    return SingleChildScrollView(
      padding: AppSpacing.screenPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Сводная карточка основных средств
          SectionCard(
            title: 'Основные средства',
            subtitle: 'Накопленная амортизация и остаточная стоимость',
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(
                    Icons.help_outline_rounded,
                    size: 20,
                    color: AppColors.primary,
                  ),
                  tooltip: 'Открыть урок',
                  onPressed: () => context.push('/book/lesson?id=L04'),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    '${equipmentList.length} ед.',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            child: Column(
              children: [
                ValueRow(
                  label: 'Первоначальная стоимость',
                  value: formatMoney(totalInitialCost),
                ),
                const SizedBox(height: AppSpacing.xs),
                ValueRow(
                  label: 'Накопленная амортизация (сч. 02)',
                  value: formatMoney(totalAccumulatedDepr),
                ),
                const SizedBox(height: AppSpacing.xs),
                ValueRow(
                  label: 'Остаточная стоимость (баланс)',
                  value: formatMoney(totalResidualValue),
                  isEmphasized: true,
                ),
                const Divider(height: AppSpacing.lg),
                ValueRow(
                  label: 'Ежемесячная амортизация',
                  value: '${formatMoney(totalMonthlyDepreciation)} / мес',
                ),
              ],
            ),
          ),

          const SizedBox(height: AppSpacing.lg),

          // 2. Список оборудования
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Единицы оборудования',
                style: AppTextStyles.titleMedium,
              ),
              Text(
                'Метод: линейный',
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),

          ...equipmentList.map((eq) {
            return _buildEquipmentCard(context, eq, enterprise);
          }),

          const SizedBox(height: AppSpacing.md),

          // 3. Образовательная подсказка об амортизации
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.primaryLight.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.2),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.info_outline,
                  color: AppColors.primary,
                  size: 22,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Амортизация не списывает деньги',
                        style: AppTextStyles.titleSmall.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Амортизация — это бухгалтерский расход, уменьшающий балансовую стоимость оборудования и налогооблагаемую прибыль (Дт 26/44 Кт 02). Реальные деньги со счёта не списываются, поэтому в отчёте о движении денег амортизация возвращается в операционный поток.',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 80),
        ],
      ),
    );
  }

  Widget _buildEquipmentCard(
    BuildContext context,
    EquipmentConfig eq,
    Enterprise enterprise,
  ) {
    final condition = enterprise.equipmentCondition[eq.id] ?? 0.8;
    final isBroken = enterprise.brokenEquipment.contains(eq.id);
    final repairDays = enterprise.equipmentRepairDays[eq.id] ?? 0;

    final conditionPct = (condition * 100).round();

    // Накопленная амортизация конкретного оборудования по тегу в журнале проводок
    var itemAccumulated = Money.zero;
    for (final p in enterprise.ledger.postings) {
      if (p.credit == Account.a02 && p.tags.contains(eq.id)) {
        itemAccumulated = itemAccumulated + p.amount;
      }
    }
    final itemResidual = eq.cost - itemAccumulated;

    final statusText = isBroken
        ? 'Сломано (простой $repairDays дн)'
        : (condition >= 0.8
              ? 'Отличное ($conditionPct%)'
              : (condition >= 0.6
                    ? 'Хорошее ($conditionPct%)'
                    : 'Требует ТО ($conditionPct%)'));

    final statusColor = isBroken
        ? AppColors.danger
        : (condition >= 0.7
              ? AppColors.primary
              : (condition >= 0.4 ? AppColors.warning : AppColors.danger));

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isBroken
              ? AppColors.danger.withValues(alpha: 0.5)
              : AppColors.cardBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Заголовок и статус
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      eq.name,
                      style: AppTextStyles.titleMedium.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      eq.roleDescription,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  statusText,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: statusColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: AppSpacing.sm),

          // Шкала износа / состояния
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: condition,
              minHeight: 6,
              backgroundColor: AppColors.borderSubtle,
              valueColor: AlwaysStoppedAnimation<Color>(statusColor),
            ),
          ),

          const SizedBox(height: AppSpacing.md),

          // Стоимостные показатели
          ValueRow(
            label: 'Первоначальная стоимость',
            value: formatMoney(eq.cost),
          ),
          const SizedBox(height: AppSpacing.xs),
          ValueRow(
            label: 'Накопленная амортизация',
            value: formatMoney(itemAccumulated),
          ),
          const SizedBox(height: AppSpacing.xs),
          ValueRow(
            label: 'Остаточная стоимость',
            value: formatMoney(itemResidual),
            isEmphasized: true,
          ),
          const SizedBox(height: AppSpacing.xs),
          ValueRow(
            label: 'Срок полезного использования',
            value: '${eq.usefulLifeYears} лет (${eq.usefulLifeYears * 12} мес)',
          ),
          const SizedBox(height: AppSpacing.xs),
          ValueRow(
            label: 'Амортизация в месяц',
            value: '${formatMoney(eq.monthlyDepreciation)} / мес',
          ),

          const SizedBox(height: AppSpacing.md),

          // Кнопка обслуживания
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              key: Key('repair_equipment_${eq.id}'),
              onPressed: () {
                final simBloc = context.read<SimulationBloc>();
                showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  backgroundColor: Colors.transparent,
                  builder: (ctx) => BlocProvider<SimulationBloc>.value(
                    value: simBloc,
                    child: RepairEquipmentSheet(
                      simulation: simulation,
                      initialEquipmentId: eq.id,
                    ),
                  ),
                );
              },
              icon: Icon(
                isBroken ? Icons.build : Icons.handyman_outlined,
                size: 18,
                color: isBroken ? AppColors.danger : AppColors.primary,
              ),
              label: Text(
                isBroken ? 'Отремонтировать' : 'Провести ТО (200 Br)',
                style: TextStyle(
                  color: isBroken ? AppColors.danger : AppColors.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
              style: OutlinedButton.styleFrom(
                side: BorderSide(
                  color: isBroken ? AppColors.danger : AppColors.primary,
                  width: 1.2,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
