import '../model/enterprise.dart';
import 'base_system.dart';

/// Подсистема 11: События (F216: условия, вероятности, кулдауны, очередь).
class EventsSystem implements SimulationSubsystem {
  const EventsSystem();

  @override
  String get name => 'Events';

  @override
  void step(Enterprise enterprise, int dayIndex, int seed) {
    // Каркас T20: реализация в T30
  }
}
