import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../simulation/bloc/simulation_state.dart';

/// Карточка графика «Динамика чистой прибыли» (макет 01_home.png).
class HomeProfitChart extends StatelessWidget {
  final double currentProfitThousands;
  final List<MonthlyProfitPoint> monthlyProfits;
  final int year;

  const HomeProfitChart({
    super.key,
    this.currentProfitThousands = 0.0,
    this.monthlyProfits = const [],
    this.year = 2026,
  });

  double _niceStep(double span) {
    if (span <= 2.5) return 0.5;
    if (span <= 5.0) return 1.0;
    if (span <= 10.0) return 2.0;
    if (span <= 25.0) return 5.0;
    if (span <= 50.0) return 10.0;
    return 20.0;
  }

  @override
  Widget build(BuildContext context) {
    final points = monthlyProfits.isNotEmpty
        ? monthlyProfits
        : [
            MonthlyProfitPoint(
              label: 'Тек.',
              profitThousands: currentProfitThousands,
              isCurrent: true,
            ),
          ];

    var rawMax = 0.0;
    var rawMin = 0.0;
    for (final p in points) {
      if (p.profitThousands > rawMax) rawMax = p.profitThousands;
      if (p.profitThousands < rawMin) rawMin = p.profitThousands;
    }

    final span = math.max(rawMax - rawMin, 2.0);
    final interval = _niceStep(span);
    final maxY = rawMax > 0
        ? ((rawMax * 1.15) / interval).ceil() * interval
        : interval;
    final minY = rawMin < 0
        ? ((rawMin * 1.15) / interval).floor() * interval
        : 0.0;

    final hasClosedMonths = points.any((p) => !p.isCurrent);
    final statusHint = hasClosedMonths
        ? 'Закрытые месяцы и текущий'
        : 'Текущий месяц (накопительно)';

    return Card(
      child: Padding(
        padding: AppSpacing.cardPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Заголовок и бейдж года
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Expanded(
                  child: Row(
                    children: [
                      Icon(
                        Icons.trending_up_rounded,
                        color: AppColors.primary,
                        size: 20,
                      ),
                      SizedBox(width: AppSpacing.xs),
                      Flexible(
                        child: Text(
                          'Динамика чистой прибыли',
                          style: AppTextStyles.titleSmall,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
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
                    '$year',
                    style: AppTextStyles.labelSmall.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),

            // Подписи осей
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'тыс. Br',
                  style: AppTextStyles.labelSmall.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                Flexible(
                  child: Text(
                    statusHint,
                    style: AppTextStyles.labelSmall.copyWith(
                      color: AppColors.textMuted,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),

            // BarChart с динамическим масштабом и обрезкой по границам
            SizedBox(
              height: 132,
              child: BarChart(
                BarChartData(
                  alignment: BarChartAlignment.spaceAround,
                  maxY: maxY,
                  minY: minY,
                  barTouchData: const BarTouchData(enabled: false),
                  titlesData: FlTitlesData(
                    show: true,
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 32,
                        interval: interval,
                        getTitlesWidget: (val, meta) {
                          if ((val - meta.max).abs() < 1e-6 ||
                              (val - meta.min).abs() < 1e-6) {
                            // Показываем только ровные шаги сетки
                          }
                          final isWhole =
                              (val - val.roundToDouble()).abs() < 0.05;
                          final label = isWhole
                              ? '${val.round()}'
                              : val.toStringAsFixed(1).replaceAll('.', ',');
                          return Text(
                            label,
                            style: AppTextStyles.labelSmall.copyWith(
                              color: val < 0
                                  ? AppColors.danger
                                  : AppColors.textSecondary,
                              fontSize: 10,
                            ),
                          );
                        },
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 22,
                        getTitlesWidget: (val, meta) {
                          final idx = val.toInt();
                          if (idx >= 0 && idx < points.length) {
                            final pt = points[idx];
                            return Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(
                                pt.label,
                                style: AppTextStyles.labelSmall.copyWith(
                                  fontWeight: pt.isCurrent
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                  color: pt.isCurrent
                                      ? AppColors.primaryDark
                                      : AppColors.textSecondary,
                                ),
                              ),
                            );
                          }
                          return const SizedBox.shrink();
                        },
                      ),
                    ),
                  ),
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    horizontalInterval: interval,
                    getDrawingHorizontalLine: (val) => FlLine(
                      color: val == 0
                          ? AppColors.textSecondary.withValues(alpha: 0.4)
                          : AppColors.cardBorder.withValues(alpha: 0.5),
                      strokeWidth: val == 0 ? 1.2 : 1,
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  barGroups: [
                    for (var i = 0; i < points.length; i++)
                      BarChartGroupData(
                        x: i,
                        barRods: [
                          BarChartRodData(
                            toY: points[i].profitThousands.clamp(minY, maxY),
                            color: points[i].profitThousands < 0
                                ? AppColors.danger.withValues(alpha: 0.75)
                                : (points[i].isCurrent
                                      ? AppColors.primary
                                      : AppColors.primaryLight),
                            width: 28,
                            borderRadius: points[i].profitThousands < 0
                                ? const BorderRadius.vertical(
                                    bottom: Radius.circular(4),
                                  )
                                : const BorderRadius.vertical(
                                    top: Radius.circular(4),
                                  ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
