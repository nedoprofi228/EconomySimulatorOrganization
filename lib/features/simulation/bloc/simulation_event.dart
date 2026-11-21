import 'package:equatable/equatable.dart';
import '../../../engine/presets/bakery_preset.dart';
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

  const GameStarted({this.preset, this.settings, this.seed = 42});

  @override
  List<Object?> get props => [preset, settings, seed];
}

/// Загрузка игры из слота сохранения.
class GameLoaded extends SimulationEvent {
  final String slot;

  const GameLoaded(this.slot);

  @override
  List<Object?> get props => [slot];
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

/// Принятие управленческого решения.
class DecisionSubmitted extends SimulationEvent {
  final dynamic decision;

  const DecisionSubmitted(this.decision);

  @override
  List<Object?> get props => [decision];
}

/// Выбор варианта в активном событии.
class EventChoiceSelected extends SimulationEvent {
  final String eventId;
  final String choiceId;

  const EventChoiceSelected(this.eventId, this.choiceId);

  @override
  List<Object?> get props => [eventId, choiceId];
}

/// Внутренний тик таймера (50 мс).
class Ticked extends SimulationEvent {
  final Duration elapsed;

  const Ticked(this.elapsed);

  @override
  List<Object?> get props => [elapsed];
}
