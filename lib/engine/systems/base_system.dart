import '../model/enterprise.dart';

/// Базовый интерфейс подсистемы дневного шага симуляции (ARCHITECTURE.md §5).
abstract class SimulationSubsystem {
  String get name;
  void step(Enterprise enterprise, int dayIndex, int seed);
}
