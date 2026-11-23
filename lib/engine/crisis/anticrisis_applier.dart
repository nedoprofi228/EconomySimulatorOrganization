import 'dart:math';

import '../accounting/accounts.dart';
import '../calendar.dart';
import '../decisions/decision.dart';
import '../events/effect.dart';
import '../events/effect_applier.dart';
import '../model/employee.dart';
import '../model/enterprise.dart';
import '../money.dart';
import '../simulation.dart';

/// Описание одной антикризисной меры на уровне движка (ARCHITECTURE.md §3, ECONOMIC_MODEL.md §9).
class AnticrisisMeasureInfo {
  final String id;
  final String title;
  final String description;
  final Money cashImpact30Days;
  final Money profitImpactPerMonth;
  final String riskLabel;
  final bool isAvailable;

  const AnticrisisMeasureInfo({
    required this.id,
    required this.title,
    required this.description,
    required this.cashImpact30Days,
    required this.profitImpactPerMonth,
    required this.riskLabel,
    this.isAvailable = true,
  });
}

/// Чистый движковый сервис для расчёта и применения антикризисных мер.
class AnticrisisApplier {
  const AnticrisisApplier._();

  /// Возвращает список всех 6 мер с динамическим расчётом доступности и эффектов.
  static List<AnticrisisMeasureInfo> getAvailableMeasures(
    Enterprise enterprise,
  ) {
    return [
      _getOverdraftInfo(enterprise),
      _getSupplierDeferralInfo(enterprise),
      _getReducePlanInfo(enterprise),
      _getClearanceSaleInfo(enterprise),
      _getSellEquipmentInfo(enterprise),
      _getCutCleanerInfo(enterprise),
    ];
  }

  /// Применяет выбранные антикризисные меры к предприятию.
  static void applyMeasures({
    required Enterprise enterprise,
    required List<String> measureIds,
    SimDate? date,
  }) {
    for (final id in measureIds) {
      applyMeasure(enterprise: enterprise, measureId: id, date: date);
    }
  }

  /// Применяет одну меру к предприятию.
  static void applyMeasure({
    required Enterprise enterprise,
    required String measureId,
    SimDate? date,
  }) {
    final curDate = date ?? enterprise.currentDate;

    switch (measureId) {
      case 'overdraft':
        enterprise.isOverdraftEnabled = true;

      case 'supplier_deferral':
        enterprise.extraSupplierDeferralDays['flour'] = 14;

      case 'reduce_plan':
        for (final p in enterprise.preset.products) {
          final cur = enterprise.productionPlan[p.id] ?? p.dailyProductionPlan;
          enterprise.productionPlan[p.id] = max(0, (cur * 0.90).round());
        }

      case 'clearance_sale':
        _applyClearanceSale(enterprise, curDate);

      case 'sell_equipment':
        _applySellEquipment(enterprise, curDate);

      case 'cut_cleaner':
        _applyCutCleaner(enterprise, curDate);
    }
  }

  /// Применяет меры к симуляции и фиксирует каждую меру в `simulation.decisions`.
  static void applyMeasuresToSimulation(
    Simulation simulation,
    List<String> measureIds,
  ) {
    final date = simulation.currentDate;
    for (final id in measureIds) {
      applyMeasure(
        enterprise: simulation.enterprise,
        measureId: id,
        date: date,
      );
      simulation.decisions.add(
        ApplyAnticrisisDecision(date: date, measureId: id),
      );
    }
  }

  // --- Внутренние методы расчёта мер ---

  static AnticrisisMeasureInfo _getOverdraftInfo(Enterprise enterprise) {
    final available = !enterprise.isOverdraftEnabled;
    return AnticrisisMeasureInfo(
      id: 'overdraft',
      title: 'Овердрафт 10 000 Br',
      description: available
          ? '16% годовых · проценты ≈ 133 Br/мес.'
          : 'Овердрафт уже подключён',
      cashImpact30Days: const Money(1000000),
      profitImpactPerMonth: const Money(-13300),
      riskLabel: 'Средний риск',
      isAvailable: available,
    );
  }

  static AnticrisisMeasureInfo _getSupplierDeferralInfo(Enterprise enterprise) {
    final curDeferral = enterprise.extraSupplierDeferralDays['flour'] ?? 0;
    final available = curDeferral < 14;
    return AnticrisisMeasureInfo(
      id: 'supplier_deferral',
      title: 'Отсрочка оплаты муки',
      description: available
          ? 'На 14 дней · доплата не задана'
          : 'Отсрочка уже предоставлена',
      cashImpact30Days: const Money(140000),
      profitImpactPerMonth: Money.zero,
      riskLabel: 'Средний риск',
      isAvailable: available,
    );
  }

  static AnticrisisMeasureInfo _getReducePlanInfo(Enterprise enterprise) {
    final hasPlan = enterprise.productionPlan.values.any((qty) => qty > 0);
    return AnticrisisMeasureInfo(
      id: 'reduce_plan',
      title: 'Сократить план на 10%',
      description: 'Ниже выпуск · прямой платёж 0 Br',
      cashImpact30Days: const Money(42000),
      profitImpactPerMonth: const Money(-15000),
      riskLabel: 'Средний риск',
      isAvailable: hasPlan,
    );
  }

  static AnticrisisMeasureInfo _getClearanceSaleInfo(Enterprise enterprise) {
    // 1. Проверяем остатки готовой продукции на складе (сч. 43)
    var totalFgStock = 0;
    var fgCash = Money.zero;
    var fgCost = Money.zero;

    for (final p in enterprise.preset.products) {
      final stock = enterprise.finishedGoodsStock[p.id] ?? 0;
      if (stock > 0) {
        totalFgStock += stock;
        final regularPrice =
            enterprise.retailPrices[p.id] ?? p.retailPriceWithVat;
        final discountedPrice = regularPrice.multiplyRate(0.70);
        fgCash += discountedPrice * stock;
        fgCost += enterprise.finishedGoodsBookValue[p.id] ?? Money.zero;
      }
    }

    if (totalFgStock > 0) {
      return AnticrisisMeasureInfo(
        id: 'clearance_sale',
        title: 'Распродажа остатков',
        description: 'Скидка 30% на остатки готовой продукции',
        cashImpact30Days: fgCash,
        profitImpactPerMonth: fgCash - fgCost,
        riskLabel: 'Низкий риск',
        isAvailable: true,
      );
    }

    // 2. Если сч. 43 пуст, проверяем избыток сырья сверх 2-дневного запаса
    var totalMatSurplusCash = Money.zero;
    var totalMatSurplusCost = Money.zero;

    for (final mat in enterprise.preset.materials) {
      double dailyNeed = 0;
      for (final prod in enterprise.preset.products) {
        final plan =
            enterprise.productionPlan[prod.id] ?? prod.dailyProductionPlan;
        final norm =
            enterprise.preset.consumptionNorms[prod.id]?[mat.id] ?? 0.0;
        dailyNeed += plan * norm;
      }
      final min2Days = dailyNeed * 2.0;
      final curStock = enterprise.materialStock[mat.id] ?? 0.0;
      final surplus = curStock - min2Days;

      if (surplus > 0) {
        final totalBookVal = enterprise.materialBookValue[mat.id] ?? Money.zero;
        final unitCost = curStock > 0 ? (totalBookVal.kopecks / curStock) : 0.0;
        final surplusCost = Money((surplus * unitCost).round());
        final discountedGross = Money((surplusCost.kopecks * 0.70).round());
        totalMatSurplusCash += discountedGross;
        totalMatSurplusCost += surplusCost;
      }
    }

    if (totalMatSurplusCash > Money.zero) {
      return AnticrisisMeasureInfo(
        id: 'clearance_sale',
        title: 'Распродажа остатков',
        description: 'Скидка 30% на сырьё сверх 2-дневного запаса',
        cashImpact30Days: totalMatSurplusCash,
        profitImpactPerMonth: totalMatSurplusCash - totalMatSurplusCost,
        riskLabel: 'Низкий риск',
        isAvailable: true,
      );
    }

    return const AnticrisisMeasureInfo(
      id: 'clearance_sale',
      title: 'Распродажа остатков',
      description: 'Нет готовой продукции или излишков сырья',
      cashImpact30Days: Money.zero,
      profitImpactPerMonth: Money.zero,
      riskLabel: 'Низкий риск',
      isAvailable: false,
    );
  }

  static AnticrisisMeasureInfo _getSellEquipmentInfo(Enterprise enterprise) {
    final proofer = enterprise.equipment
        .where((e) => e.id == 'proofer')
        .firstOrNull;
    final available = proofer != null;
    final residual = proofer?.residualValue ?? const Money(571700);

    return AnticrisisMeasureInfo(
      id: 'sell_equipment',
      title: 'Продать расстоечный шкаф',
      description: available
          ? 'Остаточная стоимость ${(residual.kopecks / 100).toStringAsFixed(0)} Br'
          : 'Оборудование уже продано',
      cashImpact30Days: const Money(500000),
      profitImpactPerMonth: Money.zero,
      riskLabel: 'Мощность −50%',
      isAvailable: available,
    );
  }

  static AnticrisisMeasureInfo _getCutCleanerInfo(Enterprise enterprise) {
    final cleaner = _findCleaner(enterprise);
    final available = cleaner != null;

    return AnticrisisMeasureInfo(
      id: 'cut_cleaner',
      title: 'Сократить уборщика',
      description: available
          ? 'Пособие 600 Br · экономия 808 Br/мес.'
          : 'Сотрудник уже сокращён',
      cashImpact30Days: const Money(20800),
      profitImpactPerMonth: const Money(20800),
      riskLabel: 'Низкий риск',
      isAvailable: available,
    );
  }

  static EmployeeState? _findCleaner(Enterprise enterprise) {
    return enterprise.employees
        .where(
          (emp) =>
              emp.position.toLowerCase().contains('убор') ||
              emp.id.toLowerCase().contains('cleaner'),
        )
        .firstOrNull;
  }

  // --- Внутренние методы применения ---

  static void _applyClearanceSale(Enterprise enterprise, SimDate curDate) {
    var hasSoldFg = false;

    // 1. Распродажа остатков со сч. 43
    for (final p in enterprise.preset.products) {
      final stock = enterprise.finishedGoodsStock[p.id] ?? 0;
      if (stock > 0) {
        hasSoldFg = true;
        final regularPrice =
            enterprise.retailPrices[p.id] ?? p.retailPriceWithVat;
        final discountedPrice = regularPrice.multiplyRate(0.70);
        final revenueGross = discountedPrice * stock;
        const vatRateBp = 1000;
        final vat = revenueGross.vatFromGross(vatRateBp);

        enterprise.ledger.post(
          date: curDate,
          debit: Account.a51,
          credit: Account.a90Revenue,
          amount: revenueGross,
          description: 'Антикризисная распродажа остатков (${p.name})',
          tags: ['crisis', 'clearance', p.id],
        );

        if (vat > Money.zero) {
          enterprise.ledger.post(
            date: curDate,
            debit: Account.a90Vat,
            credit: Account.a68Vat,
            amount: vat,
            description: 'НДС с антикризисной распродажи готовой продукции',
            tags: ['crisis', 'vat'],
          );
        }

        final bookVal = enterprise.finishedGoodsBookValue[p.id] ?? Money.zero;
        enterprise.finishedGoodsStock[p.id] = 0;
        enterprise.finishedGoodsBookValue[p.id] = Money.zero;

        if (bookVal > Money.zero) {
          enterprise.ledger.post(
            date: curDate,
            debit: Account.a90Cost,
            credit: Account.a43,
            amount: bookVal,
            description: 'Себестоимость распроданных остатков (${p.name})',
            tags: ['crisis', 'cogs', p.id],
          );
        }
      }
    }

    // 2. Если на сч. 43 ничего не было — реализуем избыток сырья сверх 2-дневного запаса
    if (!hasSoldFg) {
      for (final mat in enterprise.preset.materials) {
        double dailyNeed = 0;
        for (final prod in enterprise.preset.products) {
          final plan =
              enterprise.productionPlan[prod.id] ?? prod.dailyProductionPlan;
          final norm =
              enterprise.preset.consumptionNorms[prod.id]?[mat.id] ?? 0.0;
          dailyNeed += plan * norm;
        }
        final min2Days = dailyNeed * 2.0;
        final curStock = enterprise.materialStock[mat.id] ?? 0.0;
        final surplus = curStock - min2Days;

        if (surplus > 0) {
          final totalBookVal =
              enterprise.materialBookValue[mat.id] ?? Money.zero;
          final unitCost = curStock > 0
              ? (totalBookVal.kopecks / curStock)
              : 0.0;
          final surplusCost = Money((surplus * unitCost).round());
          final discountedGross = Money((surplusCost.kopecks * 0.70).round());

          enterprise.ledger.post(
            date: curDate,
            debit: Account.a51,
            credit: Account.a91,
            amount: discountedGross,
            description: 'Реализация излишков сырья (${mat.name})',
            tags: ['crisis', 'materials', mat.id],
          );

          enterprise.ledger.post(
            date: curDate,
            debit: Account.a91,
            credit: Account.a10,
            amount: surplusCost,
            description:
                'Списание себестоимости реализованного сырья (${mat.name})',
            tags: ['crisis', 'materials', mat.id],
          );

          enterprise.materialStock[mat.id] = min2Days;
          enterprise.materialBookValue[mat.id] =
              (enterprise.materialBookValue[mat.id] ?? Money.zero) -
              surplusCost;
        }
      }
    }
  }

  static void _applySellEquipment(Enterprise enterprise, SimDate curDate) {
    final proofer = enterprise.equipment
        .where((e) => e.id == 'proofer')
        .firstOrNull;
    if (proofer == null) return;

    // Списание 01 и 02, реализация на 91, НДС и поступление на 51
    const disposal = EquipmentDisposal(
      equipmentId: 'proofer',
      salePriceGross: Money(500000),
      vatRateBp: 2000,
    );

    EffectApplier.apply(
      enterprise: enterprise,
      effect: disposal,
      currentDate: curDate,
    );

    enterprise.equipmentCapacityMultipliers['proofer'] = 0.50;
  }

  static void _applyCutCleaner(Enterprise enterprise, SimDate curDate) {
    final cleaner = _findCleaner(enterprise);
    if (cleaner == null) return;

    const severance = Money(60000);
    enterprise.ledger.post(
      date: curDate,
      debit: Account.a26,
      credit: Account.a70,
      amount: severance,
      description: 'Выходное пособие сокращаемому сотруднику',
      tags: ['crisis', 'severance'],
    );

    enterprise.ledger.post(
      date: curDate,
      debit: Account.a70,
      credit: Account.a51,
      amount: severance,
      description: 'Выплата выходного пособия',
      tags: ['crisis', 'payroll'],
    );

    enterprise.employees.remove(cleaner);
  }
}
