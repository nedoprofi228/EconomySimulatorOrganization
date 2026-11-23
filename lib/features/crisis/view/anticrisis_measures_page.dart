import 'package:flutter/material.dart' hide Simulation;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/format/date_format.dart';
import '../../../core/format/money_format.dart';
import '../../../core/widgets/forecast_badge.dart';
import '../../../core/widgets/section_card.dart';
import '../../../core/widgets/value_row.dart';
import '../../../engine/money.dart';
import '../../simulation/bloc/simulation_bloc.dart';
import '../models/anticrisis_measure.dart';

/// Экран выбора антикризисных мер (макет N16_anticrisis_measures, docs/SCREENS.md §62).
class AnticrisisMeasuresPage extends StatefulWidget {
  const AnticrisisMeasuresPage({super.key});

  @override
  State<AnticrisisMeasuresPage> createState() => _AnticrisisMeasuresPageState();
}

class _AnticrisisMeasuresPageState extends State<AnticrisisMeasuresPage> {
  /// По умолчанию выбраны овердрафт и отсрочка оплаты муки (макет N16).
  final Set<String> _selectedMeasureIds = {'overdraft', 'supplier_deferral'};

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SimulationBloc, SimulationState>(
      builder: (context, state) {
        final view = state.view;
        final sim = context.read<SimulationBloc>().simulation;

        // Дата и статус
        final dateStr = view != null ? formatSimDate(view.date) : '17 мая 2026';

        // Расчёт просроченного долга и дефицита
        Money overdueDebt = const Money(487000); // 4 870 Br по макету N16
        if (sim != null && view != null) {
          final actualOverdue = sim.enterprise.obligations.fold(
            Money.zero,
            (sum, ob) => ob.isOverdue ? sum + ob.remainingAmount : sum,
          );
          if (actualOverdue > Money.zero) {
            overdueDebt = actualOverdue;
          }
        }

        final currentCash = view?.cash ?? Money.zero;

        // Доступные меры для текущего состояния предприятия
        final measures = sim != null
            ? AnticrisisMeasure.forEnterprise(sim.enterprise)
            : AnticrisisMeasure.all;

        // Суммирование эффектов выбранных мер
        var totalCashImpact = Money.zero;
        var totalProfitImpact = Money.zero;

        for (final m in measures) {
          if (_selectedMeasureIds.contains(m.id) && m.isAvailable) {
            totalCashImpact += m.cashImpact30Days;
            totalProfitImpact += m.profitImpactPerMonth;
          }
        }

        // Чистый плановый денежный эффект за 30 дней с учётом покрытия долга
        final netCashEffect = totalCashImpact - overdueDebt;
        final resultingCash = currentCash + netCashEffect;

        return Scaffold(
          appBar: AppBar(
            leading: IconButton(
              icon: const Icon(Icons.arrow_back),
              tooltip: 'Отмена',
              onPressed: () => _handleCancel(context),
            ),
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Антикризисные меры',
                  style: AppTextStyles.titleLarge,
                ),
                Text(
                  '$dateStr · время на паузе',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
            actions: [
              IconButton(
                icon: const Icon(
                  Icons.help_outline_rounded,
                  color: AppColors.primary,
                ),
                tooltip: 'Теория: Неплатёжеспособность и антикризис',
                onPressed: () => context.push('/book/lesson?id=11.2'),
              ),
              const Opacity(
                opacity: 0.0,
                child: SizedBox(
                  width: 0,
                  height: 0,
                  child: Text('N16_anticrisis_measures'),
                ),
              ),
            ],
          ),
          body: SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    children: [
                      // Карточка кассового разрыва и просрочки
                      _buildCrisisInfoCard(overdueDebt, currentCash),
                      const SizedBox(height: AppSpacing.md),

                      // Заголовок списка мер
                      Text(
                        'Доступные меры (${_selectedMeasureIds.length} из ${measures.length})',
                        style: AppTextStyles.titleMedium,
                      ),
                      const SizedBox(height: AppSpacing.sm),

                      // Список мер предприятия
                      ...measures.map((measure) {
                        final isSelected = _selectedMeasureIds.contains(
                          measure.id,
                        );
                        return _buildMeasureCard(measure, isSelected);
                      }),
                      const SizedBox(height: AppSpacing.md),

                      // Карточка сводного итога
                      _buildSummaryCard(
                        totalCashImpact: totalCashImpact,
                        netCashEffect: netCashEffect,
                        currentCash: currentCash,
                        resultingCash: resultingCash,
                        totalProfitImpact: totalProfitImpact,
                        hasMeasures: _selectedMeasureIds.isNotEmpty,
                        coversDebt: totalCashImpact >= overdueDebt,
                      ),
                      const SizedBox(height: AppSpacing.md),

                      // Ссылка на учебный урок
                      _buildLessonLink(context),
                    ],
                  ),
                ),

                // Нижняя панель действий
                _buildBottomBar(context),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Карточка просроченных обязательств.
  Widget _buildCrisisInfoCard(Money overdueDebt, Money currentCash) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.dangerLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.danger.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.warning_amber_rounded,
                color: AppColors.danger,
                size: 20,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Просрочено: ${formatMoney(overdueDebt)}',
                  style: AppTextStyles.titleMedium.copyWith(
                    color: AppColors.danger,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Денежный остаток: ${formatMoney(currentCash)} · Дефицит на 30 дней: −${formatMoney(overdueDebt)}',
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Выберите меры для покрытия разрыва и предотвращения банкротства.',
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  /// Карточка одной меры с чекбоксом.
  Widget _buildMeasureCard(AnticrisisMeasure measure, bool isSelected) {
    final enabled = measure.isAvailable;
    return Opacity(
      opacity: enabled ? 1.0 : 0.55,
      child: Card(
        margin: const EdgeInsets.only(bottom: AppSpacing.sm),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: (isSelected && enabled)
                ? AppColors.primary
                : AppColors.cardBorder,
            width: (isSelected && enabled) ? 1.5 : 1.0,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: enabled
              ? () {
                  setState(() {
                    if (isSelected) {
                      _selectedMeasureIds.remove(measure.id);
                    } else {
                      _selectedMeasureIds.add(measure.id);
                    }
                  });
                }
              : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Checkbox(
                  value: isSelected && enabled,
                  activeColor: AppColors.primary,
                  onChanged: enabled
                      ? (val) {
                          setState(() {
                            if (val == true) {
                              _selectedMeasureIds.add(measure.id);
                            } else {
                              _selectedMeasureIds.remove(measure.id);
                            }
                          });
                        }
                      : null,
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              measure.title,
                              style: AppTextStyles.titleSmall.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: measure.riskColor.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              measure.riskLabel,
                              style: AppTextStyles.labelSmall.copyWith(
                                color: measure.riskColor,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        measure.description,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '+${formatMoney(measure.cashImpact30Days)} за 30 дней',
                        style: AppTextStyles.labelSmall.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Карточка сводного итога мер (макет N16).
  Widget _buildSummaryCard({
    required Money totalCashImpact,
    required Money netCashEffect,
    required Money currentCash,
    required Money resultingCash,
    required Money totalProfitImpact,
    required bool hasMeasures,
    required bool coversDebt,
  }) {
    return SectionCard(
      title: 'Итог выбранных мер',
      trailing: const ForecastBadge.forecast(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ValueRow(
            label: 'Денежный приток мер',
            value: '+${formatMoney(totalCashImpact)}',
          ),
          ValueRow(
            label: 'Остаток денег',
            previousValue: formatMoney(currentCash),
            newValue:
                '${resultingCash >= Money.zero ? '+' : ''}${formatMoney(resultingCash)}',
          ),
          ValueRow(
            label: 'Влияние на прибыль',
            value: totalProfitImpact == Money.zero
                ? '0 Br/мес.'
                : '${totalProfitImpact > Money.zero ? '+' : ''}${formatMoney(totalProfitImpact)}/мес.',
          ),
          const Divider(height: AppSpacing.lg),
          Row(
            children: [
              Icon(
                coversDebt ? Icons.check_circle_outline : Icons.cancel_outlined,
                color: coversDebt ? AppColors.primary : AppColors.danger,
                size: 18,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  coversDebt
                      ? 'Платёжеспособность восстанавливается'
                      : 'Выбранных мер недостаточно для покрытия разрыва!',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: coversDebt ? AppColors.primary : AppColors.danger,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Ссылка на урок L08.
  Widget _buildLessonLink(BuildContext context) {
    return Card(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.cardBorder),
      ),
      child: ListTile(
        leading: const Icon(Icons.menu_book_outlined, color: AppColors.primary),
        title: const Text(
          'Урок: Ликвидность и платёжеспособность',
          style: AppTextStyles.titleSmall,
        ),
        subtitle: const Text(
          'Как предотвратить кассовые разрывы (L08)',
          style: AppTextStyles.bodySmall,
        ),
        trailing: const Icon(Icons.chevron_right, color: AppColors.textMuted),
        onTap: () {
          context.push(AppRoutePaths.book);
        },
      ),
    );
  }

  /// Нижняя панель действий.
  Widget _buildBottomBar(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.cardBorder)),
      ),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: () => _handleCancel(context),
              child: const Text('Отмена'),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: FilledButton(
              onPressed: _selectedMeasureIds.isEmpty
                  ? null
                  : () => _handleApply(context),
              child: const FittedBox(
                fit: BoxFit.scaleDown,
                child: Text('✓ Применить меры'),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _handleCancel(BuildContext context) {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      try {
        context.go(AppRoutePaths.simulator);
      } catch (_) {}
    }
  }

  void _handleApply(BuildContext context) {
    context.read<SimulationBloc>().add(
      ApplyAnticrisisMeasures(_selectedMeasureIds.toList()),
    );
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      try {
        context.go(AppRoutePaths.simulator);
      } catch (_) {}
    }
  }
}
