import '../decisions/decision.dart';
import '../model/enterprise.dart';
import '../model/supply_rule.dart';
import 'supply_forecast.dart';

/// Статус этапа производственного конвейера.
enum PipelineStageStatus { ok, warning, danger }

/// Сводка одного этапа «Конвейера пекарни · Сегодня».
class PipelineStageSnapshot {
  final String id;
  final String title;
  final PipelineStageStatus status;
  final String statusLabel;
  final String headline;
  final String detail;
  final String route;

  const PipelineStageSnapshot({
    required this.id,
    required this.title,
    required this.status,
    required this.statusLabel,
    required this.headline,
    required this.detail,
    required this.route,
  });
}

/// Агрегированный снимок 4 этапов конвейера пекарни на текущий день (§2.4, §3.8).
class BakeryPipelineSnapshot {
  final PipelineStageSnapshot supply;
  final PipelineStageSnapshot capacity;
  final PipelineStageSnapshot production;
  final PipelineStageSnapshot sales;

  final double ovenUtilization;
  final double ovenCondition;
  final double laborUtilization;
  final int activeCashiers;
  final int totalCashiers;
  final bool hasCleaner;
  final int totalProducedToday;
  final int totalPlannedToday;
  final int totalSoldToday;
  final int totalSpoiledToday;
  final int totalDemandToday;
  final int totalUnmetDemandToday;
  final double spoilageRatePercent;
  final String bottleneckHint;

  const BakeryPipelineSnapshot({
    required this.supply,
    required this.capacity,
    required this.production,
    required this.sales,
    required this.ovenUtilization,
    required this.ovenCondition,
    required this.laborUtilization,
    required this.activeCashiers,
    required this.totalCashiers,
    required this.hasCleaner,
    required this.totalProducedToday,
    required this.totalPlannedToday,
    required this.totalSoldToday,
    required this.totalSpoiledToday,
    required this.totalDemandToday,
    required this.totalUnmetDemandToday,
    required this.spoilageRatePercent,
    required this.bottleneckHint,
  });

  List<PipelineStageSnapshot> get stages => [
    supply,
    capacity,
    production,
    sales,
  ];
}

/// Формирует снимок 4 этапов конвейера пекарни из состояния [ent].
BakeryPipelineSnapshot buildBakeryPipeline(
  Enterprise ent, {
  List<Decision>? pendingDecisions,
}) {
  // 1. Этап «Сырьё»
  final supplyList = buildSupplyForecast(
    enterprise: ent,
    horizonDays: 14,
    pendingDecisions: pendingDecisions,
  );
  final sortedByDays = [...supplyList]
    ..sort((a, b) => a.daysOfCurrentStock.compareTo(b.daysOfCurrentStock));

  MaterialSupplyForecast? criticalMat;
  for (final item in sortedByDays) {
    if (item.dailyConsumption > 0) {
      criticalMat = item;
      break;
    }
  }
  criticalMat ??= sortedByDays.isNotEmpty ? sortedByDays.first : null;

  final hasStockoutNow = supplyList.any(
    (m) =>
        m.dailyConsumption > 0 &&
        (m.currentStock <= 0 ||
            (m.daysUntilStockout != null && m.daysUntilStockout! <= 1)),
  );
  // Предупреждение по сырью поднимаем только если:
  // 1) прогнозируется реальная просадка в течение 14 дней (hasStockoutRisk), либо
  // 2) материал на ручном управлении без заказа в пути и запас опустился ниже ROP / <= 3 дн.
  // При включённом автозаказе и отсутствии просадок штатное пополнение — это Норма.
  final hasWarningSupply = supplyList.any(
    (m) =>
        m.dailyConsumption > 0 &&
        (m.hasStockoutRisk ||
            (m.effectiveRule.mode == SupplyMode.manual &&
                m.onOrderQty <= 0 &&
                (m.daysOfCurrentStock <= 3.0 ||
                    (m.days.isNotEmpty &&
                        m.days.first.health != SupplyDayHealth.ok)))),
  );

  final supplyStatus = hasStockoutNow
      ? PipelineStageStatus.danger
      : (hasWarningSupply
            ? PipelineStageStatus.warning
            : PipelineStageStatus.ok);
  final supplyStatusLabel = switch (supplyStatus) {
    PipelineStageStatus.danger => 'Риск простоя',
    PipelineStageStatus.warning => 'Заказать',
    PipelineStageStatus.ok => 'Норма',
  };

  final topTwo = sortedByDays
      .where((m) => m.dailyConsumption > 0)
      .take(2)
      .toList();
  final supplyHeadline = topTwo.isEmpty
      ? 'Расход сырья 0'
      : topTwo
            .map((m) => '${m.materialName} ${_fmtDays(m.daysOfCurrentStock)}')
            .join(' · ');
  final supplyDetail = criticalMat == null
      ? 'Склад готов'
      : (criticalMat.hasStockoutRisk
            ? 'Узкое место: ${criticalMat.materialName} (дефицит через ${criticalMat.daysUntilStockout ?? 0} дн.)'
            : 'Крит. запас: ${criticalMat.materialName} (${_fmtDays(criticalMat.daysOfCurrentStock)})');

  final supplyStage = PipelineStageSnapshot(
    id: 'supply',
    title: 'Сырьё',
    status: supplyStatus,
    statusLabel: supplyStatusLabel,
    headline: supplyHeadline,
    detail: supplyDetail,
    route: '/simulator/management/purchases',
  );

  // 2. Этап «Мощности»
  var totalOvenNeeded = 0.0;
  var totalLaborNeeded = 0.0;
  var totalPlannedToday = 0;

  int getExtraB2bQty(String productId) {
    var extra = 0;
    for (final contract in ent.activeContracts) {
      if (contract.daysRemaining > 0 && contract.productId == productId) {
        extra += contract.qtyPerDay;
      }
    }
    return extra;
  }

  for (final p in ent.preset.products) {
    final basePlan = ent.productionPlan[p.id] ?? p.dailyProductionPlan;
    final plan = basePlan + getExtraB2bQty(p.id);
    if (plan <= 0) continue;
    totalPlannedToday += plan;
    totalOvenNeeded += plan * p.ovenLoadingUnits;
    totalLaborNeeded += plan * p.bakerTimeMinutes;
  }

  final ovenUtil = ent.dailyOvenCapacity > 0
      ? totalOvenNeeded / ent.dailyOvenCapacity
      : (totalOvenNeeded > 0 ? 1.5 : 0.0);
  final laborUtil = ent.dailyLaborLimitMinutes > 0
      ? totalLaborNeeded / ent.dailyLaborLimitMinutes
      : (totalLaborNeeded > 0 ? 1.5 : 0.0);
  final preset = ent.preset;
  final isBakery = preset.industry == 'bakery';
  final primaryMachineId = preset.primaryMachineId;
  final ovenCond =
      ent.equipmentCondition[primaryMachineId] ??
      ent.equipmentCondition['oven'] ??
      ent.equipmentCondition['oven_deck'] ??
      1.0;

  final salesKeywords = preset.salesRoleKeywords;
  final cashiers = ent.employees.where((e) {
    final pos = e.position.toLowerCase();
    final id = e.id.toLowerCase();
    for (final kw in salesKeywords) {
      if (pos.contains(kw) || id.contains(kw)) return true;
    }
    return false;
  }).length;
  final hasCleaner = ent.employees.any((e) {
    final pos = e.position.toLowerCase();
    final id = e.id.toLowerCase();
    return pos.contains('уборщ') ||
        pos.contains('cleaner') ||
        id.contains('cleaner');
  });

  final anyBroken = ent.brokenEquipment.isNotEmpty;
  final capacityStatus =
      (anyBroken ||
          ent.dailyOvenCapacity <= 0 ||
          ent.dailyLaborLimitMinutes <= 0 ||
          ovenUtil > 1.05 ||
          laborUtil > 1.05)
      ? PipelineStageStatus.danger
      : ((ovenUtil > 0.90 ||
                laborUtil > 0.90 ||
                ovenCond < 0.75 ||
                cashiers < 2)
            ? PipelineStageStatus.warning
            : PipelineStageStatus.ok);
  final capacityStatusLabel = anyBroken
      ? 'Поломка'
      : switch (capacityStatus) {
          PipelineStageStatus.danger => 'Перегруз',
          PipelineStageStatus.warning => 'Внимание',
          PipelineStageStatus.ok => 'Норма',
        };

  final machineShort = isBakery
      ? 'Печь'
      : (preset.industry == 'furniture' ? 'Станки' : 'Линии');
  final workerShort = isBakery
      ? 'Пекари'
      : (preset.industry == 'furniture' ? 'Столяры' : 'Швеи');
  final salesRoleShort = isBakery ? 'Кассиры' : 'Продажи';
  final condShort = isBakery ? 'Сост. печи' : 'Сост. оборудования';

  final capacityStage = PipelineStageSnapshot(
    id: 'capacity',
    title: 'Мощности',
    status: capacityStatus,
    statusLabel: capacityStatusLabel,
    headline:
        '$machineShort ${(ovenUtil * 100).round()}% · $workerShort ${(laborUtil * 100).round()}%',
    detail:
        '$condShort ${(ovenCond * 100).round()}% · $salesRoleShort $cashiers/2',
    route: '/simulator/management/equipment',
  );

  // 3. Этап «Выпечка / Производство»
  final totalProduced = ent.lastDailyProduction.values.fold<int>(
    0,
    (s, v) => s + v,
  );

  final productionStatus =
      (ent.dayIndex > 0 && totalPlannedToday > 0 && totalProduced == 0)
      ? PipelineStageStatus.danger
      : ((ent.dayIndex > 0 &&
                totalPlannedToday > 0 &&
                totalProduced < totalPlannedToday * 0.90)
            ? PipelineStageStatus.warning
            : PipelineStageStatus.ok);
  final productionStatusLabel = switch (productionStatus) {
    PipelineStageStatus.danger => 'Простой',
    PipelineStageStatus.warning => 'Ниже плана',
    PipelineStageStatus.ok => ent.dayIndex == 0 ? 'План' : 'В работе',
  };
  final displayedOutput = ent.dayIndex == 0 && totalProduced == 0
      ? totalPlannedToday
      : totalProduced;
  final totalDefect = ent.dailyDefectQty.values.fold<int>(0, (s, v) => s + v);
  final String productionDetail;
  if (isBakery) {
    final batonQty =
        ent.lastDailyProduction['baton'] ??
        (ent.dayIndex == 0 ? (ent.productionPlan['baton'] ?? 0) : 0);
    final bunQty =
        ent.lastDailyProduction['bun'] ??
        (ent.dayIndex == 0 ? (ent.productionPlan['bun'] ?? 0) : 0);
    final croissantQty =
        ent.lastDailyProduction['croissant'] ??
        (ent.dayIndex == 0 ? (ent.productionPlan['croissant'] ?? 0) : 0);
    productionDetail = totalDefect > 0
        ? 'Батон $batonQty · Бул. $bunQty · Круас. $croissantQty · Брак $totalDefect'
        : 'Батон $batonQty · Бул. $bunQty · Круас. $croissantQty';
  } else {
    final parts = <String>[
      for (final p in preset.products)
        '${p.name.split(' ').first} ${ent.lastDailyProduction[p.id] ?? (ent.dayIndex == 0 ? (ent.productionPlan[p.id] ?? 0) : 0)}',
    ];
    if (totalDefect > 0) parts.add('Брак $totalDefect');
    productionDetail = parts.join(' · ');
  }

  final productionStage = PipelineStageSnapshot(
    id: 'production',
    title: isBakery
        ? 'Выпечка'
        : (preset.industry == 'furniture' ? 'Сборка' : 'Пошив'),
    status: productionStatus,
    statusLabel: productionStatusLabel,
    headline: '$displayedOutput шт./день',
    detail: productionDetail,
    route: '/simulator/management',
  );

  // 4. Этап «Продажи и порча»
  final totalSold = ent.dailySales.values.fold<int>(0, (s, v) => s + v);
  final totalEveningSold = ent.dailyEveningDiscountSales.values.fold<int>(
    0,
    (s, v) => s + v,
  );
  final totalSpoiled = ent.dailySpoilage.values.fold<int>(0, (s, v) => s + v);
  final totalDemand = ent.dailyDemand.values.fold<int>(0, (s, v) => s + v);
  var totalUnmet = 0;
  for (final p in ent.preset.products) {
    final d = ent.dailyDemand[p.id] ?? 0;
    final s = ent.dailySales[p.id] ?? 0;
    final ev = ent.dailyEveningDiscountSales[p.id] ?? 0;
    final daytimeSold = s > ev ? s - ev : 0;
    final fallbackUnmet = d > daytimeSold ? d - daytimeSold : 0;
    final recordedUnmet = ent.dailyUnmetDemand[p.id];
    totalUnmet += (recordedUnmet != null && recordedUnmet >= fallbackUnmet)
        ? recordedUnmet
        : fallbackUnmet;
  }

  final denom = totalProduced > 0 ? totalProduced : (totalSold + totalSpoiled);
  final spoilageRate = denom > 0 ? (totalSpoiled / denom * 100.0) : 0.0;
  final unmetShare = totalDemand > 0 ? (totalUnmet / totalDemand) : 0.0;

  final salesStatus = (spoilageRate >= 10.0 || unmetShare > 0.25)
      ? PipelineStageStatus.danger
      : ((spoilageRate > 6.0 || unmetShare > 0.15)
            ? PipelineStageStatus.warning
            : PipelineStageStatus.ok);

  final String salesStatusLabel;
  if (spoilageRate > 6.0) {
    salesStatusLabel = 'Порча ${spoilageRate.round()}%';
  } else if (unmetShare > 0.15 && totalUnmet > 0) {
    salesStatusLabel = 'Дефицит −$totalUnmet шт.';
  } else {
    salesStatusLabel = 'Норма';
  }

  final salesDetail = totalUnmet > 0
      ? 'Спрос $totalDemand · Упущено $totalUnmet'
      : (denom > 0
            ? 'Порча ${spoilageRate.toStringAsFixed(1).replaceAll('.', ',')}%'
            : 'Ожидается запуск дня');

  final salesHeadline = totalEveningSold > 0
      ? 'Продано $totalSold (уценка $totalEveningSold) · Списано $totalSpoiled'
      : 'Продано $totalSold · Списано $totalSpoiled';

  final salesStage = PipelineStageSnapshot(
    id: 'sales',
    title: 'Продажи и порча',
    status: salesStatus,
    statusLabel: salesStatusLabel,
    headline: salesHeadline,
    detail: salesDetail,
    route: '/simulator/management/prices',
  );

  // Определение главного узкого места
  var bottleneckHint = 'Сбалансировано';
  if (anyBroken) {
    bottleneckHint = 'Поломка оборудования';
  } else if (hasStockoutNow) {
    bottleneckHint = 'Сырьё: ${criticalMat?.materialName ?? ''}';
  } else if (ovenUtil > 1.0 || laborUtil > 1.0) {
    bottleneckHint = ovenUtil >= laborUtil ? 'Мощность печи' : 'Труд пекарей';
  } else if (spoilageRate > 6.0) {
    bottleneckHint = 'Высокая порча выпечки';
  } else if (unmetShare > 0.15) {
    bottleneckHint = 'Нехватка выпечки на полках';
  } else if (hasWarningSupply) {
    bottleneckHint = 'Низкий запас: ${criticalMat?.materialName ?? ''}';
  }

  return BakeryPipelineSnapshot(
    supply: supplyStage,
    capacity: capacityStage,
    production: productionStage,
    sales: salesStage,
    ovenUtilization: ovenUtil,
    ovenCondition: ovenCond,
    laborUtilization: laborUtil,
    activeCashiers: cashiers,
    totalCashiers: 2,
    hasCleaner: hasCleaner,
    totalProducedToday: totalProduced,
    totalPlannedToday: totalPlannedToday,
    totalSoldToday: totalSold,
    totalSpoiledToday: totalSpoiled,
    totalDemandToday: totalDemand,
    totalUnmetDemandToday: totalUnmet,
    spoilageRatePercent: spoilageRate,
    bottleneckHint: bottleneckHint,
  );
}

String _fmtDays(double days) {
  if (!days.isFinite) return '∞';
  if (days < 1.0) return '<1 дн.';
  return '${days.round()} дн.';
}
