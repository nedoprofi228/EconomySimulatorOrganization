import 'dart:math' as math;

import 'package:flutter/material.dart' hide Simulation;
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/format/money_format.dart';
import '../../../core/layout/breakpoints.dart';
import '../../../core/widgets/section_card.dart';
import '../../../core/widgets/stepper_field.dart';
import '../../../engine/model/enterprise.dart';
import '../../../engine/model/supply_rule.dart';
import '../../../engine/presets/bakery_preset.dart';
import '../../../engine/reports/supply_forecast.dart';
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
          // Заголовок раздела, быстрая подгонка под спрос и счётчик изменений
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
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
              const SizedBox(width: AppSpacing.xs),
              Flexible(
                child: Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  alignment: WrapAlignment.end,
                  children: [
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
                    if (_hasPlanMismatchWithDemand(enterprise, preset))
                      OutlinedButton.icon(
                        key: const Key('production_match_all_demand_btn'),
                        onPressed: () => _matchAllToDemand(enterprise, preset),
                        icon: const Icon(
                          Icons.auto_fix_high_outlined,
                          size: 15,
                        ),
                        label: const Text('Под спрос'),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 32),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          textStyle: AppTextStyles.labelSmall.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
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

          // Предпросмотр последствий решений (на ПК показан справа в DesktopPreviewPanel)
          if (!isDesktopLayout(context)) ...[
            DecisionPreviewCard(
              comparison: state.comparison,
              isPricesTab: false,
              preset: preset,
              draftPlans: state.draftPlans,
              draftPrices: state.draftPrices,
              currentPrices: simulation.enterprise.retailPrices,
            ),
            const SizedBox(height: 80), // Отступ для нижней кнопки
          ] else
            const SizedBox(height: AppSpacing.lg),
        ],
      ),
    );
  }

  Widget _buildProductPlanCard(BuildContext context, ProductConfig product) {
    final enterprise = simulation.enterprise;
    final activePlan =
        enterprise.productionPlan[product.id] ?? product.dailyProductionPlan;
    final pendingPlan = cubit.pendingPlanFor(product.id);
    final basePlan = pendingPlan ?? activePlan;
    final currentDraft = state.draftPlans[product.id] ?? basePlan;
    final isModified = state.draftPlans.containsKey(product.id);
    final hasPendingChange = pendingPlan != null && pendingPlan != activePlan;

    final demand =
        enterprise.dailyDemand[product.id] ?? product.baseDemandDaily;
    final stockRemain = currentDraft > demand ? currentDraft - demand : 0;
    final price =
        enterprise.retailPrices[product.id] ?? product.retailPriceWithVat;
    final stepSize = demand < 25 ? 1 : 5;
    final sliderMax = demand < 25
        ? math.max(50, demand * 5).toDouble()
        : math.max(1000, demand * 2).toDouble();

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
                          : hasPendingChange
                          ? 'На след. цикл: $pendingPlan шт. (сейчас $activePlan шт.)'
                          : '${formatMoney(price)} за штуку',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: (isModified || hasPendingChange)
                            ? AppColors.primary
                            : AppColors.textSecondary,
                        fontWeight: (isModified || hasPendingChange)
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
                max: sliderMax.toInt(),
                step: stepSize,
                unit: 'шт.',
                onChanged: (val) {
                  cubit.setProductionPlan(product.id, val.toInt());
                },
              ),
            ],
          ),
          const SizedBox(height: 4),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 4,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
            ),
            child: Slider(
              value: currentDraft.toDouble().clamp(0.0, sliderMax),
              min: 0,
              max: sliderMax,
              divisions: math.max(10, sliderMax ~/ stepSize),
              activeColor: AppColors.primary,
              inactiveColor: AppColors.surfaceMuted,
              onChanged: (v) {
                final snapped = (v / stepSize).round() * stepSize;
                cubit.setProductionPlan(
                  product.id,
                  snapped,
                  immediateForecast: false,
                );
              },
              onChangeEnd: (_) => cubit.refreshPreview(),
            ),
          ),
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
              if (currentDraft != demand) ...[
                const SizedBox(width: AppSpacing.xs),
                InkWell(
                  key: Key('production_match_demand_${product.id}'),
                  onTap: () => cubit.setProductionPlan(product.id, demand),
                  borderRadius: BorderRadius.circular(6),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primarySurface,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Text(
                      '= Спрос ($demand)',
                      style: AppTextStyles.labelSmall.copyWith(
                        color: AppColors.primaryDark,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(width: AppSpacing.sm),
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

  bool _hasPlanMismatchWithDemand(Enterprise enterprise, BakeryPreset preset) {
    for (final p in preset.products) {
      final basePlan = cubit.scheduledPlanFor(p.id);
      final currentDraft = state.draftPlans[p.id] ?? basePlan;
      final demand = enterprise.dailyDemand[p.id] ?? p.baseDemandDaily;
      if (currentDraft != demand) return true;
    }
    return false;
  }

  void _matchAllToDemand(Enterprise enterprise, BakeryPreset preset) {
    for (final p in preset.products) {
      final demand = enterprise.dailyDemand[p.id] ?? p.baseDemandDaily;
      cubit.setProductionPlan(p.id, demand);
    }
  }

  Widget _buildCapacityUtilizationCard(
    BuildContext context,
    BakeryPreset preset,
  ) {
    final enterprise = simulation.enterprise;
    final effectivePlans = <String, int>{
      for (final p in preset.products)
        p.id: state.draftPlans[p.id] ?? cubit.scheduledPlanFor(p.id),
    };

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
      final plan = effectivePlans[p.id] ?? p.dailyProductionPlan;
      draftOven += plan * p.ovenLoadingUnits;
      draftLabor += plan * p.bakerTimeMinutes;
    }

    final ovenMax = enterprise.dailyOvenCapacity;
    final laborMax = enterprise.dailyLaborLimitMinutes;

    final baseOvenPct = ovenMax > 0
        ? (baseOven / ovenMax * 100).round()
        : (baseOven > 0 ? 100 : 0);
    final draftOvenPct = ovenMax > 0
        ? (draftOven / ovenMax * 100).round()
        : (draftOven > 0 ? 100 : 0);

    final baseLaborPct = laborMax > 0
        ? (baseLabor / laborMax * 100).round()
        : (baseLabor > 0 ? 100 : 0);
    final draftLaborPct = laborMax > 0
        ? (draftLabor / laborMax * 100).round()
        : (draftLabor > 0 ? 100 : 0);

    final forecasts = buildSupplyForecast(
      enterprise: enterprise,
      overridePlans: effectivePlans,
      horizonDays: 14,
      pendingDecisions: simulation.pendingDecisions,
    );

    MaterialSupplyForecast? criticalForecast;
    for (final f in forecasts) {
      if (criticalForecast == null ||
          f.daysOfCurrentStock < criticalForecast.daysOfCurrentStock) {
        criticalForecast = f;
      }
    }

    MaterialConfig? matConfig;
    if (criticalForecast != null) {
      try {
        matConfig = preset.materials.firstWhere(
          (m) => m.id == criticalForecast!.materialId,
        );
      } catch (_) {
        matConfig = null;
      }
    }

    final deliveryDays = matConfig?.deliveryDays ?? 2;
    final daysOfCurrentStock = criticalForecast?.daysOfCurrentStock ?? 999.0;
    final hasOrderOnWay = (criticalForecast?.onOrderQty ?? 0.0) > 0;
    final hasStockoutRisk = criticalForecast?.hasStockoutRisk ?? false;
    final isAutoCovered =
        (criticalForecast?.effectiveRule.mode ?? SupplyMode.manual) !=
            SupplyMode.manual &&
        !hasStockoutRisk;

    Color statusColor;
    Color statusBgColor;
    String statusLabel;
    if (hasStockoutRisk ||
        (!isAutoCovered &&
            daysOfCurrentStock < deliveryDays + 1 &&
            !hasOrderOnWay)) {
      statusColor = AppColors.danger;
      statusBgColor = AppColors.dangerLight;
      statusLabel = 'Риск остановки!';
    } else if (daysOfCurrentStock < deliveryDays + 1 && hasOrderOnWay) {
      statusColor = AppColors.primary;
      statusBgColor = AppColors.primaryLight;
      statusLabel = 'Заказ в пути';
    } else if (isAutoCovered) {
      statusColor = AppColors.primary;
      statusBgColor = AppColors.primaryLight;
      statusLabel = 'Автозаказ';
    } else if (daysOfCurrentStock < deliveryDays + 2) {
      statusColor = AppColors.warning;
      statusBgColor = AppColors.warningLight;
      statusLabel = 'Ниже точки заказа';
    } else {
      statusColor = AppColors.primary;
      statusBgColor = AppColors.primaryLight;
      statusLabel = 'В норме';
    }

    return SectionCard(
      title: 'Использование мощностей',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Text(
                            preset.primaryMachineLabel,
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
                        Flexible(
                          child: Text(
                            preset.primaryWorkerLabel,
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
          if (criticalForecast != null) ...[
            const Divider(height: AppSpacing.lg, color: AppColors.divider),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      const Flexible(
                        child: Text(
                          'Сырьё и упаковка (узкое место)',
                          style: AppTextStyles.labelMedium,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: statusBgColor,
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(
                            color: statusColor.withValues(alpha: 0.5),
                            width: 0.5,
                          ),
                        ),
                        child: Text(
                          statusLabel,
                          style: AppTextStyles.labelSmall.copyWith(
                            color: statusColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 10,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                OutlinedButton.icon(
                  key: const Key('go_to_purchases_button'),
                  onPressed: () => cubit.selectTab(2),
                  icon: const Icon(
                    Icons.shopping_cart_outlined,
                    size: 14,
                    color: AppColors.primary,
                  ),
                  label: Text(
                    'В закупки →',
                    style: AppTextStyles.labelSmall.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    side: const BorderSide(color: AppColors.primary, width: 1),
                    minimumSize: const Size(0, 34),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '${_getShortMaterialName(criticalForecast)} — хватит на ${criticalForecast.daysOfCurrentStock.toStringAsFixed(1)} дн.${hasOrderOnWay ? ' (заказ в пути)' : ''}',
              style: AppTextStyles.bodyMedium.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              state.draftPlans.isNotEmpty
                  ? 'Оценка запаса с учётом изменённого плана выпуска'
                  : 'Оценка текущего запаса по суточному расходу',
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textSecondary,
                fontSize: 11,
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _getShortMaterialName(MaterialSupplyForecast forecast) {
    switch (forecast.materialId) {
      case 'flour':
        return 'Мука';
      case 'butter':
        return 'Масло';
      case 'sugar':
        return 'Сахар';
      case 'egg':
      case 'eggs':
        return 'Яйцо';
      case 'other_raw':
        return 'Прочее сырьё';
      case 'packaging':
        return 'Упаковка';
      case 'ldsp':
        return 'ЛДСП';
      case 'pine_wood':
        return 'Массив сосны';
      case 'hardware':
        return 'Фурнитура';
      case 'edge_glue':
        return 'Кромка и клей';
      case 'carton_pack':
        return 'Гофроупаковка';
      case 'linen_fabric':
        return 'Ткань льняная';
      case 'wool_fabric':
        return 'Ткань костюмная';
      case 'lining':
        return 'Подкладка';
      case 'notions':
        return 'Шв. фурнитура';
      case 'garment_pack':
        return 'Упаковка';
      default:
        return forecast.materialName.split(',').first.trim();
    }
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
      case 'table_oak':
        icon = Icons.table_restaurant_outlined;
      case 'wardrobe':
        icon = Icons.door_sliding_outlined;
      case 'chair_set':
        icon = Icons.chair_outlined;
      case 'shirt_linen':
        icon = Icons.checkroom_outlined;
      case 'trousers':
        icon = Icons.dry_cleaning_outlined;
      case 'coat_autumn':
        icon = Icons.checkroom_rounded;
      default:
        icon = Icons.inventory_2_outlined;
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
