import '../model/enterprise.dart';
import 'base_system.dart';

/// Подсистема 5: Спрос (F196: спрос по каждому продукту с воспроизводимым шумом).
class DemandSystem implements SimulationSubsystem {
  const DemandSystem();

  @override
  String get name => 'Demand';

  @override
  void step(Enterprise enterprise, int dayIndex, int seed) {
    // Каркас T20: реализация в T23
  }
}
