import '../model/enterprise.dart';
import 'base_system.dart';

/// Подсистема 6: Продажи (F195: продажи со склада, выручка, НДС, себестоимость, касса/карта).
class SalesSystem implements SimulationSubsystem {
  const SalesSystem();

  @override
  String get name => 'Sales';

  @override
  void step(Enterprise enterprise, int dayIndex, int seed) {
    // Каркас T20: реализация в T23
  }
}
