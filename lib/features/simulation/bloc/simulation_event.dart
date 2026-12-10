import 'package:equatable/equatable.dart';
import '../../../engine/cases/case_definition.dart';
import '../../../engine/decisions/decision.dart';
import '../../../engine/presets/bakery_preset.dart';
import '../../../engine/settings/realism_settings.dart';
import '../../../engine/settings/sim_settings.dart';

/// Базовый класс событий [SimulationBloc] (ARCHITECTURE.md §4).
abstract class SimulationEvent extends Equatable {
  const SimulationEvent();

  @override
  List<Object?> get props => [];
}

/// Старт новой игры (с пресетом, настройками, сидом).
class GameStarted extends SimulationEvent {
  final BakeryPreset? preset;
  final SimSettings? settings;
  final int seed;
  final bool registerEvents;

  const GameStarted({
    this.preset,
    this.settings,
    this.seed = 42,
    this.registerEvents = true,
  });

  @override
  List<Object?> get props => [preset, settings, seed, registerEvents];
}

/// Загрузка игры из слота сохранения.
class GameLoaded extends SimulationEvent {
  final String slot;

  const GameLoaded(this.slot);

  @override
  List<Object?> get props => [slot];
}

/// Ручное сохранение текущего состояния игры в указанный слот.
class ManualSaveRequested extends SimulationEvent {
  final String slot;
  final String? title;

  const ManualSaveRequested({required this.slot, this.title});

  @override
  List<Object?> get props => [slot, title];
}

/// Удаление сохранения из слота.
class SaveDeleted extends SimulationEvent {
  final String slot;

  const SaveDeleted(this.slot);

  @override
  List<Object?> get props => [slot];
}

/// Полный сброс прогресса (активная симуляция, все сохранения, настройки и книга).
class ProgressResetRequested extends SimulationEvent {
  const ProgressResetRequested();
}

/// Включение/выключение автосохранения.
class AutosaveToggled extends SimulationEvent {
  final bool enabled;

  const AutosaveToggled(this.enabled);

  @override
  List<Object?> get props => [enabled];
}

/// Переключение паузы (старт/пауза).
class PauseToggled extends SimulationEvent {
  const PauseToggled();
}

/// Изменение скорости симуляции (1, 2, 4, 8, 16, 32, 64).
class SpeedChanged extends SimulationEvent {
  final int speed;

  const SpeedChanged(this.speed);

  @override
  List<Object?> get props => [speed];
}

/// Запуск симуляции до следующего события.
class RunToNextEventRequested extends SimulationEvent {
  const RunToNextEventRequested();
}

/// Запуск симуляции до конца текущего месяца (1-го числа следующего месяца).
class RunToMonthEndRequested extends SimulationEvent {
  const RunToMonthEndRequested();
}

/// Шаг симуляции ровно на один виртуальный день (кнопка «+1 д.» и клавиша `.`).
class StepOneDayRequested extends SimulationEvent {
  const StepOneDayRequested();
}

/// Принятие управленческого решения.
class DecisionSubmitted extends SimulationEvent {
  final Decision decision;

  const DecisionSubmitted(this.decision);

  @override
  List<Object?> get props => [decision];
}

/// Выбор варианта в активном событии.
class EventChoiceSelected extends SimulationEvent {
  final String eventId;
  final String choiceId;

  /// Оставить симуляцию на паузе для просмотра экрана результата решения
  /// (до нажатия «Продолжить симуляцию» или возврата на панель).
  final bool pauseForReview;

  const EventChoiceSelected(
    this.eventId,
    this.choiceId, {
    this.pauseForReview = false,
  });

  @override
  List<Object?> get props => [eventId, choiceId, pauseForReview];
}

/// Внутренний тик таймера (50 мс).
class Ticked extends SimulationEvent {
  final Duration elapsed;

  const Ticked(this.elapsed);

  @override
  List<Object?> get props => [elapsed];
}

/// Повтор симуляции с выбранного снимка месяца (макет N22_replay_from_month).
class ReplayFromMonthRequested extends SimulationEvent {
  final int snapshotIndex;

  const ReplayFromMonthRequested(this.snapshotIndex);

  @override
  List<Object?> get props => [snapshotIndex];
}

/// Применение выбранных антикризисных мер (макет N16_anticrisis_measures).
class ApplyAnticrisisMeasures extends SimulationEvent {
  final List<String> measureIds;

  const ApplyAnticrisisMeasures(this.measureIds);

  @override
  List<Object?> get props => [measureIds];
}

/// Пауза жизненного цикла приложения (сворачивание) — триггер автосохранения.
class AppLifecyclePaused extends SimulationEvent {
  const AppLifecyclePaused();
}

/// Запуск учебного кейса с заданной сложностью и сидом (D05).
class CaseStarted extends SimulationEvent {
  final CaseDefinition caseDefinition;
  final SimDifficulty? difficulty;
  final int seed;
  final SimSettings? baseSettings;

  const CaseStarted({
    required this.caseDefinition,
    this.difficulty,
    this.seed = 42,
    this.baseSettings,
  });

  @override
  List<Object?> get props => [
    caseDefinition.id,
    difficulty,
    seed,
    baseSettings,
  ];
}

/// Перевод активного кейса в свободную лабораторию (после завершения срока).
class ExitCaseToSandboxRequested extends SimulationEvent {
  const ExitCaseToSandboxRequested();
}
