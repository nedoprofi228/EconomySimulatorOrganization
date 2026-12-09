import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/format/money_format.dart';
import '../../../engine/formulas/result.dart';
import '../../../engine/money.dart';
import '../../simulation/bloc/simulation_bloc.dart';
import '../models/mini_sim_models.dart';

/// Универсальный интерактивный виджет мини-симуляции (макет 09_lesson_simulation).
class MiniSimWidget extends StatefulWidget {
  final MiniSimDefinition definition;
  final bool useEnterpriseData;
  final VoidCallback? onApplyToEnterprise;

  const MiniSimWidget({
    super.key,
    required this.definition,
    this.useEnterpriseData = false,
    this.onApplyToEnterprise,
  });

  @override
  State<MiniSimWidget> createState() => _MiniSimWidgetState();
}

class _MiniSimWidgetState extends State<MiniSimWidget> {
  late final Map<String, double> _currentInputs;
  bool _appliedEnterprise = false;

  @override
  void initState() {
    super.initState();
    _currentInputs = {
      for (final input in widget.definition.inputs)
        input.key: input.defaultValue,
    };
  }

  @override
  void didUpdateWidget(covariant MiniSimWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.definition.id != widget.definition.id) {
      _currentInputs
        ..clear()
        ..addAll({
          for (final input in widget.definition.inputs)
            input.key: input.defaultValue,
        });
      _appliedEnterprise = false;
      if (widget.useEnterpriseData) {
        _appliedEnterprise = true;
        _applyEnterpriseData();
      }
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.useEnterpriseData && !_appliedEnterprise) {
      _appliedEnterprise = true;
      _applyEnterpriseData();
    }
  }

  void _applyEnterpriseData() {
    try {
      final sim = context.read<SimulationBloc>().simulation;
      if (sim == null) return;
      final ent = sim.enterprise;

      final values = <String, double>{};

      // Средневзвешенная цена без НДС, переменные затраты и полные постоянные затраты в месяц
      final totalPlan = ent.productionPlan.values.fold(0, (a, b) => a + b);
      var dailyRevNetByn = 0.0;
      var dailyVarCostByn = 0.0;
      for (final p in ent.preset.products) {
        final plan = ent.productionPlan[p.id] ?? p.dailyProductionPlan;
        final priceGross = ent.retailPrices[p.id] ?? p.retailPriceWithVat;
        final priceNet = priceGross.netFromGross(1000).toByn();
        dailyRevNetByn += plan * priceNet;
        dailyVarCostByn += plan * ent.preset.directCostPerUnit(p);
      }
      final avgPriceNet = totalPlan > 0 ? dailyRevNetByn / totalPlan : 1.94;
      final avgVarCost = totalPlan > 0 ? dailyVarCostByn / totalPlan : 0.58;

      final monthlyPayrollGross = ent.employees.fold<Money>(
        Money.zero,
        (s, e) => s + e.monthlySalary,
      );
      final contribBp =
          ent.settings.payroll.fsznEmployerPensionBp +
          ent.settings.payroll.fsznEmployerSocialBp +
          ent.settings.payroll.belgosstrakhBp;
      final monthlyPayrollTotal =
          monthlyPayrollGross + monthlyPayrollGross.percentBp(contribBp);
      final monthlyDepr = ent.equipment.fold<Money>(
        Money.zero,
        (s, e) => s + e.monthlyDepreciation,
      );
      final monthlyFixedNet = ent.preset.fixedExpenses.fold<Money>(
        Money.zero,
        (s, exp) =>
            s +
            (exp.vatRateBp > 0
                ? exp.amountGross.netFromGross(exp.vatRateBp)
                : exp.amountGross),
      );
      final totalMonthlyFixedByn =
          (monthlyPayrollTotal + monthlyDepr + monthlyFixedNet).toByn();

      switch (widget.definition.id) {
        case 'ms_cost_price':
          values['Q'] = totalPlan > 0 ? totalPlan.toDouble() : 650.0;
          values['v'] = avgVarCost;
          values['F'] = totalMonthlyFixedByn > 0
              ? (totalMonthlyFixedByn / 30.0)
              : 730.0;

        case 'ms_break_even':
          values['P'] = avgPriceNet;
          values['v'] = avgVarCost;
          values['F'] = totalMonthlyFixedByn > 0
              ? totalMonthlyFixedByn
              : 21911.0;
          values['Q'] = totalPlan > 0 ? (totalPlan * 30.0) : 19500.0;

        case 'ms_price_elasticity':
          final batonPrice =
              (ent.retailPrices['baton']?.kopecks ?? 210) / 100.0;
          values['P0'] = batonPrice;
          values['P'] = batonPrice;
          values['Q0'] = (ent.productionPlan['baton'] ?? 280).toDouble();

        case 'ms_depreciation':
          final totalCost = ent.equipment
              .fold(Money.zero, (s, e) => s + e.cost)
              .kopecks;
          values['cost'] = totalCost > 0 ? (totalCost / 100.0) : 65000.0;

        case 'ms_inventory':
          values['D'] = 234.0;
          values['L'] = 2.0;

        case 'ms_payroll':
          final firstSalary =
              ent.employees.firstOrNull?.monthlySalary.kopecks ?? 150000;
          values['salary'] = firstSalary / 100.0;

        case 'ms_profit_waterfall':
          values['revenue'] = dailyRevNetByn > 0
              ? dailyRevNetByn * 30.0
              : 36535.0;
          values['direct_cost'] = dailyVarCostByn > 0
              ? dailyVarCostByn * 30.0
              : 10455.0;
          values['fixed_cost'] = totalMonthlyFixedByn > 0
              ? totalMonthlyFixedByn
              : 21911.0;

        case 'ms_liquidity':
          values['cash'] = ent.availableCash.kopecks / 100.0;

        case 'ms_npv':
          values['investment'] = 32000.0;
      }

      for (final input in widget.definition.inputs) {
        final val = values[input.key];
        if (val != null) {
          _currentInputs[input.key] = val.clamp(input.min, input.max);
        }
      }
    } catch (_) {}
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
        if (widget.useEnterpriseData) ...[
          const SizedBox(height: AppSpacing.xs),
          Align(
            alignment: Alignment.centerLeft,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.check_circle_outline_rounded,
                    size: 14,
                    color: AppColors.primaryDark,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Данные вашего предприятия',
                    style: AppTextStyles.labelSmall.copyWith(
                      color: AppColors.primaryDark,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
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
                              _formatInputValue(currentVal, input),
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
                    Flexible(
                      child: Container(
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
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.end,
                          style: AppTextStyles.labelSmall.copyWith(
                            color: AppColors.warningDark,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    )
                  else
                    Flexible(
                      child: Text(
                        _formatValue(result.valueOrThrow, output.unit),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.end,
                        style: AppTextStyles.titleMedium.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.primaryDark,
                        ),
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
                      Expanded(
                        child: Text(
                          'Экономический вывод',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.titleSmall.copyWith(
                            color: AppColors.primaryDark,
                            fontWeight: FontWeight.w700,
                          ),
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

  static bool _isMoneyUnit(String unit) {
    final u = unit.trim();
    return u.contains('Br') || u.contains('BYN') || u.contains('руб');
  }

  String _formatValue(dynamic val, String unit) {
    // Money — это extension type над int, поэтому в рантайме int == Money.
    // Отличаем денежные суммы от целочисленных натуральных величин (шт, дн.) по единице измерения.
    if (val is int) {
      if (_isMoneyUnit(unit)) {
        final money = Money(val);
        final showKopecks = money.kopecks % 100 != 0;
        final formatted = formatMoney(
          money,
          showKopecks: showKopecks,
          symbol: '',
        );
        return '$formatted $unit'.trim();
      }
      return '${_formatInt(val)} $unit'.trim();
    }
    if (val is double) {
      final isWhole = (val - val.truncateToDouble()).abs() < 1e-6;
      final formatted = isWhole
          ? _formatInt(val.toInt())
          : val.toStringAsFixed(2).replaceAll('.', ',');
      return '$formatted $unit'.trim();
    }
    return '$val $unit'.trim();
  }

  static String _formatInt(int val) {
    final s = val.toString();
    if (s.length <= 3) return s;
    final buffer = StringBuffer();
    final offset = s.length % 3;
    if (offset > 0) {
      buffer.write(s.substring(0, offset));
    }
    for (var i = offset; i < s.length; i += 3) {
      if (buffer.isNotEmpty) {
        buffer.write(' ');
      }
      buffer.write(s.substring(i, i + 3));
    }
    return buffer.toString();
  }

  String _formatInputValue(double value, MiniSimInput input) {
    if (input.unit == 'Br' ||
        input.unit == 'Br/мес' ||
        input.unit == 'Br/год') {
      final showKopecks = input.step < 1 && ((value * 100).round() % 100 != 0);
      final m = Money.fromByn(value);
      final formatted = formatMoney(m, showKopecks: showKopecks, symbol: '');
      return '$formatted ${input.unit}'.trim();
    }
    if (input.step < 1) {
      return '${value.toStringAsFixed(2).replaceAll('.', ',')} ${input.unit}'
          .trim();
    }
    return '${_formatInt(value.round())} ${input.unit}'.trim();
  }
}
