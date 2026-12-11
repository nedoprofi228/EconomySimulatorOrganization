import 'dart:math' as math;

import 'package:flutter/material.dart' hide Simulation;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/format/date_format.dart';
import '../../../core/format/money_format.dart';
import '../../../core/widgets/app_bottom_sheet.dart';
import '../../../core/widgets/forecast_badge.dart';
import '../../../core/widgets/section_card.dart';
import '../../../core/widgets/value_row.dart';
import '../../../engine/accounting/accounts.dart';
import '../../../engine/formulas/fixed_assets.dart';
import '../../../engine/model/enterprise.dart';
import '../../../engine/model/equipment.dart';
import '../../../engine/model/expansion.dart';
import '../../../engine/money.dart';
import '../../../engine/presets/bakery_preset.dart';
import '../../../engine/simulation.dart';
import '../../simulation/bloc/simulation_bloc.dart';
import '../cubit/management_cubit.dart';
import '../cubit/management_state.dart';
import 'buy_equipment_sheet.dart';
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
    final equipmentList = enterprise.equipment;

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
                const SizedBox(height: AppSpacing.xs),
                ValueRow(
                  label: 'Слоты по площади (${enterprise.totalAreaSqm} м²)',
                  valueWidget: Text(
                    '${enterprise.usedEquipmentSlots} / ${enterprise.maxEquipmentSlots} ед.',
                    style: AppTextStyles.bodyMedium.copyWith(
                      color:
                          enterprise.usedEquipmentSlots >=
                              enterprise.maxEquipmentSlots
                          ? AppColors.warning
                          : AppColors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        key: const Key('equipment_buy_btn'),
                        onPressed: () {
                          final simBloc = context.read<SimulationBloc>();
                          showAdaptiveActionSheet<void>(
                            context: context,
                            builder: (ctx) =>
                                BlocProvider<SimulationBloc>.value(
                                  value: simBloc,
                                  child: BuyEquipmentSheet(
                                    simulation: simulation,
                                    onGoToExpansion: () => cubit.selectTab(6),
                                  ),
                                ),
                          );
                        },
                        icon: const Icon(
                          Icons.add_shopping_cart_rounded,
                          size: 18,
                        ),
                        label: const Text('Купить оборудование'),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    OutlinedButton(
                      key: const Key('equipment_go_expansion_btn'),
                      onPressed: () => cubit.selectTab(6),
                      child: const Text('Площади →'),
                    ),
                  ],
                ),
              ],
            ),
          ),

          if (enterprise.pendingInvestments.any(
            (i) => i.kind == InvestmentKind.equipment,
          )) ...[
            const SizedBox(height: AppSpacing.md),
            SectionCard(
              title: 'Оборудование в пути и на монтаже (сч. 08)',
              subtitle: 'Автоматически вводится в эксплуатацию по сроку',
              child: Column(
                children: enterprise.pendingInvestments
                    .where((i) => i.kind == InvestmentKind.equipment)
                    .map(
                      (inv) => Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                        child: ValueRow(
                          label: inv.title,
                          valueWidget: Text(
                            'ввод ${formatSimDate(inv.completionDate)} (осталось ${inv.daysRemaining(enterprise.currentDate)} дн.)',
                            style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
          ],

          const SizedBox(height: AppSpacing.lg),

          // 2. Список оборудования
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Единицы оборудования',
                  style: AppTextStyles.titleMedium,
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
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
    EquipmentState eq,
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

    // Описание из пресета
    EquipmentConfig? config;
    try {
      config = enterprise.preset.equipment.firstWhere((c) => c.id == eq.id);
    } catch (_) {
      config = null;
    }
    final roleDescription = config?.roleDescription ?? 'оборудование';

    // 2. Риск поломки по F216
    final pDaily =
        equipmentBreakdownProbability(condition: condition).valueOrNull ??
        0.001;
    final p30 = 1.0 - math.pow(1.0 - pDaily, 30);
    final p30Pct = (p30 * 100.0).clamp(0.0, 100.0);

    Color riskColor;
    Color riskBgColor;
    String riskTitle;
    if (p30Pct < 10.0) {
      riskColor = AppColors.primary;
      riskBgColor = AppColors.primaryLight;
      riskTitle =
          'Шанс поломки за 30 дней: ${p30Pct.toStringAsFixed(1)}% (низкий)';
    } else if (p30Pct <= 30.0) {
      riskColor = AppColors.warning;
      riskBgColor = AppColors.warningLight;
      riskTitle =
          'Шанс поломки за 30 дней: ${p30Pct.toStringAsFixed(1)}% (умеренный)';
    } else {
      riskColor = AppColors.danger;
      riskBgColor = AppColors.dangerLight;
      riskTitle =
          'Шанс поломки за 30 дней: ${p30Pct.toStringAsFixed(1)}% (высокий)';
    }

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
                      roleDescription,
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

          const SizedBox(height: AppSpacing.sm),

          // 1. Информативная строка: Роль и последствие поломки (ECONOMIC_MODEL §11.4)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.surfaceSubtle,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.cardBorder, width: 0.5),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.info_outline,
                  size: 16,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    _getRoleAndConsequence(eq.id),
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 6),

          // 2. Информативная строка: Риск поломки за 30 дней с бейджем и пометкой
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: riskBgColor.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: riskColor.withValues(alpha: 0.4),
                width: 0.5,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        riskTitle,
                        style: AppTextStyles.labelSmall.copyWith(
                          color: riskColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const ForecastBadge.forecast(isCompact: true),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  'Прогноз · Оценка модели, не гарантия',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                    fontSize: 10,
                  ),
                ),
              ],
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

          const SizedBox(height: AppSpacing.sm),

          // Ссылка на теорию планового ТО
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton.icon(
                onPressed: () => context.push('/book/lesson?id=2.3'),
                icon: const Icon(
                  Icons.school_outlined,
                  size: 15,
                  color: AppColors.primary,
                ),
                label: Text(
                  'Экономика планового ТО →',
                  style: AppTextStyles.labelSmall.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),

          // Кнопка обслуживания
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              key: Key('repair_equipment_${eq.id}'),
              onPressed: () {
                final simBloc = context.read<SimulationBloc>();
                showAdaptiveActionSheet<void>(
                  context: context,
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

  String _getRoleAndConsequence(String id) {
    final idLower = id.toLowerCase();
    if (idLower.contains('oven')) {
      return 'Мощность 660 ед./день · при поломке выпуск 0%';
    } else if (idLower.contains('mixer')) {
      return 'Критичный узел · при поломке выпуск 0%';
    } else if (idLower.contains('proofer')) {
      return 'При поломке мощность печи падает на −50%';
    } else if (idLower.contains('fridge') || idLower.contains('display')) {
      return 'При поломке растут списания порчи';
    } else {
      return 'Вспомогательное оборудование · на выпуск напрямую не влияет';
    }
  }
}
