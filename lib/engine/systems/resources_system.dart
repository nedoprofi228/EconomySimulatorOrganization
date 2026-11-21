import '../model/enterprise.dart';
import 'base_system.dart';

/// Подсистема 3: Ресурсы (график смен персонала, состояние оборудования, мощность дня).
class ResourcesSystem implements SimulationSubsystem {
  const ResourcesSystem();

  @override
  String get name => 'Resources';

  @override
  void step(Enterprise enterprise, int dayIndex, int seed) {
    // Каркас T20: реализация в T22
  }
}
