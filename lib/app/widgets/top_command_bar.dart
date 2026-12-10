import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../core/format/date_format.dart';
import '../../core/format/money_format.dart';
import '../../engine/model/obligation.dart';
import '../../engine/money.dart';
import '../../engine/presets/enterprises_catalog.dart';
import '../../engine/reports/business_pulse.dart';
import '../../features/simulation/bloc/simulation_bloc.dart';
import '../router.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import '../ui_scale.dart';

/// Допустимые скорости в верхней командной панели ПК-версии.
const List<int> kDesktopCommandSpeeds = [1, 4, 8, 32, 64];

/// Выполняет быстрое сохранение (Ctrl+S или кнопка «Сохранить» в TopCommandBar).
void performDesktopQuickSave(BuildContext context) {
  final bloc = context.read<SimulationBloc>();
  final state = bloc.state;
  if (state.view == null) return;
  final slot = state.activeSlot ?? 'autosave';
  bloc.add(ManualSaveRequested(slot: slot));
  final messenger = ScaffoldMessenger.maybeOf(context);
  messenger
    ?..hideCurrentSnackBar()
    ..showSnackBar(
      const SnackBar(
        content: Text('Сохранено'),
        duration: Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
}

/// Постоянная верхняя командная панель ПК-интерфейса (высота 60px).
class TopCommandBar extends StatelessWidget {
  const TopCommandBar({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SimulationBloc, SimulationState>(
      builder: (context, state) {
        final view = state.view;
        return Material(
          key: const Key('top_command_bar'),
          color: AppColors.surface,
          child: Container(
            constraints: const BoxConstraints(minHeight: 60),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: 4,
            ),
            decoration: const BoxDecoration(
              border: Border(
                bottom: BorderSide(color: AppColors.cardBorder, width: 1),
              ),
            ),
            child: view == null
                ? _buildIdleBar(context)
                : _buildActiveBar(context, state, view),
          ),
        );
      },
    );
  }

  Widget _buildIdleBar(BuildContext context) {
    return Row(
      children: [
        Text(
          'Пекарня «Успех»',
          style: AppTextStyles.titleLarge.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(width: AppSpacing.md),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: const BoxDecoration(
            color: AppColors.surfaceSubtle,
            borderRadius: AppSpacing.borderRadiusPill,
          ),
          child: const Text(
            'Симуляция не запущена',
            style: AppTextStyles.labelMedium,
          ),
        ),
        const Spacer(),
        IconButton(
          key: const Key('top_bar_help_btn'),
          tooltip: 'Горячие клавиши и масштаб',
          onPressed: () => showDesktopShortcutsAndScaleDialog(context),
          icon: const Icon(Icons.help_outline_rounded, size: 20),
        ),
        const SizedBox(width: AppSpacing.xs),
        OutlinedButton.icon(
          onPressed: () => context.go(AppRoutePaths.saves),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(0, 36),
            padding: const EdgeInsets.symmetric(horizontal: 12),
          ),
          icon: const Icon(Icons.folder_open_outlined, size: 16),
          label: const Text('Сохранения'),
        ),
        const SizedBox(width: AppSpacing.sm),
        FilledButton.icon(
          key: const Key('top_bar_open_cases_btn'),
          onPressed: () => context.go(AppRoutePaths.cases),
          style: FilledButton.styleFrom(
            minimumSize: const Size(0, 36),
            padding: const EdgeInsets.symmetric(horizontal: 14),
          ),
          icon: const Icon(Icons.play_arrow_rounded, size: 18),
          label: const Text('Выбрать кейс'),
        ),
      ],
    );
  }

  Widget _buildActiveBar(
    BuildContext context,
    SimulationState state,
    SimView view,
  ) {
    final isBlocked =
        state.status == SimulationStatus.awaitingDecision ||
        state.status == SimulationStatus.collapsed ||
        view.activeEvent != null;
    final isPaused =
        state.status == SimulationStatus.paused ||
        state.status == SimulationStatus.idle ||
        isBlocked;
    final activeSpeed = isPaused ? state.lastSpeed : state.speed;
    final bloc = context.read<SimulationBloc>();

    return LayoutBuilder(
      builder: (context, constraints) {
        final compactControls = constraints.maxWidth < 1220;
        final ultraCompact = constraints.maxWidth < 1020;

        return Row(
          children: [
            // Левый блок: предприятие, статус, кейс и погода
            Expanded(
              flex: 2,
              child: _LeftStatusCluster(
                view: view,
                compact: compactControls,
                ultraCompact: ultraCompact,
                isBlocked: isBlocked,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),

            // Центр: дата, Пауза/Пуск, скорости, быстрые шаги
            Flexible(
              flex: 5,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: _TimeControlsCluster(
                  view: view,
                  isPaused: isPaused,
                  isBlocked: isBlocked,
                  activeSpeed: activeSpeed,
                  compact: compactControls,
                  ultraCompact: ultraCompact,
                  onPauseToggle: () => bloc.add(const PauseToggled()),
                  onSpeedSelected: (s) => bloc.add(SpeedChanged(s)),
                  onStepDay: () => bloc.add(const StepOneDayRequested()),
                  onRunToEvent: () => bloc.add(const RunToNextEventRequested()),
                  onRunToMonthEnd: () =>
                      bloc.add(const RunToMonthEndRequested()),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),

            // Правый блок: двойной кошелёк, уведомления, сохранить
            _RightActionsCluster(
              view: view,
              compact: compactControls,
              onSave: () => performDesktopQuickSave(context),
              onNotifications: () => context.push(AppRoutePaths.notifications),
            ),
          ],
        );
      },
    );
  }
}

class _LeftStatusCluster extends StatelessWidget {
  const _LeftStatusCluster({
    required this.view,
    required this.compact,
    required this.ultraCompact,
    required this.isBlocked,
  });

  final SimView view;
  final bool compact;
  final bool ultraCompact;
  final bool isBlocked;

  @override
  Widget build(BuildContext context) {
    final statusBadge = _resolveStatusBadge(view);
    final caseEval = view.caseEvaluation;
    final weatherInfo = _resolveWeatherInfo(view.weatherLabel);

    final activePresetId = context
        .read<SimulationBloc>()
        .simulation
        ?.enterprise
        .preset
        .presetId;
    final enterpriseShortTitle = EnterprisesCatalog.entryById(
      activePresetId,
    ).shortTitle;

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Flexible(
              child: Text(
                enterpriseShortTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.titleMedium.copyWith(
                  fontSize: ultraCompact ? 13 : 14.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            _StatusPill(
              label: statusBadge.label,
              bgColor: statusBadge.bg,
              fgColor: statusBadge.fg,
            ),
          ],
        ),
        const SizedBox(height: 2),
        Row(
          children: [
            if (caseEval != null) ...[
              Flexible(
                child: Tooltip(
                  message: caseEval.caseDefinition.title,
                  child: InkWell(
                    onTap: () => context.go(AppRoutePaths.simulator),
                    borderRadius: AppSpacing.borderRadiusSm,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 2,
                        vertical: 1,
                      ),
                      child: Text(
                        '${caseEval.caseDefinition.shortTitle} · '
                        'Мес. ${caseEval.elapsedMonths}/${caseEval.caseDefinition.durationMonths}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.primaryDark,
                          fontWeight: FontWeight.w600,
                          fontSize: 11.5,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
            ],
            Tooltip(
              message: 'Погода сегодня: ${view.weatherLabel}',
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(weatherInfo.icon, size: 13, color: weatherInfo.color),
                  if (!compact) ...[
                    const SizedBox(width: 3),
                    Text(
                      weatherInfo.shortLabel,
                      style: AppTextStyles.bodySmall.copyWith(fontSize: 11.5),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  ({String label, Color bg, Color fg}) _resolveStatusBadge(SimView view) {
    if (view.crisisLevel == CrisisLevel.critical ||
        view.crisisLevel == CrisisLevel.bankruptcy) {
      return (
        label: 'Кризис',
        bg: AppColors.dangerLight,
        fg: AppColors.dangerDark,
      );
    }
    final hasWarningPulse = view.pulseSignals.any(
      (s) =>
          s.severity == PulseSeverity.danger ||
          s.severity == PulseSeverity.warning,
    );
    if (view.crisisLevel == CrisisLevel.warning ||
        view.freeCash < Money.zero ||
        view.warnings.isNotEmpty ||
        hasWarningPulse) {
      return (
        label: 'Внимание',
        bg: AppColors.warningLight,
        fg: AppColors.warningDark,
      );
    }
    return (
      label: 'Стабильно',
      bg: AppColors.primaryLight,
      fg: AppColors.primaryDark,
    );
  }

  ({IconData icon, Color color, String shortLabel}) _resolveWeatherInfo(
    String label,
  ) {
    if (label.startsWith('Солнечно')) {
      return (
        icon: Icons.wb_sunny_outlined,
        color: AppColors.warning,
        shortLabel: 'Ясно',
      );
    }
    if (label.startsWith('Непогода')) {
      return (
        icon: Icons.cloudy_snowing,
        color: AppColors.infoDark,
        shortLabel: 'Непогода',
      );
    }
    return (
      icon: Icons.cloud_outlined,
      color: AppColors.textSecondary,
      shortLabel: 'Обычная',
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.label,
    required this.bgColor,
    required this.fgColor,
  });

  final String label;
  final Color bgColor;
  final Color fgColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: AppSpacing.borderRadiusPill,
      ),
      child: Text(
        label,
        style: AppTextStyles.labelSmall.copyWith(
          color: fgColor,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _TimeControlsCluster extends StatelessWidget {
  const _TimeControlsCluster({
    required this.view,
    required this.isPaused,
    required this.isBlocked,
    required this.activeSpeed,
    required this.compact,
    required this.ultraCompact,
    required this.onPauseToggle,
    required this.onSpeedSelected,
    required this.onStepDay,
    required this.onRunToEvent,
    required this.onRunToMonthEnd,
  });

  final SimView view;
  final bool isPaused;
  final bool isBlocked;
  final int activeSpeed;
  final bool compact;
  final bool ultraCompact;
  final VoidCallback onPauseToggle;
  final ValueChanged<int> onSpeedSelected;
  final VoidCallback onStepDay;
  final VoidCallback onRunToEvent;
  final VoidCallback onRunToMonthEnd;

  @override
  Widget build(BuildContext context) {
    final blockedTooltip = view.activeEvent != null
        ? 'Сначала примите решение по активному событию'
        : 'Управление временем заблокировано в кризисе';
    final dateText = compact
        ? '${formatSimDateShort(view.date)} · ${formatSimWeekdayShort(view.date)}'
        : formatSimDateWithWeekday(view.date);

    final controls = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          dateText,
          style: AppTextStyles.tabularSmall.copyWith(
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
        SizedBox(width: ultraCompact ? AppSpacing.sm : AppSpacing.md),
        _CommandButton(
          key: const Key('top_bar_pause_toggle'),
          tooltip: isBlocked
              ? blockedTooltip
              : (isPaused ? 'Продолжить (Space)' : 'Пауза (Space)'),
          enabled: !isBlocked,
          onTap: onPauseToggle,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isPaused ? Icons.play_arrow_rounded : Icons.pause_rounded,
                size: 16,
                color: isBlocked ? AppColors.textMuted : AppColors.textPrimary,
              ),
              if (!ultraCompact) ...[
                const SizedBox(width: 4),
                Text(
                  isPaused ? 'Пуск' : 'Пауза',
                  style: AppTextStyles.labelMedium.copyWith(
                    color: isBlocked
                        ? AppColors.textMuted
                        : AppColors.textPrimary,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        _SpeedSegmentedGroup(
          speeds: kDesktopCommandSpeeds,
          activeSpeed: activeSpeed,
          isPaused: isPaused,
          enabled: !isBlocked,
          compact: ultraCompact,
          onSelect: onSpeedSelected,
        ),
        const SizedBox(width: AppSpacing.xs),
        _StepGroup(
          compact: compact,
          enabled: !isBlocked,
          onStepDay: onStepDay,
          onRunToEvent: onRunToEvent,
          onRunToMonthEnd: onRunToMonthEnd,
        ),
      ],
    );

    if (isBlocked) {
      return Tooltip(message: blockedTooltip, child: controls);
    }
    return controls;
  }
}

class _CommandButton extends StatelessWidget {
  const _CommandButton({
    required this.child,
    required this.onTap,
    required this.enabled,
    this.tooltip,
    super.key,
  });

  final Widget child;
  final VoidCallback onTap;
  final bool enabled;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final btn = MouseRegion(
      cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: AppSpacing.borderRadiusSm,
        child: Container(
          height: 32,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: enabled ? AppColors.surface : AppColors.surfaceSubtle,
            borderRadius: AppSpacing.borderRadiusSm,
            border: Border.all(color: AppColors.cardBorder, width: 1),
          ),
          alignment: Alignment.center,
          child: child,
        ),
      ),
    );
    if (tooltip != null) {
      return Tooltip(message: tooltip!, child: btn);
    }
    return btn;
  }
}

class _SpeedSegmentedGroup extends StatelessWidget {
  const _SpeedSegmentedGroup({
    required this.speeds,
    required this.activeSpeed,
    required this.isPaused,
    required this.enabled,
    required this.compact,
    required this.onSelect,
  });

  final List<int> speeds;
  final int activeSpeed;
  final bool isPaused;
  final bool enabled;
  final bool compact;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 32,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppSpacing.borderRadiusSm,
        border: Border.all(color: AppColors.cardBorder, width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < speeds.length; i++) ...[
            if (i > 0)
              const VerticalDivider(width: 1, color: AppColors.cardBorder),
            _SpeedSegmentCell(
              speed: speeds[i],
              hotkeyIndex: i + 1,
              selected: speeds[i] == activeSpeed,
              isPaused: isPaused,
              enabled: enabled,
              compact: compact,
              onTap: () => onSelect(speeds[i]),
            ),
          ],
        ],
      ),
    );
  }
}

class _SpeedSegmentCell extends StatelessWidget {
  const _SpeedSegmentCell({
    required this.speed,
    required this.hotkeyIndex,
    required this.selected,
    required this.isPaused,
    required this.enabled,
    required this.compact,
    required this.onTap,
  });

  final int speed;
  final int hotkeyIndex;
  final bool selected;
  final bool isPaused;
  final bool enabled;
  final bool compact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bgColor = selected
        ? (isPaused ? AppColors.primaryLight : AppColors.primary)
        : Colors.transparent;
    final fgColor = !enabled
        ? AppColors.textMuted
        : selected
        ? (isPaused ? AppColors.primaryDark : AppColors.textOnPrimary)
        : AppColors.textPrimary;

    return Tooltip(
      message: 'Скорость ×$speed (клавиша $hotkeyIndex)',
      child: MouseRegion(
        cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
        child: InkWell(
          key: Key('top_bar_speed_$speed'),
          onTap: enabled ? onTap : null,
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: compact ? 6 : 8),
            color: bgColor,
            alignment: Alignment.center,
            child: Text(
              '×$speed',
              style: AppTextStyles.tabularSmall.copyWith(
                color: fgColor,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StepGroup extends StatelessWidget {
  const _StepGroup({
    required this.compact,
    required this.enabled,
    required this.onStepDay,
    required this.onRunToEvent,
    required this.onRunToMonthEnd,
  });

  final bool compact;
  final bool enabled;
  final VoidCallback onStepDay;
  final VoidCallback onRunToEvent;
  final VoidCallback onRunToMonthEnd;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 32,
      decoration: BoxDecoration(
        color: enabled ? AppColors.surface : AppColors.surfaceSubtle,
        borderRadius: AppSpacing.borderRadiusSm,
        border: Border.all(color: AppColors.cardBorder, width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _StepCell(
            key: const Key('top_bar_step_day'),
            label: '+1 д.',
            tooltip: 'Шаг ровно 1 день (клавиша .)',
            enabled: enabled,
            onTap: onStepDay,
          ),
          const VerticalDivider(width: 1, color: AppColors.cardBorder),
          _StepCell(
            key: const Key('top_bar_run_event'),
            label: compact ? 'Соб.' : 'До события',
            tooltip: 'Промотать до следующего события (E)',
            enabled: enabled,
            onTap: onRunToEvent,
          ),
          const VerticalDivider(width: 1, color: AppColors.cardBorder),
          _StepCell(
            key: const Key('top_bar_run_month'),
            label: compact ? 'Мес.' : 'Конец мес.',
            tooltip: 'Промотать до конца месяца (M)',
            enabled: enabled,
            onTap: onRunToMonthEnd,
          ),
        ],
      ),
    );
  }
}

class _StepCell extends StatelessWidget {
  const _StepCell({
    required this.label,
    required this.tooltip,
    required this.enabled,
    required this.onTap,
    super.key,
  });

  final String label;
  final String tooltip;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: MouseRegion(
        cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
        child: InkWell(
          onTap: enabled ? onTap : null,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 9),
            alignment: Alignment.center,
            child: Text(
              label,
              style: AppTextStyles.labelMedium.copyWith(
                color: enabled ? AppColors.textPrimary : AppColors.textMuted,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RightActionsCluster extends StatelessWidget {
  const _RightActionsCluster({
    required this.view,
    required this.compact,
    required this.onSave,
    required this.onNotifications,
  });

  final SimView view;
  final bool compact;
  final VoidCallback onSave;
  final VoidCallback onNotifications;

  @override
  Widget build(BuildContext context) {
    final isFreeNegative = view.freeCash < Money.zero;
    final hasNotificationAlert =
        view.warnings.isNotEmpty ||
        view.pulseSignals.any(
          (s) =>
              s.severity == PulseSeverity.danger ||
              s.severity == PulseSeverity.warning,
        );

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Двойной индикатор кошелька
        Tooltip(
          message: 'Нажмите для просмотра разбивки обязательств',
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            child: InkWell(
              key: const Key('top_bar_wallet_pill'),
              onTap: () => showCashReserveBreakdownDialog(context, view),
              borderRadius: AppSpacing.borderRadiusSm,
              child: Container(
                constraints: const BoxConstraints(minHeight: 40),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surfaceSubtle,
                  borderRadius: AppSpacing.borderRadiusSm,
                  border: Border.all(
                    color: isFreeNegative
                        ? AppColors.danger
                        : AppColors.cardBorder,
                    width: 1,
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      formatMoney(view.cash, showKopecks: false),
                      style: AppTextStyles.tabularMedium.copyWith(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      'Свободно: ${formatMoney(view.freeCash, showKopecks: false)}',
                      style: AppTextStyles.tabularSmall.copyWith(
                        fontSize: 11,
                        color: isFreeNegative
                            ? AppColors.danger
                            : AppColors.textSecondary,
                        fontWeight: isFreeNegative
                            ? FontWeight.w600
                            : FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        IconButton(
          key: const Key('top_bar_notifications_btn'),
          tooltip: 'Уведомления и события',
          onPressed: onNotifications,
          icon: Badge(
            isLabelVisible: hasNotificationAlert,
            backgroundColor: AppColors.danger,
            smallSize: 8,
            child: const Icon(Icons.notifications_none_outlined, size: 20),
          ),
        ),
        IconButton(
          key: const Key('top_bar_help_btn'),
          tooltip: 'Горячие клавиши и масштаб',
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
          onPressed: () => showDesktopShortcutsAndScaleDialog(context),
          icon: const Icon(Icons.help_outline_rounded, size: 19),
        ),
        const SizedBox(width: 2),
        if (compact)
          Tooltip(
            message: 'Быстрое сохранение (Ctrl+S)',
            child: IconButton(
              key: const Key('top_bar_save_btn'),
              onPressed: onSave,
              icon: const Icon(Icons.save_outlined, size: 20),
            ),
          )
        else
          Tooltip(
            message: 'Быстрое сохранение (Ctrl+S)',
            child: OutlinedButton.icon(
              key: const Key('top_bar_save_btn'),
              onPressed: onSave,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 34),
                padding: const EdgeInsets.symmetric(horizontal: 10),
                side: const BorderSide(color: AppColors.cardBorder, width: 1),
                shape: const RoundedRectangleBorder(
                  borderRadius: AppSpacing.borderRadiusSm,
                ),
                foregroundColor: AppColors.textPrimary,
                textStyle: AppTextStyles.labelMedium,
              ),
              icon: const Icon(Icons.save_outlined, size: 16),
              label: const Text('Сохранить'),
            ),
          ),
      ],
    );
  }
}

/// Открывает диалог подробной разбивки остатка денег и обязательных резервов.
Future<void> showCashReserveBreakdownDialog(
  BuildContext context,
  SimView view,
) {
  final reserve = view.cashReserve;
  return showDialog<void>(
    context: context,
    builder: (dialogContext) => Dialog(
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: AppSpacing.borderRadiusLg,
        side: BorderSide(color: AppColors.cardBorder, width: 1),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.account_balance_wallet_outlined,
                    size: 20,
                    color: AppColors.primaryDark,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  const Expanded(
                    child: Text(
                      'Разбивка денег и резерва',
                      style: AppTextStyles.titleLarge,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(dialogContext).pop(),
                    icon: const Icon(Icons.close, size: 18),
                  ),
                ],
              ),
              const Divider(),
              const SizedBox(height: AppSpacing.sm),
              _ReserveRow(
                label: 'Деньги на счёте и в кассе',
                value: formatMoney(reserve?.totalCash ?? view.cash),
                bold: true,
              ),
              if (reserve != null) ...[
                const SizedBox(height: AppSpacing.xs),
                _ReserveRow(
                  label: '− ФОТ, ФСЗН и подоходный налог',
                  value: formatMoney(reserve.accruedPayrollAndContributions),
                  muted: true,
                ),
                _ReserveRow(
                  label: '− НДС и налог на прибыль к уплате',
                  value: formatMoney(reserve.vatAndTaxesReserve),
                  muted: true,
                ),
                _ReserveRow(
                  label: '− Долг поставщикам (сч. 60)',
                  value: formatMoney(reserve.suppliersPayable),
                  muted: true,
                ),
                _ReserveRow(
                  label: '− Ближайший аннуитет по кредиту',
                  value: formatMoney(reserve.nextLoanAnnuity),
                  muted: true,
                ),
                const SizedBox(height: AppSpacing.sm),
                const Divider(),
                const SizedBox(height: AppSpacing.sm),
                _ReserveRow(
                  label: 'Итого зарезервировано',
                  value: formatMoney(reserve.reservedTotal),
                ),
              ],
              const SizedBox(height: AppSpacing.xs),
              _ReserveRow(
                label: 'Свободные деньги сейчас',
                value: formatMoney(reserve?.freeCash ?? view.freeCash),
                bold: true,
                valueColor: (reserve?.freeCash ?? view.freeCash) < Money.zero
                    ? AppColors.danger
                    : AppColors.primaryDark,
              ),
              const SizedBox(height: AppSpacing.md),
              const Text(
                'Свободные деньги показывают остаток после вычета начисленных '
                'обязательств месяца и помогают избежать кассового разрыва.',
                style: AppTextStyles.bodySmall,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _ReserveRow extends StatelessWidget {
  const _ReserveRow({
    required this.label,
    required this.value,
    this.bold = false,
    this.muted = false,
    this.valueColor,
  });

  final String label;
  final String value;
  final bool bold;
  final bool muted;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: AppTextStyles.bodyMedium.copyWith(
                fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
                color: muted ? AppColors.textSecondary : AppColors.textPrimary,
              ),
            ),
          ),
          Text(
            value,
            style: AppTextStyles.tabularMedium.copyWith(
              fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
              color: valueColor ?? AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

/// Открывает диалог со шпаргалкой горячих клавиш и управлением масштабом интерфейса.
Future<void> showDesktopShortcutsAndScaleDialog(BuildContext context) {
  final scaleController = UiScaleScope.maybeOf(context);
  return showDialog<void>(
    context: context,
    builder: (dialogContext) {
      final ctrl = UiScaleScope.maybeOf(dialogContext) ?? scaleController;
      return Dialog(
        backgroundColor: AppColors.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: AppSpacing.borderRadiusLg,
          side: BorderSide(color: AppColors.cardBorder, width: 1),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.keyboard_outlined,
                      size: 20,
                      color: AppColors.primaryDark,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    const Expanded(
                      child: Text(
                        'Горячие клавиши и масштаб',
                        style: AppTextStyles.titleLarge,
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(dialogContext).pop(),
                      icon: const Icon(Icons.close, size: 18),
                    ),
                  ],
                ),
                const Divider(),
                const SizedBox(height: AppSpacing.xs),
                const _ShortcutRow(keys: 'Space', label: 'Пауза / продолжить'),
                const _ShortcutRow(
                  keys: '1 – 5',
                  label: 'Скорость ×1, ×4, ×8, ×32, ×64',
                ),
                const _ShortcutRow(
                  keys: '.  или  N',
                  label: 'Шаг ровно +1 день',
                ),
                const _ShortcutRow(
                  keys: 'E',
                  label: 'Промотать до следующего события',
                ),
                const _ShortcutRow(
                  keys: 'M',
                  label: 'Промотать до конца месяца',
                ),
                const _ShortcutRow(
                  keys: 'Ctrl + S',
                  label: 'Быстрое сохранение',
                ),
                const _ShortcutRow(
                  keys: 'Ctrl + / − / 0',
                  label: 'Крупнее / мельче / авто-масштаб',
                ),
                if (ctrl != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  const Divider(),
                  const SizedBox(height: AppSpacing.sm),
                  ListenableBuilder(
                    listenable: ctrl,
                    builder: (context, _) {
                      final effPct = (ctrl.currentEffectiveScale * 100).round();
                      return Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Масштаб интерфейса',
                                  style: AppTextStyles.titleSmall,
                                ),
                                Text(
                                  ctrl.isAuto
                                      ? 'Авто ($effPct%)'
                                      : '$effPct% (ручной)',
                                  style: AppTextStyles.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          OutlinedButton(
                            onPressed: ctrl.zoomOut,
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(38, 34),
                              padding: EdgeInsets.zero,
                            ),
                            child: const Text('−'),
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          OutlinedButton(
                            onPressed: ctrl.isAuto ? null : ctrl.resetToAuto,
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 34),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                              ),
                            ),
                            child: const Text('Авто'),
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          OutlinedButton(
                            onPressed: ctrl.zoomIn,
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(38, 34),
                              padding: EdgeInsets.zero,
                            ),
                            child: const Text('+'),
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    },
  );
}

class _ShortcutRow extends StatelessWidget {
  const _ShortcutRow({required this.keys, required this.label});

  final String keys;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: AppColors.surfaceSubtle,
              borderRadius: AppSpacing.borderRadiusSm,
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Text(
              keys,
              style: AppTextStyles.tabularSmall.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(child: Text(label, style: AppTextStyles.bodySmall)),
        ],
      ),
    );
  }
}
