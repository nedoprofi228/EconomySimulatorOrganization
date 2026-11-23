import 'package:flutter/material.dart' hide Simulation;
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/format/money_format.dart';
import '../../../core/widgets/section_card.dart';
import '../../../core/widgets/stepper_field.dart';
import '../../../engine/presets/bakery_preset.dart';
import '../../../engine/simulation.dart';
import '../cubit/management_cubit.dart';
import '../cubit/management_state.dart';
import 'decision_preview_card.dart';

/// Вкладка «Производство» (макет 06_business_management).
class ProductionTab extends StatelessWidget {
  final Simulation simulation;
  final ManagementState state;
  final ManagementCubit cubit;

  const ProductionTab({
    super.key,
    required this.simulation,
    required this.state,
    required this.cubit,
  });

  @override
  Widget build(BuildContext context) {
    final enterprise = simulation.enterprise;
    final preset = enterprise.preset;

    return SingleChildScrollView(
      padding: AppSpacing.screenPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Заголовок раздела и счётчик изменений
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Flexible(
                      child: Text(
                        'План выпуска на день',
                        style: AppTextStyles.titleLarge,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    IconButton(
                      icon: const Icon(
                        Icons.help_outline_rounded,
                        size: 20,
                        color: AppColors.primary,
                      ),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      tooltip: 'Теория: Мощность и узкие места',
                      onPressed: () => context.push('/book/lesson?id=5.2'),
                    ),
                  ],
                ),
              ),
              if (state.draftPlans.isNotEmpty)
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
                    _formatChangesCount(state.draftPlans.length),
                    style: AppTextStyles.labelSmall.copyWith(
                      color: AppColors.primaryDark,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),

          // Карточки продуктов с планом выпуска
          for (final product in preset.products) ...[
            _buildProductPlanCard(context, product),
            const SizedBox(height: AppSpacing.sm),
          ],

          const SizedBox(height: AppSpacing.sm),

          // Карточка загрузки мощностей (печь и пекари)
          _buildCapacityUtilizationCard(context, preset),

          const SizedBox(height: AppSpacing.md),

          // Предпросмотр последствий решений
          DecisionPreviewCard(
            comparison: state.comparison,
            isPricesTab: false,
            preset: preset,
            draftPlans: state.draftPlans,
            draftPrices: state.draftPrices,
          ),

          const SizedBox(height: 80), // Отступ для нижней кнопки
        ],
      ),
    );
  }

  Widget _buildProductPlanCard(BuildContext context, ProductConfig product) {
    final enterprise = simulation.enterprise;
    final basePlan =
        enterprise.productionPlan[product.id] ?? product.dailyProductionPlan;
    final currentDraft = state.draftPlans[product.id] ?? basePlan;
    final isModified = state.draftPlans.containsKey(product.id);

    final demand =
        enterprise.dailyDemand[product.id] ?? product.baseDemandDaily;
    final stockRemain = currentDraft > demand ? currentDraft - demand : 0;
    final price =
        enterprise.retailPrices[product.id] ?? product.retailPriceWithVat;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        children: [
          Row(
            children: [
              _buildProductIcon(product.id),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name.split(' ').first,
                      style: AppTextStyles.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isModified
                          ? 'Было $basePlan шт./день'
                          : '${formatMoney(price)} за штуку',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: isModified
                            ? AppColors.primary
                            : AppColors.textSecondary,
                        fontWeight: isModified
                            ? FontWeight.w600
                            : FontWeight.normal,
                      ),
                    ),
                  ],
                ),
              ),
              StepperField(
                value: currentDraft,
                min: 0,
                max: 1000,
                step: 5,
                unit: 'шт.',
                onChanged: (val) {
                  cubit.setProductionPlan(product.id, val.toInt());
                },
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          const Divider(height: 1, color: AppColors.divider),
          const SizedBox(height: AppSpacing.xs),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Спрос: $demand шт./день',
                  style: AppTextStyles.labelSmall.copyWith(
                    color: AppColors.textSecondary,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(
                'Остаток: $stockRemain шт.',
                style: AppTextStyles.labelSmall.copyWith(
                  color: stockRemain > 0
                      ? AppColors.warning
                      : AppColors.textSecondary,
                  fontWeight: stockRemain > 0
                      ? FontWeight.w600
                      : FontWeight.normal,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCapacityUtilizationCard(
    BuildContext context,
    BakeryPreset preset,
  ) {
    final enterprise = simulation.enterprise;

    var baseOven = 0.0;
    var baseLabor = 0.0;
    for (final p in preset.products) {
      final plan = enterprise.productionPlan[p.id] ?? p.dailyProductionPlan;
      baseOven += plan * p.ovenLoadingUnits;
      baseLabor += plan * p.bakerTimeMinutes;
    }

    var draftOven = 0.0;
    var draftLabor = 0.0;
    for (final p in preset.products) {
      final plan =
          state.draftPlans[p.id] ??
          (enterprise.productionPlan[p.id] ?? p.dailyProductionPlan);
      draftOven += plan * p.ovenLoadingUnits;
      draftLabor += plan * p.bakerTimeMinutes;
    }

    const ovenMax = 660.0; // 60 ед/ч * 11 ч
    const laborMax = 1320.0; // 2 пекаря * 11 ч * 60 мин

    final baseOvenPct = (baseOven / ovenMax * 100).round();
    final draftOvenPct = (draftOven / ovenMax * 100).round();

    final baseLaborPct = (baseLabor / laborMax * 100).round();
    final draftLaborPct = (draftLabor / laborMax * 100).round();

    return SectionCard(
      title: 'Использование мощностей',
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Flexible(
                      child: Text(
                        'Загрузка печи',
                        style: AppTextStyles.labelMedium,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Text(
                      '$baseOvenPct%',
                      style: AppTextStyles.labelLarge.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                LinearProgressIndicator(
                  value: (baseOvenPct / 100).clamp(0.0, 1.0),
                  backgroundColor: AppColors.surfaceSubtle,
                  color: baseOvenPct > 100
                      ? AppColors.danger
                      : AppColors.primary,
                  minHeight: 6,
                  borderRadius: BorderRadius.circular(3),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'По новому плану · $draftOvenPct%',
                  style: AppTextStyles.labelSmall.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Flexible(
                      child: Text(
                        'Загрузка пекарей',
                        style: AppTextStyles.labelMedium,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Text(
                      '$baseLaborPct%',
                      style: AppTextStyles.labelLarge.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                LinearProgressIndicator(
                  value: (baseLaborPct / 100).clamp(0.0, 1.0),
                  backgroundColor: AppColors.surfaceSubtle,
                  color: baseLaborPct > 100
                      ? AppColors.danger
                      : AppColors.primary,
                  minHeight: 6,
                  borderRadius: BorderRadius.circular(3),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'По новому плану · $draftLaborPct%',
                  style: AppTextStyles.labelSmall.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductIcon(String id) {
    IconData icon;
    switch (id) {
      case 'baton':
        icon = Icons.bakery_dining_outlined;
      case 'bun':
        icon = Icons.cookie_outlined;
      case 'croissant':
        icon = Icons.breakfast_dining_outlined;
      default:
        icon = Icons.fastfood_outlined;
    }

    return Container(
      width: 40,
      height: 40,
      decoration: const BoxDecoration(
        color: AppColors.primaryLight,
        shape: BoxShape.circle,
      ),
      child: Icon(icon, color: AppColors.primary, size: 22),
    );
  }

  String _formatChangesCount(int count) {
    if (count == 1) return '1 изменение';
    if (count >= 2 && count <= 4) return '$count изменения';
    return '$count изменений';
  }
}
