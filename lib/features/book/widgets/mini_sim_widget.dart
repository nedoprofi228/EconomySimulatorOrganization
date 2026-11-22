import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../engine/formulas/result.dart';
import '../../../engine/money.dart';
import '../models/mini_sim_models.dart';

/// Универсальный интерактивный виджет мини-симуляции (макет 09_lesson_simulation).
class MiniSimWidget extends StatefulWidget {
  final MiniSimDefinition definition;
  final VoidCallback? onApplyToEnterprise;

  const MiniSimWidget({
    super.key,
    required this.definition,
    this.onApplyToEnterprise,
  });

  @override
  State<MiniSimWidget> createState() => _MiniSimWidgetState();
}

class _MiniSimWidgetState extends State<MiniSimWidget> {
  late final Map<String, double> _currentInputs;

  @override
  void initState() {
    super.initState();
    _currentInputs = {
      for (final input in widget.definition.inputs)
        input.key: input.defaultValue,
    };
  }

  void _resetToDefaults() {
    setState(() {
      for (final input in widget.definition.inputs) {
        _currentInputs[input.key] = input.defaultValue;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final outputs = widget.definition.calculate(_currentInputs);
    final chartData = widget.definition.buildChart?.call(
      _currentInputs,
      outputs,
    );

    // Поиск активного граничного случая
    MiniSimEdgeCase? activeEdgeCase;
    for (final ec in widget.definition.edgeCases) {
      if (ec.condition(_currentInputs)) {
        activeEdgeCase = ec;
        break;
      }
    }

    // Поиск первого подходящего вывода
    String? conclusionText;
    for (final c in widget.definition.conclusions) {
      if (c.condition(_currentInputs, outputs)) {
        conclusionText = c.textBuilder(_currentInputs, outputs);
        break;
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Заголовок и сброс
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                'Параметры расчёта',
                style: AppTextStyles.titleMedium.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            TextButton.icon(
              onPressed: _resetToDefaults,
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: const Text('Сбросить'),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),

        // Секция слайдеров
        Card(
          elevation: 0,
          shape: const RoundedRectangleBorder(
            borderRadius: AppSpacing.borderRadiusMd,
            side: BorderSide(color: AppColors.cardBorder),
          ),
          child: Padding(
            padding: AppSpacing.cardPadding,
            child: Column(
              children: widget.definition.inputs.map((input) {
                final currentVal =
                    _currentInputs[input.key] ?? input.defaultValue;
                final divisions = input.step > 0
                    ? ((input.max - input.min) / input.step).round()
                    : null;

                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              input.label,
                              style: AppTextStyles.bodyMedium.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.sm,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceSubtle,
                              borderRadius: AppSpacing.borderRadiusSm,
                              border: Border.all(color: AppColors.cardBorder),
                            ),
                            child: Text(
                              '${input.step < 1 ? currentVal.toStringAsFixed(2) : currentVal.round()} ${input.unit}',
                              style: AppTextStyles.labelSmall.copyWith(
                                fontWeight: FontWeight.w700,
                                color: AppColors.primaryDark,
                              ),
                            ),
                          ),
                        ],
                      ),
                      Slider(
                        value: currentVal.clamp(input.min, input.max),
                        min: input.min,
                        max: input.max,
                        divisions: divisions,
                        label: '${currentVal.toStringAsFixed(1)} ${input.unit}',
                        onChanged: (val) {
                          setState(() {
                            _currentInputs[input.key] = val;
                          });
                        },
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ),

        const SizedBox(height: AppSpacing.md),

        // Предупреждение о граничном случае
        if (activeEdgeCase != null) ...[
          Container(
            padding: AppSpacing.cardPadding,
            decoration: BoxDecoration(
              color: AppColors.warningLight.withValues(alpha: 0.5),
              borderRadius: AppSpacing.borderRadiusMd,
              border: Border.all(color: AppColors.warning),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.warning_amber_rounded,
                  color: AppColors.warningDark,
                  size: 22,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Граничное условие модели',
                        style: AppTextStyles.titleSmall.copyWith(
                          color: AppColors.warningDark,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        activeEdgeCase.message,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],

        // Секция результатов расчёта
        Text(
          'Результаты расчёта',
          style: AppTextStyles.titleMedium.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        ...widget.definition.outputs.map((output) {
          final result = outputs[output.key];
          return Card(
            margin: const EdgeInsets.symmetric(vertical: 4),
            elevation: 0,
            shape: const RoundedRectangleBorder(
              borderRadius: AppSpacing.borderRadiusMd,
              side: BorderSide(color: AppColors.cardBorder),
            ),
            child: Padding(
              padding: AppSpacing.cardPadding,
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xs,
                      vertical: 2,
                    ),
                    decoration: const BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: AppSpacing.borderRadiusSm,
                    ),
                    child: Text(
                      output.formulaId,
                      style: AppTextStyles.labelSmall.copyWith(
                        color: AppColors.primaryDark,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(output.label, style: AppTextStyles.bodyMedium),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  if (result == null || result.isUndefined)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.xs,
                        vertical: 2,
                      ),
                      decoration: const BoxDecoration(
                        color: AppColors.warningLight,
                        borderRadius: AppSpacing.borderRadiusSm,
                      ),
                      child: Text(
                        (result is FormulaUndefined)
                            ? result.reason
                            : 'Не определено',
                        style: AppTextStyles.labelSmall.copyWith(
                          color: AppColors.warningDark,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    )
                  else
                    Text(
                      _formatValue(result.valueOrThrow, output.unit),
                      style: AppTextStyles.titleMedium.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryDark,
                      ),
                    ),
                ],
              ),
            ),
          );
        }),

        // График (если определён)
        if (chartData != null) ...[
          const SizedBox(height: AppSpacing.md),
          Text(
            chartData.title,
            style: AppTextStyles.titleMedium.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Card(
            elevation: 0,
            shape: const RoundedRectangleBorder(
              borderRadius: AppSpacing.borderRadiusMd,
              side: BorderSide(color: AppColors.cardBorder),
            ),
            child: Padding(
              padding: AppSpacing.cardPadding,
              child: SizedBox(
                height: 200,
                child: LineChart(
                  LineChartData(
                    gridData: const FlGridData(show: true),
                    titlesData: const FlTitlesData(
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 40,
                        ),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 22,
                        ),
                      ),
                      topTitles: AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      rightTitles: AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                    ),
                    borderData: FlBorderData(
                      show: true,
                      border: Border.all(color: AppColors.cardBorder),
                    ),
                    lineBarsData: [
                      LineChartBarData(
                        spots: chartData.series1
                            .map((p) => FlSpot(p.x, p.y))
                            .toList(),
                        isCurved: true,
                        color: AppColors.primary,
                        barWidth: 3,
                        dotData: const FlDotData(show: false),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],

        // Вывод модели
        if (conclusionText != null) ...[
          const SizedBox(height: AppSpacing.md),
          Card(
            elevation: 0,
            color: AppColors.primarySurface,
            shape: const RoundedRectangleBorder(
              borderRadius: AppSpacing.borderRadiusMd,
              side: BorderSide(color: AppColors.primaryLight),
            ),
            child: Padding(
              padding: AppSpacing.cardPadding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.insights_rounded,
                        color: AppColors.primary,
                        size: 20,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Text(
                        'Экономический вывод',
                        style: AppTextStyles.titleSmall.copyWith(
                          color: AppColors.primaryDark,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    conclusionText,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.textPrimary,
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  String _formatValue(dynamic val, String unit) {
    if (val is Money) {
      return '$val $unit'.trim();
    }
    if (val is double) {
      return '${val.toStringAsFixed(2)} $unit'.trim();
    }
    if (val is int) {
      return '$val $unit'.trim();
    }
    return '$val $unit'.trim();
  }
}
