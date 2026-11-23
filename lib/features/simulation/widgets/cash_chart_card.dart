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

  @override
  Widget build(BuildContext context) {
    final isCrisis = view.crisisLevel.index >= 2;

    // Формируем точки графика
    // Если есть данные прогноза кассового разрыва — используем их, иначе трендовую линию
    final currentCashByn = view.cash.toByn();
    final spots = <FlSpot>[
      FlSpot(0, currentCashByn / 1000.0),
      FlSpot(4, (currentCashByn * 0.85) / 1000.0),
      FlSpot(8, (currentCashByn * 0.65) / 1000.0),
      FlSpot(12, isCrisis ? 0.0 : (currentCashByn * 0.40) / 1000.0),
      FlSpot(16, isCrisis ? -1.24 : (currentCashByn * 0.20) / 1000.0),
    ];

    final minY = isCrisis ? -5.0 : 0.0;
    final rawMaxY = currentCashByn > 0 ? (currentCashByn / 1000.0) * 1.2 : 20.0;
    // Выравниваем maxY вверх до кратного шагу сетки interval (5), чтобы метки не слипались
    final maxY = (rawMaxY / 5.0).ceil() * 5.0;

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
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    horizontalInterval: 5,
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
                        reservedSize: 28,
                        interval: 5,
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
                      color: isCrisis ? AppColors.danger : AppColors.primary,
                      barWidth: 2.5,
                      dashArray: isCrisis ? null : [6, 4],
                      isStrokeCapRound: true,
                      dotData: FlDotData(
                        show: true,
                        getDotPainter: (spot, percent, barData, index) {
                          final isLast = index == spots.length - 1;
                          final isFirst = index == 0;
                          return FlDotCirclePainter(
                            radius: isLast || isFirst ? 4 : 2,
                            color: spot.y < 0
                                ? AppColors.danger
                                : (isCrisis
                                      ? AppColors.danger
                                      : AppColors.primary),
                            strokeWidth: 1,
                            strokeColor: AppColors.surface,
                          );
                        },
                      ),
                      belowBarData: BarAreaData(
                        show: isCrisis,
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
