import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/format/money_format.dart';
import '../../../engine/money.dart';

/// Интерактивный CVP-график безубыточности (макет N19_report_margin).
class BreakEvenChart extends StatelessWidget {
  final Money fixedCosts;
  final Money variableCosts;
  final Money currentRevenue;
  final Money breakEvenRevenue;

  const BreakEvenChart({
    super.key,
    required this.fixedCosts,
    required this.variableCosts,
    required this.currentRevenue,
    required this.breakEvenRevenue,
  });

  @override
  Widget build(BuildContext context) {
    // В тысячах Br для осей
    final fcK = fixedCosts.kopecks / 100000.0;
    final revK = currentRevenue.kopecks / 100000.0;
    final bepK = breakEvenRevenue.kopecks / 100000.0;
    final vcK = variableCosts.kopecks / 100000.0;

    // Максимум оси X и Y (с запасом 20%)
    final maxX = (revK > bepK ? revK : bepK) * 1.3;
    final safeMaxX = maxX > 10.0 ? maxX : 50.0;
    final varCostRate = revK > 0 ? (vcK / revK) : 0.3;

    // Точки для графиков (0 .. safeMaxX)
    // 1. Выручка: y = x
    final revenueSpots = [const FlSpot(0, 0), FlSpot(safeMaxX, safeMaxX)];

    // 2. Постоянные затраты: y = fcK
    final fixedSpots = [FlSpot(0, fcK), FlSpot(safeMaxX, fcK)];

    // 3. Общие затраты: y = fcK + varCostRate * x
    final totalCostSpots = [
      FlSpot(0, fcK),
      FlSpot(safeMaxX, fcK + varCostRate * safeMaxX),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Легенда
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: 4,
          children: [
            _buildLegendItem(AppColors.primary, 'Выручка'),
            _buildLegendItem(AppColors.warning, 'Общие затраты'),
            _buildLegendItem(AppColors.textMuted, 'Постоянные затраты'),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'тыс. Br',
          style: AppTextStyles.labelSmall.copyWith(color: AppColors.textMuted),
        ),
        const SizedBox(height: 4),

        // Сам график
        SizedBox(
          height: 180,
          child: LineChart(
            LineChartData(
              minX: 0,
              maxX: safeMaxX,
              minY: 0,
              maxY: safeMaxX,
              gridData: FlGridData(
                show: true,
                drawVerticalLine: true,
                horizontalInterval: safeMaxX / 4,
                verticalInterval: safeMaxX / 4,
                getDrawingHorizontalLine: (val) => FlLine(
                  color: AppColors.cardBorder.withValues(alpha: 0.5),
                  strokeWidth: 1,
                ),
                getDrawingVerticalLine: (val) => FlLine(
                  color: AppColors.cardBorder.withValues(alpha: 0.5),
                  strokeWidth: 1,
                ),
              ),
              titlesData: FlTitlesData(
                rightTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                topTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 28,
                    interval: safeMaxX / 4,
                    getTitlesWidget: (val, meta) => Text(
                      val.toInt().toString(),
                      style: AppTextStyles.labelSmall.copyWith(
                        fontSize: 9,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 22,
                    interval: safeMaxX / 4,
                    getTitlesWidget: (val, meta) => Text(
                      val.toInt().toString(),
                      style: AppTextStyles.labelSmall.copyWith(
                        fontSize: 9,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                ),
              ),
              borderData: FlBorderData(
                show: true,
                border: const Border(
                  left: BorderSide(color: AppColors.cardBorder),
                  bottom: BorderSide(color: AppColors.cardBorder),
                ),
              ),
              lineBarsData: [
                // Выручка
                LineChartBarData(
                  spots: revenueSpots,
                  isCurved: false,
                  color: AppColors.primary,
                  barWidth: 2.5,
                  dotData: const FlDotData(show: false),
                ),
                // Общие затраты
                LineChartBarData(
                  spots: totalCostSpots,
                  isCurved: false,
                  color: AppColors.warning,
                  barWidth: 2.5,
                  dotData: const FlDotData(show: false),
                ),
                // Постоянные затраты (пунктир)
                LineChartBarData(
                  spots: fixedSpots,
                  isCurved: false,
                  color: AppColors.textMuted,
                  barWidth: 1.5,
                  dashArray: [4, 4],
                  dotData: const FlDotData(show: false),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 4),
        Align(
          alignment: Alignment.centerRight,
          child: Text(
            'Выручка, тыс. Br',
            style: AppTextStyles.labelSmall.copyWith(
              color: AppColors.textMuted,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),

        // Зоны прибыли и убытка
        Wrap(
          spacing: AppSpacing.md,
          runSpacing: 4,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: AppColors.dangerLight,
                    border: Border.all(color: AppColors.danger),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                const Text('Зона убытка', style: AppTextStyles.bodySmall),
              ],
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    border: Border.all(color: AppColors.primary),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                const Text('Зона прибыли', style: AppTextStyles.bodySmall),
              ],
            ),
          ],
        ),
        const Divider(height: AppSpacing.lg),

        // Цифры под графиком
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Точка безубыточности',
                    style: AppTextStyles.labelSmall,
                  ),
                  Text(
                    formatMoney(breakEvenRevenue),
                    style: AppTextStyles.titleMedium.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text(
                    'Текущая выручка без НДС',
                    style: AppTextStyles.labelSmall,
                  ),
                  Text(
                    formatMoney(currentRevenue),
                    style: AppTextStyles.titleMedium.copyWith(
                      color: AppColors.primaryDark,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildLegendItem(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 14,
          height: 3,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: AppTextStyles.labelSmall.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}
