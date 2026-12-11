import 'dart:math' as math;

import '../calendar.dart';
import '../decisions/decision.dart';
import '../model/enterprise.dart';
import '../model/supply_rule.dart';
import '../money.dart';

/// Состояние запаса сырья на конкретный день прогноза (U01).
enum SupplyDayHealth {
  /// Запас выше точки заказа (ROP), всё в порядке.
  ok,

  /// Запас опустился ниже точки заказа (ROP), требуется поставка.
  belowRop,

  /// Запас исчерпан (0 или меньше), остановка производства (простой).
  stockout,
}

/// Прогноз состояния сырья на конкретный день горизонта (U01).
class MaterialForecastDay {
  /// Календарная дата дня прогноза.
  final SimDate date;

  /// Смещение в днях от текущей даты (0..horizonDays-1).
  final int dayOffset;

  /// Ожидаемый остаток на конец дня (в единицах материала, >= 0).
  final double projectedStockEnd;

  /// Объём поступлений сырья в этот день (фактические + запланированные заказы).
  final double incomingQty;

  /// Размещается ли в этот день новый автоматический/плановый заказ.
  final bool isOrderPlaced;

  /// Индикатор здоровья запаса на конец дня.
  final SupplyDayHealth health;

  const MaterialForecastDay({
    required this.date,
    required this.dayOffset,
    required this.projectedStockEnd,
    required this.incomingQty,
    required this.isOrderPlaced,
    required this.health,
  });

  @override
  String toString() =>
      'MaterialForecastDay(+$dayOffset d: ${date.day}.${date.month}, stock: $projectedStockEnd, in: $incomingQty, ordered: $isOrderPlaced, $health)';
}

/// Полный аналитический прогноз обеспечения материалом на 14 дней (U01).
class MaterialSupplyForecast {
  /// Идентификатор материала (например, 'flour', 'butter').
  final String materialId;

  /// Русское наименование материала.
  final String materialName;

  /// Единица измерения (кг, шт.).
  final String unit;

  /// Текущий физический остаток на складе на утро текущего дня.
  final double currentStock;

  /// Суммарный объём уже оформленных, но ещё не доставленных заказов (в пути).
  final double onOrderQty;

  /// Среднесуточный расход материала по текущему плану производства.
  final double dailyConsumption;

  /// Точка заказа (ROP) = (deliveryDays + safetyDays) * dailyConsumption.
  final double rop;

  /// На сколько дней хватит текущего остатка на складе без учёта новых поставок.
  final double daysOfCurrentStock;

  /// Ближайшая дата фактической доставки оформленного заказа (null, если заказов в пути нет).
  final SimDate? nearestDeliveryDate;

  /// Через сколько дней наступит обнуление запаса (null, если за горизонт запасы не обнулятся).
  final int? daysUntilStockout;

  /// Точная дата обнуления запаса (null, если обнуления нет).
  final SimDate? stockoutDate;

  /// Оценка суточной потери маржинального дохода по зависимым продуктам при обнулении этого сырья.
  final Money dailyMarginAtRisk;

  /// Действующее эффективное правило поставки для этого материала.
  final SupplyRule effectiveRule;

  /// Посуточная детализация на весь горизонт (по умолчанию 14 дней).
  final List<MaterialForecastDay> days;

  const MaterialSupplyForecast({
    required this.materialId,
    required this.materialName,
    required this.unit,
    required this.currentStock,
    required this.onOrderQty,
    required this.dailyConsumption,
    required this.rop,
    required this.daysOfCurrentStock,
    this.nearestDeliveryDate,
    this.daysUntilStockout,
    this.stockoutDate,
    required this.dailyMarginAtRisk,
    required this.effectiveRule,
    required this.days,
  });

  /// Есть ли риск просадки ниже нуля в течение горизонта прогноза.
  bool get hasStockoutRisk => stockoutDate != null;

  @override
  String toString() =>
      'MaterialSupplyForecast($materialName: stock=$currentStock $unit, ROP=$rop, stockout=${stockoutDate != null ? "через $daysUntilStockout дн." : "нет"})';
}

/// Строит детерминированный прогноз запасов сырья на [horizonDays] дней (U01).
///
/// Учитывает:
/// - текущий остаток на складе [enterprise.materialStock];
/// - уже оформленные заказы [enterprise.orders] с их датами доставки;
/// - производственный план (или [overridePlans]) и активные B2B-контракты;
/// - действующие правила поставок [SupplyRule] (или [overrideRules] / [overrideAutoOrder]);
/// - виртуальное размещение автозаказов по правилам ROP или расписанию.
List<MaterialSupplyForecast> buildSupplyForecast({
  required Enterprise enterprise,
  int horizonDays = 14,
  Map<String, int>? overridePlans,
  Map<String, SupplyRule>? overrideRules,
  bool? overrideAutoOrder,
  List<Decision>? pendingDecisions,
}) {
  final result = <MaterialSupplyForecast>[];

  // Извлекаем отложенные решения по снабжению (заказы и правила на следующий день)
  bool? pendingAutoOrder;
  final pendingRules = <String, SupplyRule>{};
  final pendingOrderDecisions = <OrderMaterial>[];
  if (pendingDecisions != null) {
    for (final d in pendingDecisions) {
      if (d is ToggleAutoOrder) {
        pendingAutoOrder = d.isEnabled;
      } else if (d is SetSupplyRule) {
        pendingRules[d.rule.materialId] = d.rule;
      } else if (d is OrderMaterial) {
        pendingOrderDecisions.add(d);
      }
    }
  }
  final effectiveOverrideAutoOrder = overrideAutoOrder ?? pendingAutoOrder;

  // Вспомогательная функция расчёта B2B объёма для дня со смещением dayOffset
  int getExtraB2bQty(String productId, int dayOffset) {
    var extra = 0;
    for (final contract in enterprise.activeContracts) {
      if (contract.daysRemaining > dayOffset &&
          contract.productId == productId) {
        extra += contract.qtyPerDay;
      }
    }
    return extra;
  }

  for (final material in enterprise.preset.materials) {
    // 1. Определение эффективного правила
    SupplyRule effectiveRule;
    if (overrideRules != null && overrideRules.containsKey(material.id)) {
      effectiveRule = overrideRules[material.id]!;
    } else if (pendingRules.containsKey(material.id)) {
      effectiveRule = pendingRules[material.id]!;
    } else if (effectiveOverrideAutoOrder != null) {
      if (effectiveOverrideAutoOrder) {
        effectiveRule =
            enterprise.supplyRules[material.id] ??
            SupplyRule(
              materialId: material.id,
              mode: SupplyMode.autoRop,
              safetyDays: 2,
              targetDays: 7,
            );
      } else {
        final existing = enterprise.supplyRules[material.id];
        if (existing != null && existing.mode == SupplyMode.manual) {
          effectiveRule = existing;
        } else {
          effectiveRule = SupplyRule(
            materialId: material.id,
            mode: SupplyMode.manual,
          );
        }
      }
    } else {
      effectiveRule = enterprise.effectiveSupplyRule(material.id);
    }

    // 2. Функция суточного потребления материала на конкретный день прогноза
    double getDayConsumption(int dayOffset) {
      var total = 0.0;
      for (final product in enterprise.preset.products) {
        final basePlan =
            overridePlans?[product.id] ??
            enterprise.productionPlan[product.id] ??
            product.dailyProductionPlan;
        final plan = basePlan + getExtraB2bQty(product.id, dayOffset);
        final norms = enterprise.preset.consumptionNorms[product.id] ?? {};
        final norm = norms[material.id] ?? 0.0;
        total += plan * norm;
      }
      return total;
    }

    final supplierId = enterprise.switchedSuppliers[material.id] ?? material.id;
    final effectiveDeliveryDays = supplierId == 'agro_kombinat'
        ? 3
        : material.deliveryDays;
    final baseDailyConsumption = getDayConsumption(0);
    final rop =
        (effectiveDeliveryDays + effectiveRule.safetyDays) *
        baseDailyConsumption;
    final currentStock = enterprise.materialStock[material.id] ?? 0.0;
    var onOrderQty = enterprise.materialOnOrder(material.id);
    final daysOfCurrentStock = baseDailyConsumption > 0
        ? (currentStock / baseDailyConsumption)
        : 999.0;

    // 3. Оценка потерь маржинального дохода при остановке выпуска зависимых изделий
    var marginAtRiskByn = 0.0;
    final effectiveProductVatBp = enterprise.settings.tax.effectiveVatEnabled
        ? enterprise.preset.productVatRateBp
        : 0;
    for (final product in enterprise.preset.products) {
      final norms = enterprise.preset.consumptionNorms[product.id] ?? {};
      final norm = norms[material.id] ?? 0.0;
      if (norm > 0) {
        final plan =
            (overridePlans?[product.id] ??
                enterprise.productionPlan[product.id] ??
                product.dailyProductionPlan) +
            getExtraB2bQty(product.id, 0);
        final priceGross =
            enterprise.retailPrices[product.id] ?? product.retailPriceWithVat;
        final priceNet = effectiveProductVatBp > 0
            ? priceGross.netFromGross(effectiveProductVatBp).toByn()
            : priceGross.toByn();
        final unitVarCost = enterprise.preset.directCostPerUnit(product);
        final unitMargin = math.max(0.0, priceNet - unitVarCost);
        marginAtRiskByn += plan * unitMargin;
      }
    }
    final dailyMarginAtRisk = Money.fromByn(marginAtRiskByn);

    // 4. Сбор уже существующих заказов в пути + оформленных на следующий день
    final incomingByDay = <int, double>{};
    SimDate? nearestDeliveryDate;

    for (final order in enterprise.orders) {
      if (order.materialId == material.id && !order.isDelivered) {
        if (nearestDeliveryDate == null ||
            order.deliveryDate.compareTo(nearestDeliveryDate) < 0) {
          if (order.deliveryDate.compareTo(enterprise.currentDate) >= 0) {
            nearestDeliveryDate = order.deliveryDate;
          }
        }
        final offset =
            order.deliveryDate.dayIndex - enterprise.currentDate.dayIndex;
        if (offset <= 0) {
          incomingByDay[0] = (incomingByDay[0] ?? 0.0) + order.quantity;
        } else {
          incomingByDay[offset] =
              (incomingByDay[offset] ?? 0.0) + order.quantity;
        }
      }
    }

    for (final pending in pendingOrderDecisions) {
      if (pending.materialId != material.id || pending.quantity <= 0) continue;
      final applyDate = pending.date.compareTo(enterprise.currentDate) >= 0
          ? pending.date.addDays(1)
          : enterprise.currentDate;
      final deliveryDate = applyDate.addDays(effectiveDeliveryDays);
      final offset = deliveryDate.dayIndex - enterprise.currentDate.dayIndex;
      final clampedOffset = offset < 0 ? 0 : offset;
      incomingByDay[clampedOffset] =
          (incomingByDay[clampedOffset] ?? 0.0) + pending.quantity;
      onOrderQty += pending.quantity;
      if (nearestDeliveryDate == null ||
          deliveryDate.compareTo(nearestDeliveryDate) < 0) {
        nearestDeliveryDate = deliveryDate;
      }
    }

    // 5. Моделирование горизонта
    var simStock = currentStock;
    int? scheduledLastDay = effectiveRule.lastScheduledOrderDayIndex;
    int? daysUntilStockout;
    SimDate? stockoutDate;
    final days = <MaterialForecastDay>[];

    for (var d = 0; d < horizonDays; d++) {
      final dayDate = enterprise.currentDate.addDays(d);
      final currentDayIndex = enterprise.dayIndex + d;

      // 1) Поступление заказов
      final incomingQty = incomingByDay[d] ?? 0.0;
      simStock += incomingQty;

      // 2) Моделирование автоматического правила поставки
      var isOrderPlaced = false;

      var currentOnOrder = 0.0;
      for (final entry in incomingByDay.entries) {
        if (entry.key > d) {
          currentOnOrder += entry.value;
        }
      }
      final totalAvailable = simStock + currentOnOrder;

      if (effectiveRule.mode == SupplyMode.autoRop) {
        if (totalAvailable <= rop && baseDailyConsumption > 0) {
          isOrderPlaced = true;
          double orderQty;
          if (effectiveRule.orderQuantity != null &&
              effectiveRule.orderQuantity! > 0) {
            orderQty = math.max(
              material.minBatch,
              effectiveRule.orderQuantity!,
            );
          } else {
            final targetStock = effectiveRule.targetDays * baseDailyConsumption;
            final deficit = targetStock - totalAvailable;
            orderQty = deficit > material.minBatch
                ? deficit
                : material.minBatch;
          }
          orderQty = (orderQty * 10).round() / 10.0;
          final deliveryDay = d + effectiveDeliveryDays;
          incomingByDay[deliveryDay] =
              (incomingByDay[deliveryDay] ?? 0.0) + orderQty;
        }
      } else if (effectiveRule.mode == SupplyMode.scheduled) {
        final isDue =
            scheduledLastDay == null ||
            (currentDayIndex - scheduledLastDay) >= effectiveRule.intervalDays;
        if (isDue) {
          isOrderPlaced = true;
          var orderQty = math.max(
            material.minBatch,
            effectiveRule.orderQuantity ?? material.minBatch,
          );
          orderQty = (orderQty * 10).round() / 10.0;
          final deliveryDay = d + effectiveDeliveryDays;
          incomingByDay[deliveryDay] =
              (incomingByDay[deliveryDay] ?? 0.0) + orderQty;
          scheduledLastDay = currentDayIndex;
        }
      }

      // 3) Суточное списание
      final dayConsumption = getDayConsumption(d);
      final endStockRaw = simStock - dayConsumption;

      // Суммарный объём уже заказанного сырья, которое приедет после дня d
      var futureOnOrder = 0.0;
      for (final entry in incomingByDay.entries) {
        if (entry.key > d) {
          futureOnOrder += entry.value;
        }
      }

      // 4..6) Определение здоровья остатка
      SupplyDayHealth health;
      if (dayConsumption > 0 && endStockRaw < -1e-6) {
        health = SupplyDayHealth.stockout;
        if (daysUntilStockout == null) {
          daysUntilStockout = d;
          stockoutDate = dayDate;
        }
        simStock = 0.0;
      } else if (dayConsumption > 0 && (endStockRaw + futureOnOrder) <= rop) {
        health = SupplyDayHealth.belowRop;
        simStock = endStockRaw <= 0 ? 0.0 : (endStockRaw * 10).round() / 10.0;
      } else {
        health = SupplyDayHealth.ok;
        simStock = endStockRaw <= 0 ? 0.0 : (endStockRaw * 10).round() / 10.0;
      }

      final projectedStockEnd = endStockRaw <= 0
          ? 0.0
          : ((endStockRaw * 10).round() / 10.0);

      days.add(
        MaterialForecastDay(
          date: dayDate,
          dayOffset: d,
          projectedStockEnd: projectedStockEnd,
          incomingQty: (incomingQty * 10).round() / 10.0,
          isOrderPlaced: isOrderPlaced,
          health: health,
        ),
      );
    }

    result.add(
      MaterialSupplyForecast(
        materialId: material.id,
        materialName: material.name,
        unit: material.unit,
        currentStock: currentStock,
        onOrderQty: onOrderQty,
        dailyConsumption: (baseDailyConsumption * 10).round() / 10.0,
        rop: (rop * 10).round() / 10.0,
        daysOfCurrentStock: (daysOfCurrentStock * 10).round() / 10.0,
        nearestDeliveryDate: nearestDeliveryDate,
        daysUntilStockout: daysUntilStockout,
        stockoutDate: stockoutDate,
        dailyMarginAtRisk: dailyMarginAtRisk,
        effectiveRule: effectiveRule,
        days: days,
      ),
    );
  }

  return result;
}
