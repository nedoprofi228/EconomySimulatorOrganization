import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/widgets/app_bottom_sheet.dart';
import '../../../engine/forecast.dart';
import '../../../engine/money.dart';
import '../models/scenario_definition.dart';

/// Модальный экран настройки параметров «Своего» сценария (макет 10_scenario_analysis).
class CustomScenarioSheet extends StatefulWidget {
  final ScenarioModifiers initialModifiers;
  final ValueChanged<ScenarioModifiers> onApply;
  final VoidCallback onReset;

  const CustomScenarioSheet({
    super.key,
    required this.initialModifiers,
    required this.onApply,
    required this.onReset,
  });

  @override
  State<CustomScenarioSheet> createState() => _CustomScenarioSheetState();
}

class _CustomScenarioSheetState extends State<CustomScenarioSheet> {
  late double _demandPct;
  late double _rawMaterialPct;
  late double _retailPricePct;
  late double _fixedCostsPct;
  late double _payrollChange;
  late double _supplierDeferralMultiplier;
  late Money _extraEquipmentLoanAmount;

  @override
  void initState() {
    super.initState();
    _demandPct = (widget.initialModifiers.demandChange * 100).roundToDouble();
    _rawMaterialPct = (widget.initialModifiers.rawMaterialPriceChange * 100)
        .roundToDouble();
    _retailPricePct = (widget.initialModifiers.retailPriceChange * 100)
        .roundToDouble();
    _fixedCostsPct = (widget.initialModifiers.fixedCostsChange * 100)
        .roundToDouble();
    _payrollChange = widget.initialModifiers.payrollChange;
    _supplierDeferralMultiplier =
        widget.initialModifiers.supplierDeferralMultiplier;
    _extraEquipmentLoanAmount =
        widget.initialModifiers.extraEquipmentLoanAmount;
  }

  void _resetAll() {
    setState(() {
      _demandPct = 0.0;
      _rawMaterialPct = 0.0;
      _retailPricePct = 0.0;
      _fixedCostsPct = 0.0;
      _payrollChange = 0.0;
      _supplierDeferralMultiplier = 1.0;
      _extraEquipmentLoanAmount = Money.zero;
    });
    widget.onReset();
    Navigator.of(context).pop();
  }

  void _apply() {
    final modifiers = ScenarioModifiers(
      demandChange: _demandPct / 100.0,
      rawMaterialPriceChange: _rawMaterialPct / 100.0,
      retailPriceChange: _retailPricePct / 100.0,
      fixedCostsChange: _fixedCostsPct / 100.0,
      payrollChange: _payrollChange,
      supplierDeferralMultiplier: _supplierDeferralMultiplier,
      extraEquipmentLoanAmount: _extraEquipmentLoanAmount,
    );
    widget.onApply(modifiers);
    Navigator.of(context).pop();
  }

  void _applyEducationalPreset(ScenarioDefinition preset) {
    widget.onApply(preset.modifiers);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return AppBottomSheet(
      title: 'Настройка своего сценария',
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Учебные кейсы экономики организации',
              style: AppTextStyles.titleSmall.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: ScenarioDefinition.educationalPresets.map((preset) {
                return ActionChip(
                  label: Text(
                    preset.name,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.primaryDark,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  backgroundColor: AppColors.primaryLight,
                  side: const BorderSide(color: AppColors.primary),
                  onPressed: () => _applyEducationalPreset(preset),
                );
              }).toList(),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Задайте процентные изменения внешних и внутренних факторов для расчёта на 30 дней вперёд:',
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textSecondary,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),

            // 1. Изменение спроса (-50% .. +50%)
            _buildSliderField(
              title: 'Изменение спроса',
              value: _demandPct,
              min: -50,
              max: 50,
              divisions: 20,
              onChanged: (v) => setState(() => _demandPct = v),
            ),
            const SizedBox(height: AppSpacing.md),

            // 2. Цены на сырьё (-30% .. +50%)
            _buildSliderField(
              title: 'Цены на сырьё',
              value: _rawMaterialPct,
              min: -30,
              max: 50,
              divisions: 16,
              onChanged: (v) => setState(() => _rawMaterialPct = v),
            ),
            const SizedBox(height: AppSpacing.md),

            // 3. Отпускные розничные цены (-30% .. +30%)
            _buildSliderField(
              title: 'Отпускные цены на продукцию',
              value: _retailPricePct,
              min: -30,
              max: 30,
              divisions: 12,
              onChanged: (v) => setState(() => _retailPricePct = v),
            ),
            const SizedBox(height: AppSpacing.md),

            // 4. Постоянные расходы (-30% .. +30%)
            _buildSliderField(
              title: 'Постоянные расходы (аренда, связь и др.)',
              value: _fixedCostsPct,
              min: -30,
              max: 30,
              divisions: 12,
              onChanged: (v) => setState(() => _fixedCostsPct = v),
            ),
            const SizedBox(height: AppSpacing.xl),

            // Кнопки действий: Сбросить и Применить
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _resetAll,
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      side: const BorderSide(color: AppColors.cardBorder),
                    ),
                    child: const Text('Сбросить'),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _apply,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text('Применить'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSliderField({
    required String title,
    required double value,
    required double min,
    required double max,
    required int divisions,
    required ValueChanged<double> onChanged,
  }) {
    final intVal = value.round();
    final sign = intVal > 0 ? '+' : '';
    final formattedValue = '$sign$intVal%';
    final color = intVal == 0
        ? AppColors.textPrimary
        : (intVal > 0 ? AppColors.primary : AppColors.danger);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  title,
                  style: AppTextStyles.bodyMedium.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  formattedValue,
                  style: AppTextStyles.bodyMedium.copyWith(
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: AppColors.primary,
              inactiveTrackColor: AppColors.cardBorder,
              thumbColor: AppColors.primary,
              overlayColor: AppColors.primary.withValues(alpha: 0.15),
              valueIndicatorColor: AppColors.primary,
            ),
            child: Slider(
              value: value,
              min: min,
              max: max,
              divisions: divisions,
              label: formattedValue,
              onChanged: onChanged,
            ),
          ),
        ],
      ),
    );
  }
}
