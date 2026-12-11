import 'dart:math' as math;
import '../accounting/accounts.dart';
import '../model/employee.dart';
import '../model/enterprise.dart';
import '../model/equipment.dart';
import '../model/expansion.dart';
import '../model/supply_rule.dart';
import '../money.dart';
import 'base_system.dart';
import 'payroll_system.dart';
import 'tax_system.dart';

/// Подсистема 1: Начало дня (применение решений, отложенных эффектов, инфляция, наём и автозаказ сырья).
class DayStartSystem implements SimulationSubsystem {
  const DayStartSystem();

  @override
  String get name => 'DayStart';

  @override
  void step(Enterprise enterprise, int dayIndex, int seed) {
    // 1. Сброс годовой базы налогов 1 января нового года (§4, §5.2)
    if (enterprise.currentDate.month == 1 &&
        enterprise.currentDate.day == 1 &&
        dayIndex > 0) {
      const PayrollSystem().resetYearlyTaxBase(enterprise);
      const TaxSystem().resetYearlyTaxBase(enterprise);
    }

    // 2. Ежемесячная инфляция 1-го числа месяца (§1, §10, F03)
    if (enterprise.currentDate.day == 1) {
      final monthsElapsed =
          (enterprise.currentDate.year - 2026) * 12 +
          (enterprise.currentDate.month - 1);
      if (monthsElapsed <= 0) {
        enterprise.inflationMultiplier = 1.0;
      } else {
        final rate = enterprise.settings.simulation.purchaseInflationYearly;
        enterprise.inflationMultiplier = math
            .pow(1.0 + rate, monthsElapsed / 12.0)
            .toDouble();
      }
    }

    // 3. Активация отложенного найма сотрудников (выход на работу через 7 дней, §5.4, F04)
    if (enterprise.pendingHires.isNotEmpty) {
      final ready = enterprise.pendingHires
          .where((h) => h.startDate.compareTo(enterprise.currentDate) <= 0)
          .toList();
      for (final h in ready) {
        enterprise.employees.add(
          EmployeeState(
            id: 'emp_${enterprise.nextEmployeeId++}',
            position: h.position,
            monthlySalary: h.monthlySalary,
            schedule: h.schedule,
            departmentAccountCode: h.departmentAccountCode,
            hiredDayIndex: dayIndex,
          ),
        );
      }
      enterprise.pendingHires.removeWhere((h) => ready.contains(h));
    }

    // 3б. Ввод в эксплуатацию завершённых инвестиционных проектов (сч. 08 → 01, помещения и филиалы)
    if (enterprise.pendingInvestments.isNotEmpty) {
      _commissionReadyInvestments(enterprise);
    }

    // 4. Списание просроченных партий скоропортящегося сырья (§3.5)
    if (enterprise.settings.realism.perishableMaterials) {
      _expirePerishableLots(enterprise, dayIndex);
    }

    _processSupplyRules(enterprise, dayIndex);
  }

  void _commissionReadyInvestments(Enterprise enterprise) {
    final ready = enterprise.pendingInvestments
        .where(
          (inv) => inv.completionDate.compareTo(enterprise.currentDate) <= 0,
        )
        .toList();
    if (ready.isEmpty) return;

    for (final inv in ready) {
      // Перенос капитальных вложений со сч. 08 на сч. 01 при наличии суммы ОС
      if (inv.netCost > Money.zero) {
        enterprise.ledger.post(
          date: enterprise.currentDate,
          debit: Account.a01,
          credit: Account.a08,
          amount: inv.netCost,
          description: 'Ввод ОС в эксплуатацию: ${inv.title}',
          tags: ['capex', 'commission', inv.catalogItemId],
        );
      }

      switch (inv.kind) {
        case InvestmentKind.equipment:
          final prefix = inv.equipmentIdPrefix ?? 'extra_eq';
          final eqId = '${prefix}_${enterprise.equipment.length + 1}';
          final months =
              (inv.usefulLifeYears > 0 ? inv.usefulLifeYears : 5) * 12;
          final monthlyDepr = Money((inv.netCost.kopecks / months).round());
          enterprise.equipment.add(
            EquipmentState(
              id: eqId,
              name: inv.title,
              cost: inv.netCost,
              usefulLifeYears: inv.usefulLifeYears > 0
                  ? inv.usefulLifeYears
                  : 5,
              commissionedDate: enterprise.currentDate,
              method: 'linear',
              monthlyDepreciation: monthlyDepr,
              residualValue: inv.netCost,
              debitAccountCode: inv.debitAccountCode,
              capacityBonusUnits: inv.capacityBonusUnits,
              laborProductivityBonus: inv.laborProductivityBonus,
              demandBonus: inv.demandBonus,
              warehouseBonus: inv.warehouseBonus,
            ),
          );
          enterprise.equipmentCondition[eqId] = 1.0;

        case InvestmentKind.expandRent:
          enterprise.ensurePremisesInitialized();
          final hq = enterprise.headquartersPremises;
          hq.areaSqm += inv.areaSqmDelta;
          hq.equipmentSlots += inv.equipmentSlotsDelta;
          hq.staffSlots += inv.staffSlotsDelta;
          if (!hq.isOwned) {
            hq.monthlyRentGross =
                hq.monthlyRentGross + inv.monthlyRentGrossDelta;
          }
          hq.monthlyUtilitiesExtraGross =
              hq.monthlyUtilitiesExtraGross + inv.monthlyUtilitiesGrossDelta;
          hq.demandBonusFactor += inv.demandBonus;
          hq.warehouseMultiplierBonus += inv.warehouseBonus;

        case InvestmentKind.buildOwnHq:
          enterprise.ensurePremisesInitialized();
          final hq = enterprise.headquartersPremises;
          hq.isOwned = true;
          hq.monthlyRentGross = Money.zero;
          hq.areaSqm += inv.areaSqmDelta;
          hq.equipmentSlots += inv.equipmentSlotsDelta;
          hq.staffSlots += inv.staffSlotsDelta;
          hq.monthlyUtilitiesExtraGross =
              hq.monthlyUtilitiesExtraGross + inv.monthlyUtilitiesGrossDelta;
          hq.demandBonusFactor += inv.demandBonus;
          hq.warehouseMultiplierBonus += inv.warehouseBonus;
          _addBuildingFixedAsset(enterprise, inv, 'building_hq');

        case InvestmentKind.openRentBranch:
        case InvestmentKind.buildOwnBranch:
          enterprise.ensurePremisesInitialized();
          final branchNum = enterprise.branches.length + 1;
          final branchId = 'branch_$branchNum';
          final isOwned = inv.kind == InvestmentKind.buildOwnBranch;
          enterprise.premises.add(
            PremisesState(
              id: branchId,
              name: 'Филиал №$branchNum (${inv.areaSqmDelta} м²)',
              isHeadquarters: false,
              areaSqm: inv.areaSqmDelta,
              isOwned: isOwned,
              monthlyRentGross: isOwned
                  ? Money.zero
                  : inv.monthlyRentGrossDelta,
              monthlyUtilitiesExtraGross: inv.monthlyUtilitiesGrossDelta,
              demandBonusFactor: inv.demandBonus,
              equipmentSlots: inv.equipmentSlotsDelta,
              staffSlots: inv.staffSlotsDelta,
              warehouseMultiplierBonus: inv.warehouseBonus,
            ),
          );
          if (isOwned) {
            _addBuildingFixedAsset(enterprise, inv, 'building_$branchId');
          }

        case InvestmentKind.buyoutBranch:
          enterprise.ensurePremisesInitialized();
          final target = enterprise.premises
              .where((p) => p.id == inv.targetBranchId)
              .firstOrNull;
          if (target != null) {
            target.isOwned = true;
            target.monthlyRentGross = Money.zero;
          }
          _addBuildingFixedAsset(
            enterprise,
            inv,
            'building_${inv.targetBranchId ?? enterprise.equipment.length + 1}',
          );
      }
    }

    enterprise.pendingInvestments.removeWhere((inv) => ready.contains(inv));
  }

  void _addBuildingFixedAsset(
    Enterprise enterprise,
    PendingInvestment inv,
    String idPrefix,
  ) {
    if (inv.netCost <= Money.zero) return;
    final years = inv.usefulLifeYears > 0 ? inv.usefulLifeYears : 30;
    final monthlyDepr = Money((inv.netCost.kopecks / (years * 12)).round());
    final eqId = '${idPrefix}_${enterprise.equipment.length + 1}';
    enterprise.equipment.add(
      EquipmentState(
        id: eqId,
        name: inv.title,
        cost: inv.netCost,
        usefulLifeYears: years,
        commissionedDate: enterprise.currentDate,
        method: 'linear',
        monthlyDepreciation: monthlyDepr,
        residualValue: inv.netCost,
        debitAccountCode: '26',
      ),
    );
    enterprise.equipmentCondition[eqId] = 1.0;
  }

  void _expirePerishableLots(Enterprise enterprise, int dayIndex) {
    final expiredLots = enterprise.materialLots
        .where((lot) => lot.isExpiredAt(dayIndex))
        .toList();
    if (expiredLots.isEmpty) return;

    final expiredQtyByMat = <String, double>{};
    final expiredCostByMat = <String, Money>{};
    for (final lot in expiredLots) {
      expiredQtyByMat[lot.materialId] =
          (expiredQtyByMat[lot.materialId] ?? 0.0) + lot.qty;
      expiredCostByMat[lot.materialId] =
          (expiredCostByMat[lot.materialId] ?? Money.zero) + lot.totalCostNet;
    }
    enterprise.materialLots.removeWhere((lot) => lot.isExpiredAt(dayIndex));

    for (final matId in expiredQtyByMat.keys) {
      final qty = expiredQtyByMat[matId] ?? 0.0;
      final cost = expiredCostByMat[matId] ?? Money.zero;
      final hasRemainingLots = enterprise.materialLots.any(
        (l) => l.materialId == matId && l.qty > 1e-6,
      );

      final curStock = enterprise.materialStock[matId] ?? 0.0;
      final curBook = enterprise.materialBookValue[matId] ?? Money.zero;

      final Money writeOff;
      if (!hasRemainingLots || qty >= curStock - 1e-6) {
        enterprise.materialStock[matId] = 0.0;
        enterprise.materialBookValue[matId] = Money.zero;
        writeOff = curBook;
      } else {
        enterprise.materialStock[matId] = curStock - qty;
        writeOff = cost > curBook ? curBook : cost;
        enterprise.materialBookValue[matId] = curBook - writeOff;
      }

      if (writeOff > Money.zero) {
        final matName =
            enterprise.preset.materials
                .where((m) => m.id == matId)
                .firstOrNull
                ?.name ??
            matId;
        enterprise.ledger.post(
          date: enterprise.currentDate,
          debit: Account.a90Spoilage,
          credit: Account.a10,
          amount: writeOff,
          description:
              'Списание просроченного сырья: $matName (${qty.toStringAsFixed(1)})',
          tags: ['spoilage', 'material_expired', matId],
        );
      }
    }
  }

  void _processSupplyRules(Enterprise enterprise, int dayIndex) {
    for (final material in enterprise.preset.materials) {
      final rule = enterprise.effectiveSupplyRule(material.id);
      if (rule.mode == SupplyMode.manual) continue;

      // Суммарный среднедневной расход материала по актуальному плану производства и B2B-контрактам (§11.1, §11.2, F03)
      var dailyConsumption = 0.0;
      for (final product in enterprise.preset.products) {
        var extraB2b = 0;
        for (final c in enterprise.activeContracts) {
          if (c.daysRemaining > 0 && c.productId == product.id) {
            extraB2b += c.qtyPerDay;
          }
        }
        final plan =
            (enterprise.productionPlan[product.id] ??
                product.dailyProductionPlan) +
            extraB2b;
        final norms = enterprise.preset.consumptionNorms[product.id] ?? {};
        final norm = norms[material.id] ?? 0.0;
        dailyConsumption += plan * norm;
      }

      if (dailyConsumption <= 0.0) continue;

      final supplierId =
          enterprise.switchedSuppliers[material.id] ?? material.id;
      final effectiveDeliveryDays = supplierId == 'agro_kombinat'
          ? 3
          : material.deliveryDays;

      if (rule.mode == SupplyMode.autoRop) {
        // Точка заказа = (срок поставки + страховой запас) * среднедневной расход (§8)
        final rop =
            (effectiveDeliveryDays + rule.safetyDays) * dailyConsumption;

        final currentStock = enterprise.materialStock[material.id] ?? 0.0;
        final onOrder = enterprise.materialOnOrder(material.id);
        final totalAvailable = currentStock + onOrder;

        // Если суммарный запас (склад + в пути) опустился до или ниже точки заказа:
        if (totalAvailable <= rop) {
          double orderQty;
          if (rule.orderQuantity != null && rule.orderQuantity! > 0) {
            orderQty = math.max(material.minBatch, rule.orderQuantity!);
          } else {
            // Объём заказа — до запаса на targetDays дней, но не меньше минимальной партии (§8)
            final targetStock = rule.targetDays * dailyConsumption;
            final deficit = targetStock - totalAvailable;
            orderQty = deficit > material.minBatch
                ? deficit
                : material.minBatch;
          }
          orderQty = (orderQty * 10).round() / 10.0;
          if (enterprise.settings.realism.perishableMaterials) {
            final cap = enterprise.availableWarehouseCapacity(material.id);
            if (cap < material.minBatch) continue;
            if (orderQty > cap) orderQty = cap;
          }

          enterprise.orderMaterial(materialId: material.id, quantity: orderQty);
        }
      } else if (rule.mode == SupplyMode.scheduled) {
        final lastDay = rule.lastScheduledOrderDayIndex;
        final isDue =
            lastDay == null || (dayIndex - lastDay) >= rule.intervalDays;
        if (isDue) {
          var orderQty = math.max(
            material.minBatch,
            rule.orderQuantity ?? material.minBatch,
          );
          orderQty = (orderQty * 10).round() / 10.0;
          if (enterprise.settings.realism.perishableMaterials) {
            final cap = enterprise.availableWarehouseCapacity(material.id);
            if (cap < material.minBatch) continue;
            if (orderQty > cap) orderQty = cap;
          }

          enterprise.orderMaterial(materialId: material.id, quantity: orderQty);
          enterprise.supplyRules[material.id] = rule.copyWith(
            lastScheduledOrderDayIndex: dayIndex,
          );
        }
      }
    }
  }
}
