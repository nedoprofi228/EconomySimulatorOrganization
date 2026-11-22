import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/format/date_format.dart';
import '../bloc/simulation_bloc.dart';

/// Карточка управления временем симуляции (макеты 03_business_dashboard и N14).
class TimeControlCard extends StatelessWidget {
  const TimeControlCard({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SimulationBloc, SimulationState>(
      builder: (context, state) {
        final view = state.view;
        final isRunning = state.status == SimulationStatus.running;
        final isCrisis =
            state.status == SimulationStatus.awaitingDecision ||
            state.status == SimulationStatus.collapsed ||
            (view != null && view.crisisLevel.index >= 2);

        final dateStr = view != null
            ? '${formatSimDateShort(view.date)} · ${view.timeOfDay}'
            : '—';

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
                // 1. Дата, статус и кнопка Пауза/Старт
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            dateStr,
                            style: AppTextStyles.titleMedium.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              Icon(
                                isRunning
                                    ? Icons.play_arrow
                                    : (isCrisis
                                          ? Icons.warning_amber_rounded
                                          : Icons.pause),
                                size: 14,
                                color: isRunning
                                    ? AppColors.primary
                                    : (isCrisis
                                          ? AppColors.danger
                                          : AppColors.textSecondary),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                isRunning
                                    ? 'Идёт'
                                    : (isCrisis ? 'Кризис' : 'На паузе'),
                                style: AppTextStyles.labelSmall.copyWith(
                                  color: isRunning
                                      ? AppColors.primary
                                      : (isCrisis
                                            ? AppColors.danger
                                            : AppColors.textSecondary),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    OutlinedButton.icon(
                      onPressed: isCrisis
                          ? null
                          : () {
                              context.read<SimulationBloc>().add(
                                const PauseToggled(),
                              );
                            },
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: AppColors.cardBorder),
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.xs,
                        ),
                        shape: const RoundedRectangleBorder(
                          borderRadius: AppSpacing.borderRadiusSm,
                        ),
                      ),
                      icon: Icon(
                        isRunning ? Icons.pause : Icons.play_arrow,
                        size: 16,
                        color: isRunning
                            ? AppColors.textPrimary
                            : AppColors.primary,
                      ),
                      label: Text(
                        isRunning ? 'Пауза' : 'Продолжить',
                        style: AppTextStyles.labelMedium.copyWith(
                          color: isRunning
                              ? AppColors.textPrimary
                              : AppColors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),

                // 2. Селектор скорости (×1, ×2, ×4, ×8, ×32, ×64)
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Row(
                    children: [1, 2, 4, 8, 32, 64].map((speed) {
                      final isSelected =
                          state.speed == speed && !isCrisis && isRunning;
                      return Padding(
                        padding: const EdgeInsets.only(right: AppSpacing.xs),
                        child: InkWell(
                          onTap: isCrisis
                              ? null
                              : () {
                                  context.read<SimulationBloc>().add(
                                    SpeedChanged(speed),
                                  );
                                },
                          borderRadius: AppSpacing.borderRadiusSm,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.sm + 2,
                              vertical: AppSpacing.xs + 2,
                            ),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppColors.primary
                                  : (isCrisis
                                        ? AppColors.surfaceSubtle.withValues(
                                            alpha: 0.5,
                                          )
                                        : AppColors.surfaceSubtle),
                              borderRadius: AppSpacing.borderRadiusSm,
                            ),
                            child: Text(
                              '×$speed',
                              style: AppTextStyles.labelSmall.copyWith(
                                color: isSelected
                                    ? AppColors.surface
                                    : (isCrisis
                                          ? AppColors.textMuted
                                          : AppColors.textPrimary),
                                fontWeight: isSelected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),

                // 3. Кнопки «До события» и «До конца месяца»
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: isCrisis
                            ? null
                            : () {
                                context.read<SimulationBloc>().add(
                                  const RunToNextEventRequested(),
                                );
                              },
                        style: OutlinedButton.styleFrom(
                          backgroundColor: state.targetMode == 'nextEvent'
                              ? AppColors.primaryLight
                              : AppColors.surfaceSubtle.withValues(alpha: 0.3),
                          side: BorderSide(
                            color: state.targetMode == 'nextEvent'
                                ? AppColors.primary
                                : AppColors.cardBorder,
                          ),
                          shape: const RoundedRectangleBorder(
                            borderRadius: AppSpacing.borderRadiusSm,
                          ),
                          padding: const EdgeInsets.symmetric(
                            vertical: AppSpacing.xs + 2,
                          ),
                        ),
                        child: Text(
                          'До события',
                          style: AppTextStyles.labelMedium.copyWith(
                            color: isCrisis
                                ? AppColors.textMuted
                                : AppColors.primaryDark,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: isCrisis
                            ? null
                            : () {
                                context.read<SimulationBloc>().add(
                                  const RunToMonthEndRequested(),
                                );
                              },
                        style: OutlinedButton.styleFrom(
                          backgroundColor: state.targetMode == 'monthEnd'
                              ? AppColors.primaryLight
                              : AppColors.surfaceSubtle.withValues(alpha: 0.3),
                          side: BorderSide(
                            color: state.targetMode == 'monthEnd'
                                ? AppColors.primary
                                : AppColors.cardBorder,
                          ),
                          shape: const RoundedRectangleBorder(
                            borderRadius: AppSpacing.borderRadiusSm,
                          ),
                          padding: const EdgeInsets.symmetric(
                            vertical: AppSpacing.xs + 2,
                          ),
                        ),
                        child: Text(
                          'До конца месяца',
                          style: AppTextStyles.labelMedium.copyWith(
                            color: isCrisis
                                ? AppColors.textMuted
                                : AppColors.primaryDark,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                // Подсказка при кризисе
                if (isCrisis) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Center(
                    child: Text(
                      'Сначала выберите антикризисные меры',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.danger,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
