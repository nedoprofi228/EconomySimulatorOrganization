import '../model/enterprise.dart';
import 'base_system.dart';
import 'tax_system.dart';

/// Подсистема 13: Конец месяца (закрытие счетов 90/91 -> 99, налог на прибыль, отчёт).
class MonthCloseSystem implements SimulationSubsystem {
  const MonthCloseSystem();

  @override
  String get name => 'MonthClose';

  @override
  void step(Enterprise enterprise, int dayIndex, int seed) {
    // 1. Зачёт входного НДС и начисление налога на прибыль за квартал (§3, §4, T25)
    const TaxSystem().processQuarterAccruals(enterprise, dayIndex, seed);

    // 2. Реформация счетов 90/91 -> 99, отчёт, снимок (T29)
  }
}
