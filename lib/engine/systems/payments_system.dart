import '../model/enterprise.dart';
import 'base_system.dart';

/// Подсистема 8: Платежи по календарю (аренда, коммунальные, поставщики, зарплата, налоги, кредит).
class PaymentsSystem implements SimulationSubsystem {
  const PaymentsSystem();

  @override
  String get name => 'Payments';

  @override
  void step(Enterprise enterprise, int dayIndex, int seed) {
    // Каркас T20: реализация в T27
  }
}
