import '../model/enterprise.dart';
import 'base_system.dart';

/// Подсистема 10: Износ оборудования (F215: износ, ТО, поломки).
class EquipmentWearSystem implements SimulationSubsystem {
  const EquipmentWearSystem();

  @override
  String get name => 'EquipmentWear';

  @override
  void step(Enterprise enterprise, int dayIndex, int seed) {
    // Каркас T20: реализация в T29
  }
}
