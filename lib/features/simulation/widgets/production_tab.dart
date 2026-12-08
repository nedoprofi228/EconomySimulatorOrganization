import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/widgets/section_card.dart';
import '../../../core/widgets/value_row.dart';
import '../bloc/simulation_bloc.dart';

/// Вкладка «Производство» панели предприятия (SCREENS.md §72).
class ProductionTab extends StatelessWidget {
  final SimView view;

  const ProductionTab({super.key, required this.view});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Выпуск и продажи продукции
          SectionCard(
            title: 'Суточный выпуск и продажи',
            subtitle: 'Фактические показатели за рабочий день',
            child: Column(
              children: [
                _ProductRow(
                  name: 'Батон классический',
                  produced: view.dailyProduction['baton'] ?? 0,
                  sold: view.dailySales['baton'] ?? 0,
                  stock: view.finishedGoodsStock['baton'] ?? 0,
                ),
                const Divider(color: AppColors.cardBorder),
                _ProductRow(
                  name: 'Булочка с маком',
                  produced: view.dailyProduction['bun'] ?? 0,
                  sold: view.dailySales['bun'] ?? 0,
                  stock: view.finishedGoodsStock['bun'] ?? 0,
                ),
                const Divider(color: AppColors.cardBorder),
                _ProductRow(
                  name: 'Круассан',
                  produced: view.dailyProduction['croissant'] ?? 0,
                  sold: view.dailySales['croissant'] ?? 0,
                  stock: view.finishedGoodsStock['croissant'] ?? 0,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          // 2. Запасы сырья на складе
          SectionCard(
            title: 'Склад сырья и материалов (сч. 10)',
            subtitle: 'Физические остатки на начало смены',
            child: Column(
              children: [
                ValueRow(
                  label: 'Мука пшеничная в/с',
                  value:
                      '${(view.materialStock['flour'] ?? 0.0).toStringAsFixed(1).replaceAll('.', ',')} кг',
                ),
                ValueRow(
                  label: 'Масло сливочное',
                  value:
                      '${(view.materialStock['butter'] ?? 0.0).toStringAsFixed(2).replaceAll('.', ',')} кг',
                ),
                ValueRow(
                  label: 'Сахар-песок',
                  value:
                      '${(view.materialStock['sugar'] ?? 0.0).toStringAsFixed(2).replaceAll('.', ',')} кг',
                ),
                ValueRow(
                  label: 'Яйца куриные',
                  value: '${(view.materialStock['eggs'] ?? 0.0).round()} шт',
                ),
                ValueRow(
                  label: 'Прочее сырьё (дрожжи, соль, мак)',
                  value:
                      '${(view.materialStock['other'] ?? 0.0).toStringAsFixed(2).replaceAll('.', ',')} кг',
                ),
                ValueRow(
                  label: 'Пакеты упаковочные',
                  value:
                      '${(view.materialStock['packaging'] ?? 0.0).round()} шт',
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          // 3. Состояние оборудования (сч. 01)
          SectionCard(
            title: 'Состояние оборудования',
            subtitle: 'Износ и техническое состояние',
            child: Column(
              children: [
                _EquipmentRow(
                  name: 'Печь ротационная',
                  condition: view.equipmentCondition['oven'] ?? 1.0,
                ),
                _EquipmentRow(
                  name: 'Тестомес спиральный',
                  condition: view.equipmentCondition['mixer'] ?? 1.0,
                ),
                _EquipmentRow(
                  name: 'Расстоечный шкаф',
                  condition: view.equipmentCondition['proofer'] ?? 1.0,
                ),
                _EquipmentRow(
                  name: 'Холодильная камера',
                  condition: view.equipmentCondition['fridge'] ?? 1.0,
                ),
                _EquipmentRow(
                  name: 'Торговая мебель и витрина',
                  condition: view.equipmentCondition['furniture'] ?? 1.0,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xxl),
        ],
      ),
    );
  }
}

class _ProductRow extends StatelessWidget {
  final String name;
  final int produced;
  final int sold;
  final int stock;

  const _ProductRow({
    required this.name,
    required this.produced,
    required this.sold,
    required this.stock,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: AppTextStyles.bodyMedium.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  'Остаток на складе: $stock шт.',
                  style: AppTextStyles.labelSmall.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          Row(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'Выпуск: $produced шт.',
                    style: AppTextStyles.labelMedium.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    'Продано: $sold шт.',
                    style: AppTextStyles.labelSmall.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EquipmentRow extends StatelessWidget {
  final String name;
  final double condition;

  const _EquipmentRow({required this.name, required this.condition});

  @override
  Widget build(BuildContext context) {
    final pct = (condition * 100).round();
    final isBroken = condition <= 0.0;
    final isLow = condition < 0.3;

    final color = isBroken
        ? AppColors.danger
        : (isLow ? AppColors.warning : AppColors.primary);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(name, style: AppTextStyles.bodyMedium),
              Text(
                isBroken ? 'Сломано' : '$pct%',
                style: AppTextStyles.labelMedium.copyWith(
                  color: color,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: AppSpacing.borderRadiusSm,
            child: LinearProgressIndicator(
              value: condition.clamp(0.0, 1.0),
              backgroundColor: AppColors.surfaceSubtle,
              valueColor: AlwaysStoppedAnimation<Color>(color),
              minHeight: 6,
            ),
          ),
        ],
      ),
    );
  }
}
