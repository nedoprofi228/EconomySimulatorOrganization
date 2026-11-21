import '../model/enterprise.dart';
import 'base_system.dart';
import 'depreciation_system.dart';
import 'payroll_system.dart';

/// Подсистема 9: Начисления (проценты по кредиту F207, зарплата, взносы, амортизация в конце месяца).
class AccrualsSystem implements SimulationSubsystem {
  final PayrollSystem payrollSystem;
  final DepreciationSystem depreciationSystem;

  const AccrualsSystem({
    this.payrollSystem = const PayrollSystem(),
    this.depreciationSystem = const DepreciationSystem(),
  });

  @override
  String get name => 'Accruals';

  @override
  void step(Enterprise enterprise, int dayIndex, int seed) {
    // 1. Начисление заработной платы, взносов и удержание налогов (§5, T24)
    payrollSystem.processAccruals(enterprise, dayIndex, seed);

    // 2. Начисление амортизации основных средств (§6, §11.4, T26)
    depreciationSystem.processDepreciation(enterprise);

    // 3. Прочие начисления (T27, T28, T29)
  }
}
