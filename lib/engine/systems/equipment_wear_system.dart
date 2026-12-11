import 'dart:math';

import '../accounting/accounts.dart';
import '../formulas/fixed_assets.dart';
import '../model/enterprise.dart';
import '../model/obligation.dart';
import '../money.dart';
import '../rng.dart';
import 'base_system.dart';

/// Подсистема 10: Износ оборудования (F215: износ, ТО, поломки F216 из потока breakdowns).
class EquipmentWearSystem implements SimulationSubsystem {
  /// Немеханическое пассивное оборудование, не подверженное аварийным поломкам.
  static const Set<String> _nonBreakdownEquipmentIds = {
    'furniture',
    'furniture_racks',
    'shop_furniture',
    'oven_upgrade',
  };

  static bool _isNonBreakdownEquipment(String id) {
    return _nonBreakdownEquipmentIds.contains(id) ||
        id.startsWith('building_') ||
        id.startsWith('storage_') ||
        id.startsWith('showcase_');
  }

  const EquipmentWearSystem();

  @override
  String get name => 'EquipmentWear';

  @override
  void step(
    Enterprise enterprise,
    int dayIndex,
    int seed, {
    bool deferOvenRepair = false,
    bool allowRandomBreakdowns = true,
  }) {
    // 1. Расчёт суточной загрузки ключевого оборудования для определения интенсивности износа (§6, §11.4)
    var totalOvenNeeded = 0.0;
    for (final p in enterprise.preset.products) {
      final actualProduced = enterprise.lastDailyProduction[p.id] ?? 0;
      totalOvenNeeded += actualProduced * p.ovenLoadingUnits;
    }
    final totalCap = enterprise.totalNominalMachineCapacity > 0
        ? enterprise.totalNominalMachineCapacity
        : 660.0;
    final ovenLoadRatio = totalOvenNeeded / totalCap;

    // Плановое ТО восстанавливает +0.05 раз в месяц 20-го числа (§6, §11.6)
    final isMaintenanceDay = enterprise.currentDate.day == 20;

    // 2. Обновление суточного износа оборудования (F215) до проверки поломок
    final primaryMachineId = enterprise.preset.primaryMachineId;
    for (final eq in enterprise.equipment) {
      if (eq.id.startsWith('building_')) continue;
      final isPrimaryOrExtraCapacity =
          eq.id == primaryMachineId || eq.capacityBonusUnits > 0.0;
      final loadRatio = isPrimaryOrExtraCapacity ? ovenLoadRatio : 0.8;
      final dailyWear = calculateDailyEquipmentWear(loadRatio: loadRatio);
      final currentCond = enterprise.equipmentCondition[eq.id] ?? 1.0;

      final updatedCond = updateEquipmentCondition(
        initialCondition: currentCond,
        dailyWear: dailyWear,
      ).valueOrThrow;

      enterprise.equipmentCondition[eq.id] = updatedCond;
    }

    // 3. Обработка текущих ремонтов и проверка поломок (F216) из потока breakdowns
    final rng = Rng.forDay(seed, dayIndex, 'breakdowns');

    for (final eq in enterprise.equipment) {
      if (enterprise.brokenEquipment.contains(eq.id)) {
        // Оборудование уже на ремонте: уменьшаем оставшиеся дни
        final daysLeft = enterprise.equipmentRepairDays[eq.id] ?? 1;
        if (daysLeft > 1) {
          enterprise.equipmentRepairDays[eq.id] = daysLeft - 1;
        } else {
          // Ремонт завершён: оборудование возвращается в строй
          enterprise.equipmentRepairDays.remove(eq.id);
          enterprise.brokenEquipment.remove(eq.id);
          // Восстановление состояния после ремонта: целевое из RepairOrder или +0.15
          final c = enterprise.equipmentCondition[eq.id] ?? 0.8;
          final target = enterprise.equipmentRepairTargetCondition.remove(
            eq.id,
          );
          final restored = target != null
              ? max(c, target).clamp(0.0, 1.0)
              : (c + 0.15).clamp(0.0, 1.0);
          enterprise.equipmentCondition[eq.id] = restored;
        }
      } else if (allowRandomBreakdowns && !_isNonBreakdownEquipment(eq.id)) {
        // Оборудование исправно: проверяем вероятность поломки (F216)
        final cond = enterprise.equipmentCondition[eq.id] ?? 1.0;
        final prob = equipmentBreakdownProbability(
          condition: cond,
        ).valueOrThrow;

        if (rng.chance(prob)) {
          // Произошла поломка оборудования!
          enterprise.brokenEquipment.add(eq.id);
          final duration = 1 + rng.nextInt(3); // 1..3 дня простоя (§6)
          enterprise.equipmentRepairDays[eq.id] = duration;

          // Стоимость ремонта 500..2000 Br (F216, §6)
          final repairCostKopecks = 50000 + rng.nextInt(150001);
          final repairCost = Money(repairCostKopecks);

          // Если в этот же день сработает событие поломки ключевого станка (E04/F02/T02),
          // расходы и способ ремонта определяет выбор игрока (исключаем двойное списание).
          if (eq.id == primaryMachineId && deferOvenRepair) {
            continue;
          }

          // Проводки расходов на ремонт (§6: ремонт — расход периода): Дт 26 Кт 76
          enterprise.ledger.post(
            date: enterprise.currentDate,
            debit: Account.a26,
            credit: Account.a76,
            amount: repairCost,
            description: 'Ремонт оборудования (${eq.name}): затраты',
            tags: ['repair', eq.id],
          );
          if (enterprise.availableCash >= repairCost) {
            enterprise.ledger.post(
              date: enterprise.currentDate,
              debit: Account.a76,
              credit: Account.a51,
              amount: repairCost,
              description: 'Оплата ремонта оборудования (${eq.name})',
              tags: ['repair', 'payment', eq.id],
            );
          } else {
            enterprise.obligations.add(
              Obligation(
                id: 'repair_${eq.id}_${enterprise.currentDate.year}_${enterprise.currentDate.month}_${enterprise.currentDate.day}',
                description: 'Оплата ремонта оборудования (${eq.name})',
                type: ObligationType.maintenance,
                dueDate: enterprise.currentDate,
                originalAmount: repairCost,
              ),
            );
          }
        }
      }
    }

    // 4. Плановое ТО 20-го числа: +0.05 (textbook) или +0.025 (realisticWearAndEvents)
    if (isMaintenanceDay) {
      final restoration = enterprise.settings.realism.realisticWearAndEvents
          ? 0.025
          : 0.05;
      for (final eq in enterprise.equipment) {
        if (enterprise.brokenEquipment.contains(eq.id)) continue;
        final isMaintenanceEnabled =
            (enterprise.equipmentMaintenanceEnabled['all'] ?? true) &&
            (enterprise.equipmentMaintenanceEnabled[eq.id] ?? true);
        if (!isMaintenanceEnabled) continue;

        final currentCond = enterprise.equipmentCondition[eq.id] ?? 1.0;
        enterprise.equipmentCondition[eq.id] = updateEquipmentCondition(
          initialCondition: currentCond,
          dailyWear: 0.0,
          repairRestoration: restoration,
        ).valueOrThrow;
      }
    }
  }
}
