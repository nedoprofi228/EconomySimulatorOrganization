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
import '../../../engine/decisions/decision.dart';
import '../../../engine/model/enterprise.dart';
import '../../../engine/model/material_lot.dart';
import '../../../engine/model/supply_rule.dart';
import '../../../engine/money.dart';
import '../../../engine/presets/bakery_preset.dart';
import '../../../engine/reports/supply_forecast.dart';
import '../../../engine/simulation.dart';
import '../../simulation/bloc/simulation_bloc.dart';
import '../cubit/management_cubit.dart';
import '../cubit/management_state.dart';
import 'decision_preview_card.dart';
import 'order_sheet.dart';
import 'supply_calendar_card.dart';
import 'supply_rule_sheet.dart';

/// Вкладка «Закупки и склад» (макет N05_inventory_purchases, SCREENS.md §22, U02).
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

  void _openSupplyRuleSheet(BuildContext context, String materialId) {
    final simBloc = context.read<SimulationBloc>();
    showAdaptiveActionSheet<void>(
      context: context,
      builder: (ctx) => BlocProvider<SimulationBloc>.value(
        value: simBloc,
        child: SupplyRuleSheet(simulation: simulation, materialId: materialId),
      ),
    );
  }

  void _openOrderSheet(BuildContext context, [String? initialMaterialId]) {
    final simBloc = context.read<SimulationBloc>();
    showAdaptiveActionSheet<void>(
      context: context,
      builder: (ctx) => BlocProvider<SimulationBloc>.value(
        value: simBloc,
        child: OrderSheet(
          simulation: simulation,
          initialMaterialId: initialMaterialId,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final enterprise = simulation.enterprise;
    final isAutoOrder = state.draftAutoOrder ?? cubit.scheduledAutoOrder();
    final effectivePlans = <String, int>{
      for (final p in enterprise.preset.products)
        p.id: state.draftPlans[p.id] ?? cubit.scheduledPlanFor(p.id),
    };

    final forecasts = buildSupplyForecast(
      enterprise: enterprise,
      overridePlans: effectivePlans,
      overrideAutoOrder: state.draftAutoOrder ?? cubit.pendingAutoOrder(),
      pendingDecisions: simulation.pendingDecisions,
    );

    final pendingOrders = enterprise.orders
        .where((o) => !o.isDelivered)
        .toList();
    final queuedOrderDecisions = simulation.pendingDecisions
        .whereType<OrderMaterial>()
        .where((d) => d.quantity > 0)
        .toList();
    final totalActiveOrdersCount =
        pendingOrders.length + queuedOrderDecisions.length;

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

          // 0. Главный блок быстрого заказа сверху (всегда под рукой на ПК и мобильных)
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Закупки и поставки', style: AppTextStyles.titleLarge),
                    Text(
                      'Закажите партию у поставщика или настройте автопополнение',
                      style: AppTextStyles.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              FilledButton.icon(
                key: const Key('order_material_button'),
                onPressed: () => _openOrderSheet(context),
                icon: const Icon(Icons.add_shopping_cart_outlined, size: 18),
                label: const Text('Оформить заказ'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.textOnPrimary,
                  minimumSize: const Size(0, 42),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                    vertical: 10,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),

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

          if (!isAutoOrder) ...[
            const SizedBox(height: AppSpacing.xs),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
              child: Text(
                'Автозаказ выключен — настройте правила по материалам ниже или оформляйте заказы вручную',
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                  fontSize: 11,
                ),
              ),
            ),
          ] else if (state.draftAutoOrder == true) ...[
            const SizedBox(height: AppSpacing.xs),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
              child: Text(
                'Автозаказ будет включён со следующего дня — нажмите «Применить со следующего дня»',
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.primaryDark,
                  fontSize: 11,
                ),
              ),
            ),
          ],

          const SizedBox(height: AppSpacing.md),

          // 2. 14-дневный календарь просадки сырья (U02)
          SupplyCalendarCard(
            forecasts: forecasts,
            onMaterialTap: (matId) => _openSupplyRuleSheet(context, matId),
            onQuickOrderTap: (matId) => _openOrderSheet(context, matId),
          ),

          const SizedBox(height: AppSpacing.lg),

          // 3. Секция «Заказы в пути» (U02)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Заказы в пути',
                    style: AppTextStyles.headlineMedium,
                  ),
                  if (totalActiveOrdersCount > 0) ...[
                    const SizedBox(width: AppSpacing.xs),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primaryLight,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '$totalActiveOrdersCount',
                        style: AppTextStyles.labelSmall.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),

          if (totalActiveOrdersCount == 0)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.local_shipping_outlined,
                    color: AppColors.textSecondary,
                    size: 20,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    'Сейчас активных доставок нет',
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            )
          else ...[
            ...queuedOrderDecisions.map((decision) {
              final mat = enterprise.preset.materials.firstWhere(
                (m) => m.id == decision.materialId,
                orElse: () => enterprise.preset.materials.first,
              );
              final supplierId = enterprise.switchedSuppliers[mat.id] ?? mat.id;
              final deliveryDays = supplierId == 'agro_kombinat'
                  ? 3
                  : mat.deliveryDays;
              final applyDate =
                  decision.date.compareTo(enterprise.currentDate) >= 0
                  ? decision.date.addDays(1)
                  : enterprise.currentDate;
              final estDeliveryDate = applyDate.addDays(deliveryDays);
              final mult =
                  (enterprise.materialPriceMultipliers['all'] ?? 1.0) *
                  (enterprise.materialPriceMultipliers[mat.id] ?? 1.0) *
                  enterprise.seasonalMaterialPriceFactor(mat.id);
              final unitNet = mult == 1.0
                  ? mat.priceNet
                  : mat.priceNet.multiplyRate(mult);
              final baseNet = Money(
                (decision.quantity * unitNet.kopecks).round(),
              );
              final rawVat = enterprise.settings.tax.isVatEnabled
                  ? baseNet.percentBp(mat.vatRateBp)
                  : Money.zero;
              final estGross = baseNet + rawVat;
              final effectivePrepay =
                  mat.isPrepayment ||
                  enterprise.isSupplierUnderPrepayPenalty(mat.id);

              return Container(
                key: Key('queued_order_${mat.id}'),
                margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.primarySurface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.4),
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
                        Icons.schedule_send_rounded,
                        color: AppColors.primaryDark,
                        size: 20,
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
                              Expanded(
                                child: Text(
                                  mat.name,
                                  style: AppTextStyles.titleMedium,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              Text(
                                '${_formatQuantity(decision.quantity)} ${mat.unit}',
                                style: AppTextStyles.titleMedium.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Оформлен · поставка ${formatSimDate(estDeliveryDate)}',
                                style: AppTextStyles.bodySmall.copyWith(
                                  color: AppColors.primaryDark,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              Text(
                                formatMoney(estGross),
                                style: AppTextStyles.bodySmall.copyWith(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            effectivePrepay
                                ? 'Отправка завтра · предоплата при отгрузке'
                                : 'Отправка завтра · отсрочка ${mat.deferredPaymentDays} дн.',
                            style: AppTextStyles.labelSmall.copyWith(
                              color: AppColors.textSecondary,
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }),
            ...pendingOrders.map((order) {
              final mat = enterprise.preset.materials.firstWhere(
                (m) => m.id == order.materialId,
                orElse: () => enterprise.preset.materials.first,
              );
              final paymentStatus = order.isPaid
                  ? 'Оплачено (предоплата)'
                  : 'Оплата до ${formatSimDate(order.paymentDueDate)}';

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
                        color: AppColors.primaryLight,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.local_shipping,
                        color: AppColors.primary,
                        size: 20,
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
                              Text(mat.name, style: AppTextStyles.titleMedium),
                              Text(
                                '${_formatQuantity(order.quantity)} ${mat.unit}',
                                style: AppTextStyles.titleMedium.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Поставка: ${formatSimDate(order.deliveryDate)}',
                                style: AppTextStyles.bodySmall.copyWith(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              Text(
                                formatMoney(order.totalCostGross),
                                style: AppTextStyles.bodySmall.copyWith(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            paymentStatus,
                            style: AppTextStyles.labelSmall.copyWith(
                              color: order.isPaid
                                  ? AppColors.primary
                                  : AppColors.textSecondary,
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],

          const SizedBox(height: AppSpacing.lg),

          // 4. Секция «Материалы»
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
          LayoutBuilder(
            builder: (context, constraints) {
              final showOrderCol = constraints.maxWidth >= 520;
              return Container(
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
                          if (showOrderCol)
                            const SizedBox(
                              width: 96,
                              child: Text(
                                'Действие',
                                textAlign: TextAlign.right,
                                style: AppTextStyles.labelSmall,
                              ),
                            ),
                        ],
                      ),
                    ),

                    // Строки материалов (клик по строке открывает правило, кнопка справа — заказ)
                    ...enterprise.preset.materials.map((m) {
                      final stock = enterprise.materialStock[m.id] ?? 0.0;
                      final queuedQty = queuedOrderDecisions
                          .where((d) => d.materialId == m.id)
                          .fold<double>(0.0, (sum, d) => sum + d.quantity);
                      final onOrder =
                          enterprise.materialOnOrder(m.id) + queuedQty;
                      final matForecast = forecasts
                          .where((f) => f.materialId == m.id)
                          .firstOrNull;
                      final dailyConsumption = _calcDailyConsumption(
                        enterprise,
                        m.id,
                      );
                      final daysOfStock = dailyConsumption > 0
                          ? stock / dailyConsumption
                          : 999.0;
                      final rop =
                          matForecast?.rop ??
                          ((m.deliveryDays + 2) * dailyConsumption);
                      final isWarning =
                          (matForecast?.hasStockoutRisk ?? false) ||
                          ((matForecast?.effectiveRule.mode ??
                                      SupplyMode.manual) ==
                                  SupplyMode.manual &&
                              (stock + onOrder) <= rop);
                      final shelfLife = kPerishableShelfLifeDays[m.id];
                      int? nearestExpiryDays;
                      if (shelfLife != null &&
                          enterprise.settings.realism.perishableMaterials) {
                        for (final lot in enterprise.materialLots) {
                          if (lot.materialId == m.id && lot.qty > 0.001) {
                            final rem =
                                lot.expiryDayIndex - enterprise.dayIndex;
                            if (nearestExpiryDays == null ||
                                rem < nearestExpiryDays) {
                              nearestExpiryDays = rem;
                            }
                          }
                        }
                      }

                      return InkWell(
                        onTap: () => _openSupplyRuleSheet(context, m.id),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: AppSpacing.sm,
                          ),
                          decoration: const BoxDecoration(
                            border: Border(
                              top: BorderSide(
                                color: AppColors.divider,
                                width: 0.5,
                              ),
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                flex: 3,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      m.name,
                                      style: AppTextStyles.bodyMedium,
                                    ),
                                    if (shelfLife != null)
                                      Text(
                                        nearestExpiryDays != null
                                            ? 'Срок $shelfLife дн. · FIFO ост. $nearestExpiryDays дн.'
                                            : 'Скоропорт · срок $shelfLife дн.',
                                        style: AppTextStyles.labelSmall
                                            .copyWith(
                                              fontSize: 10.5,
                                              color:
                                                  (nearestExpiryDays != null &&
                                                      nearestExpiryDays <= 3)
                                                  ? AppColors.danger
                                                  : AppColors.textSecondary,
                                              fontWeight:
                                                  (nearestExpiryDays != null &&
                                                      nearestExpiryDays <= 3)
                                                  ? FontWeight.w600
                                                  : FontWeight.normal,
                                            ),
                                      ),
                                  ],
                                ),
                              ),
                              Expanded(
                                flex: 2,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      '${_formatQuantity(stock)} ${m.unit}',
                                      textAlign: TextAlign.right,
                                      style: AppTextStyles.bodyMedium,
                                    ),
                                    if (onOrder > 0)
                                      Text(
                                        '(+${_formatQuantity(onOrder)} в пути)',
                                        textAlign: TextAlign.right,
                                        style: AppTextStyles.labelSmall
                                            .copyWith(
                                              color: AppColors.primary,
                                              fontSize: 10,
                                              fontWeight: FontWeight.w600,
                                            ),
                                      ),
                                  ],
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
                              if (showOrderCol)
                                SizedBox(
                                  width: 96,
                                  child: Align(
                                    alignment: Alignment.centerRight,
                                    child: OutlinedButton(
                                      onPressed: () =>
                                          _openOrderSheet(context, m.id),
                                      style: OutlinedButton.styleFrom(
                                        minimumSize: const Size(0, 30),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 4,
                                        ),
                                        side: BorderSide(
                                          color: isWarning
                                              ? AppColors.warning
                                              : AppColors.primary,
                                        ),
                                        textStyle: AppTextStyles.labelSmall
                                            .copyWith(
                                              fontWeight: FontWeight.w600,
                                            ),
                                      ),
                                      child: const Text('Заказать'),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              );
            },
          ),

          const SizedBox(height: AppSpacing.xs),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
            child: Text(
              'Расчёт точки заказа учитывает доставку и страховой запас на 2 дня. Нажмите на строку для настройки правил.',
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textSecondary,
                fontSize: 11,
              ),
            ),
          ),

          const SizedBox(height: AppSpacing.lg),

          // 5. Секция «Поставщики» (нажатие открывает заказ, отдельная кнопка — правило)
          const Text('Поставщики', style: AppTextStyles.headlineMedium),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Нажмите на поставщика или «Заказать», чтобы оформить партию сырья.',
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),

          ...enterprise.preset.materials.map((m) {
            final deliveryLabel = m.deliveryDays == 1
                ? 'Поставка 1 дн.'
                : 'Поставка ${m.deliveryDays} дн.';
            final hasPenalty = enterprise.isSupplierUnderPrepayPenalty(m.id);
            final penaltyUntil =
                enterprise.supplierPrepayPenaltyUntilDay[m.id] ??
                enterprise.dayIndex;
            final penaltyDaysLeft = penaltyUntil - enterprise.dayIndex;
            final paymentLabel = hasPenalty
                ? 'Предоплата за просрочку (ещё $penaltyDaysLeft дн.)'
                : (m.isPrepayment
                      ? 'Предоплата'
                      : 'Отсрочка ${m.deferredPaymentDays} дней');

            return InkWell(
              onTap: () => _openOrderSheet(context, m.id),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: hasPenalty
                        ? AppColors.danger.withValues(alpha: 0.5)
                        : AppColors.cardBorder,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.xs),
                      decoration: BoxDecoration(
                        color: hasPenalty
                            ? AppColors.dangerLight
                            : AppColors.primaryLight,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        Icons.local_shipping_outlined,
                        color: hasPenalty
                            ? AppColors.danger
                            : AppColors.primary,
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
                            '$paymentLabel · $deliveryLabel',
                            style: AppTextStyles.bodySmall.copyWith(
                              color: hasPenalty
                                  ? AppColors.danger
                                  : AppColors.textSecondary,
                              fontWeight: hasPenalty
                                  ? FontWeight.w600
                                  : FontWeight.normal,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    IconButton(
                      tooltip: 'Настроить автопополнение и правило',
                      icon: const Icon(
                        Icons.tune_outlined,
                        size: 18,
                        color: AppColors.textSecondary,
                      ),
                      onPressed: () => _openSupplyRuleSheet(context, m.id),
                    ),
                    OutlinedButton(
                      onPressed: () => _openOrderSheet(context, m.id),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 32),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        side: const BorderSide(color: AppColors.primary),
                        foregroundColor: AppColors.primaryDark,
                        textStyle: AppTextStyles.labelSmall.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      child: const Text('Заказать'),
                    ),
                  ],
                ),
              ),
            );
          }),

          const SizedBox(height: AppSpacing.md),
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
      case 'eggs':
        return 'Яйцо (Птицефабрика)';
      case 'packaging':
        return 'Упаковка (УпакСервис)';
      case 'ldsp':
        return 'ЛДСП (Плитный комбинат)';
      case 'pine_wood':
        return 'Массив сосны (Леспромхоз)';
      case 'hardware':
        return 'Мебельная фурнитура (ФурнитурБел)';
      case 'edge_glue':
        return 'Кромка и клей (ХимПромСнаб)';
      case 'carton_pack':
        return 'Гофроупаковка (ГофроПак)';
      case 'linen_fabric':
        return 'Льняная ткань (Оршанский льнокомбинат)';
      case 'wool_fabric':
        return 'Костюмная ткань (Камвольный комбинат)';
      case 'lining':
        return 'Подкладка и дублерин (ТекстильОпт)';
      case 'notions':
        return 'Швейная фурнитура (ШвейФурнитура)';
      case 'garment_pack':
        return 'Упаковка и бирки (ПакТекстиль)';
      default:
        return m.name;
    }
  }
}
