import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/format/date_format.dart';
import '../../../../core/format/money_format.dart';
import '../../../../core/widgets/forecast_badge.dart';
import '../../bloc/simulation_bloc.dart';

/// Десктопный 30-дневный график ДДС с историей, красной зоной `< 0`,
/// вертикальными маркерами платежей и hover-тултипами (`desktop_01_dashboard.jpg`).
class DesktopCashflowChartCard extends StatelessWidget {
  const DesktopCashflowChartCard({required this.view, super.key});

  final SimView view;

  double _niceStep(double span) {
    if (span <= 8.0) return 2.0;
    if (span <= 25.0) return 5.0;
    if (span <= 60.0) return 10.0;
    return 20.0;
  }

  @override
  Widget build(BuildContext context) {
    final history = view.cashHistoryPoints;
    final forecast = view.cashForecastPoints;

    final histSpots = history.isNotEmpty
        ? [
            for (final p in history)
              FlSpot(p.dayOffset.toDouble(), p.balance.toByn() / 1000.0),
          ]
        : [FlSpot(0, view.cash.toByn() / 1000.0)];

    final forecastSpots = forecast.length >= 2
        ? [
            for (final p in forecast)
              FlSpot(p.dayOffset.toDouble(), p.balance.toByn() / 1000.0),
          ]
        : [
            FlSpot(0, view.cash.toByn() / 1000.0),
            FlSpot(30, view.cash.toByn() / 1000.0),
          ];

    final pointsByOffset = <int, CashTimelinePoint>{
      for (final p in history) p.dayOffset: p,
      for (final p in forecast) p.dayOffset: p,
    };

    final minX = histSpots.first.x;
    var maxX = forecastSpots.last.x;
    if (maxX <= minX) maxX = minX + 30;

    var rawMin = 0.0;
    var rawMax = 5.0;
    for (final s in [...histSpots, ...forecastSpots]) {
      if (s.y < rawMin) rawMin = s.y;
      if (s.y > rawMax) rawMax = s.y;
    }

    final span = math.max(rawMax - rawMin, 5.0);
    final interval = _niceStep(span);
    final minY = rawMin < 0
        ? ((rawMin * 1.15) / interval).floor() * interval
        : 0.0;
    final maxY = ((rawMax * 1.15) / interval).ceil() * interval;
    final xRange = maxX - minX;
    final xInterval = xRange <= 20 ? 4.0 : 5.0;

    return Card(
      key: const Key('desktop_cashflow_chart_card'),
      child: Padding(
        padding: AppSpacing.cardPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Row(
              children: [
                Expanded(
                  child: Text(
                    'Денежный поток и прогноз (30 дней)',
                    style: AppTextStyles.titleLarge,
                  ),
                ),
                ForecastBadge.forecast(),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Text(
                  'тыс. $defaultCurrencySymbol',
                  style: AppTextStyles.labelSmall,
                ),
                const Spacer(),
                const _LegendItem(color: AppColors.primaryDark, label: 'Факт'),
                const SizedBox(width: AppSpacing.md),
                _LegendItem(
                  color: AppColors.primary.withValues(alpha: 0.55),
                  label: 'Прогноз',
                ),
                const SizedBox(width: AppSpacing.md),
                const _LegendItem(
                  color: AppColors.danger,
                  label: 'Критическая зона',
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            SizedBox(
              height: 235,
              child: LineChart(
                duration: Duration.zero,
                LineChartData(
                  minX: minX,
                  maxX: maxX,
                  minY: minY,
                  maxY: maxY,
                  clipData: const FlClipData.all(),
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    horizontalInterval: interval,
                    getDrawingHorizontalLine: (value) => FlLine(
                      color: value == 0
                          ? AppColors.danger.withValues(alpha: 0.6)
                          : AppColors.cardBorder.withValues(alpha: 0.6),
                      strokeWidth: value == 0 ? 1.5 : 1.0,
                    ),
                  ),
                  extraLinesData: ExtraLinesData(
                    verticalLines: [
                      for (final pin in view.cashPinMarkers)
                        VerticalLine(
                          x: pin.xIndex.toDouble(),
                          color: AppColors.textMuted.withValues(alpha: 0.65),
                          strokeWidth: 1,
                          dashArray: [4, 4],
                          label: VerticalLineLabel(
                            show: true,
                            alignment: Alignment.topRight,
                            padding: const EdgeInsets.only(left: 4, top: 2),
                            style: AppTextStyles.labelSmall.copyWith(
                              fontSize: 10,
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                            labelResolver: (_) =>
                                '${formatSimDateShort(pin.date)} ${pin.shortLabel}',
                          ),
                        ),
                    ],
                  ),
                  titlesData: FlTitlesData(
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: false,
                        reservedSize: 14,
                      ),
                    ),
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 36,
                        interval: interval,
                        getTitlesWidget: (value, meta) {
                          return Text(
                            value.toInt().toString(),
                            style: AppTextStyles.tabularSmall.copyWith(
                              fontSize: 11,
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
                        reservedSize: 22,
                        interval: xInterval,
                        getTitlesWidget: (value, meta) {
                          final dayOffset = value.toInt();
                          if (value != dayOffset.toDouble()) {
                            return const SizedBox.shrink();
                          }
                          final d = view.date.addDays(dayOffset);
                          return Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              formatSimDateShort(d),
                              style: AppTextStyles.labelSmall.copyWith(
                                fontSize: 10.5,
                                color: AppColors.textMuted,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  lineTouchData: LineTouchData(
                    handleBuiltInTouches: true,
                    touchTooltipData: LineTouchTooltipData(
                      getTooltipColor: (_) => AppColors.textPrimary,
                      getTooltipItems: (touchedSpots) {
                        var emitted = false;
                        return touchedSpots.map((spot) {
                          if (emitted) return null;
                          emitted = true;
                          final offset = spot.x.round();
                          final pt = pointsByOffset[offset];
                          final d = pt?.date ?? view.date.addDays(offset);
                          final moneyText = pt != null
                              ? formatMoney(pt.balance, showKopecks: false)
                              : '${spot.y.toStringAsFixed(1)} тыс. $defaultCurrencySymbol';
                          final events = pt != null && pt.eventLabels.isNotEmpty
                              ? '\n${pt.eventLabels.take(2).join(', ')}'
                              : '';
                          return LineTooltipItem(
                            '${formatSimDateShort(d)}: $moneyText$events',
                            AppTextStyles.labelSmall.copyWith(
                              color: AppColors.textOnPrimary,
                            ),
                          );
                        }).toList();
                      },
                    ),
                  ),
                  lineBarsData: [
                    // Историческая линия («Факт»)
                    if (histSpots.length >= 2)
                      LineChartBarData(
                        spots: histSpots,
                        isCurved: true,
                        preventCurveOverShooting: true,
                        color: AppColors.primaryDark,
                        barWidth: 2.5,
                        dotData: FlDotData(
                          show: true,
                          checkToShowDot: (spot, _) =>
                              spot.x == 0 || spot.x == histSpots.first.x,
                          getDotPainter: (_, _, _, _) => FlDotCirclePainter(
                            radius: 3.5,
                            color: AppColors.primaryDark,
                            strokeWidth: 1.5,
                            strokeColor: AppColors.surface,
                          ),
                        ),
                        belowBarData: BarAreaData(
                          show: true,
                          cutOffY: 0,
                          applyCutOffY: true,
                          color: AppColors.primary.withValues(alpha: 0.14),
                        ),
                        aboveBarData: BarAreaData(
                          show: true,
                          cutOffY: 0,
                          applyCutOffY: true,
                          color: AppColors.danger.withValues(alpha: 0.18),
                        ),
                      ),
                    // Линия прогноза («Прогноз» и красная зона < 0)
                    LineChartBarData(
                      spots: forecastSpots,
                      isCurved: true,
                      preventCurveOverShooting: true,
                      color: rawMin < 0
                          ? AppColors.primary.withValues(alpha: 0.75)
                          : AppColors.primary.withValues(alpha: 0.6),
                      barWidth: 2.2,
                      dotData: FlDotData(
                        show: true,
                        checkToShowDot: (spot, _) =>
                            spot.x == 0 ||
                            spot.y < 0 && spot.x.toInt() % 3 == 0,
                        getDotPainter: (spot, _, _, _) => FlDotCirclePainter(
                          radius: spot.x == 0 ? 4.0 : 2.5,
                          color: spot.y < 0
                              ? AppColors.danger
                              : AppColors.primaryDark,
                          strokeWidth: 1.5,
                          strokeColor: AppColors.surface,
                        ),
                      ),
                      belowBarData: BarAreaData(
                        show: true,
                        cutOffY: 0,
                        applyCutOffY: true,
                        color: AppColors.primary.withValues(alpha: 0.08),
                      ),
                      aboveBarData: BarAreaData(
                        show: true,
                        cutOffY: 0,
                        applyCutOffY: true,
                        color: AppColors.danger.withValues(alpha: 0.22),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Прогноз · Оценка модели, не гарантия',
              style: AppTextStyles.labelSmall.copyWith(
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(label, style: AppTextStyles.bodySmall),
      ],
    );
  }
}
