import 'dart:math' as math;

import 'package:flutter/material.dart' hide Simulation;
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/format/date_format.dart';
import '../../../core/format/money_format.dart';
import '../../../core/widgets/app_bottom_sheet.dart';
import '../../../core/widgets/forecast_badge.dart';
import '../../../core/widgets/stepper_field.dart';
import '../../../engine/decisions/decision.dart';
import '../../../engine/money.dart';
import '../../../engine/presets/bakery_preset.dart';
import '../../../engine/simulation.dart';
import '../../simulation/bloc/simulation_bloc.dart';

/// Диалог оформления заказа партии сырья (макет N21_order_sheet, SCREENS.md §23).
class OrderSheet extends StatefulWidget {
  final Simulation simulation;
  final String? initialMaterialId;

  const OrderSheet({
    super.key,
    required this.simulation,
    this.initialMaterialId,
  });

  @override
  State<OrderSheet> createState() => _OrderSheetState();
}

class _OrderSheetState extends State<OrderSheet> {
  late String _selectedMaterialId;
  late double _quantity;

  @override
  void initState() {
    super.initState();
    final materials = widget.simulation.enterprise.preset.materials;
    var initId = widget.initialMaterialId;
    if (initId == 'egg' && materials.any((m) => m.id == 'eggs')) {
      initId = 'eggs';
    } else if (initId == 'eggs' && materials.any((m) => m.id == 'egg')) {
      initId = 'egg';
    }
    _selectedMaterialId =
        (initId != null && materials.any((m) => m.id == initId))
        ? initId
        : materials.first.id;
    final mat = materials.firstWhere(
      (m) => m.id == _selectedMaterialId,
      orElse: () => materials.first,
    );
    _quantity = mat.minBatch;
  }

  MaterialConfig get _currentMaterial {
    return widget.simulation.enterprise.preset.materials.firstWhere(
      (m) => m.id == _selectedMaterialId,
    );
  }

  String _getSupplierName(String materialId) {
    switch (materialId) {
      case 'flour':
        return 'Мелькомбинат';
      case 'butter':
        return 'Маслозавод';
      case 'sugar':
        return 'Сахарный комбинат';
      case 'egg':
      case 'eggs':
        return 'Птицефабрика';
      case 'packaging':
        return 'УпакСервис';
      default:
        return 'БакалеяОпт';
    }
  }

  @override
  Widget build(BuildContext context) {
    final enterprise = widget.simulation.enterprise;
    final mat = _currentMaterial;

    // Расчёт стоимости заказа с учётом инфляции
    final mult =
        (enterprise.materialPriceMultipliers['all'] ?? 1.0) *
        (enterprise.materialPriceMultipliers[mat.id] ?? 1.0);
    final effectivePrice = mult == 1.0
        ? mat.priceNet
        : mat.priceNet.multiplyRate(mult);
    final costNet = Money((_quantity * effectivePrice.kopecks).round());
    final vat = enterprise.settings.tax.isVatEnabled
        ? costNet.percentBp(mat.vatRateBp)
        : Money.zero;
    final totalPayable = costNet + vat;

    // Расчёт дат поставки и оплаты
    final deliveryDate = enterprise.currentDate.addDays(mat.deliveryDays);
    final paymentDueDate = mat.isPrepayment
        ? enterprise.currentDate
        : deliveryDate.addDays(mat.deferredPaymentDays);

    // Расчёт суточного расхода и запаса в днях
    var dailyConsumption = 0.0;
    for (final p in enterprise.preset.products) {
      final plan = enterprise.productionPlan[p.id] ?? p.dailyProductionPlan;
      final norm = enterprise.preset.consumptionNorms[p.id]?[mat.id] ?? 0.0;
      dailyConsumption += plan * norm;
    }
    final currentStock = enterprise.materialStock[mat.id] ?? 0.0;
    final currentDays = dailyConsumption > 0
        ? currentStock / dailyConsumption
        : 99.0;
    final newDays = dailyConsumption > 0
        ? (currentStock + _quantity) / dailyConsumption
        : 99.0;

    return AppBottomSheet(
      title: 'Новый заказ',
      subtitle:
          '${enterprise.preset.enterpriseName} · ${formatSimDate(enterprise.currentDate)}',
      primaryActionLabel: 'Оформить заказ',
      onPrimaryAction: () {
        final simBloc = context.read<SimulationBloc>();
        simBloc.add(
          DecisionSubmitted(
            OrderMaterial(
              date: enterprise.currentDate,
              materialId: mat.id,
              quantity: _quantity,
            ),
          ),
        );
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Заказ на ${_quantity.toInt()} ${mat.unit} сырья (${mat.name}) оформлен',
            ),
            duration: const Duration(seconds: 2),
          ),
        );
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Выбор материала
          const Text('Материал', style: AppTextStyles.labelMedium),
          const SizedBox(height: AppSpacing.xs),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _selectedMaterialId,
                isExpanded: true,
                items: enterprise.preset.materials.map((m) {
                  return DropdownMenuItem<String>(
                    value: m.id,
                    child: Text(m.name, style: AppTextStyles.bodyLarge),
                  );
                }).toList(),
                onChanged: (newId) {
                  if (newId != null && newId != _selectedMaterialId) {
                    setState(() {
                      _selectedMaterialId = newId;
                      _quantity = _currentMaterial.minBatch;
                    });
                  }
                },
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),

          // Карточка поставщика
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.surfaceSubtle,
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
                    size: 24,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _getSupplierName(mat.id),
                        style: AppTextStyles.titleMedium,
                      ),
                      Text(
                        'Поставка ${mat.deliveryDays} дн. · ${mat.isPrepayment ? 'предоплата' : 'отсрочка ${mat.deferredPaymentDays} дней'}',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),

          // Количество и цена за единицу
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Количество', style: AppTextStyles.labelMedium),
                    const SizedBox(height: AppSpacing.xs),
                    StepperField(
                      value: _quantity.toInt(),
                      min: mat.minBatch.toInt(),
                      step: mat.minBatch.toInt() ~/ 2 > 0
                          ? mat.minBatch.toInt() ~/ 2
                          : 10,
                      unit: mat.unit,
                      onChanged: (newVal) {
                        setState(() {
                          _quantity = newVal.toDouble();
                        });
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Цена за ${mat.unit}',
                      style: AppTextStyles.labelMedium,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Container(
                      height: 48,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.surfaceSubtle,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.cardBorder),
                      ),
                      child: Text(
                        formatMoney(effectivePrice),
                        style: AppTextStyles.titleMedium,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),

          // Быстрый выбор объёма партии по расходу
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              ActionChip(
                key: const Key('order_preset_min'),
                label: Text('Мин. ${mat.minBatch.toInt()} ${mat.unit}'),
                onPressed: () => setState(() => _quantity = mat.minBatch),
              ),
              if (dailyConsumption > 0)
                for (final days in [3, 7, 14])
                  ActionChip(
                    key: Key('order_preset_${days}d'),
                    label: Text(
                      'На $days дн. (${math.max(mat.minBatch, (dailyConsumption * days).ceilToDouble()).toInt()} ${mat.unit})',
                    ),
                    onPressed: () => setState(() {
                      _quantity = math.max(
                        mat.minBatch,
                        (dailyConsumption * days).ceilToDouble(),
                      );
                    }),
                  ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),

          // Сумма заказа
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
                const Text('Сумма заказа', style: AppTextStyles.titleMedium),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'Стоимость без НДС',
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                    Text(formatMoney(costNet), style: AppTextStyles.bodyMedium),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'НДС · ${mat.vatRateBp ~/ 100}%',
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                    Text(formatMoney(vat), style: AppTextStyles.bodyMedium),
                  ],
                ),
                const Divider(height: AppSpacing.md, color: AppColors.divider),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'Итого к оплате',
                        style: AppTextStyles.titleMedium.copyWith(
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    Text(
                      formatMoney(totalPayable),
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

          // Блок проверки денег для предоплаты (U02)
          if (mat.isPrepayment) ...[
            Builder(
              builder: (context) {
                final remainingCash = enterprise.totalCash - totalPayable;
                final isNegative = remainingCash < Money.zero;
                final isLow = remainingCash < const Money(500000); // < 5 000 Br

                Color bgColor;
                Color textColor;
                Border border;
                IconData icon;
                String note;

                if (isNegative) {
                  bgColor = AppColors.dangerLight;
                  textColor = AppColors.danger;
                  border = Border.all(color: AppColors.danger);
                  icon = Icons.error_outline;
                  note = 'Внимание: предоплата уведёт счёт в овердрафт!';
                } else if (isLow) {
                  bgColor = AppColors.warningLight;
                  textColor = AppColors.warning;
                  border = Border.all(color: AppColors.warning);
                  icon = Icons.warning_amber_rounded;
                  note =
                      'Внимание: остаток денег ниже 5 000 Br (риск кассового разрыва)';
                } else {
                  bgColor = AppColors.surfaceSubtle;
                  textColor = AppColors.textSecondary;
                  border = Border.all(color: AppColors.cardBorder);
                  icon = Icons.account_balance_wallet_outlined;
                  note = '';
                }

                return Container(
                  margin: const EdgeInsets.only(top: AppSpacing.xs),
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  decoration: BoxDecoration(
                    color: bgColor,
                    borderRadius: BorderRadius.circular(10),
                    border: border,
                  ),
                  child: Row(
                    children: [
                      Icon(icon, color: textColor, size: 20),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Остаток на счёте после предоплаты: ${formatMoney(remainingCash)}',
                              style: AppTextStyles.labelMedium.copyWith(
                                color: textColor,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            if (note.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                note,
                                style: AppTextStyles.bodySmall.copyWith(
                                  color: textColor,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
          const SizedBox(height: AppSpacing.sm),

          // Карточки сроков поставки и оплаты
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceSubtle,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.cardBorder),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.local_shipping_outlined,
                        size: 20,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Поставка',
                              style: AppTextStyles.labelSmall.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                            Text(
                              formatSimDate(deliveryDate),
                              style: AppTextStyles.bodySmall.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceSubtle,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.cardBorder),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.calendar_today_outlined,
                        size: 20,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Оплата до',
                              style: AppTextStyles.labelSmall.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                            Text(
                              mat.isPrepayment
                                  ? 'Предоплата'
                                  : formatSimDate(paymentDueDate),
                              style: AppTextStyles.bodySmall.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),

          // Прогноз запаса
          Container(
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              'Запас: ${_formatDays(currentDays)} → ${_formatDays(newDays)} дней',
                              style: AppTextStyles.titleSmall.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          const ForecastBadge(),
                        ],
                      ),
                      Text(
                        'При текущем расходе. Оценка модели, не гарантия.',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.textSecondary,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),

          // Образовательная подсказка
          Container(
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: AppColors.primaryLight.withValues(alpha: 0.4),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.info_outline,
                  color: AppColors.primary,
                  size: 20,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'Закупка увеличивает запасы и долг поставщику, а не расходы. Расход появится при списании сырья в производство.',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatDays(double d) {
    if (d > 100) return '>99';
    return d.toStringAsFixed(1);
  }
}
