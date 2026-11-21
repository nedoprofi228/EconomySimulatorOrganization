import '../model/enterprise.dart';
import 'base_system.dart';

/// Подсистема 12: Кризис (F214: прогноз кассового разрыва на 30 дней, просрочки, крах).
class CrisisSystem implements SimulationSubsystem {
  const CrisisSystem();

  @override
  String get name => 'Crisis';

  @override
  void step(Enterprise enterprise, int dayIndex, int seed) {
    // Каркас T20: реализация в T31
  }
}
