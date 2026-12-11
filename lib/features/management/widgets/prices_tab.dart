import 'package:flutter/material.dart' hide Simulation;
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/format/money_format.dart';
import '../../../core/layout/breakpoints.dart';
import '../../../core/widgets/stepper_field.dart';
import '../../../core/widgets/value_row.dart';
import '../../../engine/formulas/pricing.dart';
import '../../../engine/money.dart';
import '../../../engine/presets/bakery_preset.dart';
import '../../../engine/simulation.dart';
import '../cubit/management_cubit.dart';
import '../cubit/management_state.dart';
import 'decision_preview_card.dart';
import 'demand_curve_chart.dart';
import 'evening_discount_card.dart';

/// Вкладка «Цены» (макет N15_management_prices).
class PricesTab extends StatelessWidget {
  final Simulation simulation;
  final ManagementState state;
  final ManagementCubit cubit;

  const PricesTab({
    super.key,
    required this.simulation,
    required this.state,
    required this.cubit,
  });

  @override
  Widget build(BuildContext context) {
    final enterprise = simulation.enterprise;
    final preset = enterprise.preset;

    // Проверяем, есть ли превышение плана над новым спросом для предупреждения
    String? overproductionWarning;
    for (final p in preset.products) {
      final basePlan = state.draftPlans[p.id] ?? cubit.scheduledPlanFor(p.id);
      final newPrice = state.draftPrices[p.id] ?? cubit.scheduledPriceFor(p.id);

      final curveResult = LinearDemandCurve.fromReferencePoint(
        q0: p.baseDemandDaily,
        p0: p.retailPriceWithVat,
        elasticity: p.priceElasticity,
      );
      final newDemand = curveResult.isDefined
          ? curveResult.valueOrThrow.discreteDemand(newPrice)
          : p.baseDemandDaily;

      if (basePlan > newDemand && state.draftPrices.containsKey(p.id)) {
        final tail = preset.isFinishedGoodsPerishable
            ? 'непроданное спишется.'
            : 'излишек останется на складе ГП.';
        overproductionWarning =
            'План выпуска ${p.name.split(' ').first.toLowerCase()} $basePlan шт. больше нового спроса $newDemand шт. — $tail';
        break;
      }
    }

    return SingleChildScrollView(
      padding: AppSpacing.screenPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Отпускные цены', style: AppTextStyles.titleLarge),
                  const SizedBox(width: AppSpacing.xs),
                  IconButton(
                    icon: const Icon(
                      Icons.help_outline_rounded,
                      size: 20,
                      color: AppColors.primary,
                    ),
                    tooltip: 'Теория: Методы ценообразования',
                    onPressed: () => context.push('/book/lesson?id=7.1'),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),

          // Карточки продуктов с ценами
          for (final product in preset.products) ...[
            _buildProductPriceCard(context, product),
            const SizedBox(height: AppSpacing.sm),
          ],

          // Предупреждающий баннер превышения плана над спросом
          if (overproductionWarning != null) ...[
            const SizedBox(height: AppSpacing.xs),
            _buildWarningBanner(context, overproductionWarning),
            const SizedBox(height: AppSpacing.sm),
          ],

          const SizedBox(height: AppSpacing.xs),

          // Вечерняя уценка («после 18:00») — только для скоропортящейся продукции
          if (preset.isFinishedGoodsPerishable) ...[
            EveningDiscountCard(
              currentDiscount:
                  state.draftEveningDiscount ??
                  cubit.scheduledEveningDiscount(),
              isFeatureEnabled:
                  enterprise.settings.realism.weatherAndEveningDiscount,
              onChanged: cubit.setEveningDiscount,
            ),
            const SizedBox(height: AppSpacing.md),
          ] else
            const SizedBox(height: AppSpacing.md),

          // Предпросмотр на 30 дней (на ПК показан справа в DesktopPreviewPanel)
          if (!isDesktopLayout(context)) ...[
            DecisionPreviewCard(
              comparison: state.comparison,
              isPricesTab: true,
              preset: preset,
              draftPlans: state.draftPlans,
              draftPrices: state.draftPrices,
              currentPrices: simulation.enterprise.retailPrices,
            ),
            const SizedBox(height: AppSpacing.md),
          ],

          // Ссылка на теорию в книге
          Center(
            child: TextButton.icon(
              onPressed: () => context.push('/book/lesson?id=7.1'),
              icon: const Icon(Icons.school_outlined, size: 18),
              label: const Text(
                'Разобраться в теме: Ценообразование и эластичность >',
                style: TextStyle(decoration: TextDecoration.underline),
              ),
            ),
          ),

          SizedBox(height: isDesktopLayout(context) ? AppSpacing.lg : 80),
        ],
      ),
    );
  }

  Widget _buildProductPriceCard(BuildContext context, ProductConfig product) {
    final enterprise = simulation.enterprise;
    final activePrice =
        enterprise.retailPrices[product.id] ?? product.retailPriceWithVat;
    final pendingPrice = cubit.pendingPriceFor(product.id);
    final basePrice = pendingPrice ?? activePrice;
    final currentDraft = state.draftPrices[product.id] ?? basePrice;
    final isModified = state.draftPrices.containsKey(product.id);
    final hasPendingChange =
        pendingPrice != null && pendingPrice != activePrice;
    final isExpanded = state.expandedProductIds.contains(product.id);

    // Расчёт показателей спроса и маржи
    final curveResult = LinearDemandCurve.fromReferencePoint(
      q0: product.baseDemandDaily,
      p0: product.retailPriceWithVat,
      elasticity: product.priceElasticity,
    );
    final curve = curveResult.valueOrThrow;
    final baseDemand = curve.discreteDemand(basePrice);
    final newDemand = curve.discreteDemand(currentDraft);

    final directCost = Money(
      (enterprise.preset.directCostPerUnit(product) * 100).round(),
    );

    final effectiveVatBp = enterprise.settings.tax.effectiveVatEnabled
        ? enterprise.preset.productVatRateBp
        : 0;
    final baseNet = effectiveVatBp > 0
        ? basePrice.netFromGross(effectiveVatBp)
        : basePrice;
    final draftNet = effectiveVatBp > 0
        ? currentDraft.netFromGross(effectiveVatBp)
        : currentDraft;

    final baseUnitMargin = baseNet - directCost;
    final draftUnitMargin = draftNet - directCost;

    final baseDailyMargin = baseUnitMargin * baseDemand;
    final draftDailyMargin = draftUnitMargin * newDemand;

    final basePriceByn = product.retailPriceWithVat.kopecks / 100.0;
    final isLargePrice = basePriceByn >= 20.0;
    final double sliderMin = isLargePrice
        ? ((basePriceByn * 0.5) / 5.0).floor() * 5.0
        : 0.50;
    final double sliderMax = isLargePrice
        ? ((basePriceByn * 2.0) / 5.0).ceil() * 5.0
        : 15.0;
    final double priceStep = isLargePrice ? 5.0 : 0.10;
    final int sliderDivisions = isLargePrice
        ? ((sliderMax - sliderMin) / priceStep).round().clamp(10, 200)
        : 145;
    final sliderValue = (currentDraft.kopecks / 100.0).clamp(
      sliderMin,
      sliderMax,
    );

    return Container(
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
            children: [
              Expanded(
                child: InkWell(
                  onTap: () => cubit.toggleProductExpanded(product.id),
                  borderRadius: AppSpacing.borderRadiusSm,
                  child: Row(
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
                                  ? '${formatMoney(basePrice)} → ${formatMoney(currentDraft)} · спрос $newDemand шт. · маржа ${formatMoney(draftUnitMargin)}'
                                  : hasPendingChange
                                  ? 'На след. цикл: ${formatMoney(pendingPrice)} (сейчас ${formatMoney(activePrice)}) · спрос $newDemand шт.'
                                  : 'Спрос: $newDemand шт./день · маржа ${formatMoney(draftUnitMargin)}/шт.',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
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
                    ],
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              StepperField(
                value: currentDraft.kopecks / 100.0,
                min: sliderMin,
                max: sliderMax,
                step: priceStep,
                unit: 'Br',
                formatter: (val) => formatMoney(
                  Money((val * 100).round()),
                  showKopecks: !isLargePrice,
                ),
                onChanged: (val) {
                  final kopecks = (val * 100).round();
                  cubit.setRetailPrice(product.id, Money(kopecks));
                },
              ),
              IconButton(
                tooltip: isExpanded
                    ? 'Свернуть график'
                    : 'График спроса и маржа',
                icon: Icon(
                  isExpanded ? Icons.expand_less : Icons.expand_more,
                  color: AppColors.textSecondary,
                ),
                onPressed: () => cubit.toggleProductExpanded(product.id),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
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
              value: sliderValue,
              min: sliderMin,
              max: sliderMax,
              divisions: sliderDivisions,
              activeColor: AppColors.primary,
              inactiveColor: AppColors.surfaceMuted,
              onChanged: (val) {
                final stepKopecks = (priceStep * 100).round();
                final snappedKopecks =
                    ((val * 100) / stepKopecks).round() * stepKopecks;
                cubit.setRetailPrice(
                  product.id,
                  Money(snappedKopecks),
                  immediateForecast: false,
                );
              },
              onChangeEnd: (_) => cubit.refreshPreview(),
            ),
          ),

          if (isExpanded) ...[
            const SizedBox(height: AppSpacing.md),
            const Divider(height: 1, color: AppColors.divider),
            const SizedBox(height: AppSpacing.sm),

            ValueRow(
              label: 'Новая цена без НДС',
              value: formatMoney(draftNet),
              isEmphasized: true,
            ),

            const SizedBox(height: AppSpacing.sm),

            // График спроса от цены
            DemandCurveMiniChart(
              basePrice: basePrice,
              baseDemand: baseDemand,
              newPrice: currentDraft,
              newDemand: newDemand,
              elasticity: product.priceElasticity,
            ),

            const SizedBox(height: AppSpacing.sm),

            ValueRow(
              label: 'Маржа на ед.',
              previousValue: formatMoney(baseUnitMargin),
              newValue: formatMoney(draftUnitMargin),
              isPositiveDelta: draftUnitMargin >= baseUnitMargin,
            ),
            ValueRow(
              label: 'Маржинальный доход в день',
              previousValue: formatMoney(baseDailyMargin),
              newValue: formatMoney(draftDailyMargin),
              isPositiveDelta: draftDailyMargin >= baseDailyMargin,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildWarningBanner(BuildContext context, String warningText) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.warningLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.warning_amber_rounded,
                color: AppColors.warning,
                size: 22,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  warningText,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => cubit.selectTab(0),
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text(
                'Скорректировать план >',
                style: TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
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
      case 'table_oak':
        icon = Icons.table_restaurant_outlined;
      case 'wardrobe':
        icon = Icons.door_sliding_outlined;
      case 'chair_set':
        icon = Icons.chair_outlined;
      case 'jacket':
      case 'trousers':
      case 'shirt':
        icon = Icons.checkroom_outlined;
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
}
