import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/format/date_format.dart';
import '../../../core/widgets/forecast_badge.dart';
import '../../../core/widgets/section_card.dart';
import '../../../engine/forecast.dart';
import '../models/scenario_definition.dart';

/// Интерактивный график динамики чистой прибыли по 4 сценариям (макет 10_scenario_analysis).
class ScenarioChartCard extends StatelessWidget {
  final ForecastReport? baselineReport;
  final ForecastReport? optimisticReport;
  final ForecastReport? pessimisticReport;
  final ForecastReport? customReport;

  const ScenarioChartCard({
    super.key,
    required this.baselineReport,
    required this.optimisticReport,
    required this.pessimisticReport,
    required this.customReport,
  });

  @override
  Widget build(BuildContext context) {
    if (baselineReport == null ||
        optimisticReport == null ||
        pessimisticReport == null ||
        customReport == null) {
      return const SizedBox.shrink();
    }

    final startDate = baselineReport!.startDate;
    final endDate = baselineReport!.endDate;
    final periodSubtitle =
        'Накопительно · ${formatSimDate(startDate)} – ${formatSimDate(endDate)}';

    // Собираем точки графиков для всех 4 сценариев (в тыс. Br)
    final baselineSpots = _buildSpots(baselineReport!);
    final optimisticSpots = _buildSpots(optimisticReport!);
    final pessimisticSpots = _buildSpots(pessimisticReport!);
    final customSpots = _buildSpots(customReport!);

    // Расчёт диапазона по оси Y (в тыс. Br)
    var minY = 0.0;
    var maxY = 0.0;
    for (final s in [
      ...baselineSpots,
      ...optimisticSpots,
      ...pessimisticSpots,
      ...customSpots,
    ]) {
      if (s.y < minY) minY = s.y;
      if (s.y > maxY) maxY = s.y;
    }
    // Запас сверху и снизу
    minY = (minY - 1.0).floorToDouble();
    maxY = (maxY + 1.5).ceilToDouble();
    if (minY > -1.0) minY = -1.0;
    if (maxY < 4.0) maxY = 4.0;

    return SectionCard(
      title: 'Чистая прибыль',
      trailing: const ForecastBadge(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(periodSubtitle, style: AppTextStyles.bodySmall),
          const SizedBox(height: AppSpacing.sm),

          // Легенда графика
          _buildLegend(),
          const SizedBox(height: AppSpacing.md),

          // Подпись оси Y
          Text(
            'тыс. Br',
            style: AppTextStyles.labelSmall.copyWith(
              color: AppColors.textSecondary,
              fontSize: 10,
            ),
          ),
          const SizedBox(height: 4),

          // График
          SizedBox(
            height: 220,
            child: LineChart(
              LineChartData(
                minY: minY,
                maxY: maxY,
                minX: 0,
                maxX: 29,
                lineTouchData: LineTouchData(
                  touchTooltipData: LineTouchTooltipData(
                    getTooltipColor: (_) => AppColors.surface,
                    getTooltipItems: (touchedSpots) {
                      return touchedSpots.map((spot) {
                        final valBr = (spot.y * 1000).round();
                        String label = '';
                        Color color = AppColors.textPrimary;
                        switch (spot.barIndex) {
                          case 0:
                            label = 'Базовый';
                            color = AppColors.scenarioBase;
                            break;
                          case 1:
                            label = 'Оптимистичный';
                            color = AppColors.scenarioOptimistic;
                            break;
                          case 2:
                            label = 'Пессимистичный';
                            color = AppColors.scenarioPessimistic;
                            break;
                          case 3:
                            label = 'Свой';
                            color = AppColors.scenarioCustom;
                            break;
                        }
                        return LineTooltipItem(
                          '$label: $valBr Br',
                          AppTextStyles.bodySmall.copyWith(
                            color: color,
                            fontWeight: FontWeight.bold,
                          ),
                        );
                      }).toList();
                    },
                  ),
                ),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: 2,
                  getDrawingHorizontalLine: (value) {
                    if (value == 0) {
                      return const FlLine(
                        color: AppColors.cardBorder,
                        strokeWidth: 1.5,
                      );
                    }
                    return FlLine(
                      color: AppColors.cardBorder.withValues(alpha: 0.4),
                      strokeWidth: 0.8,
                    );
                  },
                ),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false, reservedSize: 16),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 28,
                      interval: 2,
                      getTitlesWidget: (value, meta) {
                        if (value == meta.min || value == meta.max) {
                          return const SizedBox.shrink();
                        }
                        return Text(
                          value.toInt().toString(),
                          style: AppTextStyles.bodySmall.copyWith(
                            fontSize: 10,
                            color: AppColors.textSecondary,
                          ),
                        );
                      },
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 22,
                      interval: 7,
                      getTitlesWidget: (value, meta) {
                        // Если до конца графика осталось меньше половины шага (3.5 дня),
                        // не выводим коллидирующую предпоследнюю метку (например, 13 и 14 февр.)
                        if (meta.max - value > 0 && meta.max - value < 3.5) {
                          return const SizedBox.shrink();
                        }
                        final dayOffset = value.toInt();
                        if (dayOffset >= 0 &&
                            dayOffset <
                                baselineReport!.dailyTrajectory.length) {
                          final pointDate =
                              baselineReport!.dailyTrajectory[dayOffset].date;
                          return Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              formatSimDateShort(pointDate),
                              style: AppTextStyles.bodySmall.copyWith(
                                fontSize: 10,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          );
                        }
                        return const SizedBox.shrink();
                      },
                    ),
                  ),
                ),
                borderData: FlBorderData(show: false),
                lineBarsData: [
                  // 1. Базовый сценарий (зелёный solid)
                  LineChartBarData(
                    spots: baselineSpots,
                    isCurved: true,
                    curveSmoothness: 0.2,
                    color: AppColors.scenarioBase,
                    barWidth: 2.2,
                    isStrokeCapRound: true,
                    dotData: const FlDotData(show: false),
                  ),

                  // 2. Оптимистичный сценарий (синий solid)
                  LineChartBarData(
                    spots: optimisticSpots,
                    isCurved: true,
                    curveSmoothness: 0.2,
                    color: AppColors.scenarioOptimistic,
                    barWidth: 2.2,
                    isStrokeCapRound: true,
                    dotData: const FlDotData(show: false),
                  ),

                  // 3. Пессимистичный сценарий (красный solid, с лёгкой зоной убытка ниже 0)
                  LineChartBarData(
                    spots: pessimisticSpots,
                    isCurved: true,
                    curveSmoothness: 0.2,
                    color: AppColors.scenarioPessimistic,
                    barWidth: 2.2,
                    isStrokeCapRound: true,
                    dotData: const FlDotData(show: false),
                    belowBarData: BarAreaData(
                      show: true,
                      color: AppColors.danger.withValues(alpha: 0.10),
                      cutOffY: 0,
                      applyCutOffY: true,
                    ),
                  ),

                  // 4. Свой сценарий (пунктирный фиолетовый)
                  LineChartBarData(
                    spots: customSpots,
                    isCurved: true,
                    curveSmoothness: 0.2,
                    color: AppColors.scenarioCustom,
                    barWidth: 2.0,
                    dashArray: [5, 4],
                    isStrokeCapRound: true,
                    dotData: const FlDotData(show: false),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<FlSpot> _buildSpots(ForecastReport report) {
    final spots = <FlSpot>[];
    for (var i = 0; i < report.dailyTrajectory.length; i++) {
      final point = report.dailyTrajectory[i];
      final valInThousands = point.netProfit.kopecks / 100000.0;
      spots.add(FlSpot(i.toDouble(), valInThousands));
    }
    return spots;
  }

  Widget _buildLegend() {
    return Wrap(
      spacing: 12,
      runSpacing: 6,
      children: [
        _buildLegendItem(ScenarioType.baseline.label, AppColors.scenarioBase),
        _buildLegendItem(
          ScenarioType.optimistic.label,
          AppColors.scenarioOptimistic,
        ),
        _buildLegendItem(
          ScenarioType.pessimistic.label,
          AppColors.scenarioPessimistic,
        ),
        _buildLegendItem(ScenarioType.custom.label, AppColors.scenarioCustom),
      ],
    );
  }

  Widget _buildLegendItem(String label, Color color) {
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
          style: AppTextStyles.bodySmall.copyWith(
            fontWeight: FontWeight.w500,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}
