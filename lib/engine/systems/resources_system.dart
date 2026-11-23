import '../model/enterprise.dart';
import 'base_system.dart';

/// Подсистема 3: Ресурсы (график смен персонала, состояние оборудования, мощность дня).
class ResourcesSystem implements SimulationSubsystem {
  const ResourcesSystem();

  @override
  String get name => 'Resources';

  @override
  void step(Enterprise enterprise, int dayIndex, int seed) {
    // 1. Суточная мощность печи (§11.2, §11.4)
    final hasMixer = enterprise.equipment.any((e) => e.id == 'mixer');
    final hasOven = enterprise.equipment.any((e) => e.id == 'oven');
    final hasProofer = enterprise.equipment.any((e) => e.id == 'proofer');

    var ovenCapacity = 660.0;
    if (!hasOven ||
        enterprise.isEquipmentBroken('oven') ||
        !hasMixer ||
        enterprise.isEquipmentBroken('mixer')) {
      ovenCapacity = 0.0;
    } else {
      final ovenMult =
          (enterprise.equipmentCapacityMultipliers['oven'] ??
          enterprise.equipmentCapacityMultipliers['all'] ??
          1.0);
      ovenCapacity *= ovenMult;

      if (!hasProofer || enterprise.isEquipmentBroken('proofer')) {
        ovenCapacity *= 0.5;
      } else {
        ovenCapacity *=
            (enterprise.equipmentCapacityMultipliers['proofer'] ?? 1.0);
      }
    }
    enterprise.dailyOvenCapacity = ovenCapacity;

    // 2. Суточный лимит фонда труда пекарей (§11.5)
    final bakers = enterprise.employees.where((e) {
      final pos = e.position.toLowerCase();
      final id = e.id.toLowerCase();
      return pos == 'пекарь' || pos == 'baker' || id.contains('baker');
    }).toList();

    final bakersOnShift = bakers.length / 2.0;

    final bonus =
        enterprise.laborCapacityBonuses['Пекарь'] ??
        enterprise.laborCapacityBonuses['пекарь'] ??
        enterprise.laborCapacityBonuses['baker'] ??
        enterprise.laborCapacityBonuses['all'] ??
        1.0;
    final productivity = bonus * enterprise.laborProductivityMultiplier;

    enterprise.dailyLaborLimitMinutes = bakersOnShift * 660.0 * productivity;
  }
}
