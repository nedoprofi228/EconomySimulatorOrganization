import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../engine/forecast.dart';
import '../../../engine/simulation.dart';
import '../models/scenario_definition.dart';
import 'scenario_state.dart';

/// Cubit управления сценарным анализом (ARCHITECTURE.md §7, T45).
class ScenarioCubit extends Cubit<ScenarioState> {
  ScenarioCubit() : super(const ScenarioState());

  /// Рассчитывает все 4 сценария на 30 дней вперёд на основе текущего состояния симуляции.
  /// Исходный объект [simulation] остаётся полностью нетронутым (детерминизм).
  void calculateScenarios(Simulation simulation) {
    emit(state.copyWith(status: ScenarioStatus.loading));

    try {
      final baseline = runForecast(
        simulation: simulation,
        days: 30,
        modifiers: ScenarioDefinition.baseline.modifiers,
        allowRandomBreakdowns: false,
      );

      final optimistic = runForecast(
        simulation: simulation,
        days: 30,
        modifiers: ScenarioDefinition.optimistic.modifiers,
        allowRandomBreakdowns: false,
      );

      final pessimistic = runForecast(
        simulation: simulation,
        days: 30,
        modifiers: ScenarioDefinition.pessimistic.modifiers,
        allowRandomBreakdowns: false,
      );

      final custom = runForecast(
        simulation: simulation,
        days: 30,
        modifiers: state.customModifiers,
        allowRandomBreakdowns: false,
      );

      emit(
        state.copyWith(
          status: ScenarioStatus.loaded,
          baselineReport: baseline,
          optimisticReport: optimistic,
          pessimisticReport: pessimistic,
          customReport: custom,
          startDate: baseline.startDate,
          endDate: baseline.endDate,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          status: ScenarioStatus.error,
          errorMessage: 'Ошибка сценарного расчёта: $e',
        ),
      );
    }
  }

  /// Выбирает активный сценарий для подробного просмотра и подсвечивания в таблице.
  void selectScenario(ScenarioType type) {
    emit(state.copyWith(selectedScenario: type));
  }

  /// Обновляет параметры пользовательского сценария и пересчитывает его прогноз.
  void updateCustomModifiers(
    ScenarioModifiers modifiers,
    Simulation simulation,
  ) {
    emit(
      state.copyWith(
        status: ScenarioStatus.loading,
        customModifiers: modifiers,
      ),
    );

    try {
      final custom = runForecast(
        simulation: simulation,
        days: 30,
        modifiers: modifiers,
        allowRandomBreakdowns: false,
      );

      emit(
        state.copyWith(
          status: ScenarioStatus.loaded,
          customReport: custom,
          selectedScenario: ScenarioType.custom,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          status: ScenarioStatus.error,
          errorMessage: 'Ошибка расчёта пользовательского сценария: $e',
        ),
      );
    }
  }

  /// Сбрасывает параметры своего сценария в исходные значения (0%).
  void resetCustomModifiers(Simulation simulation) {
    updateCustomModifiers(const ScenarioModifiers(), simulation);
  }
}
