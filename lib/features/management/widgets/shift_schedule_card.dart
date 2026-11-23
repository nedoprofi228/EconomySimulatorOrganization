import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/widgets/forecast_badge.dart';
import '../../../engine/reports/staff_shift_forecast.dart';

/// Виджет шахматки смен персонала на 14 дней (U03).
///
/// Отображает посуточный график по должностям (2/2 и 5/2),
/// фактическое количество сотрудников на смене и предупреждения
/// о неполных сменах (дефицит мощности) или простоях.
class ShiftScheduleCard extends StatelessWidget {
  final List<RoleShiftSchedule> schedules;
  final bool compact;
  final String? title;

  const ShiftScheduleCard({
    super.key,
    required this.schedules,
    this.compact = false,
    this.title,
  });

  String _dayOfWeekLetter(int dayOfWeek) {
    switch (dayOfWeek) {
      case 1:
        return 'Пн';
      case 2:
        return 'Вт';
      case 3:
        return 'Ср';
      case 4:
        return 'Чт';
      case 5:
        return 'Пт';
      case 6:
        return 'Сб';
      case 7:
        return 'Вс';
      default:
        return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    if (schedules.isEmpty) {
      return const SizedBox.shrink();
    }

    final cardTitle =
        title ??
        (compact
            ? 'Трудовой график после увольнения'
            : 'График смен на 14 дней');

    // Берем дни для заголовка дат из первой роли
    final sampleSchedule = schedules.first;
    final headerDays = compact
        ? sampleSchedule.days.take(7).toList()
        : sampleSchedule.days;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.cardBorder),
      ),
      padding: EdgeInsets.all(compact ? AppSpacing.sm : AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Заголовок и бейдж прогноза
          Row(
            children: [
              Expanded(
                child: Text(
                  cardTitle,
                  style: compact
                      ? AppTextStyles.titleSmall.copyWith(
                          fontWeight: FontWeight.bold,
                        )
                      : AppTextStyles.titleMedium.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                ),
              ),
              const ForecastBadge.forecast(isCompact: true),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),

          // 2. Мини-легенда
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: 4,
            children: [
              _buildLegendItem(AppColors.primary, 'Полная смена'),
              _buildLegendItem(AppColors.warning, 'Неполная смена'),
              _buildLegendItem(AppColors.danger, 'Простой'),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),

          // 3. Шапка с днями недели и числами
          _buildDaysHeader(headerDays),
          const SizedBox(height: 6),

          // 4. Полосы по каждой должности
          ...schedules.map((schedule) {
            final isLast = schedule == schedules.last;
            final days = compact
                ? schedule.days.take(7).toList()
                : schedule.days;

            return Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : AppSpacing.sm),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Название роли и количество сотрудников
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(
                          schedule.roleLabel,
                          style: AppTextStyles.labelMedium.copyWith(
                            fontWeight: FontWeight.bold,
                            fontSize: compact ? 11 : 12,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        '${schedule.headcount} чел.',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.textSecondary,
                          fontSize: compact ? 10 : 11,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),

                  // Ячейки смен
                  _buildShiftCells(days),

                  // Сводка под строкой при наличии просадки или простоя
                  if (schedule.partialDaysCount > 0 ||
                      schedule.emptyDaysCount > 0) ...[
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: 2,
                      children: [
                        if (schedule.partialDaysCount > 0)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.warningLight,
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(
                                color: AppColors.warning.withValues(alpha: 0.4),
                                width: 0.5,
                              ),
                            ),
                            child: Text(
                              'Неполная смена: ${schedule.partialDaysCount} из ${schedule.days.length} дн.',
                              style: AppTextStyles.labelSmall.copyWith(
                                color: AppColors.warning,
                                fontWeight: FontWeight.bold,
                                fontSize: 10,
                              ),
                            ),
                          ),
                        if (schedule.emptyDaysCount > 0)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.dangerLight,
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(
                                color: AppColors.danger.withValues(alpha: 0.4),
                                width: 0.5,
                              ),
                            ),
                            child: Text(
                              'Простой смены: ${schedule.emptyDaysCount} из ${schedule.days.length} дн.',
                              style: AppTextStyles.labelSmall.copyWith(
                                color: AppColors.danger,
                                fontWeight: FontWeight.bold,
                                fontSize: 10,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildLegendItem(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: AppTextStyles.labelSmall.copyWith(
            color: AppColors.textSecondary,
            fontSize: 10,
          ),
        ),
      ],
    );
  }

  Widget _buildDaysHeader(List<ShiftDaySlot> days) {
    return Row(
      children: days.map((day) {
        final isWeekend = day.date.dayOfWeek >= 6;
        return Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  _dayOfWeekLetter(day.date.dayOfWeek),
                  style: TextStyle(
                    fontSize: compact ? 9 : 10,
                    color: isWeekend
                        ? AppColors.warning
                        : AppColors.textSecondary,
                    fontWeight: isWeekend ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '${day.date.day}',
                  style: TextStyle(
                    fontSize: compact ? 9 : 10,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildShiftCells(List<ShiftDaySlot> days) {
    return Row(
      children: days.map((day) {
        Color bgColor;
        Color textColor;
        Border border;

        switch (day.status) {
          case ShiftCoverageStatus.full:
            bgColor = AppColors.primaryLight.withValues(alpha: 0.6);
            textColor = AppColors.primary;
            border = Border.all(
              color: AppColors.primary.withValues(alpha: 0.3),
              width: 0.5,
            );
            break;
          case ShiftCoverageStatus.partial:
            bgColor = AppColors.warningLight;
            textColor = AppColors.warning;
            border = Border.all(color: AppColors.warning, width: 0.8);
            break;
          case ShiftCoverageStatus.empty:
            bgColor = AppColors.dangerLight;
            textColor = AppColors.danger;
            border = Border.all(color: AppColors.danger, width: 0.8);
            break;
        }

        return Expanded(
          child: Container(
            height: compact ? 22 : 26,
            margin: const EdgeInsets.symmetric(horizontal: 1),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(3),
              border: border,
            ),
            alignment: Alignment.center,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                '${day.workersOnShift}',
                style: TextStyle(
                  fontSize: compact ? 10 : 11,
                  fontWeight: FontWeight.bold,
                  color: textColor,
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
