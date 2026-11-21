import '../model/enterprise.dart';
import 'base_system.dart';

/// Подсистема 13: Конец месяца (закрытие счетов 90/91 -> 99, налог на прибыль, отчёт).
class MonthCloseSystem implements SimulationSubsystem {
  const MonthCloseSystem();

  @override
  String get name => 'MonthClose';

  @override
  void step(Enterprise enterprise, int dayIndex, int seed) {
    // Каркас T20: реализация в T32
  }
}
