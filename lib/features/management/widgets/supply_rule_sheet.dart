import 'package:flutter/material.dart' hide Simulation;
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/format/date_format.dart';
import '../../../core/format/money_format.dart';
import '../../../core/widgets/app_bottom_sheet.dart';
import '../../../core/widgets/segmented_tabs.dart';
import '../../../core/widgets/stepper_field.dart';
import '../../../engine/decisions/decision.dart';
import '../../../engine/model/enterprise.dart';
import '../../../engine/model/supply_rule.dart';
import '../../../engine/presets/bakery_preset.dart';
import '../../../engine/reports/supply_forecast.dart';
import '../../../engine/simulation.dart';
import '../../simulation/bloc/simulation_bloc.dart';
import 'order_sheet.dart';

/// Диалог настройки правил поставки сырья (U02).
///
/// Позволяет выбрать режим (Вручную / По точке заказа ROP / По графику),
/// настроить параметры и в реальном времени видеть 14-дневный прогноз просадки.
class SupplyRuleSheet extends StatefulWidget {
  final Simulation simulation;
  final String materialId;

  const SupplyRuleSheet({
    super.key,
    required this.simulation,
    required this.materialId,
  });

  @override
  State<SupplyRuleSheet> createState() => _SupplyRuleSheetState();
}

class _SupplyRuleSheetState extends State<SupplyRuleSheet> {
  late SupplyMode _mode;
  late int _safetyDays;
  late int _targetDays;
  late int _intervalDays;
  late double _orderQuantity;
  late bool _useFixedBatch;

  @override
  void initState() {
    super.initState();
    final enterprise = widget.simulation.enterprise;
    final currentRule = enterprise.effectiveSupplyRule(widget.materialId);
    final mat = _getMaterial(enterprise, widget.materialId);

    _mode = currentRule.mode;
    _safetyDays = currentRule.safetyDays.clamp(1, 7);
    _targetDays = currentRule.targetDays.clamp(3, 14);
    _intervalDays = currentRule.intervalDays.clamp(2, 14);
    final qty = currentRule.orderQuantity ?? 0.0;
    _orderQuantity = qty > 0 ? qty : mat.minBatch;
    _useFixedBatch = qty > 0;
  }

  MaterialConfig _getMaterial(Enterprise enterprise, String materialId) {
    var id = materialId;
    if (id == 'egg' && enterprise.preset.materials.any((m) => m.id == 'eggs')) {
      id = 'eggs';
    }
    return enterprise.preset.materials.firstWhere(
      (m) => m.id == id,
      orElse: () => enterprise.preset.materials.first,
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
      case 'ldsp':
        return 'Плитный комбинат';
      case 'pine_wood':
        return 'Леспромхоз';
      case 'hardware':
        return 'ФурнитурБел';
      case 'edge_glue':
        return 'ХимПромСнаб';
      case 'carton_pack':
        return 'ГофроПак';
      case 'linen_fabric':
        return 'Оршанский льнокомбинат';
      case 'wool_fabric':
        return 'Камвольный комбинат';
      case 'lining':
        return 'ТекстильОпт';
      case 'notions':
        return 'ШвейФурнитура';
      case 'garment_pack':
        return 'ПакТекстиль';
      default:
        return 'Поставщик сырья';
    }
  }

  double _calcDailyConsumption(Enterprise enterprise, String materialId) {
    var consumption = 0.0;
    for (final product in enterprise.preset.products) {
      final plan =
          enterprise.productionPlan[product.id] ?? product.dailyProductionPlan;
      final norm =
          enterprise.preset.consumptionNorms[product.id]?[materialId] ?? 0.0;
      consumption += plan * norm;
    }
    return consumption;
  }

  SupplyRule get _draftRule {
    return SupplyRule(
      materialId: widget.materialId,
      mode: _mode,
      safetyDays: _safetyDays,
      targetDays: _targetDays,
      intervalDays: _intervalDays,
      orderQuantity: _mode == SupplyMode.scheduled
          ? _orderQuantity
          : (_useFixedBatch ? _orderQuantity : null),
    );
  }

  void _saveRule() {
    final simBloc = context.read<SimulationBloc>();
    final rule = _draftRule;
    final mat = _getMaterial(widget.simulation.enterprise, widget.materialId);

    simBloc.add(
      DecisionSubmitted(
        SetSupplyRule(
          date: widget.simulation.enterprise.currentDate,
          rule: rule,
        ),
      ),
    );

    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Правило поставки для ${mat.name} обновлено'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _openOrderSheet() {
    final simBloc = context.read<SimulationBloc>();
    final sim = widget.simulation;
    final matId = widget.materialId;
    final hostContext = Navigator.of(context).overlay?.context ?? context;

    Navigator.of(context).pop();
    showAdaptiveActionSheet<void>(
      context: hostContext,
      builder: (ctx) => BlocProvider<SimulationBloc>.value(
        value: simBloc,
        child: OrderSheet(simulation: sim, initialMaterialId: matId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final enterprise = widget.simulation.enterprise;
    final mat = _getMaterial(enterprise, widget.materialId);
    final supplierName = _getSupplierName(mat.id);
    final dailyConsumption = _calcDailyConsumption(enterprise, mat.id);

    // 14-дневный прогноз в реальном времени с учётом чернового правила и оформленных заказов
    final forecasts = buildSupplyForecast(
      enterprise: enterprise,
      overrideRules: {widget.materialId: _draftRule},
      pendingDecisions: widget.simulation.pendingDecisions,
    );
    final forecast = forecasts.firstWhere(
      (f) => f.materialId == widget.materialId,
    );

    final selectedModeIndex = _mode == SupplyMode.manual
        ? 0
        : (_mode == SupplyMode.autoRop ? 1 : 2);

    return AppBottomSheet(
      title: 'Настройка поставок',
      subtitle:
          '${mat.name} · ${enterprise.preset.enterpriseName} · ${formatSimDate(enterprise.currentDate)}',
      primaryActionLabel: 'Сохранить правило',
      onPrimaryAction: _saveRule,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Карточка поставщика и параметров сырья
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.surfaceSubtle,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Column(
              children: [
                Row(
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
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        supplierName,
                        style: AppTextStyles.titleMedium,
                      ),
                    ),
                    Text(
                      mat.isPrepayment
                          ? 'Предоплата'
                          : 'Отсрочка ${mat.deferredPaymentDays} дн.',
                      style: AppTextStyles.labelSmall.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Срок доставки: ${mat.deliveryDays} дн.',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                    Text(
                      'Расход: ${dailyConsumption.toStringAsFixed(1)} ${mat.unit}/день',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: AppSpacing.md),

          // 2. Выбор режима поставки
          const Text('Режим поставки', style: AppTextStyles.labelMedium),
          const SizedBox(height: AppSpacing.xs),
          SegmentedTabs(
            items: const ['Вручную', 'По точке заказа', 'По графику'],
            selectedIndex: selectedModeIndex,
            onSelected: (idx) {
              setState(() {
                if (idx == 0) {
                  _mode = SupplyMode.manual;
                } else if (idx == 1) {
                  _mode = SupplyMode.autoRop;
                } else {
                  _mode = SupplyMode.scheduled;
                }
              });
            },
          ),

          const SizedBox(height: AppSpacing.md),

          // 3. Параметры выбранного режима
          if (_mode == SupplyMode.manual) ...[
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.surfaceSubtle,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.info_outline,
                    color: AppColors.textSecondary,
                    size: 20,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      'Автоматические заказы отключены. Поставки осуществляются только по ручному оформлению заказов.',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ] else if (_mode == SupplyMode.autoRop) ...[
            StepperField(
              label: 'Страховой запас',
              value: _safetyDays,
              min: 1,
              max: 7,
              unit: 'дн.',
              onChanged: (val) {
                setState(() => _safetyDays = val.toInt());
              },
            ),
            const SizedBox(height: AppSpacing.sm),
            StepperField(
              label: 'Целевой запас',
              value: _targetDays,
              min: 3,
              max: 14,
              unit: 'дн.',
              onChanged: (val) {
                setState(() => _targetDays = val.toInt());
              },
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Фиксированная партия',
                    style: AppTextStyles.bodyMedium,
                  ),
                ),
                Switch(
                  value: _useFixedBatch,
                  activeThumbColor: AppColors.primary,
                  onChanged: (val) {
                    setState(() => _useFixedBatch = val);
                  },
                ),
              ],
            ),
            if (_useFixedBatch) ...[
              StepperField(
                label: 'Размер партии',
                value: _orderQuantity.toInt(),
                min: mat.minBatch.toInt(),
                max: 10000,
                step: (mat.minBatch / 2).round().clamp(10, 500),
                unit: mat.unit,
                onChanged: (val) {
                  setState(() => _orderQuantity = val.toDouble());
                },
              ),
            ],
          ] else ...[
            // SupplyMode.scheduled
            StepperField(
              label: 'Интервал поставки',
              value: _intervalDays,
              min: 2,
              max: 14,
              unit: 'дн.',
              onChanged: (val) {
                setState(() => _intervalDays = val.toInt());
              },
            ),
            const SizedBox(height: AppSpacing.sm),
            StepperField(
              label: 'Размер партии',
              value: _orderQuantity.toInt(),
              min: mat.minBatch.toInt(),
              max: 10000,
              step: (mat.minBatch / 2).round().clamp(1, 500),
              unit: mat.unit,
              onChanged: (val) {
                setState(() => _orderQuantity = val.toDouble());
              },
            ),
          ],

          const SizedBox(height: AppSpacing.md),

          // 4. Живой 14-дневный прогноз для этого материала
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
                  children: [
                    Expanded(
                      child: Text(
                        'Прогноз запаса на 14 дней',
                        style: AppTextStyles.titleSmall.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Text(
                      forecast.stockoutDate != null
                          ? 'Просадка через ${forecast.daysUntilStockout} дн.'
                          : 'В норме',
                      style: AppTextStyles.labelSmall.copyWith(
                        color: forecast.stockoutDate != null
                            ? AppColors.danger
                            : AppColors.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),

                // 14 цветных ячеек
                _buildDaysStrip(forecast.days),

                const SizedBox(height: AppSpacing.sm),

                if (forecast.stockoutDate != null)
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    decoration: BoxDecoration(
                      color: AppColors.dangerLight,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.danger),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.warning_amber_rounded,
                          color: AppColors.danger,
                          size: 20,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            'Просадка: ${formatSimDate(forecast.stockoutDate!)} (через ${forecast.daysUntilStockout} дн.). Риск простоя: ~${formatMoney(forecast.dailyMarginAtRisk)}/день',
                            style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.danger,
                              fontWeight: FontWeight.w600,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.5),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.check_circle_outline,
                          color: AppColors.primary,
                          size: 20,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            'Просадок за 14 дней не ожидается',
                            style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),

          const SizedBox(height: AppSpacing.md),

          // 5. Вторая кнопка: Сделать разовый заказ сейчас
          OutlinedButton.icon(
            onPressed: _openOrderSheet,
            icon: const Icon(Icons.add_shopping_cart, color: AppColors.primary),
            label: Text(
              'Сделать разовый заказ сейчас',
              style: AppTextStyles.titleMedium.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: AppColors.primary, width: 1.5),
              minimumSize: const Size.fromHeight(46),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ],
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
            height: 20,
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
