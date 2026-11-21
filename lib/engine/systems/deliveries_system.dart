import '../model/enterprise.dart';
import 'base_system.dart';

/// Подсистема 2: Поставки (оприходование прибывшего сырья, входной НДС, долг поставщику).
class DeliveriesSystem implements SimulationSubsystem {
  const DeliveriesSystem();

  @override
  String get name => 'Deliveries';

  @override
  void step(Enterprise enterprise, int dayIndex, int seed) {
    // Каркас T20: реализация в T21
  }
}
