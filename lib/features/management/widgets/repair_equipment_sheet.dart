import 'package:flutter/material.dart' hide Simulation;
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/format/date_format.dart';
import '../../../core/format/money_format.dart';
import '../../../core/widgets/app_bottom_sheet.dart';
import '../../../core/widgets/forecast_badge.dart';
import '../../../core/widgets/value_row.dart';
import '../../../engine/decisions/decision.dart';
import '../../../engine/money.dart';
import '../../../engine/presets/bakery_preset.dart';
import '../../../engine/simulation.dart';
import '../../simulation/bloc/simulation_bloc.dart';

/// Диалог обслуживания / ремонта оборудования (макет N21 / SCREENS.md §70).
class RepairEquipmentSheet extends StatefulWidget {
  final Simulation simulation;
  final String? initialEquipmentId;

  const RepairEquipmentSheet({
    super.key,
    required this.simulation,
    this.initialEquipmentId,
  });

  @override
  State<RepairEquipmentSheet> createState() => _RepairEquipmentSheetState();
}

class _RepairEquipmentSheetState extends State<RepairEquipmentSheet> {
  late String _selectedEquipmentId;

  @override
  void initState() {
    super.initState();
    final items = widget.simulation.enterprise.preset.equipment;
    _selectedEquipmentId =
        widget.initialEquipmentId ??
        (items.isNotEmpty ? items.first.id : 'oven');
  }

  EquipmentConfig get _selectedEquipment {
    final items = widget.simulation.enterprise.preset.equipment;
    return items.firstWhere(
      (e) => e.id == _selectedEquipmentId,
      orElse: () => items.first,
    );
  }

  bool get _isBroken => widget.simulation.enterprise.brokenEquipment.contains(
    _selectedEquipmentId,
  );

  double get _currentCondition =>
      widget.simulation.enterprise.equipmentCondition[_selectedEquipmentId] ??
      0.8;

  Money get _cost => _isBroken
      ? const Money(100000)
      : const Money(20000); // 1 000 Br или 200 Br

  double get _nextCondition => _isBroken
      ? (_currentCondition + 0.15).clamp(0.0, 1.0)
      : (_currentCondition + 0.10).clamp(0.0, 1.0);

  @override
  Widget build(BuildContext context) {
    final eq = _selectedEquipment;
    final allEquipment = widget.simulation.enterprise.preset.equipment;
    final simDate = widget.simulation.currentDate;
    final effectiveDate = simDate.addDays(1);
    final availableCash = widget.simulation.enterprise.availableCash;
    final hasEnoughCash = availableCash >= _cost;

    final conditionPct = (_currentCondition * 100).round();
    final nextConditionPct = (_nextCondition * 100).round();

    return AppBottomSheet(
      title: _isBroken ? 'Ремонт оборудования' : 'Техобслуживание оборудования',
      subtitle: '${eq.name} · ${formatSimDate(effectiveDate)}',
      primaryActionLabel: _isBroken ? 'Отремонтировать' : 'Провести ТО',
      secondaryActionLabel: 'Отмена',
      onSecondaryAction: () => Navigator.of(context).pop(),
      onPrimaryAction: hasEnoughCash
          ? () {
              final simBloc = context.read<SimulationBloc>();
              simBloc.add(
                DecisionSubmitted(
                  RepairEquipment(
                    date: effectiveDate,
                    equipmentId: _selectedEquipmentId,
                  ),
                ),
              );
              Navigator.of(context).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    _isBroken
                        ? 'Заявка на ремонт оборудования принята со следующего дня'
                        : 'Заявка на ТО принята со следующего дня',
                  ),
                ),
              );
            }
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Выбор оборудования
          Text(
            'Оборудование',
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          DropdownButtonFormField<String>(
            key: const Key('repair_equipment_dropdown'),
            initialValue: _selectedEquipmentId,
            isExpanded: true,
            decoration: InputDecoration(
              filled: true,
              fillColor: AppColors.surface,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppColors.cardBorder),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppColors.cardBorder),
              ),
            ),
            items: allEquipment.map((item) {
              final itemBroken = widget.simulation.enterprise.brokenEquipment
                  .contains(item.id);
              return DropdownMenuItem<String>(
                value: item.id,
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        item.name,
                        style: AppTextStyles.titleMedium,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (itemBroken)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.danger.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          'Сломано',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.danger,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                  ],
                ),
              );
            }).toList(),
            onChanged: (val) {
              if (val != null) {
                setState(() {
                  _selectedEquipmentId = val;
                });
              }
            },
          ),

          const SizedBox(height: AppSpacing.md),

          // 2. Карточка текущего состояния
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
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Текущее состояние',
                      style: AppTextStyles.titleMedium,
                    ),
                    Text(
                      _isBroken
                          ? 'Сломано ($conditionPct%)'
                          : '$conditionPct% · ${_currentCondition >= 0.8 ? "Отличное" : (_currentCondition >= 0.6 ? "Хорошее" : "Износ")}',
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: _isBroken
                            ? AppColors.danger
                            : (_currentCondition >= 0.6
                                  ? AppColors.primary
                                  : AppColors.warning),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: _currentCondition,
                    minHeight: 8,
                    backgroundColor: AppColors.borderSubtle,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      _isBroken
                          ? AppColors.danger
                          : (_currentCondition >= 0.7
                                ? AppColors.primary
                                : AppColors.warning),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  eq.roleDescription,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: AppSpacing.md),

          // 3. Параметры работ и эффект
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
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Эффект обслуживания',
                      style: AppTextStyles.titleMedium,
                    ),
                    ForecastBadge(),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                ValueRow(
                  label: 'Тип операции',
                  value: _isBroken ? 'Капитальный ремонт' : 'Плановое ТО',
                ),
                const SizedBox(height: AppSpacing.xs),
                ValueRow(
                  label: 'Стоимость (без НДС)',
                  value: formatMoney(_cost),
                ),
                const SizedBox(height: AppSpacing.xs),
                ValueRow(
                  label: 'Состояние после работ',
                  value: '$conditionPct% → $nextConditionPct%',
                ),
                const SizedBox(height: AppSpacing.xs),
                ValueRow(
                  label: 'Вступление в силу',
                  value: '${formatSimDate(effectiveDate)} (завтра)',
                ),
                const Divider(height: AppSpacing.lg),
                ValueRow(
                  label: 'Доступно денег на счёте',
                  value: formatMoney(availableCash),
                ),
                const SizedBox(height: AppSpacing.xs),
                ValueRow(
                  label: 'Остаток после оплаты',
                  value: formatMoney(availableCash - _cost),
                  isEmphasized: true,
                ),
              ],
            ),
          ),

          const SizedBox(height: AppSpacing.sm),

          // Предупреждение о нехватке денег
          if (!hasEnoughCash) ...[
            Container(
              padding: const EdgeInsets.all(AppSpacing.sm),
              decoration: BoxDecoration(
                color: AppColors.danger.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: AppColors.danger.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.error_outline,
                    color: AppColors.danger,
                    size: 20,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      'Недостаточно средств на расчётном счёте для проведения работ.',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.danger,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],

          // Образовательная подсказка о проводках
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
                    'Расходы на ТО и ремонт относятся к общехозяйственным затратам (Дт 26 Кт 76) и оплачиваются с расчётного счёта (Дт 76 Кт 51).',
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
}
