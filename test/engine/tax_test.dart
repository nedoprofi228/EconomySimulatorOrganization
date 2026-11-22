import 'package:economic_lab/engine/accounting/accounts.dart';
import 'package:economic_lab/engine/accounting/statements.dart';
import 'package:economic_lab/engine/calendar.dart';
import 'package:economic_lab/engine/money.dart';
import 'package:economic_lab/engine/simulation.dart';
import 'package:test/test.dart';

void main() {
  group('VAT and Corporate Income Tax (T25)', () {
    test(
      'Quarter with excess input VAT: carried forward to next quarter, zero tax due on 22nd',
      () {
        final sim = Simulation.fromPreset(seed: 42);

        // Отключаем продажи, чтобы не было исходящего НДС, и фиксированные расходы
        for (final p in sim.enterprise.preset.products) {
          sim.enterprise.productionPlan[p.id] = 0;
        }
        sim.enterprise.areFixedExpensesEnabled = false;

        // 1. Покупаем крупную партию сырья с входящим НДС на счете 18
        // Заказываем упаковку (НДС 20%) и муку (НДС 10%)
        sim.enterprise.orderMaterial(materialId: 'packaging', quantity: 10000);
        sim.enterprise.orderMaterial(materialId: 'flour', quantity: 2000);

        // Запускаем симуляцию до 31 марта (конец I квартала, день 90)
        sim.runDays(90);
        expect(sim.currentDate, const SimDate(2026, 4, 1));

        final inputVat = sim.enterprise.ledger.getBalance(Account.a18).debit;
        final outputVat = sim.enterprise.ledger
            .getBalance(Account.a68Vat)
            .credit;

        // Входящий НДС больше 0, исходящий равен 0 (продаж не было)
        expect(inputVat > Money.zero, isTrue);
        expect(outputVat, Money.zero);

        // 2. В день 22 апреля (день уплаты налогов)
        sim.runDays(21);
        expect(sim.currentDate, const SimDate(2026, 4, 22));

        // Выполняем шаг 22 апреля
        sim.step();
        expect(sim.currentDate, const SimDate(2026, 4, 23));

        // Налога к уплате нет: сч. 68.НДС остаётся 0
        final balVatAfter = sim.enterprise.ledger.getBalance(Account.a68Vat);
        expect(balVatAfter.credit, Money.zero);

        // Входной НДС перенесён на II квартал и остаётся на счёте 18
        final inputVatCarried = sim.enterprise.ledger
            .getBalance(Account.a18)
            .debit;
        expect(inputVatCarried, inputVat);

        // Баланс сходится
        final bs = generateBalanceSheet(
          sim.enterprise.ledger,
          asOf: sim.currentDate,
        );
        expect(bs.isBalanced, isTrue);
      },
    );

    test('Quarter with a loss: zero corporate income tax', () {
      final sim = Simulation.fromPreset(seed: 42);

      // Отключаем производство и продажи (выручка = 0, но идут расходы на зарплату 11 400 Br/мес)
      for (final p in sim.enterprise.preset.products) {
        sim.enterprise.productionPlan[p.id] = 0;
      }

      // Прогоняем весь I квартал (до 31 марта)
      sim.runDays(90);
      expect(sim.currentDate, const SimDate(2026, 4, 1));

      // Налог на прибыль не должен быть начислен (убыток)
      final balIncomeTax = sim.enterprise.ledger.getBalance(
        Account.a68IncomeTax,
      );
      expect(
        balIncomeTax.credit,
        Money.zero,
        reason: 'При убытке налог на прибыль равен 0',
      );

      // В день 22 апреля платежа по налогу на прибыль тоже нет
      sim.runDays(22);
      expect(sim.currentDate, const SimDate(2026, 4, 23));

      final taxPaymentPostings = sim.enterprise.ledger.postings
          .where((p) => p.hasTag('income_tax_payment'))
          .toList();
      expect(taxPaymentPostings, isEmpty);

      // Баланс сходится
      final bs = generateBalanceSheet(
        sim.enterprise.ledger,
        asOf: sim.currentDate,
      );
      expect(bs.isBalanced, isTrue);
    });

    test('Year with loss in Q1 and profit in Q2: cumulative tax offset', () {
      final sim = Simulation.fromPreset(seed: 42);

      // В I квартале останавливаем продажи -> убыток из-за ФОТ (3 месяца по 11 400 Br)
      for (final p in sim.enterprise.preset.products) {
        sim.enterprise.productionPlan[p.id] = 0;
      }

      // Прогоняем I квартал (90 дней, до 1 апреля)
      sim.runDays(90);
      expect(sim.currentDate, const SimDate(2026, 4, 1));

      // Налог за Q1 равен 0
      var balTax = sim.enterprise.ledger.getBalance(Account.a68IncomeTax);
      expect(balTax.credit, Money.zero);

      // Во II квартале восстанавливаем производство и продажи с повышенным планом
      for (final p in sim.enterprise.preset.products) {
        sim.enterprise.productionPlan[p.id] = p.dailyProductionPlan * 3;
      }

      // Прогоняем II квартал (до 30 июня: апрель 30 + май 31 + июнь 30 = 91 день)
      sim.runDays(91);
      expect(sim.currentDate, const SimDate(2026, 7, 1));

      // Проверяем совокупный финансовый результат с 1 января по 30 июня
      final stmt = generateIncomeStatement(
        sim.enterprise.ledger,
        from: const SimDate(2026, 1, 1),
        to: const SimDate(2026, 6, 30),
      );

      if (stmt.profitBeforeTax > Money.zero) {
        // Если совокупная прибыль положительна, налог должен быть начислен
        // ровно со ставкой 20% от совокупной прибыли
        final expectedTax = stmt.profitBeforeTax.percentBp(2000);
        balTax = sim.enterprise.ledger.getBalance(Account.a68IncomeTax);
        expect(balTax.credit, expectedTax);

        // Прогоняем до 22 июля (уплата налога за II квартал)
        sim.runDays(22);
        expect(sim.currentDate, const SimDate(2026, 7, 23));

        // Налог уплачен в бюджет
        final balTaxAfter = sim.enterprise.ledger.getBalance(
          Account.a68IncomeTax,
        );
        expect(balTaxAfter.credit, Money.zero);
      }

      // Баланс сходится
      final bs = generateBalanceSheet(
        sim.enterprise.ledger,
        asOf: sim.currentDate,
      );
      expect(bs.isBalanced, isTrue);
    });

    test(
      'Preset baseline 120 days: Q1 VAT and Income Tax accrued on March 31 and paid on April 22',
      () {
        final sim = Simulation.fromPreset(seed: 42);

        // Запуск до 31 марта включительно (90 дней)
        sim.runDays(90);
        expect(sim.currentDate, const SimDate(2026, 4, 1));

        // На 31 марта проведён зачёт НДС (Дт 68.НДС Кт 18)
        final vatOffsetPostings = sim.enterprise.ledger.postings
            .where((p) => p.hasTag('vat_offset'))
            .toList();
        expect(
          vatOffsetPostings,
          isNotEmpty,
          reason: 'На конец I квартала должен быть зачёт входного НДС',
        );

        // На 31 марта начислен налог на прибыль (Дт 99 Кт 68.Прибыль)
        final incomeTaxAccrualPostings = sim.enterprise.ledger.postings
            .where((p) => p.hasTag('income_tax_accrual'))
            .toList();
        expect(
          incomeTaxAccrualPostings,
          isNotEmpty,
          reason: 'На конец I квартала должен быть начислен налог на прибыль',
        );

        // Прогоняем до 22 апреля (день уплаты)
        sim.runDays(21);
        expect(sim.currentDate, const SimDate(2026, 4, 22));

        sim.step(); // Выполняем 22 апреля
        expect(sim.currentDate, const SimDate(2026, 4, 23));

        // Проверяем проводки уплаты НДС и налога на прибыль 22 апреля
        final vatPaymentPostings = sim.enterprise.ledger.postings
            .where((p) => p.hasTag('vat_payment'))
            .toList();
        expect(vatPaymentPostings, isNotEmpty);

        final incomeTaxPaymentPostings = sim.enterprise.ledger.postings
            .where((p) => p.hasTag('income_tax_payment'))
            .toList();
        expect(incomeTaxPaymentPostings, isNotEmpty);

        // Обязательства по закрытому периоду Q1 уплачены в бюджет
        expect(sim.enterprise.vatPayableForClosedPeriod, Money.zero);
        expect(sim.enterprise.incomeTaxPayableForClosedPeriod, Money.zero);

        // Сальдо счёта налога на прибыль обнулилось
        expect(
          sim.enterprise.ledger.getBalance(Account.a68IncomeTax).credit,
          Money.zero,
        );
        // Сальдо сч. 68.НДС на 22 апреля содержит только текущие продажи за 1..22 апреля (2 564.23 Br),
        // так как НДС за Q2 уплачивается только по окончании квартала 22 июля (F01, ECONOMIC_MODEL.md §3)
        expect(
          sim.enterprise.ledger.getBalance(Account.a68Vat).credit,
          const Money(256423),
        );

        // Баланс сходится
        final bs = generateBalanceSheet(
          sim.enterprise.ledger,
          asOf: sim.currentDate,
        );
        expect(bs.isBalanced, isTrue);
      },
    );
  });
}
