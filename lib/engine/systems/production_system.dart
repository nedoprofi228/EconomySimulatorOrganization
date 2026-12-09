import 'dart:math' as math;
import '../accounting/accounts.dart';
import '../model/enterprise.dart';
import '../money.dart';
import 'base_system.dart';

/// Подсистема 4: Производство (F192: расчет выпуска, списание сырья, оприходование выпечки).
class ProductionSystem implements SimulationSubsystem {
  const ProductionSystem();

  @override
  String get name => 'Production';

  @override
  void step(Enterprise enterprise, int dayIndex, int seed) {
    enterprise.lastDailyProduction.clear();
    enterprise.dailyDefectQty.clear();

    // 1. Проверка поломок оборудования (§11.4, EVENTS.md)
    // Тестомес: "без него выпуск 0"
    if (enterprise.isEquipmentBroken('mixer')) {
      for (final p in enterprise.preset.products) {
        enterprise.lastDailyProduction[p.id] = 0;
      }
      return;
    }

    // Печь: если сломана — выпуск 0
    if (enterprise.isEquipmentBroken('oven')) {
      for (final p in enterprise.preset.products) {
        enterprise.lastDailyProduction[p.id] = 0;
      }
      return;
    }

    // Доступная мощность печи и лимит труда пекарей (из ResourcesSystem):
    final ovenCapacityAvailable = enterprise.dailyOvenCapacity;
    final laborLimitAvailable = enterprise.dailyLaborLimitMinutes;

    if (ovenCapacityAvailable <= 0 || laborLimitAvailable <= 0) {
      for (final p in enterprise.preset.products) {
        enterprise.lastDailyProduction[p.id] = 0;
      }
      return;
    }

    // 2. Расчёт требуемых ресурсов по плану производства (с учётом B2B-контрактов, F11)
    int getExtraB2bQty(String productId) {
      var extra = 0;
      for (final contract in enterprise.activeContracts) {
        if (contract.daysRemaining > 0 && contract.productId == productId) {
          extra += contract.qtyPerDay;
        }
      }
      return extra;
    }

    var totalOvenNeeded = 0.0;
    var totalLaborNeeded = 0.0;
    final totalMaterialNeeded = <String, double>{};

    for (final p in enterprise.preset.products) {
      final basePlan = enterprise.productionPlan[p.id] ?? p.dailyProductionPlan;
      final plan = basePlan + getExtraB2bQty(p.id);
      if (plan <= 0) continue;

      totalOvenNeeded += plan * p.ovenLoadingUnits;
      totalLaborNeeded += plan * p.bakerTimeMinutes;

      final norms = enterprise.preset.consumptionNorms[p.id] ?? {};
      for (final entry in norms.entries) {
        totalMaterialNeeded[entry.key] =
            (totalMaterialNeeded[entry.key] ?? 0.0) + plan * entry.value;
      }
    }

    final ovenRatio = totalOvenNeeded > 0
        ? math.min(1.0, ovenCapacityAvailable / totalOvenNeeded)
        : 1.0;
    final laborRatio = totalLaborNeeded > 0
        ? math.min(1.0, laborLimitAvailable / totalLaborNeeded)
        : 1.0;

    // Коэффициент доступности материалов
    final matRatio = <String, double>{};
    for (final entry in totalMaterialNeeded.entries) {
      final matId = entry.key;
      final needed = entry.value;
      final stock = enterprise.materialStock[matId] ?? 0.0;
      matRatio[matId] = needed > 0
          ? (stock <= 0 ? 0.0 : math.min(1.0, stock / needed))
          : 1.0;
    }

    // 3. Расчёт фактического выпуска по каждому продукту (F192)
    final actualProduction = <String, int>{};
    var anyProduced = false;

    for (final p in enterprise.preset.products) {
      final basePlan = enterprise.productionPlan[p.id] ?? p.dailyProductionPlan;
      final plan = basePlan + getExtraB2bQty(p.id);
      if (plan <= 0) {
        actualProduction[p.id] = 0;
        enterprise.lastDailyProduction[p.id] = 0;
        continue;
      }

      var bottleneck = math.min(ovenRatio, laborRatio);
      final norms = enterprise.preset.consumptionNorms[p.id] ?? {};
      for (final entry in norms.entries) {
        if (entry.value > 0) {
          final mr = matRatio[entry.key] ?? 1.0;
          if (mr < bottleneck) {
            bottleneck = mr;
          }
        }
      }

      final qty = (plan * bottleneck).floor();
      final effectiveQty = qty > 0 ? qty : 0;
      actualProduction[p.id] = effectiveQty;
      enterprise.lastDailyProduction[p.id] = effectiveQty;
      if (effectiveQty > 0) {
        anyProduced = true;
      }
    }

    if (!anyProduced) {
      return;
    }

    // 4. Списание израсходованного сырья (Дт 43 Кт 10)
    var totalMaterialCost = Money.zero;
    for (final mat in enterprise.preset.materials) {
      var consumedQty = 0.0;
      for (final p in enterprise.preset.products) {
        final qty = actualProduction[p.id] ?? 0;
        final norm = enterprise.preset.consumptionNorms[p.id]?[mat.id] ?? 0.0;
        consumedQty += qty * norm;
      }

      if (consumedQty <= 0) continue;

      final stock = enterprise.materialStock[mat.id] ?? 0.0;
      final bookVal = enterprise.materialBookValue[mat.id] ?? Money.zero;

      Money cost;
      if (consumedQty >= stock) {
        cost = bookVal;
        enterprise.materialStock[mat.id] = 0.0;
        enterprise.materialBookValue[mat.id] = Money.zero;
        if (enterprise.settings.realism.perishableMaterials) {
          enterprise.materialLots.removeWhere((l) => l.materialId == mat.id);
        }
      } else {
        final unitCostKopecks = bookVal.kopecks / stock;
        cost = Money((consumedQty * unitCostKopecks).round());
        if (cost > bookVal) cost = bookVal;
        final newStock = stock - consumedQty;
        final newBookVal = bookVal - cost;
        enterprise.materialStock[mat.id] = newStock;
        enterprise.materialBookValue[mat.id] = newBookVal;
        if (enterprise.settings.realism.perishableMaterials) {
          _consumeMaterialLotsFifo(enterprise, mat.id, consumedQty, newBookVal);
        }
      }

      totalMaterialCost += cost;
    }

    if (totalMaterialCost > Money.zero) {
      enterprise.ledger.post(
        date: enterprise.currentDate,
        debit: Account.a43,
        credit: Account.a10,
        amount: totalMaterialCost,
        description: 'Списание сырья в производство',
        tags: ['production', 'raw_materials'],
      );
    }

    // 5. Начисление переменной электроэнергии на выпечку (Дт 43 Кт 76) (§11.2, §3.7)
    final ovenCond =
        enterprise.equipmentCondition['oven'] ??
        enterprise.equipmentCondition['oven_deck'] ??
        1.0;
    final wearEnergyMult =
        (enterprise.settings.realism.realisticWearAndEvents && ovenCond < 0.75)
        ? 1.10
        : 1.0;

    var totalElectricityKWh = 0.0;
    for (final p in enterprise.preset.products) {
      final qty = actualProduction[p.id] ?? 0;
      final norm = enterprise.preset.variableElectricityNorms[p.id] ?? 0.0;
      final energyMult =
          (enterprise.energyIntensityMultipliers[p.id] ??
              enterprise.energyIntensityMultipliers['all'] ??
              1.0) *
          wearEnergyMult;
      totalElectricityKWh += qty * norm * energyMult;
    }

    final tariffMult =
        (enterprise.tariffMultipliers['energy'] ??
        enterprise.tariffMultipliers['utilities'] ??
        enterprise.tariffMultipliers['all'] ??
        1.0);
    final electricityPriceKopecks =
        enterprise.preset.variableElectricityPriceNet.kopecks * tariffMult;

    final electricityCost = Money(
      (totalElectricityKWh * electricityPriceKopecks).round(),
    );

    if (electricityCost > Money.zero) {
      enterprise.ledger.post(
        date: enterprise.currentDate,
        debit: Account.a43,
        credit: Account.a76,
        amount: electricityCost,
        description:
            'Электроэнергия на выпечку (${totalElectricityKWh.toStringAsFixed(2)} кВт·ч)',
        tags: ['production', 'electricity'],
      );

      var totalElectricityDebt = electricityCost;
      if (enterprise.settings.tax.isVatEnabled) {
        final vatAmount = electricityCost.percentBp(
          enterprise.preset.variableElectricityVatBp,
        );
        if (vatAmount > Money.zero) {
          enterprise.ledger.post(
            date: enterprise.currentDate,
            debit: Account.a18,
            credit: Account.a76,
            amount: vatAmount,
            description:
                'Входной НДС на электроэнергию (${enterprise.preset.variableElectricityVatBp ~/ 100}%)',
            tags: ['production', 'electricity', 'vat'],
          );
          totalElectricityDebt = totalElectricityDebt + vatAmount;
        }
      }

      enterprise.accruedVariableElectricity =
          enterprise.accruedVariableElectricity + totalElectricityDebt;
    }

    // 6. Оприходование готовой продукции на склад с распределением себестоимости
    final totalBatchCost = totalMaterialCost + electricityCost;

    // Веса распределения стоимости по продуктам (директ-костинг из §11.2 с учётом динамических затрат)
    final directCostKopecks = <String, int>{};
    for (final p in enterprise.preset.products) {
      var unitMatCost = 0.0;
      final norms = enterprise.preset.consumptionNorms[p.id] ?? {};
      for (final entry in norms.entries) {
        final matId = entry.key;
        final norm = entry.value;
        final stock = enterprise.materialStock[matId] ?? 0.0;
        final bookVal = enterprise.materialBookValue[matId];
        final unitPrice = (bookVal != null && stock > 0)
            ? (bookVal.kopecks / stock)
            : (enterprise.preset.materials
                  .firstWhere(
                    (m) => m.id == matId,
                    orElse: () => enterprise.preset.materials.first,
                  )
                  .priceNet
                  .kopecks
                  .toDouble());
        unitMatCost += norm * unitPrice;
      }
      final elecNorm = enterprise.preset.variableElectricityNorms[p.id] ?? 0.0;
      final energyMult =
          (enterprise.energyIntensityMultipliers[p.id] ??
              enterprise.energyIntensityMultipliers['all'] ??
              1.0) *
          wearEnergyMult;
      final elecCost = elecNorm * energyMult * electricityPriceKopecks;
      final totalUnitCost = (unitMatCost + elecCost).round();
      directCostKopecks[p.id] = totalUnitCost > 0 ? totalUnitCost : 500;
    }

    final weights = <int>[];
    final activeProducts = <String>[];
    for (final p in enterprise.preset.products) {
      final qty = actualProduction[p.id] ?? 0;
      if (qty > 0) {
        activeProducts.add(p.id);
        weights.add(qty * (directCostKopecks[p.id] ?? 500));
      }
    }

    final allocatedByProd = <String, Money>{};
    if (weights.isNotEmpty && totalBatchCost > Money.zero) {
      final allocated = totalBatchCost.allocate(weights);
      for (var i = 0; i < activeProducts.length; i++) {
        allocatedByProd[activeProducts[i]] = allocated[i];
      }
    }

    // Расчёт производственного брака при активных ролях персонала (§3.4 п. 3)
    var defectRate = 0.0;
    if (enterprise.settings.realism.activeStaffRoles) {
      final hasTechnologist = enterprise.employees.any((e) {
        final pos = e.position.toLowerCase();
        return pos.contains('технолог') || pos.contains('technologist');
      });
      if (!hasTechnologist) {
        defectRate += 0.03;
      }
      if (enterprise.bakerFatigue > 0.4) {
        defectRate += (enterprise.bakerFatigue - 0.4) * 0.08;
      }
      defectRate = defectRate.clamp(0.0, 0.20);
    }

    var totalDefectCost = Money.zero;
    for (final p in enterprise.preset.products) {
      final qty = actualProduction[p.id] ?? 0;
      if (qty <= 0) continue;

      final prodCost = allocatedByProd[p.id] ?? Money.zero;
      final defectQty = defectRate > 0.0
          ? (qty * defectRate).round().clamp(0, qty)
          : 0;
      final goodQty = qty - defectQty;

      Money defectCost = Money.zero;
      if (defectQty > 0) {
        enterprise.dailyDefectQty[p.id] = defectQty;
        defectCost = defectQty == qty
            ? prodCost
            : Money((prodCost.kopecks * (defectQty / qty)).round());
        if (defectCost > prodCost) defectCost = prodCost;
        totalDefectCost += defectCost;
      }
      final goodCost = prodCost - defectCost;

      if (goodCost > Money.zero) {
        enterprise.finishedGoodsBookValue[p.id] =
            (enterprise.finishedGoodsBookValue[p.id] ?? Money.zero) + goodCost;
      }
      if (goodQty > 0) {
        enterprise.finishedGoodsStock[p.id] =
            (enterprise.finishedGoodsStock[p.id] ?? 0) + goodQty;
        enterprise.lastDailyProduction[p.id] = goodQty;
        enterprise.monthlyProduced += goodQty;
        enterprise.monthlyProducedByProduct[p.id] =
            (enterprise.monthlyProducedByProduct[p.id] ?? 0) + goodQty;
      } else {
        enterprise.lastDailyProduction[p.id] = 0;
      }
    }

    if (totalDefectCost > Money.zero) {
      enterprise.ledger.post(
        date: enterprise.currentDate,
        debit: Account.a90Spoilage,
        credit: Account.a43,
        amount: totalDefectCost,
        description: 'Списание производственного брака выпечки',
        tags: ['spoilage', 'defect'],
      );
    }
  }

  void _consumeMaterialLotsFifo(
    Enterprise enterprise,
    String materialId,
    double consumedQty,
    Money remainingBookValue,
  ) {
    final matching =
        enterprise.materialLots
            .where((l) => l.materialId == materialId)
            .toList()
          ..sort((a, b) => a.receivedDayIndex.compareTo(b.receivedDayIndex));
    if (matching.isEmpty) return;

    var toDeduct = consumedQty;
    for (final lot in matching) {
      if (toDeduct <= 1e-9) break;
      if (lot.qty <= toDeduct + 1e-9) {
        toDeduct -= lot.qty;
        enterprise.materialLots.remove(lot);
      } else {
        lot.qty -= toDeduct;
        toDeduct = 0.0;
      }
    }

    final survivors = enterprise.materialLots
        .where((l) => l.materialId == materialId)
        .toList();
    if (survivors.isEmpty) return;
    if (survivors.length == 1) {
      survivors.first.totalCostNet = remainingBookValue;
      return;
    }
    final weights = survivors
        .map((l) => math.max(1, (l.qty * 1000).round()))
        .toList();
    final allocated = remainingBookValue.allocate(weights);
    for (var i = 0; i < survivors.length; i++) {
      survivors[i].totalCostNet = allocated[i];
    }
  }
}
