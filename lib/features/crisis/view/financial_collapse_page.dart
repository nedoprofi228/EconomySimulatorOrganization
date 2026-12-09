import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart' hide Simulation;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/format/date_format.dart';
import '../../../core/format/money_format.dart';
import '../../../core/layout/breakpoints.dart';
import '../../../core/widgets/section_card.dart';
import '../../../engine/money.dart';
import '../../simulation/bloc/simulation_bloc.dart';

/// Экран критической неплатёжеспособности / финансового краха (макет N10_financial_collapse).
class FinancialCollapsePage extends StatelessWidget {
  const FinancialCollapsePage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SimulationBloc, SimulationState>(
      builder: (context, state) {
        final view = state.view;
        final sim = context.read<SimulationBloc>().simulation;

        final dateStr = view != null
            ? formatSimDate(view.date)
            : '15 августа 2026';

        // Просроченный долг
        Money overdueDebt = const Money(487000); // 4 870 Br по умолчанию
        if (sim != null && view != null) {
          final actualOverdue = sim.enterprise.obligations.fold(
            Money.zero,
            (sum, ob) => ob.isOverdue ? sum + ob.remainingAmount : sum,
          );
          if (actualOverdue > Money.zero) {
            overdueDebt = actualOverdue;
          }
        }

        return Scaffold(
          appBar: AppBar(
            automaticallyImplyLeading: false,
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Критическая неплатёжеспособность',
                  style: AppTextStyles.titleMedium,
                ),
                Text(
                  '$dateStr · Пекарня «Успех»',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
            actions: [
              const Opacity(
                opacity: 0.0,
                child: SizedBox(
                  width: 0,
                  height: 0,
                  child: Text('N10_financial_collapse'),
                ),
              ),
              TextButton.icon(
                onPressed: () => _handleClose(context),
                icon: const Icon(Icons.close, size: 18),
                label: const Text('Закрыть'),
              ),
              const SizedBox(width: AppSpacing.xs),
            ],
          ),
          body: SafeArea(
            child: Builder(
              builder: (context) {
                final column = Column(
                  children: [
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        children: [
                          // Баннер остановки симуляции и краха
                          _buildCollapseBanner(overdueDebt),
                          const SizedBox(height: AppSpacing.md),

                          // График остатка денег на счёте
                          _buildCashTrajectoryChart(),
                          const SizedBox(height: AppSpacing.md),

                          // Карточка хронологии кризиса
                          _buildTimelineCard(),
                          const SizedBox(height: AppSpacing.md),

                          // Карточка причин и ссылка на урок
                          _buildCausesCard(context),
                        ],
                      ),
                    ),

                    // Нижние кнопки действий
                    _buildBottomButtons(context),
                  ],
                );
                if (isDesktopLayout(context)) {
                  return Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 880),
                      child: column,
                    ),
                  );
                }
                return column;
              },
            ),
          ),
        );
      },
    );
  }

  /// Баннер остановки симуляции из-за просрочки > 90 дней.
  Widget _buildCollapseBanner(Money overdueDebt) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.dangerLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.danger.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.dangerous_outlined,
                color: AppColors.danger,
                size: 24,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Симуляция остановлена',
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
            'Первая просрочка превысила 90 дней. Предприятие признано неплатёжеспособным в соответствии с законодательством Республики Беларусь.',
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.textPrimary,
            ),
          ),
          const Divider(height: AppSpacing.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Text(
                  'Просроченный долг:',
                  style: AppTextStyles.bodyMedium,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                formatMoney(overdueDebt),
                style: AppTextStyles.titleLarge.copyWith(
                  color: AppColors.danger,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// График динамики денег с падением до нуля (макет N10).
  Widget _buildCashTrajectoryChart() {
    // 5 точек: 1 апр (+16 300 Br), 15 апр (+8 500 Br), 5 мая (0 Br), 17 мая (0 Br), 15 авг (0 Br)
    const spots = [
      FlSpot(0, 16.3),
      FlSpot(1, 8.5),
      FlSpot(2, 0.0),
      FlSpot(3, 0.0),
      FlSpot(4, 0.0),
    ];

    return SectionCard(
      title: 'Деньги на счёте',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 130,
            child: LineChart(
              LineChartData(
                minY: 0,
                maxY: 20,
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: 5,
                  getDrawingHorizontalLine: (value) => FlLine(
                    color: AppColors.cardBorder.withValues(alpha: 0.5),
                    strokeWidth: 1.0,
                  ),
                ),
                titlesData: FlTitlesData(
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 32,
                      interval: 5,
                      getTitlesWidget: (value, meta) {
                        return Text(
                          '${value.toInt()} тыс',
                          style: AppTextStyles.labelSmall.copyWith(
                            fontSize: 9,
                            color: AppColors.textMuted,
                          ),
                        );
                      },
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 20,
                      interval: 1,
                      getTitlesWidget: (value, meta) {
                        final idx = value.toInt();
                        const labels = [
                          '1 апр',
                          '15 апр',
                          '5 мая',
                          '17 мая',
                          '15 авг',
                        ];
                        if (idx >= 0 && idx < labels.length) {
                          return Text(
                            labels[idx],
                            style: AppTextStyles.labelSmall.copyWith(
                              fontSize: 9,
                              color: AppColors.textMuted,
                            ),
                          );
                        }
                        return const SizedBox.shrink();
                      },
                    ),
                  ),
                ),
                borderData: FlBorderData(show: false),
                lineBarsData: [
                  LineChartBarData(
                    spots: spots,
                    isCurved: false,
                    color: AppColors.danger,
                    barWidth: 2.5,
                    dotData: FlDotData(
                      show: true,
                      getDotPainter: (spot, percent, barData, index) =>
                          FlDotCirclePainter(
                            radius: 3,
                            color: AppColors.danger,
                            strokeWidth: 1,
                            strokeColor: AppColors.surface,
                          ),
                    ),
                    belowBarData: BarAreaData(
                      show: true,
                      color: AppColors.danger.withValues(alpha: 0.08),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Остаток достиг 0 Br при выплате зарплаты и более не восстанавливался.',
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  /// Карточка хронологии развития кризиса.
  Widget _buildTimelineCard() {
    const events = [
      ('15 апреля', 'Замедление продаж и снижение маржинальности'),
      ('5 мая', 'Кассовый разрыв при выплате зарплаты и налогов'),
      ('17 мая', 'Первая непогашенная просрочка поставщику муки'),
      ('15 августа', 'Превышение 90 дней просрочки (критический порог)'),
    ];

    return SectionCard(
      title: 'Хронология кризиса',
      child: Column(
        children: events.map((item) {
          final isFinal = item == events.last;
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  margin: const EdgeInsets.only(top: 5, right: AppSpacing.sm),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isFinal ? AppColors.danger : AppColors.textSecondary,
                  ),
                ),
                SizedBox(
                  width: 80,
                  child: Text(
                    item.$1,
                    style: AppTextStyles.labelSmall.copyWith(
                      fontWeight: FontWeight.bold,
                      color: isFinal ? AppColors.danger : AppColors.textPrimary,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    item.$2,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  /// Карточка главных причин и переход к теории.
  Widget _buildCausesCard(BuildContext context) {
    return SectionCard(
      title: 'Главные причины',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildCauseItem(
            '1. Высокая долговая нагрузка',
            'Кредитные платежи съедали свободный денежный поток.',
          ),
          const SizedBox(height: AppSpacing.xs),
          _buildCauseItem(
            '2. Задержка антикризисных мер',
            'Овердрафт и пересмотр цен не были активированы вовремя.',
          ),
          const SizedBox(height: AppSpacing.xs),
          _buildCauseItem(
            '3. Недостаточный контроль безубыточности',
            'Постоянные затраты превысили маржинальный доход.',
          ),
          const Divider(height: AppSpacing.lg),
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: const Icon(
              Icons.school_outlined,
              color: AppColors.primary,
            ),
            title: const Text(
              'Урок: Антикризисное управление (L08)',
              style: AppTextStyles.titleSmall,
            ),
            subtitle: const Text(
              'Разбор ошибок и стратегии оздоровления',
              style: AppTextStyles.bodySmall,
            ),
            trailing: const Icon(
              Icons.chevron_right,
              color: AppColors.textMuted,
            ),
            onTap: () {
              context.push(AppRoutePaths.book);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildCauseItem(String title, String desc) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: AppTextStyles.titleSmall.copyWith(fontSize: 13)),
        Text(
          desc,
          style: AppTextStyles.bodySmall.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  /// Нижние кнопки действий.
  Widget _buildBottomButtons(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.cardBorder)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () {
                context.push(AppRoutePaths.replayFromMonth);
              },
              icon: const Icon(Icons.history_rounded),
              label: const Text('↺ Повторить с месяца...'),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () {
                context.go(AppRoutePaths.chooseBusiness);
              },
              icon: const Icon(Icons.add_circle_outline),
              label: const Text('+ Новая игра'),
            ),
          ),
        ],
      ),
    );
  }

  void _handleClose(BuildContext context) {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      try {
        context.go(AppRoutePaths.simulator);
      } catch (_) {}
    }
  }
}
