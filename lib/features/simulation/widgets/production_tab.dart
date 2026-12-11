import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/widgets/section_card.dart';
import '../../../core/widgets/value_row.dart';
import '../../../engine/presets/bakery_preset.dart';
import '../bloc/simulation_bloc.dart';

/// Вкладка «Производство» панели предприятия (SCREENS.md §72).
class ProductionTab extends StatelessWidget {
  final SimView view;

  const ProductionTab({super.key, required this.view});

  String _formatMaterialQty(double qty, String unit) {
    if (unit == 'шт' || unit == 'шт.' || unit == 'компл.') {
      return '${qty.round()} $unit';
    }
    final formatted = qty >= 100
        ? qty.toStringAsFixed(1)
        : qty.toStringAsFixed(2);
    return '${formatted.replaceAll('.', ',')} $unit';
  }

  @override
  Widget build(BuildContext context) {
    SimulationBloc? simBloc;
    try {
      simBloc = context.read<SimulationBloc>();
    } catch (_) {
      simBloc = null;
    }
    final preset =
        simBloc?.simulation?.enterprise.preset ?? BakeryPreset.defaultPreset();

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
                for (var i = 0; i < preset.products.length; i++) ...[
                  if (i > 0) const Divider(color: AppColors.cardBorder),
                  _ProductRow(
                    name: preset.products[i].name,
                    produced: view.dailyProduction[preset.products[i].id] ?? 0,
                    sold: view.dailySales[preset.products[i].id] ?? 0,
                    stock: view.finishedGoodsStock[preset.products[i].id] ?? 0,
                  ),
                ],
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
                for (final mat in preset.materials)
                  ValueRow(
                    label: mat.name,
                    value: _formatMaterialQty(
                      view.materialStock[mat.id] ?? 0.0,
                      mat.unit,
                    ),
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
                for (final eq in preset.equipment)
                  _EquipmentRow(
                    name: eq.name,
                    condition: view.equipmentCondition[eq.id] ?? 1.0,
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
