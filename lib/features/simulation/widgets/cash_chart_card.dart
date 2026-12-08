import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/widgets/forecast_badge.dart';
import '../bloc/simulation_bloc.dart';

/// Карточка графика денежных средств по дням (макеты 03_business_dashboard и N14).
class CashChartCard extends StatelessWidget {
  final SimView view;

  const CashChartCard({super.key, required this.view});

  double _niceStep(double span) {
    if (span <= 8.0) return 2.0;
    if (span <= 25.0) return 5.0;
    if (span <= 60.0) return 10.0;
    return 20.0;
  }

  @override
  Widget build(BuildContext context) {
    final isCrisis = view.crisisLevel.index >= 2;

    // Формируем реальные точки прогноза денежного остатка (дни 0..16)
    final spots = <FlSpot>[];
    if (view.cashForecast16Days.length >= 2) {
      final len = math.min(view.cashForecast16Days.length, 17);
      for (var i = 0; i < len; i++) {
        spots.add(
          FlSpot(i.toDouble(), view.cashForecast16Days[i].toByn() / 1000.0),
        );
      }
    } else {
      final cur = view.cash.toByn() / 1000.0;
      spots.addAll([FlSpot(0, cur), FlSpot(16, cur)]);
    }

    var rawMin = 0.0;
    var rawMax = 5.0;
    for (final s in spots) {
      if (s.y < rawMin) rawMin = s.y;
      if (s.y > rawMax) rawMax = s.y;
    }

    final span = math.max(rawMax - rawMin, 5.0);
    final interval = _niceStep(span);
    final minY = rawMin < 0
        ? ((rawMin * 1.15) / interval).floor() * interval
        : 0.0;
    final maxY = ((rawMax * 1.15) / interval).ceil() * interval;
    final hasCashGap = spots.any((s) => s.y < 0);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      shape: const RoundedRectangleBorder(
        borderRadius: AppSpacing.borderRadiusMd,
        side: BorderSide(color: AppColors.cardBorder),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Заголовок и бейдж (Прогноз / Факт)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Expanded(
                  child: Text(
                    'Деньги на счёте по дням',
                    style: AppTextStyles.titleMedium,
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                isCrisis
                    ? const ForecastBadge.fact()
                    : const ForecastBadge.forecast(),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              'тыс. Br',
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            // График
            SizedBox(
              height: 140,
              child: LineChart(
                duration: Duration.zero,
                LineChartData(
                  minY: minY,
                  maxY: maxY,
                  clipData: const FlClipData.all(),
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    horizontalInterval: interval,
                    getDrawingHorizontalLine: (value) => FlLine(
                      color: value == 0
                          ? AppColors.danger.withValues(alpha: 0.5)
                          : AppColors.cardBorder.withValues(alpha: 0.5),
                      strokeWidth: value == 0 ? 1.5 : 1.0,
                    ),
                  ),
                  titlesData: FlTitlesData(
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: false,
                        reservedSize: 18,
                      ),
                    ),
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 32,
                        interval: interval,
                        getTitlesWidget: (value, meta) {
                          return Text(
                            value.toInt().toString(),
                            style: AppTextStyles.labelSmall.copyWith(
                              fontSize: 10,
                              color: value < 0
                                  ? AppColors.danger
                                  : AppColors.textMuted,
                            ),
                          );
                        },
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 20,
                        interval: 4,
                        getTitlesWidget: (value, meta) {
                          final dayOffset = value.toInt();
                          if (dayOffset % 4 != 0) {
                            return const SizedBox.shrink();
                          }
                          final d = view.date.addDays(dayOffset);
                          return Text(
                            '${d.day} ${_monthNameShort(d.month)}',
                            style: AppTextStyles.labelSmall.copyWith(
                              fontSize: 10,
                              color: AppColors.textMuted,
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  lineBarsData: [
                    LineChartBarData(
                      spots: spots,
                      isCurved: false,
                      color: (isCrisis || hasCashGap)
                          ? AppColors.danger
                          : AppColors.primary,
                      barWidth: 2.5,
                      dashArray: isCrisis ? null : [6, 4],
                      isStrokeCapRound: true,
                      dotData: FlDotData(
                        show: true,
                        checkToShowDot: (spot, barData) =>
                            spot.x == 0 ||
                            spot.x == spots.last.x ||
                            spot.x.toInt() % 4 == 0 ||
                            spot.y < 0,
                        getDotPainter: (spot, percent, barData, index) {
                          final isEdge =
                              index == 0 || index == spots.length - 1;
                          return FlDotCirclePainter(
                            radius: isEdge ? 4 : 2.5,
                            color: spot.y < 0
                                ? AppColors.danger
                                : ((isCrisis || hasCashGap)
                                      ? AppColors.danger
                                      : AppColors.primary),
                            strokeWidth: 1,
                            strokeColor: AppColors.surface,
                          );
                        },
                      ),
                      belowBarData: BarAreaData(
                        show: isCrisis || hasCashGap,
                        color: AppColors.dangerLight.withValues(alpha: 0.4),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Прогноз · Оценка модели, не гарантия',
              style: AppTextStyles.labelSmall.copyWith(
                fontSize: 10,
                color: AppColors.textSecondary,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _monthNameShort(int month) {
    return switch (month) {
      1 => 'янв.',
      2 => 'февр.',
      3 => 'мар.',
      4 => 'апр.',
      5 => 'мая',
      6 => 'июн.',
      7 => 'июл.',
      8 => 'авг.',
      9 => 'сент.',
      10 => 'окт.',
      11 => 'нояб.',
      12 => 'дек.',
      _ => '',
    };
  }
}
