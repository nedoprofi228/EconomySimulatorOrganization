import 'package:flutter/material.dart' hide Simulation;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/layout/breakpoints.dart';
import '../../../core/widgets/app_bottom_sheet.dart';
import '../../../core/widgets/chip_tabs.dart';
import '../../../engine/simulation.dart';
import '../../simulation/bloc/simulation_bloc.dart';
import '../cubit/scenario_cubit.dart';
import '../cubit/scenario_state.dart';
import '../models/scenario_definition.dart';
import '../widgets/custom_scenario_sheet.dart';
import '../widgets/scenario_chart.dart';
import '../widgets/scenario_comparison_table.dart';
import '../widgets/scenario_insight_card.dart';

/// Экран «Сценарный анализ» (макет 10_scenario_analysis, T45).
class ScenarioAnalysisPage extends StatelessWidget {
  final bool embedded;

  const ScenarioAnalysisPage({super.key, this.embedded = false});

  @override
  Widget build(BuildContext context) {
    final simBloc = context.read<SimulationBloc?>();
    final simulation = simBloc?.simulation ?? Simulation.fromPreset();

    return BlocProvider(
      create: (context) => ScenarioCubit()..calculateScenarios(simulation),
      child: _ScenarioAnalysisView(embedded: embedded),
    );
  }
}

class _ScenarioAnalysisView extends StatelessWidget {
  final bool embedded;

  const _ScenarioAnalysisView({this.embedded = false});

  void _openCustomSheet(BuildContext context, ScenarioState state) {
    final sim =
        context.read<SimulationBloc?>()?.simulation ?? Simulation.fromPreset();
    final cubit = context.read<ScenarioCubit>();

    showAdaptiveActionSheet<void>(
      context: context,
      builder: (sheetContext) => CustomScenarioSheet(
        initialModifiers: state.customModifiers,
        onApply: (mods) => cubit.updateCustomModifiers(mods, sim),
        onReset: () => cubit.resetCustomModifiers(sim),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final enterprise = context.read<SimulationBloc?>()?.simulation?.enterprise;
    final businessName = enterprise?.preset.enterpriseName ?? 'Пекарня «Успех»';
    final desktop = isDesktopLayout(context);

    final body = BlocBuilder<ScenarioCubit, ScenarioState>(
      builder: (context, state) {
        if (state.status == ScenarioStatus.loading &&
            state.baselineReport == null) {
          return const Center(child: CircularProgressIndicator());
        }

        if (state.status == ScenarioStatus.error &&
            state.baselineReport == null) {
          return Center(
            child: Text(
              state.errorMessage ?? 'Ошибка расчёта сценариев',
              style: AppTextStyles.bodyMedium.copyWith(color: AppColors.danger),
            ),
          );
        }

        final cubit = context.read<ScenarioCubit>();
        final tabLabels = ScenarioType.values.map((t) => t.label).toList();
        final selectedIndex = state.selectedScenario.index;

        if (desktop) {
          return Padding(
            key: const Key('desktop_scenario_analysis_layout'),
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Левая колонка (46%): настройки сценария, теги, таблица сравнения 4 сценариев
                Expanded(
                  flex: 46,
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'Сценарное моделирование «Что если»',
                                style: AppTextStyles.titleLarge,
                              ),
                            ),
                            if (!embedded)
                              IconButton(
                                icon: const Icon(
                                  Icons.help_outline_rounded,
                                  color: AppColors.primary,
                                ),
                                tooltip: 'Теория: Сценарный анализ',
                                onPressed: () =>
                                    context.push('/book/lesson?id=12.3'),
                              ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          'Сравните прибыль, запас прочности и деньги на 30 дней при изменении параметров.',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        ChipTabs(
                          items: tabLabels,
                          selectedIndex: selectedIndex,
                          onSelected: (idx) {
                            cubit.selectScenario(ScenarioType.values[idx]);
                          },
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        _buildScenarioTags(state.activeDefinition),
                        const SizedBox(height: AppSpacing.md),
                        OutlinedButton.icon(
                          key: const Key('desktop_custom_scenario_btn'),
                          onPressed: () => _openCustomSheet(context, state),
                          icon: const Icon(Icons.tune_rounded, size: 18),
                          label: const Text('Настроить свой сценарий'),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        ScenarioComparisonTableCard(
                          rows: state.tableRows,
                          selectedType: state.selectedScenario,
                          onScenarioSelected: cubit.selectScenario,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.lg),
                // Правая колонка (54%): большой график и текстовый вывод
                Expanded(
                  flex: 54,
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ScenarioChartCard(
                          baselineReport: state.baselineReport,
                          optimisticReport: state.optimisticReport,
                          pessimisticReport: state.pessimisticReport,
                          customReport: state.customReport,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        ScenarioInsightCard(
                          definition: state.activeDefinition,
                          report: state.activeReport,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        return ListView(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          children: [
            // Подзаголовок страницы
            Text(
              'Сравните прибыль и деньги в разных условиях.',
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textSecondary,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            // Вкладки сценариев (Базовый, Оптимистичный, Пессимистичный, Свой)
            ChipTabs(
              items: tabLabels,
              selectedIndex: selectedIndex,
              onSelected: (idx) {
                cubit.selectScenario(ScenarioType.values[idx]);
              },
            ),
            const SizedBox(height: AppSpacing.sm),

            // Теги параметров выбранного сценария
            _buildScenarioTags(state.activeDefinition),
            const SizedBox(height: AppSpacing.md),

            // График динамики чистой прибыли (все 4 сценария)
            ScenarioChartCard(
              baselineReport: state.baselineReport,
              optimisticReport: state.optimisticReport,
              pessimisticReport: state.pessimisticReport,
              customReport: state.customReport,
            ),
            const SizedBox(height: AppSpacing.md),

            // Таблица сравнения сценариев
            ScenarioComparisonTableCard(
              rows: state.tableRows,
              selectedType: state.selectedScenario,
              onScenarioSelected: cubit.selectScenario,
            ),
            const SizedBox(height: AppSpacing.md),

            // Карточка вывода и предупреждения для выбранного сценария
            ScenarioInsightCard(
              definition: state.activeDefinition,
              report: state.activeReport,
            ),
            const SizedBox(height: AppSpacing.lg),

            // Кнопка «Настроить свой сценарий»
            OutlinedButton.icon(
              onPressed: () => _openCustomSheet(context, state),
              icon: const Icon(Icons.tune_rounded, size: 18),
              label: const Text('Настроить свой сценарий'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primary,
                side: const BorderSide(color: AppColors.primary),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
          ],
        );
      },
    );

    if (embedded) {
      return body;
    }

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                'Сценарный анализ',
                style: AppTextStyles.titleLarge.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            Text(
              businessName,
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textSecondary,
                fontSize: 12,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(
              Icons.help_outline_rounded,
              color: AppColors.primary,
            ),
            tooltip: 'Теория: Сценарный анализ',
            onPressed: () => context.push('/book/lesson?id=12.3'),
          ),
          const Opacity(
            opacity: 0.0,
            child: SizedBox(
              width: 0,
              height: 0,
              child: Text(
                '10_scenario_analysis',
                style: TextStyle(fontSize: 10),
              ),
            ),
          ),
        ],
      ),
      body: body,
    );
  }

  Widget _buildScenarioTags(ScenarioDefinition definition) {
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: 4,
      children: definition.tags.map((tag) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.warning.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.warning.withValues(alpha: 0.4)),
          ),
          child: Text(
            tag,
            style: AppTextStyles.labelSmall.copyWith(
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
              fontSize: 12,
            ),
          ),
        );
      }).toList(),
    );
  }
}
