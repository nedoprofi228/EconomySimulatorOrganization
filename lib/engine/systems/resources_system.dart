import 'dart:math' as math;

import '../model/enterprise.dart';
import '../rng.dart';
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

    final activeStaffRoles = enterprise.settings.realism.activeStaffRoles;

    if (activeStaffRoles) {
      // В начале оценки нового рабочего дня уменьшаем оставшиеся дни вчерашних больничных
      for (final emp in enterprise.employees) {
        if (emp.sickDaysRemaining > 0) {
          emp.sickDaysRemaining--;
        }
      }

      // Вероятность внезапного больничного пекаря (3–5 дней) от усталости (§3.4)
      final rng = Rng.forDay(seed, dayIndex, 'staff_sick');
      final sickProb =
          0.002 + 0.015 * enterprise.bakerFatigue * enterprise.bakerFatigue;
      for (final baker in bakers) {
        if (baker.sickDaysRemaining == 0 && rng.chance(sickProb)) {
          baker.sickDaysRemaining = 3 + rng.nextInt(3);
        }
      }
    }

    var effectiveBakersCount = 0.0;
    for (final baker in bakers) {
      if (activeStaffRoles) {
        if (baker.sickDaysRemaining > 0) {
          continue; // на больничном сегодня
        }
        if ((dayIndex - baker.hiredDayIndex) < 14) {
          effectiveBakersCount += 0.75; // период адаптации новичка 14 дней
        } else {
          effectiveBakersCount += 1.0;
        }
      } else {
        effectiveBakersCount += 1.0;
      }
    }

    final bakersOnShift = effectiveBakersCount / 2.0;

    final bonus =
        enterprise.laborCapacityBonuses['Пекарь'] ??
        enterprise.laborCapacityBonuses['пекарь'] ??
        enterprise.laborCapacityBonuses['baker'] ??
        enterprise.laborCapacityBonuses['all'] ??
        1.0;
    final productivity = bonus * enterprise.laborProductivityMultiplier;

    enterprise.dailyLaborLimitMinutes = bakersOnShift * 660.0 * productivity;

    if (activeStaffRoles) {
      // Расчёт требуемого времени пекарей для обновления накопленной усталости (§3.4)
      var neededMinutes = 0.0;
      for (final p in enterprise.preset.products) {
        var extraB2b = 0;
        for (final c in enterprise.activeContracts) {
          if (c.daysRemaining > 0 && c.productId == p.id) {
            extraB2b += c.qtyPerDay;
          }
        }
        final plan =
            (enterprise.productionPlan[p.id] ?? p.dailyProductionPlan) +
            extraB2b;
        if (plan > 0) {
          neededMinutes += plan * p.bakerTimeMinutes;
        }
      }

      final loadRatio = enterprise.dailyLaborLimitMinutes > 0
          ? neededMinutes / enterprise.dailyLaborLimitMinutes
          : (neededMinutes > 0 ? 1.5 : 0.0);
      if (loadRatio > 0.90) {
        enterprise.bakerFatigue = math.min(1.0, enterprise.bakerFatigue + 0.03);
      } else if (loadRatio <= 0.85) {
        enterprise.bakerFatigue = math.max(0.0, enterprise.bakerFatigue - 0.04);
      }

      // Роль уборщика и санитарный индекс (§3.4 п. 5)
      final hasActiveCleaner = enterprise.employees.any((e) {
        final pos = e.position.toLowerCase();
        final id = e.id.toLowerCase();
        final isCleaner =
            pos.contains('уборщ') ||
            pos.contains('cleaner') ||
            id.contains('cleaner');
        return isCleaner && e.sickDaysRemaining == 0;
      });
      if (hasActiveCleaner) {
        enterprise.sanitationScore = math.min(
          1.0,
          enterprise.sanitationScore + 0.03,
        );
      } else {
        enterprise.sanitationScore = math.max(
          0.4,
          enterprise.sanitationScore - 0.025,
        );
      }
    }
  }
}
