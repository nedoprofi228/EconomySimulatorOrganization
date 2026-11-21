import '../model/enterprise.dart';
import 'base_system.dart';

/// Подсистема 7: Списание (порча непроданной скоропортящейся продукции).
class SpoilageSystem implements SimulationSubsystem {
  const SpoilageSystem();

  @override
  String get name => 'Spoilage';

  @override
  void step(Enterprise enterprise, int dayIndex, int seed) {
    // Каркас T20: реализация в T23
  }
}
