import '../model/enterprise.dart';
import 'base_system.dart';

/// Подсистема 9: Начисления (проценты по кредиту F207, зарплата, взносы, амортизация в конце месяца).
class AccrualsSystem implements SimulationSubsystem {
  const AccrualsSystem();

  @override
  String get name => 'Accruals';

  @override
  void step(Enterprise enterprise, int dayIndex, int seed) {
    // Каркас T20: реализация в T26, T28, T29
  }
}
