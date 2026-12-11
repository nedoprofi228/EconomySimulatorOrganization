import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/format/date_format.dart';
import '../../../../core/format/money_format.dart';
import '../../../../engine/cases/case_definition.dart';
import '../../../../engine/reports/business_pulse.dart';
import '../../bloc/simulation_bloc.dart';

/// Правая колонка-инспектор (~32%) для десктопного «Пульта предприятия» (`desktop_01_dashboard.jpg`):
/// 1. Цели учебного кейса (или «Здоровье и репутация» в свободной лаборатории).
/// 2. Ближайшие платежи (7 дн.).
/// 3. Пульс предприятия с быстрыми переходами.
class DesktopInspectorColumn extends StatelessWidget {
  const DesktopInspectorColumn({required this.view, super.key});

  final SimView view;

  @override
  Widget build(BuildContext context) {
    final caseEval = view.caseEvaluation;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (caseEval != null)
          _CaseGoalsCard(caseEval: caseEval)
        else
          _HealthReputationCard(view: view),
        const SizedBox(height: AppSpacing.lg),
        _UpcomingPaymentsCard(view: view),
        const SizedBox(height: AppSpacing.lg),
        _BusinessPulseCard(signals: view.pulseSignals),
      ],
    );
  }
}

class _CaseGoalsCard extends StatelessWidget {
  const _CaseGoalsCard({required this.caseEval});

  final CaseEvaluationResult caseEval;

  @override
  Widget build(BuildContext context) {
    return Card(
      key: const Key('inspector_case_goals_card'),
      child: Padding(
        padding: AppSpacing.cardPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Цели учебного кейса',
                    style: AppTextStyles.titleLarge,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: const BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: AppSpacing.borderRadiusPill,
                  ),
                  child: Text(
                    '${caseEval.achievedCount}/${caseEval.totalCount}',
                    style: AppTextStyles.badge,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            for (final goal in caseEval.goals) ...[
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 1),
                      child: goal.isAchieved
                          ? const Icon(
                              Icons.check_circle,
                              size: 18,
                              color: AppColors.primary,
                            )
                          : SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                value: goal.progress.clamp(0.08, 1.0),
                                strokeWidth: 2.2,
                                backgroundColor: AppColors.surfaceMuted,
                                valueColor: const AlwaysStoppedAnimation<Color>(
                                  AppColors.primary,
                                ),
                              ),
                            ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            goal.definition.title,
                            style: AppTextStyles.bodyMedium.copyWith(
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          Text(
                            'Сейчас: ${goal.currentValueText}',
                            style: AppTextStyles.bodySmall.copyWith(
                              color: goal.isAchieved
                                  ? AppColors.primaryDark
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const Divider(),
            const SizedBox(height: AppSpacing.xs),
            Text(
              '${caseEval.caseDefinition.shortTitle} · Месяц '
              '${caseEval.elapsedMonths} из ${caseEval.totalMonths}',
              style: AppTextStyles.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _HealthReputationCard extends StatelessWidget {
  const _HealthReputationCard({required this.view});

  final SimView view;

  @override
  Widget build(BuildContext context) {
    SimulationBloc? simBloc;
    try {
      simBloc = context.read<SimulationBloc>();
    } catch (_) {
      simBloc = null;
    }
    final isBakery =
        (simBloc?.simulation?.enterprise.preset.industry ?? 'bakery') ==
        'bakery';

    return Card(
      key: const Key('inspector_health_reputation_card'),
      child: Padding(
        padding: AppSpacing.cardPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Здоровье и репутация', style: AppTextStyles.titleLarge),
            const SizedBox(height: AppSpacing.md),
            _HealthMetricRow(
              label: isBakery ? 'Репутация пекарни' : 'Репутация предприятия',
              percent: view.reputationPercent,
              barValue: (view.reputationPercent / 120.0).clamp(0.0, 1.0),
              color: view.reputationPercent >= 95
                  ? AppColors.primary
                  : AppColors.warning,
            ),
            const SizedBox(height: AppSpacing.sm),
            _HealthMetricRow(
              label: isBakery
                  ? 'Санитарное состояние'
                  : 'Порядок и культура цеха',
              percent: view.sanitationPercent,
              barValue: (view.sanitationPercent / 100.0).clamp(0.0, 1.0),
              color: view.sanitationPercent >= 80
                  ? AppColors.primary
                  : AppColors.danger,
            ),
            const SizedBox(height: AppSpacing.sm),
            _HealthMetricRow(
              label: isBakery ? 'Усталость пекарей' : 'Усталость персонала',
              percent: view.fatiguePercent,
              barValue: (view.fatiguePercent / 100.0).clamp(0.0, 1.0),
              color: view.fatiguePercent >= 70
                  ? AppColors.danger
                  : view.fatiguePercent >= 40
                  ? AppColors.warning
                  : AppColors.primary,
            ),
          ],
        ),
      ),
    );
  }
}

class _HealthMetricRow extends StatelessWidget {
  const _HealthMetricRow({
    required this.label,
    required this.percent,
    required this.barValue,
    required this.color,
  });

  final String label;
  final int percent;
  final double barValue;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(label, style: AppTextStyles.bodySmall)),
            Text('$percent%', style: AppTextStyles.tabularMedium),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: AppSpacing.borderRadiusPill,
          child: LinearProgressIndicator(
            value: barValue,
            minHeight: 5,
            backgroundColor: AppColors.surfaceMuted,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }
}

class _UpcomingPaymentsCard extends StatelessWidget {
  const _UpcomingPaymentsCard({required this.view});

  final SimView view;

  @override
  Widget build(BuildContext context) {
    final items = view.upcomingPaymentItems.take(5).toList();
    return Card(
      key: const Key('inspector_upcoming_payments_card'),
      child: Padding(
        padding: AppSpacing.cardPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Ближайшие платежи (7 дн.)',
                    style: AppTextStyles.titleLarge,
                  ),
                ),
                InkWell(
                  onTap: () => context.push(AppRoutePaths.paymentCalendar),
                  borderRadius: AppSpacing.borderRadiusSm,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    child: Text(
                      'Календарь →',
                      style: AppTextStyles.labelMedium.copyWith(
                        color: AppColors.primaryDark,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            if (items.isEmpty)
              const Text(
                'На ближайшие 7 дней обязательных списаний нет.',
                style: AppTextStyles.bodySmall,
              )
            else
              for (var i = 0; i < items.length; i++) ...[
                _PaymentRow(
                  item: items[i],
                  tightCash: items[i].amount > view.cash,
                  onTap: () => context.push(AppRoutePaths.paymentCalendar),
                ),
                if (i < items.length - 1)
                  const Divider(height: 14, color: AppColors.borderSubtle),
              ],
          ],
        ),
      ),
    );
  }
}

class _PaymentRow extends StatelessWidget {
  const _PaymentRow({
    required this.item,
    required this.tightCash,
    required this.onTap,
  });

  final UpcomingPaymentItem item;
  final bool tightCash;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dateText = item.isOverdue
        ? 'Проср.'
        : formatSimDateShort(item.dueDate);
    final amountColor = item.isOverdue
        ? AppColors.danger
        : tightCash
        ? AppColors.warningDark
        : AppColors.textPrimary;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppSpacing.borderRadiusSm,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(
            children: [
              SizedBox(
                width: 52,
                child: Text(
                  dateText,
                  style: AppTextStyles.tabularMedium.copyWith(
                    fontSize: 12.5,
                    color: item.isOverdue
                        ? AppColors.danger
                        : AppColors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  item.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodyMedium.copyWith(fontSize: 13),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                formatMoney(item.amount, showKopecks: false),
                style: AppTextStyles.tabularMedium.copyWith(
                  fontSize: 13,
                  color: amountColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BusinessPulseCard extends StatelessWidget {
  const _BusinessPulseCard({required this.signals});

  final List<PulseSignal> signals;

  @override
  Widget build(BuildContext context) {
    return Card(
      key: const Key('inspector_business_pulse_card'),
      child: Padding(
        padding: AppSpacing.cardPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Пульс предприятия', style: AppTextStyles.titleLarge),
            const SizedBox(height: AppSpacing.md),
            if (signals.isEmpty)
              const Text(
                'Все подразделения работают в штатном режиме.',
                style: AppTextStyles.bodySmall,
              )
            else
              for (var i = 0; i < signals.length; i++) ...[
                _PulseSignalRow(signal: signals[i]),
                if (i < signals.length - 1)
                  const SizedBox(height: AppSpacing.md),
              ],
          ],
        ),
      ),
    );
  }
}

class _PulseSignalRow extends StatelessWidget {
  const _PulseSignalRow({required this.signal});

  final PulseSignal signal;

  @override
  Widget build(BuildContext context) {
    final dotColor = switch (signal.severity) {
      PulseSeverity.danger => AppColors.danger,
      PulseSeverity.warning => AppColors.warning,
      PulseSeverity.info => AppColors.info,
    };

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            '${signal.role}: ${signal.message}',
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.textPrimary,
              height: 1.35,
            ),
          ),
        ),
        if (signal.actionLabel != null && signal.actionRoute != null) ...[
          const SizedBox(width: AppSpacing.xs),
          MouseRegion(
            cursor: SystemMouseCursors.click,
            child: InkWell(
              onTap: () => context.go(signal.actionRoute!),
              borderRadius: AppSpacing.borderRadiusSm,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primarySurface,
                  borderRadius: AppSpacing.borderRadiusSm,
                  border: Border.all(color: AppColors.cardBorder, width: 1),
                ),
                child: Text(
                  signal.actionLabel!,
                  style: AppTextStyles.labelSmall.copyWith(
                    color: AppColors.primaryDark,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
