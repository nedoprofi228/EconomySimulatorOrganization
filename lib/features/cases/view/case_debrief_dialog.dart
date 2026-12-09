import 'dart:io';
import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart' hide Simulation;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/export/report_exporter.dart';
import '../../../core/format/date_format.dart';
import '../../../core/format/money_format.dart';
import '../../../engine/cases/case_definition.dart';
import '../../../engine/money.dart';
import '../../../engine/simulation.dart';
import '../../simulation/bloc/simulation_bloc.dart';

/// Модальное окно «Итоги учебного кейса» (`DESKTOP_UX_AND_REALISM_SPEC.md §2.9`, D12).
///
/// Открывается при завершении срока кейса или досрочном банкротстве, показывает
/// вердикт, чеклист KPI, помесячную динамику прибыли, ключевые решения и экспорт
/// `.md` справки для преподавателя.
class CaseDebriefDialog extends StatelessWidget {
  final CaseEvaluationResult evaluation;
  final SimView simView;
  final Simulation? simulation;
  final Directory? exportDirectoryOverride;

  const CaseDebriefDialog({
    super.key,
    required this.evaluation,
    required this.simView,
    this.simulation,
    this.exportDirectoryOverride,
  });

  /// Генерирует Markdown-справку для преподавателя по результатам кейса.
  static String buildTeacherReportMarkdown({
    required CaseEvaluationResult evaluation,
    required SimView simView,
    Simulation? simulation,
  }) {
    final buf = StringBuffer();
    final verdictLabel = switch (evaluation.verdict) {
      CaseVerdict.passed => 'Кейс выполнен',
      CaseVerdict.partial => 'Выполнено частично',
      CaseVerdict.failed => 'Кейс провален',
      CaseVerdict.inProgress => 'В процессе',
    };

    final cumulativeProfit = _computeCumulativeProfit(simView, simulation);

    buf.writeln('# Итоговая справка по учебному кейсу');
    buf.writeln();
    buf.writeln('- **Кейс:** ${evaluation.caseDefinition.title}');
    buf.writeln('- **Вердикт:** $verdictLabel');
    buf.writeln(
      '- **Пройдено месяцев:** ${evaluation.elapsedMonths} из ${evaluation.totalMonths}',
    );
    buf.writeln('- **Текущая дата симуляции:** ${formatSimDate(simView.date)}');
    buf.writeln(
      '- **Деньги на счёте и в кассе:** ${formatMoney(simView.cash)}',
    );
    buf.writeln(
      '- **Накопительная чистая прибыль:** ${formatMoney(cumulativeProfit)}',
    );
    buf.writeln();
    buf.writeln('## Выполнение целевых KPI');
    buf.writeln();
    buf.writeln('| Цель | Порог | Факт | Статус |');
    buf.writeln('|---|---|---|---|');
    for (final g in evaluation.goals) {
      final status = g.isAchieved ? 'Выполнено' : 'Не выполнено';
      buf.writeln(
        '| ${g.definition.title} | ${g.definition.targetText} | ${g.currentValueText} | $status |',
      );
    }

    if (simulation != null) {
      buf.writeln();
      buf.writeln('## Ключевые решения и события');
      buf.writeln();
      final recentDecisions = simulation.decisions.reversed.take(5).toList();
      if (recentDecisions.isEmpty) {
        buf.writeln('- Управленческие изменения не применялись.');
      } else {
        for (final d in recentDecisions) {
          buf.writeln('- ${formatSimDate(d.date)}: ${d.toString()}');
        }
      }
      final events = simulation.eventsSystem.history.reversed.take(5).toList();
      if (events.isNotEmpty) {
        buf.writeln();
        buf.writeln('### Прошедшие события');
        for (final e in events) {
          buf.writeln('- ${e.title} (выбор: ${e.choiceId})');
        }
      }
    }

    return buf.toString();
  }

  static Money _computeCumulativeProfit(
    SimView simView,
    Simulation? simulation,
  ) {
    if (simulation == null) {
      final kopecks =
          (simView.monthlyProfits.fold<double>(
                    0.0,
                    (sum, p) => sum + p.profitThousands,
                  ) *
                  100000)
              .round();
      return Money(kopecks);
    }
    final reports = simulation.enterprise.monthlyReports;
    var total = Money.zero;
    for (final r in reports) {
      total = total + r.incomeStatement.netProfit;
    }
    final cur = simulation.currentDate;
    final alreadyClosed =
        reports.isNotEmpty &&
        reports.last.month.year == cur.year &&
        reports.last.month.month == cur.month;
    if (!alreadyClosed) {
      total = total + simView.netProfitMonth;
    }
    return total;
  }

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    final def = evaluation.caseDefinition;

    final (
      verdictColor,
      verdictBg,
      verdictIcon,
      verdictTitle,
    ) = switch (evaluation.verdict) {
      CaseVerdict.passed => (
        AppColors.primaryDark,
        AppColors.primaryLight,
        Icons.verified_rounded,
        'Кейс выполнен',
      ),
      CaseVerdict.partial => (
        AppColors.warningDark,
        AppColors.warningLight,
        Icons.warning_amber_rounded,
        'Выполнено частично',
      ),
      CaseVerdict.failed => (
        AppColors.dangerDark,
        AppColors.dangerLight,
        Icons.cancel_rounded,
        'Кейс провален',
      ),
      CaseVerdict.inProgress => (
        AppColors.infoDark,
        AppColors.infoLight,
        Icons.hourglass_bottom_rounded,
        'В процессе выполнения',
      ),
    };

    final achievedCount = evaluation.goals.where((g) => g.isAchieved).length;
    final hasSnapshots = (simulation?.monthlySnapshots.isNotEmpty ?? false);

    return Dialog(
      key: const Key('case_debrief_dialog'),
      shape: const RoundedRectangleBorder(
        borderRadius: AppSpacing.borderRadiusLg,
      ),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 820,
          maxHeight: math.min(screen.height * 0.90, 780.0),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Шапка с вердиктом
            Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                color: verdictBg,
                border: const Border(
                  bottom: BorderSide(color: AppColors.cardBorder),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    decoration: const BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: AppSpacing.borderRadiusMd,
                    ),
                    child: Icon(verdictIcon, color: verdictColor, size: 28),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          verdictTitle,
                          style: AppTextStyles.headlineMedium.copyWith(
                            color: verdictColor,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${def.title} · ${evaluation.elapsedMonths} из ${evaluation.totalMonths} мес. · Достигнуто целей: $achievedCount/${evaluation.goals.length}',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Закрыть',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),

            // Содержание дебрифинга
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Сводка денег и прибыли
                    Row(
                      children: [
                        Expanded(
                          child: _SummaryPill(
                            label: 'Итоговые деньги',
                            value: formatMoney(
                              simView.cash,
                              showKopecks: false,
                            ),
                            positive: simView.cash >= Money.zero,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: _SummaryPill(
                            label: 'Свободный остаток',
                            value: formatMoney(
                              simView.freeCash,
                              showKopecks: false,
                            ),
                            positive: simView.freeCash >= Money.zero,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Builder(
                            builder: (_) {
                              final cumProfit = _computeCumulativeProfit(
                                simView,
                                simulation,
                              );
                              return _SummaryPill(
                                label: 'Чистая прибыль (период)',
                                value: formatMoney(
                                  cumProfit,
                                  showKopecks: false,
                                ),
                                positive: cumProfit >= Money.zero,
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),

                    // Чеклист KPI + Мини-график по месяцам
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 55, child: _buildGoalsChecklist()),
                        const SizedBox(width: AppSpacing.lg),
                        Expanded(flex: 45, child: _buildProfitChartCard()),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),

                    // Ключевые решения
                    _buildKeyDecisionsSection(),
                  ],
                ),
              ),
            ),

            // Нижняя панель кнопок
            const Divider(height: 1),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
              color: AppColors.surfaceSubtle,
              child: Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  OutlinedButton.icon(
                    key: const Key('debrief_export_md_btn'),
                    onPressed: () => _exportMarkdownDebrief(context),
                    icon: const Icon(Icons.description_outlined, size: 18),
                    label: const Text('Сохранить справку (.md)'),
                  ),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [
                      if (hasSnapshots)
                        OutlinedButton(
                          onPressed: () {
                            Navigator.of(context).pop();
                            GoRouter.maybeOf(
                              context,
                            )?.push(AppRoutePaths.replayFromMonth);
                          },
                          child: const Text('Повторить с выбранного месяца'),
                        ),
                      OutlinedButton(
                        key: const Key('debrief_sandbox_btn'),
                        onPressed: () {
                          Navigator.of(context).pop();
                          context.read<SimulationBloc>().add(
                            const ExitCaseToSandboxRequested(),
                          );
                        },
                        child: const Text(
                          'Продолжить как свободную лабораторию',
                        ),
                      ),
                      FilledButton(
                        key: const Key('debrief_other_case_btn'),
                        onPressed: () {
                          Navigator.of(context).pop();
                          GoRouter.maybeOf(context)?.go(AppRoutePaths.cases);
                        },
                        child: const Text('Выбрать другой кейс'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGoalsChecklist() {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppSpacing.borderRadiusMd,
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Цели учебного кейса (KPI)',
            style: AppTextStyles.titleMedium,
          ),
          const SizedBox(height: AppSpacing.sm),
          for (final g in evaluation.goals) ...[
            Container(
              margin: const EdgeInsets.only(bottom: AppSpacing.sm),
              padding: const EdgeInsets.all(AppSpacing.sm),
              decoration: BoxDecoration(
                color: g.isAchieved
                    ? AppColors.primarySurface
                    : AppColors.surfaceSubtle,
                borderRadius: AppSpacing.borderRadiusSm,
                border: Border.all(
                  color: g.isAchieved
                      ? AppColors.primaryLight
                      : AppColors.borderSubtle,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        g.isAchieved
                            ? Icons.check_circle_rounded
                            : Icons.cancel_outlined,
                        size: 18,
                        color: g.isAchieved
                            ? AppColors.primaryDark
                            : AppColors.danger,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Text(
                          g.definition.title,
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text(
                        'Порог: ${g.definition.targetText}',
                        style: AppTextStyles.labelSmall.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        'Факт: ${g.currentValueText}',
                        style: AppTextStyles.labelSmall.copyWith(
                          color: g.isAchieved
                              ? AppColors.primaryDark
                              : AppColors.dangerDark,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildProfitChartCard() {
    final pts = simView.monthlyProfits;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppSpacing.borderRadiusMd,
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Помесячная прибыль (тыс. Br)',
            style: AppTextStyles.titleMedium,
          ),
          const SizedBox(height: AppSpacing.sm),
          SizedBox(
            height: 170,
            child: pts.isEmpty
                ? const Center(
                    child: Text(
                      'Недостаточно закрытых месяцев',
                      style: AppTextStyles.bodySmall,
                    ),
                  )
                : BarChart(
                    BarChartData(
                      borderData: FlBorderData(show: false),
                      gridData: FlGridData(
                        show: true,
                        drawVerticalLine: false,
                        getDrawingHorizontalLine: (_) =>
                            const FlLine(color: AppColors.borderSubtle),
                      ),
                      titlesData: FlTitlesData(
                        topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 34,
                            getTitlesWidget: (v, _) => Text(
                              v.toStringAsFixed(0),
                              style: AppTextStyles.labelSmall,
                            ),
                          ),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            getTitlesWidget: (v, _) {
                              final idx = v.toInt();
                              if (idx < 0 || idx >= pts.length) {
                                return const SizedBox.shrink();
                              }
                              return Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  pts[idx].label,
                                  style: AppTextStyles.labelSmall,
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      barGroups: [
                        for (var i = 0; i < pts.length; i++)
                          BarChartGroupData(
                            x: i,
                            barRods: [
                              BarChartRodData(
                                toY: pts[i].profitThousands,
                                width: 16,
                                borderRadius: AppSpacing.borderRadiusSm,
                                color: pts[i].profitThousands >= 0
                                    ? AppColors.primary
                                    : AppColors.danger,
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildKeyDecisionsSection() {
    final decisions =
        simulation?.decisions.reversed.take(4).toList() ?? const [];
    final events =
        simulation?.eventsSystem.history.reversed.take(3).toList() ?? const [];

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surfaceSubtle,
        borderRadius: AppSpacing.borderRadiusMd,
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Ключевые управленческие решения и события',
            style: AppTextStyles.titleSmall,
          ),
          const SizedBox(height: AppSpacing.xs),
          if (decisions.isEmpty && events.isEmpty)
            const Text(
              'За период кейса ручные управленческие корректировки не вносились.',
              style: AppTextStyles.bodySmall,
            )
          else ...[
            for (final d in decisions)
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Text(
                  '• ${formatSimDate(d.date)}: ${d.toString()}',
                  style: AppTextStyles.bodySmall,
                ),
              ),
            for (final e in events)
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Text(
                  '• Событие «${e.title}» → выбор ${e.choiceId}',
                  style: AppTextStyles.bodySmall,
                ),
              ),
          ],
        ],
      ),
    );
  }

  void _exportMarkdownDebrief(BuildContext context) {
    try {
      final md = buildTeacherReportMarkdown(
        evaluation: evaluation,
        simView: simView,
        simulation: simulation,
      );
      if (exportDirectoryOverride != null) {
        if (!exportDirectoryOverride!.existsSync()) {
          exportDirectoryOverride!.createSync(recursive: true);
        }
        final f = File(
          '${exportDirectoryOverride!.path}/case_debrief_${evaluation.caseDefinition.id}.md',
        );
        f.writeAsStringSync(md);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Справка сохранена: ${f.path}')));
        return;
      }

      ReportExporter.resolveExportsDirectory().then((dir) {
        final f = File(
          '${dir.path}/case_debrief_${evaluation.caseDefinition.id}.md',
        );
        f.writeAsStringSync(md);
        if (!context.mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Справка сохранена: ${f.path}')));
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Ошибка сохранения справки: $e'),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }
}

class _SummaryPill extends StatelessWidget {
  final String label;
  final String value;
  final bool positive;

  const _SummaryPill({
    required this.label,
    required this.value,
    required this.positive,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surfaceSubtle,
        borderRadius: AppSpacing.borderRadiusMd,
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppTextStyles.labelSmall.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: AppTextStyles.tabularMedium.copyWith(
              color: positive ? AppColors.primaryDark : AppColors.danger,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
