import 'package:flutter/material.dart' hide Simulation;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/format/date_format.dart';
import '../../../engine/model/enterprise.dart';
import '../../../engine/presets/bakery_preset.dart';
import '../../../engine/simulation.dart';
import '../../simulation/bloc/simulation_bloc.dart';
import '../cubit/management_cubit.dart';
import '../cubit/management_state.dart';
import 'decision_preview_card.dart';
import 'order_sheet.dart';

/// Вкладка «Закупки и склад» (макет N05_inventory_purchases, SCREENS.md §22).
class PurchasesTab extends StatelessWidget {
  final Simulation simulation;
  final ManagementState state;
  final ManagementCubit cubit;

  const PurchasesTab({
    super.key,
    required this.simulation,
    required this.state,
    required this.cubit,
  });

  @override
  Widget build(BuildContext context) {
    final enterprise = simulation.enterprise;
    final isAutoOrder = state.draftAutoOrder ?? enterprise.isAutoOrderEnabled;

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

          // 1. Верхняя карточка автозаказа
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: state.draftAutoOrder != null
                    ? AppColors.primary
                    : AppColors.cardBorder,
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(AppSpacing.xs),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.inventory_2_outlined,
                    color: AppColors.primary,
                    size: 24,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Text(
                            'Автозаказ',
                            style: AppTextStyles.titleMedium,
                          ),
                          if (state.draftAutoOrder != null) ...[
                            const SizedBox(width: AppSpacing.xs),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primaryLight,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                'изменено',
                                style: AppTextStyles.labelSmall.copyWith(
                                  color: AppColors.primary,
                                  fontSize: 10,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      Text(
                        'При достижении точки заказа',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: isAutoOrder,
                  activeThumbColor: AppColors.primary,
                  onChanged: (val) => cubit.toggleAutoOrder(val),
                ),
              ],
            ),
          ),

          const SizedBox(height: AppSpacing.lg),

          // 2. Секция «Материалы»
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Материалы', style: AppTextStyles.headlineMedium),
                  const SizedBox(width: AppSpacing.xs),
                  IconButton(
                    icon: const Icon(
                      Icons.help_outline_rounded,
                      size: 20,
                      color: AppColors.primary,
                    ),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    tooltip: 'Открыть урок',
                    onPressed: () => context.push('/book/lesson?id=3.3'),
                  ),
                ],
              ),
              Text(
                formatSimDate(enterprise.currentDate),
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),

          // Таблица запасов сырья
          Container(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Column(
              children: [
                // Шапка таблицы
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                  decoration: const BoxDecoration(
                    color: AppColors.surfaceSubtle,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(11),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: Text(
                          'Материал',
                          style: AppTextStyles.labelSmall.copyWith(
                            fontWeight: FontWeight.bold,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          'Остаток',
                          textAlign: TextAlign.right,
                          style: AppTextStyles.labelSmall.copyWith(
                            fontWeight: FontWeight.bold,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          'Дней\nзапаса',
                          textAlign: TextAlign.right,
                          style: AppTextStyles.labelSmall.copyWith(
                            fontWeight: FontWeight.bold,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          'Точка\nзаказа',
                          textAlign: TextAlign.right,
                          style: AppTextStyles.labelSmall.copyWith(
                            fontWeight: FontWeight.bold,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Строки материалов
                ...enterprise.preset.materials.map((m) {
                  final stock = enterprise.materialStock[m.id] ?? 0.0;
                  final dailyConsumption = _calcDailyConsumption(
                    enterprise,
                    m.id,
                  );
                  final daysOfStock = dailyConsumption > 0
                      ? stock / dailyConsumption
                      : 999.0;
                  final rop = (m.deliveryDays + 2) * dailyConsumption;
                  final isWarning = stock <= rop;

                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm,
                    ),
                    decoration: const BoxDecoration(
                      border: Border(
                        top: BorderSide(color: AppColors.divider, width: 0.5),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: Text(m.name, style: AppTextStyles.bodyMedium),
                        ),
                        Expanded(
                          flex: 2,
                          child: Text(
                            '${_formatQuantity(stock)} ${m.unit}',
                            textAlign: TextAlign.right,
                            style: AppTextStyles.bodyMedium,
                          ),
                        ),
                        Expanded(
                          flex: 2,
                          child: Text(
                            daysOfStock > 100
                                ? '>99'
                                : daysOfStock.toStringAsFixed(1),
                            textAlign: TextAlign.right,
                            style: AppTextStyles.bodyMedium.copyWith(
                              fontWeight: FontWeight.bold,
                              color: isWarning
                                  ? AppColors.warning
                                  : AppColors.textPrimary,
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 2,
                          child: Text(
                            '${_formatQuantity(rop)} ${m.unit}',
                            textAlign: TextAlign.right,
                            style: AppTextStyles.bodyMedium.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),

          const SizedBox(height: AppSpacing.xs),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
            child: Text(
              'Расчёт точки заказа учитывает доставку и страховой запас на 2 дня. Прочие остатки взяты из пресета.',
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textSecondary,
                fontSize: 11,
              ),
            ),
          ),

          const SizedBox(height: AppSpacing.lg),

          // 3. Секция «Поставщики»
          const Text('Поставщики', style: AppTextStyles.headlineMedium),
          const SizedBox(height: AppSpacing.sm),

          ...enterprise.preset.materials.map((m) {
            final deliveryLabel = m.deliveryDays == 1
                ? 'Поставка за 1 день'
                : 'Поставка за ${m.deliveryDays} дня';
            final paymentLabel = m.isPrepayment
                ? 'Предоплата'
                : 'Отсрочка ${m.deferredPaymentDays} дней';

            return Container(
              margin: const EdgeInsets.only(bottom: AppSpacing.sm),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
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
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.local_shipping_outlined,
                      color: AppColors.primary,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _getSupplierDisplayName(m),
                          style: AppTextStyles.titleMedium,
                        ),
                        Text(
                          paymentLabel,
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      deliveryLabel,
                      style: AppTextStyles.labelSmall.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),

          const SizedBox(height: AppSpacing.md),

          // 4. Кнопка «+ Оформить заказ»
          OutlinedButton.icon(
            key: const Key('order_material_button'),
            onPressed: () {
              final simBloc = context.read<SimulationBloc>();
              showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                backgroundColor: Colors.transparent,
                builder: (ctx) => BlocProvider<SimulationBloc>.value(
                  value: simBloc,
                  child: OrderSheet(simulation: simulation),
                ),
              );
            },
            icon: const Icon(Icons.add, color: AppColors.primary),
            label: Text(
              'Оформить заказ',
              style: AppTextStyles.titleMedium.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: AppColors.primary, width: 1.5),
              minimumSize: const Size.fromHeight(50),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  double _calcDailyConsumption(Enterprise enterprise, String materialId) {
    var consumption = 0.0;
    for (final product in enterprise.preset.products) {
      final plan =
          state.draftPlans[product.id] ??
          enterprise.productionPlan[product.id] ??
          product.dailyProductionPlan;
      final norm =
          enterprise.preset.consumptionNorms[product.id]?[materialId] ?? 0.0;
      consumption += plan * norm;
    }
    return consumption;
  }

  String _formatQuantity(double val) {
    if (val == val.roundToDouble()) {
      return val.toInt().toString();
    }
    return val.toStringAsFixed(1);
  }

  String _getSupplierDisplayName(MaterialConfig m) {
    switch (m.id) {
      case 'flour':
        return 'Мука (Мелькомбинат)';
      case 'butter':
        return 'Масло (Маслозавод)';
      case 'sugar':
        return 'Сахар (Сахарный завод)';
      case 'egg':
        return 'Яйцо (Птицефабрика)';
      case 'packaging':
        return 'Упаковка (УпакСервис)';
      default:
        return m.name;
    }
  }
}
