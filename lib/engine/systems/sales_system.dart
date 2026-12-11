import 'dart:math' as math;
import '../accounting/accounts.dart';
import '../calendar.dart';
import '../model/enterprise.dart';
import '../money.dart';
import '../presets/bakery_preset.dart';
import '../settings/realism_settings.dart';
import 'base_system.dart';

/// Подсистема 6: Продажи (F195: реализация готовой продукции, разделение нал/безнал, T+1 эквайринг, B2B-отгрузки, вечерняя уценка).
class SalesSystem implements SimulationSubsystem {
  const SalesSystem();

  @override
  String get name => 'Sales';

  @override
  void step(Enterprise enterprise, int dayIndex, int seed) {
    enterprise.dailySales.clear();
    enterprise.dailyUnmetDemand.clear();
    enterprise.dailyEveningDiscountSales.clear();

    // 1. Отгрузка по активным B2B договорам (EVENTS.md E07, F11) - до розницы и списания порчи!
    _processContractShipments(enterprise, enterprise.currentDate);

    // 2. Обработка вчерашних денежных потоков (§7):
    // - Касса ежедневно сдаётся на расчётный счёт (Дт 51 Кт 50, без затрат)
    final cash50Bal = enterprise.ledger.getBalance(Account.a50).debit;
    if (cash50Bal > Money.zero) {
      enterprise.ledger.post(
        date: enterprise.currentDate,
        debit: Account.a51,
        credit: Account.a50,
        amount: cash50Bal,
        description: 'Инкассация наличной выручки из кассы на расчётный счёт',
        tags: ['cash_collection'],
      );
    }

    // - Зачисление эквайринга на следующий день (T+1) со счёта 57 на счёт 51
    //   за вычетом комиссии эквайринга 1.6% (160 bp) в Дт 44 Кт 57
    final card57Bal = enterprise.ledger.getBalance(Account.a57).debit;
    if (card57Bal > Money.zero) {
      final fee = card57Bal.percentBp(160);
      final netDeposit = card57Bal - fee;

      if (netDeposit > Money.zero) {
        enterprise.ledger.post(
          date: enterprise.currentDate,
          debit: Account.a51,
          credit: Account.a57,
          amount: netDeposit,
          description: 'Зачисление безналичной выручки (эквайринг T+1)',
          tags: ['acquiring', 'settlement'],
        );
      }

      if (fee > Money.zero) {
        enterprise.ledger.post(
          date: enterprise.currentDate,
          debit: Account.a44,
          credit: Account.a57,
          amount: fee,
          description: 'Комиссия банка за эквайринг (1,6%)',
          tags: ['acquiring', 'fee'],
        );
      }
    }

    final realism = enterprise.settings.realism;

    // Коэффициент пропускной способности персонала продаж при активных ролях (§3.4 п. 4)
    var cashierCapacityFactor = 1.0;
    if (realism.activeStaffRoles) {
      final salesKeywords = enterprise.preset.salesRoleKeywords;
      final activeCashiers = enterprise.employees.where((e) {
        final pos = e.position.toLowerCase();
        final id = e.id.toLowerCase();
        var matches = false;
        for (final kw in salesKeywords) {
          if (pos.contains(kw) || id.contains(kw)) {
            matches = true;
            break;
          }
        }
        return matches && e.sickDaysRemaining == 0;
      }).length;
      final requiredCashiers = 2 + enterprise.branches.length;
      if (activeCashiers >= requiredCashiers) {
        cashierCapacityFactor = 1.0;
      } else if (enterprise.branches.isEmpty && activeCashiers == 1) {
        cashierCapacityFactor = 0.75;
      } else if (activeCashiers >= 1) {
        cashierCapacityFactor =
            (0.20 + 0.80 * (activeCashiers / requiredCashiers)).clamp(
              0.20,
              0.95,
            );
      } else {
        cashierCapacityFactor = 0.20;
      }
    }

    // 3. Дневные розничные продажи за сегодняшний день по каждому продукту (F195)
    for (final product in enterprise.preset.products) {
      final demand = enterprise.dailyDemand[product.id] ?? 0;
      final effectiveDemand = cashierCapacityFactor == 1.0
          ? demand
          : (demand * cashierCapacityFactor).round();
      final stock = enterprise.finishedGoodsStock[product.id] ?? 0;
      final sold = effectiveDemand < stock ? effectiveDemand : stock;
      final unmet = demand > sold ? demand - sold : 0;
      enterprise.dailyUnmetDemand[product.id] = unmet;

      final priceWithVat =
          enterprise.retailPrices[product.id] ?? product.retailPriceWithVat;
      _recordRetailSale(
        enterprise: enterprise,
        product: product,
        requestedQty: sold,
        priceWithVat: priceWithVat,
      );
    }

    // 4. Механика 5: Вечерняя уценка («После 18:00») — только для скоропортящейся продукции (§3.6)
    if (enterprise.preset.isFinishedGoodsPerishable &&
        realism.weatherAndEveningDiscount &&
        enterprise.eveningDiscountPercent > 0.0) {
      final discount = enterprise.eveningDiscountPercent;
      for (final product in enterprise.preset.products) {
        final remainingStock = enterprise.finishedGoodsStock[product.id] ?? 0;
        if (remainingStock <= 0) continue;

        final baseDemand =
            enterprise.dailyDemand[product.id] ?? product.baseDemandDaily;
        final eveningDemand = (baseDemand * discount * 1.4).round();
        final eveningSold = remainingStock < eveningDemand
            ? remainingStock
            : eveningDemand;
        if (eveningSold <= 0) continue;

        final fullPrice =
            enterprise.retailPrices[product.id] ?? product.retailPriceWithVat;
        final discountedPrice = fullPrice.multiplyRate(1.0 - discount);

        _recordRetailSale(
          enterprise: enterprise,
          product: product,
          requestedQty: eveningSold,
          priceWithVat: discountedPrice,
          isEveningDiscount: true,
        );
      }
    }

    // 5. Механика 2: Память репутации от дефицита и санитарии (§3.3)
    if (realism.reputationMemory) {
      var totalDemand = 0;
      var totalUnmet = 0;
      for (final p in enterprise.preset.products) {
        totalDemand += enterprise.dailyDemand[p.id] ?? 0;
        totalUnmet += enterprise.dailyUnmetDemand[p.id] ?? 0;
      }
      final unmetRatio = totalDemand > 0 ? totalUnmet / totalDemand : 0.0;

      if (unmetRatio > 0.15) {
        enterprise.consecutiveStockoutDays++;
        if (enterprise.consecutiveStockoutDays >= 2) {
          final penalty = realism.difficulty == SimDifficulty.hard
              ? 0.012
              : 0.008;
          enterprise.reputationCoeff -= penalty;
        }
      } else {
        enterprise.consecutiveStockoutDays = 0;
        if (unmetRatio < 0.05 && enterprise.sanitationScore >= 0.90) {
          enterprise.reputationCoeff += 0.003;
        }
      }

      if (enterprise.sanitationScore < 0.80) {
        enterprise.reputationCoeff -= 0.005;
      }

      enterprise.reputationCoeff = enterprise.reputationCoeff.clamp(0.65, 1.18);
    }
  }

  void _recordRetailSale({
    required Enterprise enterprise,
    required ProductConfig product,
    required int requestedQty,
    required Money priceWithVat,
    bool isEveningDiscount = false,
  }) {
    final stock = enterprise.finishedGoodsStock[product.id] ?? 0;
    final sold = requestedQty < stock ? requestedQty : stock;
    if (sold <= 0) {
      enterprise.dailySales[product.id] =
          enterprise.dailySales[product.id] ?? 0;
      return;
    }

    enterprise.dailySales[product.id] =
        (enterprise.dailySales[product.id] ?? 0) + sold;
    if (isEveningDiscount) {
      enterprise.dailyEveningDiscountSales[product.id] =
          (enterprise.dailyEveningDiscountSales[product.id] ?? 0) + sold;
    }
    enterprise.monthlySold += sold;

    final revenueGross = priceWithVat * sold;
    final productVatBp = enterprise.preset.industry == 'bakery'
        ? enterprise.settings.tax.vatRateReducedBp
        : (enterprise.preset.productVatRateBp == 1000
              ? enterprise.settings.tax.vatRateReducedBp
              : enterprise.settings.tax.vatRateStandardBp);
    final vatRateBp = enterprise.settings.tax.effectiveVatEnabled
        ? productVatBp
        : 0;
    final vatAmount = vatRateBp > 0
        ? revenueGross.vatFromGross(vatRateBp)
        : Money.zero;

    final parts = revenueGross.allocate([25, 75]);
    final cashAmount = parts[0];
    final cardAmount = parts[1];
    final saleSuffix = isEveningDiscount ? ' (вечерняя уценка)' : '';

    if (cashAmount > Money.zero) {
      enterprise.ledger.post(
        date: enterprise.currentDate,
        debit: Account.a50,
        credit: Account.a90Revenue,
        amount: cashAmount,
        description:
            'Выручка от продажи наличными$saleSuffix: ${product.name} ($sold шт)',
        tags: [
          'sales',
          'revenue',
          'cash',
          if (isEveningDiscount) 'evening_discount',
          product.id,
        ],
      );
    }

    if (cardAmount > Money.zero) {
      enterprise.ledger.post(
        date: enterprise.currentDate,
        debit: Account.a57,
        credit: Account.a90Revenue,
        amount: cardAmount,
        description:
            'Выручка от продажи по картам$saleSuffix: ${product.name} ($sold шт)',
        tags: [
          'sales',
          'revenue',
          'card',
          if (isEveningDiscount) 'evening_discount',
          product.id,
        ],
      );
    }

    if (vatAmount > Money.zero) {
      enterprise.ledger.post(
        date: enterprise.currentDate,
        debit: Account.a90Vat,
        credit: Account.a68Vat,
        amount: vatAmount,
        description: 'НДС с реализации$saleSuffix: ${product.name}',
        tags: ['sales', 'vat', product.id],
      );
    }

    final bookVal = enterprise.finishedGoodsBookValue[product.id] ?? Money.zero;
    Money cogs;
    if (sold >= stock) {
      cogs = bookVal;
      enterprise.finishedGoodsStock[product.id] = 0;
      enterprise.finishedGoodsBookValue[product.id] = Money.zero;
    } else {
      final unitCostKopecks = bookVal.kopecks / stock;
      cogs = Money((sold * unitCostKopecks).round());
      if (cogs > bookVal) cogs = bookVal;
      enterprise.finishedGoodsStock[product.id] = stock - sold;
      enterprise.finishedGoodsBookValue[product.id] = bookVal - cogs;
    }

    if (cogs > Money.zero) {
      enterprise.ledger.post(
        date: enterprise.currentDate,
        debit: Account.a90Cost,
        credit: Account.a43,
        amount: cogs,
        description:
            'Себестоимость реализованной продукции$saleSuffix: ${product.name} ($sold шт)',
        tags: ['sales', 'cogs', product.id],
      );
    }

    final revenueNet = revenueGross - vatAmount;
    enterprise.monthlySoldByProduct[product.id] =
        (enterprise.monthlySoldByProduct[product.id] ?? 0) + sold;
    enterprise.monthlyRevenueNetByProduct[product.id] =
        (enterprise.monthlyRevenueNetByProduct[product.id] ?? Money.zero) +
        revenueNet;
    enterprise.monthlyVariableCostByProduct[product.id] =
        (enterprise.monthlyVariableCostByProduct[product.id] ?? Money.zero) +
        cogs;
  }

  /// Обслуживание отгрузок по активным B2B контрактам (EVENTS.md E07, F05, F11).
  void _processContractShipments(Enterprise enterprise, SimDate curDate) {
    for (final contract in enterprise.activeContracts) {
      if (contract.daysRemaining > 0) {
        final netAmount = contract.priceNet.multiplyRate(
          contract.qtyPerDay.toDouble(),
        );
        final vatAmount = netAmount.vatOnNet(contract.vatRateBp);
        final grossAmount = netAmount + vatAmount;

        // Отгрузка в дебиторскую задолженность: Дт 62 Кт 90.Выручка
        enterprise.ledger.post(
          date: curDate,
          debit: Account.a62,
          credit: Account.a90Revenue,
          amount: grossAmount,
          description:
              'Отгрузка по B2B-договору (${contract.contractId}, ${contract.qtyPerDay} шт)',
          tags: ['b2b_sale', contract.contractId],
        );

        if (vatAmount > Money.zero) {
          // Начисление НДС: Дт 90.НДС Кт 68.НДС
          enterprise.ledger.post(
            date: curDate,
            debit: Account.a90Vat,
            credit: Account.a68Vat,
            amount: vatAmount,
            description: 'НДС по B2B-отгрузке (${contract.contractId})',
            tags: ['vat_out', contract.contractId],
          );
        }

        // Себестоимость: списание со сч. 43 Дт 90.Себестоимость Кт 43 (F05, F11)
        final curStock = enterprise.finishedGoodsStock[contract.productId] ?? 0;
        final curBookValue =
            enterprise.finishedGoodsBookValue[contract.productId] ?? Money.zero;
        Money costToDeduct;
        if (curStock > 0 && curBookValue > Money.zero) {
          final unitCostKopecks = curBookValue.kopecks / curStock;
          final deductUnits = math.min(contract.qtyPerDay, curStock);
          costToDeduct = Money((deductUnits * unitCostKopecks).round());
          if (costToDeduct > curBookValue) {
            costToDeduct = curBookValue;
          }
        } else {
          costToDeduct = Money.zero;
        }

        if (costToDeduct > Money.zero) {
          enterprise.ledger.post(
            date: curDate,
            debit: Account.a90Cost,
            credit: Account.a43,
            amount: costToDeduct,
            description:
                'Себестоимость отгрузки по B2B-договору (${contract.contractId})',
            tags: ['cogs', contract.contractId],
          );
          final newStock = math.max(0, curStock - contract.qtyPerDay);
          enterprise.finishedGoodsStock[contract.productId] = newStock;
          final remainingValue = curBookValue - costToDeduct;
          enterprise.finishedGoodsBookValue[contract.productId] =
              remainingValue > Money.zero ? remainingValue : Money.zero;
        } else {
          enterprise.finishedGoodsStock[contract.productId] = math.max(
            0,
            curStock - contract.qtyPerDay,
          );
        }

        contract.accumulatedReceivableGross =
            contract.accumulatedReceivableGross + grossAmount;
        contract.daysRemaining--;

        enterprise.monthlySold += contract.qtyPerDay;
        enterprise.monthlySoldByProduct[contract.productId] =
            (enterprise.monthlySoldByProduct[contract.productId] ?? 0) +
            contract.qtyPerDay;
        enterprise.monthlyRevenueNetByProduct[contract.productId] =
            (enterprise.monthlyRevenueNetByProduct[contract.productId] ??
                Money.zero) +
            netAmount;
        enterprise.monthlyVariableCostByProduct[contract.productId] =
            (enterprise.monthlyVariableCostByProduct[contract.productId] ??
                Money.zero) +
            costToDeduct;

        if (contract.daysRemaining == 0) {
          contract.paymentDueDate = curDate.addDays(contract.paymentDelayDays);
        }
      }
    }
  }
}
