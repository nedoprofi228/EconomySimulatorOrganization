import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/format/date_format.dart';
import '../../../core/widgets/app_bottom_sheet.dart';
import '../bloc/simulation_bloc.dart';

/// Компактная карточка управления временем симуляции (макеты 03_business_dashboard и N14).
///
/// На карточке остаётся дата, статус/скорость, кнопка Пауза/Продолжить и меню «⋮»,
/// внутри которого находятся ползунок скорости (×1..×64) и кнопки «До события» / «До конца месяца».
class TimeControlCard extends StatelessWidget {
  static const List<int> speeds = [1, 2, 4, 8, 32, 64];
  static const List<int> quickSpeeds = [1, 8, 32, 64];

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

        final displaySpeed = isRunning ? state.speed : state.lastSpeed;

        final statusText = isRunning
            ? 'Идёт · ×$displaySpeed'
            : (isCrisis ? 'Кризис' : 'На паузе · ×$displaySpeed');

        return Card(
          margin: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          shape: const RoundedRectangleBorder(
            borderRadius: AppSpacing.borderRadiusMd,
            side: BorderSide(color: AppColors.cardBorder),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm + 2,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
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
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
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
                              Flexible(
                                child: Text(
                                  statusText,
                                  style: AppTextStyles.labelSmall.copyWith(
                                    color: isRunning
                                        ? AppColors.primary
                                        : (isCrisis
                                              ? AppColors.danger
                                              : AppColors.textSecondary),
                                    fontWeight: FontWeight.w600,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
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
                        minimumSize: const Size(0, 40),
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
                    IconButton(
                      key: const Key('time_control_more_button'),
                      tooltip: 'Скорость и перемотка',
                      icon: const Icon(
                        Icons.more_vert,
                        color: AppColors.textSecondary,
                      ),
                      onPressed: isCrisis
                          ? null
                          : () => _openTimeControlsSheet(context),
                    ),
                  ],
                ),
                if (!isCrisis) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Row(
                    children: [
                      Text(
                        'Скорость:',
                        style: AppTextStyles.labelSmall.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Wrap(
                          spacing: AppSpacing.xs,
                          runSpacing: 4,
                          children: quickSpeeds.map((s) {
                            final active = displaySpeed == s;
                            return InkWell(
                              key: Key('quick_speed_chip_$s'),
                              onTap: () {
                                context.read<SimulationBloc>().add(
                                  SpeedChanged(s),
                                );
                              },
                              borderRadius: AppSpacing.borderRadiusSm,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.sm,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: active
                                      ? AppColors.primaryLight
                                      : AppColors.surfaceSubtle,
                                  borderRadius: AppSpacing.borderRadiusSm,
                                  border: Border.all(
                                    color: active
                                        ? AppColors.primary
                                        : AppColors.cardBorder,
                                  ),
                                ),
                                child: Text(
                                  '×$s',
                                  style: AppTextStyles.labelSmall.copyWith(
                                    color: active
                                        ? AppColors.primaryDark
                                        : AppColors.textSecondary,
                                    fontWeight: active
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ],
                  ),
                ],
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

  void _openTimeControlsSheet(BuildContext context) {
    final bloc = context.read<SimulationBloc>();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => BlocProvider<SimulationBloc>.value(
        value: bloc,
        child: const _TimeControlsBottomSheet(),
      ),
    );
  }
}

class _TimeControlsBottomSheet extends StatelessWidget {
  const _TimeControlsBottomSheet();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SimulationBloc, SimulationState>(
      builder: (context, state) {
        final view = state.view;
        final isCrisis =
            state.status == SimulationStatus.awaitingDecision ||
            state.status == SimulationStatus.collapsed ||
            (view != null && view.crisisLevel.index >= 2);

        final isRunning = state.status == SimulationStatus.running;
        final displaySpeed = isRunning ? state.speed : state.lastSpeed;
        final currentIdx = TimeControlCard.speeds.indexOf(displaySpeed);
        final sliderIndex = (currentIdx >= 0 ? currentIdx : 0).toDouble();

        return AppBottomSheet(
          title: 'Управление временем',
          subtitle: 'Выберите скорость симуляции или быструю перемотку',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. Ползунок скорости симуляции
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Скорость симуляции',
                    style: AppTextStyles.titleSmall,
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: 4,
                    ),
                    decoration: const BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: AppSpacing.borderRadiusSm,
                    ),
                    child: Text(
                      '×$displaySpeed',
                      style: AppTextStyles.labelLarge.copyWith(
                        color: AppColors.primaryDark,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Slider(
                key: const Key('time_speed_slider'),
                value: sliderIndex,
                min: 0,
                max: (TimeControlCard.speeds.length - 1).toDouble(),
                divisions: TimeControlCard.speeds.length - 1,
                label: '×$displaySpeed',
                onChanged: isCrisis
                    ? null
                    : (val) {
                        final idx = val.round().clamp(
                          0,
                          TimeControlCard.speeds.length - 1,
                        );
                        context.read<SimulationBloc>().add(
                          SpeedChanged(TimeControlCard.speeds[idx]),
                        );
                      },
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: TimeControlCard.speeds.map((s) {
                    final active = s == displaySpeed;
                    return Text(
                      '×$s',
                      style: AppTextStyles.labelSmall.copyWith(
                        color: active
                            ? AppColors.primaryDark
                            : AppColors.textMuted,
                        fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              // 2. Быстрая перемотка
              const Text('Быстрая перемотка', style: AppTextStyles.titleSmall),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: isCrisis
                          ? null
                          : () {
                              context.read<SimulationBloc>().add(
                                const RunToNextEventRequested(),
                              );
                              Navigator.of(context).pop();
                            },
                      style: OutlinedButton.styleFrom(
                        backgroundColor: state.targetMode == 'nextEvent'
                            ? AppColors.primaryLight
                            : AppColors.surface,
                        side: BorderSide(
                          color: state.targetMode == 'nextEvent'
                              ? AppColors.primary
                              : AppColors.cardBorder,
                        ),
                        shape: const RoundedRectangleBorder(
                          borderRadius: AppSpacing.borderRadiusSm,
                        ),
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSpacing.sm,
                          horizontal: AppSpacing.sm,
                        ),
                      ),
                      icon: const Icon(Icons.bolt_outlined, size: 18),
                      label: const Text('До события'),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: isCrisis
                          ? null
                          : () {
                              context.read<SimulationBloc>().add(
                                const RunToMonthEndRequested(),
                              );
                              Navigator.of(context).pop();
                            },
                      style: OutlinedButton.styleFrom(
                        backgroundColor: state.targetMode == 'monthEnd'
                            ? AppColors.primaryLight
                            : AppColors.surface,
                        side: BorderSide(
                          color: state.targetMode == 'monthEnd'
                              ? AppColors.primary
                              : AppColors.cardBorder,
                        ),
                        shape: const RoundedRectangleBorder(
                          borderRadius: AppSpacing.borderRadiusSm,
                        ),
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSpacing.sm,
                          horizontal: AppSpacing.sm,
                        ),
                      ),
                      icon: const Icon(Icons.fast_forward_rounded, size: 18),
                      label: const Text('До конца месяца'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
