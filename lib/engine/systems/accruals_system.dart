import '../model/enterprise.dart';
import 'base_system.dart';
import 'payroll_system.dart';

/// Подсистема 9: Начисления (проценты по кредиту F207, зарплата, взносы, амортизация в конце месяца).
class AccrualsSystem implements SimulationSubsystem {
  const AccrualsSystem();

  @override
  String get name => 'Accruals';

  @override
  void step(Enterprise enterprise, int dayIndex, int seed) {
    // 1. Начисление заработной платы, взносов и удержание налогов (§5, T24)
    const PayrollSystem().processAccruals(enterprise, dayIndex, seed);

    // 2. Прочие начисления (T26, T27, T28, T29)
  }
}
