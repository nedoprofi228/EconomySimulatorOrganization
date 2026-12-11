import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/format/date_format.dart';
import '../../../core/format/money_format.dart';
import '../../../core/widgets/forecast_badge.dart';
import '../../../engine/model/supply_rule.dart';
import '../../../engine/reports/supply_forecast.dart';

/// Виджет 14-дневного календаря просадки сырья (U02).
///
/// Отображает посуточный статус запасов по всем материалам (Норма / Точка заказа / Просадка),
/// поставки в пути и предупреждение о ближайшей просадке с оценкой риска простоя.
class SupplyCalendarCard extends StatelessWidget {
  final List<MaterialSupplyForecast> forecasts;
  final void Function(String materialId) onMaterialTap;
  final void Function(String materialId) onQuickOrderTap;

  const SupplyCalendarCard({
    super.key,
    required this.forecasts,
    required this.onMaterialTap,
    required this.onQuickOrderTap,
  });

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

  @override
  Widget build(BuildContext context) {
    // Находим материал с ближайшей просадкой (минимальный daysUntilStockout)
    MaterialSupplyForecast? earliestStockout;
    for (final f in forecasts) {
      if (f.stockoutDate != null) {
        if (earliestStockout == null ||
            (f.daysUntilStockout ?? 999) <
                (earliestStockout.daysUntilStockout ?? 999)) {
          earliestStockout = f;
        }
      }
    }

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.cardBorder),
      ),
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Заголовок и бейдж прогноза
          Row(
            children: [
              Expanded(
                child: Text(
                  'Прогноз запасов на 14 дней',
                  style: AppTextStyles.titleMedium.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const ForecastBadge.forecast(isCompact: true),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),

          // Мини-легенда
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: 4,
            children: [
              _buildLegendItem(AppColors.primary, 'Норма'),
              _buildLegendItem(AppColors.warning, 'Точка заказа'),
              _buildLegendItem(AppColors.danger, 'Просадка'),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.local_shipping,
                    size: 13,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Поставка',
                    style: AppTextStyles.labelSmall.copyWith(
                      color: AppColors.textSecondary,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ],
          ),

          // Баннер ближайшей просадки (если есть риск дефицита)
          if (earliestStockout != null) ...[
            const SizedBox(height: AppSpacing.md),
            Container(
              padding: const EdgeInsets.all(AppSpacing.sm),
              decoration: BoxDecoration(
                color: AppColors.dangerLight,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: AppColors.danger.withValues(alpha: 0.5),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.warning_amber_rounded,
                    color: AppColors.danger,
                    size: 24,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Ближайшая просадка: ${_getShortMaterialName(earliestStockout)} — ${formatSimDate(earliestStockout.stockoutDate!)} (через ${earliestStockout.daysUntilStockout} дн.)',
                          style: AppTextStyles.labelMedium.copyWith(
                            color: AppColors.danger,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'Риск простоя: ~${formatMoney(earliestStockout.dailyMarginAtRisk)}/день',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.danger,
                            fontSize: 11,
                          ),
                        ),
                        if (earliestStockout.onOrderQty > 0 &&
                            earliestStockout.nearestDeliveryDate != null)
                          Text(
                            'Заказ в пути (+${earliestStockout.onOrderQty.toStringAsFixed(earliestStockout.onOrderQty == earliestStockout.onOrderQty.roundToDouble() ? 0 : 1)} ${earliestStockout.unit}, поставка ${formatSimDate(earliestStockout.nearestDeliveryDate!)}) — до прихода партии возможен короткий простой.',
                            style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.dangerDark,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w500,
                            ),
                          )
                        else if (earliestStockout.effectiveRule.mode !=
                            SupplyMode.manual)
                          Text(
                            'Автозаказ включён, но срок доставки больше текущего запаса при выбранном плане — снизьте план выпуска или увеличьте страховой запас.',
                            style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.dangerDark,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  FilledButton(
                    key: const Key('stockout_banner_order_btn'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.danger,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      minimumSize: const Size(0, 32),
                    ),
                    onPressed: () =>
                        onQuickOrderTap(earliestStockout!.materialId),
                    child: const Text(
                      'Заказать',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: AppSpacing.md),

          // Список материалов и их 14-дневных полос
          LayoutBuilder(
            builder: (context, constraints) {
              final showActionLabels = constraints.maxWidth >= 460;
              return Column(
                children: forecasts.map((f) {
                  final isLast = f == forecasts.last;
                  return Column(
                    children: [
                      InkWell(
                        onTap: () => onMaterialTap(f.materialId),
                        borderRadius: BorderRadius.circular(8),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Строка: Название, бейдж режима, статус остатка, понятные кнопки действий
                              Row(
                                children: [
                                  Expanded(
                                    child: Row(
                                      children: [
                                        Flexible(
                                          child: Text(
                                            _getShortMaterialName(f),
                                            style: AppTextStyles.titleSmall
                                                .copyWith(
                                                  fontWeight: FontWeight.w600,
                                                  fontSize: 13,
                                                ),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        _buildModeBadge(f.effectiveRule),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  if (f.stockoutDate != null)
                                    Text(
                                      'Просадка ${f.stockoutDate!.day.toString().padLeft(2, '0')}.${f.stockoutDate!.month.toString().padLeft(2, '0')}',
                                      style: AppTextStyles.labelSmall.copyWith(
                                        color: AppColors.danger,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    )
                                  else
                                    Text(
                                      '${f.daysOfCurrentStock > 99 ? '>99' : f.daysOfCurrentStock.toStringAsFixed(1)} дн.',
                                      style: AppTextStyles.labelSmall.copyWith(
                                        color:
                                            (f.effectiveRule.mode ==
                                                    SupplyMode.manual &&
                                                f.onOrderQty <= 0 &&
                                                f.daysOfCurrentStock <= 2.0)
                                            ? AppColors.warning
                                            : AppColors.textSecondary,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  const SizedBox(width: 6),
                                  if (showActionLabels) ...[
                                    OutlinedButton(
                                      onPressed: () =>
                                          onMaterialTap(f.materialId),
                                      style: OutlinedButton.styleFrom(
                                        minimumSize: const Size(0, 26),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 2,
                                        ),
                                        side: const BorderSide(
                                          color: AppColors.cardBorder,
                                        ),
                                        foregroundColor:
                                            AppColors.textSecondary,
                                        textStyle: AppTextStyles.labelSmall,
                                      ),
                                      child: const Text('Правило'),
                                    ),
                                    const SizedBox(width: 4),
                                    FilledButton.tonalIcon(
                                      key: Key('quick_order_${f.materialId}'),
                                      onPressed: () =>
                                          onQuickOrderTap(f.materialId),
                                      icon: const Icon(
                                        Icons.add_rounded,
                                        size: 14,
                                      ),
                                      label: const Text('Заказать'),
                                      style: FilledButton.styleFrom(
                                        minimumSize: const Size(0, 26),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 2,
                                        ),
                                        backgroundColor: AppColors.primaryLight,
                                        foregroundColor: AppColors.primaryDark,
                                        textStyle: AppTextStyles.labelSmall
                                            .copyWith(
                                              fontWeight: FontWeight.w700,
                                            ),
                                      ),
                                    ),
                                  ] else ...[
                                    IconButton(
                                      icon: const Icon(
                                        Icons.settings_outlined,
                                        size: 18,
                                        color: AppColors.textSecondary,
                                      ),
                                      constraints: const BoxConstraints(
                                        minWidth: 28,
                                        minHeight: 28,
                                      ),
                                      padding: EdgeInsets.zero,
                                      tooltip: 'Настроить правило поставки',
                                      onPressed: () =>
                                          onMaterialTap(f.materialId),
                                    ),
                                    IconButton(
                                      key: Key('quick_order_${f.materialId}'),
                                      icon: const Icon(
                                        Icons.add_circle_outline,
                                        size: 18,
                                        color: AppColors.primary,
                                      ),
                                      constraints: const BoxConstraints(
                                        minWidth: 28,
                                        minHeight: 28,
                                      ),
                                      padding: EdgeInsets.zero,
                                      tooltip: 'Быстрый заказ',
                                      onPressed: () =>
                                          onQuickOrderTap(f.materialId),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 4),

                              // 14 цветных ячеек
                              _buildDaysStrip(f.days),
                            ],
                          ),
                        ),
                      ),
                      if (!isLast)
                        const Divider(height: 8, color: AppColors.divider),
                    ],
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildLegendItem(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: AppTextStyles.labelSmall.copyWith(
            color: AppColors.textSecondary,
            fontSize: 10,
          ),
        ),
      ],
    );
  }

  Widget _buildModeBadge(SupplyRule rule) {
    String label;
    switch (rule.mode) {
      case SupplyMode.autoRop:
        label = 'Авто ROP';
        break;
      case SupplyMode.scheduled:
        label = 'Раз в ${rule.intervalDays} дн.';
        break;
      case SupplyMode.manual:
        label = 'Вручную';
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
      decoration: BoxDecoration(
        color: AppColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: AppColors.cardBorder, width: 0.5),
      ),
      child: Text(
        label,
        style: AppTextStyles.labelSmall.copyWith(
          fontSize: 9,
          color: AppColors.textSecondary,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  Widget _buildDaysStrip(List<MaterialForecastDay> days) {
    return Row(
      children: days.map((day) {
        Color bgColor;
        Border border;

        switch (day.health) {
          case SupplyDayHealth.ok:
            bgColor = AppColors.primaryLight.withValues(alpha: 0.5);
            border = Border.all(
              color: AppColors.primary.withValues(alpha: 0.2),
              width: 0.5,
            );
            break;
          case SupplyDayHealth.belowRop:
            bgColor = AppColors.warningLight;
            border = Border.all(color: AppColors.warning, width: 0.8);
            break;
          case SupplyDayHealth.stockout:
            bgColor = AppColors.dangerLight;
            border = Border.all(color: AppColors.danger, width: 0.8);
            break;
        }

        return Expanded(
          child: Container(
            height: 18,
            margin: const EdgeInsets.symmetric(horizontal: 1),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(3),
              border: border,
            ),
            child: day.incomingQty > 0
                ? const Center(
                    child: Icon(
                      Icons.local_shipping,
                      size: 11,
                      color: AppColors.primary,
                    ),
                  )
                : null,
          ),
        );
      }).toList(),
    );
  }
}
