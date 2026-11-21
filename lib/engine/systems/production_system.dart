import '../model/enterprise.dart';
import 'base_system.dart';

/// Подсистема 4: Производство (F192: расчет выпуска, списание сырья, оприходование выпечки).
class ProductionSystem implements SimulationSubsystem {
  const ProductionSystem();

  @override
  String get name => 'Production';

  @override
  void step(Enterprise enterprise, int dayIndex, int seed) {
    // Каркас T20: реализация в T22
  }
}
