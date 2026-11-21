import '../model/enterprise.dart';
import 'base_system.dart';

/// Подсистема 1: Начало дня (применение решений и отложенных эффектов).
class DayStartSystem implements SimulationSubsystem {
  const DayStartSystem();

  @override
  String get name => 'DayStart';

  @override
  void step(Enterprise enterprise, int dayIndex, int seed) {
    // Каркас T20: реализация в T24 / T25 / T30
  }
}
