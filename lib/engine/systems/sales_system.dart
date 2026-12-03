import 'dart:math' as math;
import '../accounting/accounts.dart';
import '../calendar.dart';
import '../model/enterprise.dart';
import '../money.dart';
import 'base_system.dart';

/// Подсистема 6: Продажи (F195: реализация готовой продукции, разделение нал/безнал, T+1 эквайринг, B2B-отгрузки).
class SalesSystem implements SimulationSubsystem {
  const SalesSystem();

  @override
  String get name => 'Sales';

  @override
  void step(Enterprise enterprise, int dayIndex, int seed) {
    enterprise.dailySales.clear();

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

    // 2. Фактические продажи за сегодняшний день по каждому продукту (F195)
    for (final product in enterprise.preset.products) {
      final demand = enterprise.dailyDemand[product.id] ?? 0;
      final stock = enterprise.finishedGoodsStock[product.id] ?? 0;
      final sold = demand < stock ? demand : stock;
      enterprise.dailySales[product.id] = sold;

      if (sold <= 0) continue;
      enterprise.monthlySold += sold;

      // Цена и выручка с НДС
      final priceWithVat =
          enterprise.retailPrices[product.id] ?? product.retailPriceWithVat;
      final revenueGross = priceWithVat * sold;

      // НДС для хлебобулочных изделий в РБ (§11.2, §10, F01)
      final vatRateBp = enterprise.settings.tax.isVatEnabled
          ? enterprise.settings.tax.vatRateReducedBp
          : 0;
      final vatAmount = vatRateBp > 0
          ? revenueGross.vatFromGross(vatRateBp)
          : Money.zero;

      // Разделение платежей: 25% наличные (сч. 50), 75% картой (сч. 57)
      final parts = revenueGross.allocate([25, 75]);
      final cashAmount = parts[0];
      final cardAmount = parts[1];

      // Проводки выручки (§2):
      // Дт 50 Кт 90.Выручка — оплата наличными
      if (cashAmount > Money.zero) {
        enterprise.ledger.post(
          date: enterprise.currentDate,
          debit: Account.a50,
          credit: Account.a90Revenue,
          amount: cashAmount,
          description:
              'Выручка от продажи наличными: ${product.name} ($sold шт)',
          tags: ['sales', 'revenue', 'cash', product.id],
        );
      }

      // Дт 57 Кт 90.Выручка — оплата картой
      if (cardAmount > Money.zero) {
        enterprise.ledger.post(
          date: enterprise.currentDate,
          debit: Account.a57,
          credit: Account.a90Revenue,
          amount: cardAmount,
          description:
              'Выручка от продажи по картам: ${product.name} ($sold шт)',
          tags: ['sales', 'revenue', 'card', product.id],
        );
      }

      // Дт 90.НДС Кт 68.НДС — Начислен НДС с продаж
      if (vatAmount > Money.zero) {
        enterprise.ledger.post(
          date: enterprise.currentDate,
          debit: Account.a90Vat,
          credit: Account.a68Vat,
          amount: vatAmount,
          description: 'НДС с реализации: ${product.name}',
          tags: ['sales', 'vat', product.id],
        );
      }

      // Списание себестоимости проданной продукции (Дт 90.Себестоимость Кт 43)
      final bookVal =
          enterprise.finishedGoodsBookValue[product.id] ?? Money.zero;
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
              'Себестоимость реализованной продукции: ${product.name} ($sold шт)',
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
