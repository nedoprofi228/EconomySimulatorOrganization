import '../../../engine/calendar.dart';
import '../../../engine/forecast.dart';
import '../models/scenario_definition.dart';

enum ScenarioStatus { initial, loading, loaded, error }

/// Состояние экрана сценарного анализа (макет 10_scenario_analysis, T45).
class ScenarioState {
  final ScenarioStatus status;
  final ScenarioType selectedScenario;
  final ScenarioModifiers customModifiers;
  final ForecastReport? baselineReport;
  final ForecastReport? optimisticReport;
  final ForecastReport? pessimisticReport;
  final ForecastReport? customReport;
  final SimDate? startDate;
  final SimDate? endDate;
  final String? errorMessage;

  const ScenarioState({
    this.status = ScenarioStatus.initial,
    this.selectedScenario = ScenarioType.pessimistic,
    this.customModifiers = const ScenarioModifiers(),
    this.baselineReport,
    this.optimisticReport,
    this.pessimisticReport,
    this.customReport,
    this.startDate,
    this.endDate,
    this.errorMessage,
  });

  /// Определение для текущего выбранного сценария.
  ScenarioDefinition get activeDefinition {
    switch (selectedScenario) {
      case ScenarioType.baseline:
        return ScenarioDefinition.baseline;
      case ScenarioType.optimistic:
        return ScenarioDefinition.optimistic;
      case ScenarioType.pessimistic:
        return ScenarioDefinition.pessimistic;
      case ScenarioType.custom:
        return ScenarioDefinition.custom(customModifiers);
    }
  }

  /// Прогноз для текущего выбранного сценария.
  ForecastReport? get activeReport {
    switch (selectedScenario) {
      case ScenarioType.baseline:
        return baselineReport;
      case ScenarioType.optimistic:
        return optimisticReport;
      case ScenarioType.pessimistic:
        return pessimisticReport;
      case ScenarioType.custom:
        return customReport;
    }
  }

  /// Строки для таблицы сравнительного анализа.
  List<ScenarioRowData> get tableRows {
    final rows = <ScenarioRowData>[];
    if (baselineReport != null) {
      rows.add(
        ScenarioRowData.fromReport(
          type: ScenarioType.baseline,
          name: 'Базовый',
          report: baselineReport!,
        ),
      );
    }
    if (optimisticReport != null) {
      rows.add(
        ScenarioRowData.fromReport(
          type: ScenarioType.optimistic,
          name: 'Оптимистичный',
          report: optimisticReport!,
        ),
      );
    }
    if (pessimisticReport != null) {
      rows.add(
        ScenarioRowData.fromReport(
          type: ScenarioType.pessimistic,
          name: 'Пессимистичный',
          report: pessimisticReport!,
        ),
      );
    }
    if (customReport != null) {
      rows.add(
        ScenarioRowData.fromReport(
          type: ScenarioType.custom,
          name: 'Свой',
          report: customReport!,
        ),
      );
    }
    return rows;
  }

  ScenarioState copyWith({
    ScenarioStatus? status,
    ScenarioType? selectedScenario,
    ScenarioModifiers? customModifiers,
    ForecastReport? baselineReport,
    ForecastReport? optimisticReport,
    ForecastReport? pessimisticReport,
    ForecastReport? customReport,
    SimDate? startDate,
    SimDate? endDate,
    String? errorMessage,
  }) {
    return ScenarioState(
      status: status ?? this.status,
      selectedScenario: selectedScenario ?? this.selectedScenario,
      customModifiers: customModifiers ?? this.customModifiers,
      baselineReport: baselineReport ?? this.baselineReport,
      optimisticReport: optimisticReport ?? this.optimisticReport,
      pessimisticReport: pessimisticReport ?? this.pessimisticReport,
      customReport: customReport ?? this.customReport,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }
}
