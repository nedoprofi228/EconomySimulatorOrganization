import '../model/enterprise.dart';
import '../model/game_event.dart';
import 'base_system.dart';

/// Подсистема 11: События (F216: условия, вероятности, кулдауны, очередь).
class EventsSystem implements SimulationSubsystem {
  GameEvent? pendingEvent;

  EventsSystem({this.pendingEvent});

  @override
  String get name => 'Events';

  @override
  void step(Enterprise enterprise, int dayIndex, int seed) {
    // Если уже есть активное ожидающее событие — ничего нового не генерируем
    if (pendingEvent != null) return;
  }
}
