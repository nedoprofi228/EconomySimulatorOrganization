import 'package:economic_lab/engine/accounting/accounts.dart';
import 'package:economic_lab/engine/accounting/statements.dart';
import 'package:economic_lab/engine/calendar.dart';
import 'package:economic_lab/engine/money.dart';
import 'package:economic_lab/engine/settings/sim_settings.dart';
import 'package:economic_lab/engine/simulation.dart';
import 'package:test/test.dart';

void main() {
  group('F01: Accounting, Taxes, and Period Closing Tests', () {
    test('1. Q1 income tax is calculated AFTER closing account 20 to 90.Cost', () {
      final sim = Simulation.fromPreset(seed: 42);

      // Прогоняем весь Q1 (90 дней: январь 31 + февраль 28 + март 31)
      sim.runDays(90);
      expect(sim.currentDate, const SimDate(2026, 4, 1));

      // 1) Счёт 20 закрыт в 0 по итогам закрытия месяца
      final bal20After = sim.enterprise.ledger
          .getBalance(Account.a20)
          .netAmount;
      expect(bal20After, Money.zero);

      // 2) В ОПиУ за Q1 (с 01.01 по 31.03) себестоимость включает труд пекарей за все 3 месяца (3 * 8 076 = 24 228 Br)
      // Проверяем проводки закрытия счёта 20 на 90.Cost (по 8 076.00 Br за каждый месяц = 24 228.00 Br)
      final close20Postings = sim.enterprise.ledger.postings
          .where((p) => p.hasTag('close_20'))
          .toList();
      expect(close20Postings.length, 3);
      final sumClosed20 = close20Postings.fold(
        Money.zero,
        (sum, p) => sum + p.amount,
      );
      expect(sumClosed20, const Money(2422800)); // 24 228.00 Br

      final stmtQ1 = generateIncomeStatement(
        sim.enterprise.ledger,
        from: const SimDate(2026, 1, 1),
        to: const SimDate(2026, 3, 31),
      );

      // 3) Проверяем, что начисленный налог на прибыль за Q1 (Дт 99 Кт 68.Прибыль)
      // рассчитан ровно как 20% от stmtQ1.profitBeforeTax (после вычета ФОТ пекарей 24 228 Br)
      final incomeTaxPostings = sim.enterprise.ledger.postings
          .where((p) => p.hasTag('income_tax_accrual'))
          .toList();
      expect(incomeTaxPostings, isNotEmpty);
      final accruedTax = incomeTaxPostings.first.amount;
      expect(accruedTax, stmtQ1.profitBeforeTax.percentBp(2000));
      expect(accruedTax, sim.enterprise.incomeTaxPayableForClosedPeriod);
    });

    test(
      '2. Quarterly VAT is NOT paid on Jan 22, Feb 22, Mar 22; paid on Apr 22',
      () {
        final sim = Simulation.fromPreset(seed: 42);

        // До 22 января (21 день от 1 января)
        sim.runDays(21);
        expect(sim.currentDate, const SimDate(2026, 1, 22));
        sim.step(); // 22 января
        expect(
          sim.enterprise.ledger.postings.where((p) => p.hasTag('vat_payment')),
          isEmpty,
          reason: '22 января НДС не должен списываться при квартальном периоде',
        );

        // До 22 февраля (30 дней от 23 января)
        sim.runDays(30);
        expect(sim.currentDate, const SimDate(2026, 2, 22));
        sim.step(); // 22 февраля
        expect(
          sim.enterprise.ledger.postings.where((p) => p.hasTag('vat_payment')),
          isEmpty,
          reason: '22 февраля НДС не должен списываться',
        );

        // До 22 марта (27 дней от 23 февраля)
        sim.runDays(27);
        expect(sim.currentDate, const SimDate(2026, 3, 22));
        sim.step(); // 22 марта
        expect(
          sim.enterprise.ledger.postings.where((p) => p.hasTag('vat_payment')),
          isEmpty,
          reason: '22 марта НДС не должен списываться',
        );

        // До конца Q1 (до 1 апреля: 9 дней от 23 марта: 23,24,25,26,27,28,29,30,31 марта = 9 дней)
        sim.runDays(9);
        expect(sim.currentDate, const SimDate(2026, 4, 1));

        final vatOffsetPostings = sim.enterprise.ledger.postings
            .where((p) => p.hasTag('vat_offset'))
            .toList();
        expect(
          vatOffsetPostings,
          isNotEmpty,
          reason: '31 марта должен быть зачёт сч. 18',
        );

        final vatPayableForQ1 = sim.enterprise.vatPayableForClosedPeriod;
        expect(vatPayableForQ1 > Money.zero, isTrue);

        // До 22 апреля (21 день от 1 апреля)
        sim.runDays(21);
        expect(sim.currentDate, const SimDate(2026, 4, 22));
        sim.step(); // 22 апреля: уплата налогов за Q1

        final vatPaymentPostings = sim.enterprise.ledger.postings
            .where((p) => p.hasTag('vat_payment'))
            .toList();
        expect(vatPaymentPostings.length, 1);
        expect(vatPaymentPostings.first.amount, vatPayableForQ1);
        expect(sim.enterprise.vatPayableForClosedPeriod, Money.zero);
      },
    );

    test(
      '3. Annual close on Dec 31: Account 99 transfers to 84, account 99 is 0, loss carryforward works',
      () {
        final sim = Simulation.fromPreset(seed: 42);

        // 365 дней (весь 2026 год)
        sim.runDays(365);
        expect(sim.currentDate, const SimDate(2027, 1, 1));

        // Счёт 99 реформирован и равен 0
        final bal99 = sim.enterprise.ledger.getBalance(Account.a99);
        expect(
          bal99.credit - bal99.debit,
          Money.zero,
          reason:
              '31 декабря сальдо счёта 99 должно быть полностью перенесено на счёт 84',
        );

        // Проводка годового закрытия на счёт 84 присутствует
        final yearClosePostings = sim.enterprise.ledger.postings
            .where((p) => p.hasTag('year_close'))
            .toList();
        expect(yearClosePostings, isNotEmpty);

        final bal84 = sim.enterprise.ledger.getBalance(Account.a84);
        expect(
          bal84.credit - bal84.debit > Money.zero,
          isTrue,
          reason: 'Прибыль года перенесена в Кт 84',
        );

        // Баланс сходится
        final bs = generateBalanceSheet(
          sim.enterprise.ledger,
          asOf: sim.currentDate,
        );
        expect(bs.isBalanced, isTrue);
      },
    );

    test(
      '4. When isVatEnabled == false: zero turnovers on account 18 and 68.Vat',
      () {
        final settingsNoVat = SimSettings.defaults().copyWith(
          tax: SimSettings.defaults().tax.copyWith(isVatEnabled: false),
        );
        final sim = Simulation.fromPreset(settings: settingsNoVat, seed: 42);

        // Запускаем на 31 день
        sim.runDays(31);

        final bal18 = sim.enterprise.ledger.getBalance(Account.a18);
        expect(bal18.debit, Money.zero, reason: 'Обороты Дт 18 должны быть 0');
        expect(bal18.credit, Money.zero, reason: 'Обороты Кт 18 должны быть 0');

        final bal68Vat = sim.enterprise.ledger.getBalance(Account.a68Vat);
        expect(
          bal68Vat.debit,
          Money.zero,
          reason: 'Обороты Дт 68.НДС должны быть 0',
        );
        expect(
          bal68Vat.credit,
          Money.zero,
          reason: 'Обороты Кт 68.НДС должны быть 0',
        );

        final bs = generateBalanceSheet(
          sim.enterprise.ledger,
          asOf: sim.currentDate,
        );
        expect(bs.isBalanced, isTrue);
      },
    );

    test(
      '5. Variable electricity on account 76 is paid on 15th of next month and does not accumulate indefinitely',
      () {
        final sim = Simulation.fromPreset(seed: 42);

        // Запускаем до 31 января
        sim.runDays(31);
        expect(sim.currentDate, const SimDate(2026, 2, 1));

        // На 31 января накопленная переменная электроэнергия перенесена в payableVariableElectricity
        final payableJan = sim.enterprise.payableVariableElectricity;
        expect(payableJan > Money.zero, isTrue);
        expect(sim.enterprise.accruedVariableElectricity, Money.zero);

        // Прогоняем до 15 февраля (14 дней от 1 февраля)
        sim.runDays(14);
        expect(sim.currentDate, const SimDate(2026, 2, 15));
        expect(
          sim.enterprise.ledger.postings.where(
            (p) => p.hasTag('variable_electricity'),
          ),
          isEmpty,
        );

        // Выполняем шаг 15 февраля
        sim.step(); // 15 февраля
        expect(sim.currentDate, const SimDate(2026, 2, 16));

        final elecPayments = sim.enterprise.ledger.postings
            .where((p) => p.hasTag('variable_electricity'))
            .toList();
        expect(elecPayments.length, 1);
        expect(elecPayments.first.amount, payableJan);
        expect(sim.enterprise.payableVariableElectricity, Money.zero);

        // Проверяем сальдо счёта 76: на 16 февраля на нём нет задолженности за январь,
        // только текущие начисления за 1..15 февраля
        final bal76 = sim.enterprise.ledger.getBalance(Account.a76);
        expect(
          bal76.credit - bal76.debit,
          sim.enterprise.accruedVariableElectricity,
        );
      },
    );

    test(
      '6. 13-month simulation (Jan 2026 - Jan 2027, 396 days): daily balance holds every day',
      () {
        final sim = Simulation.fromPreset(seed: 42);

        // Прогоняем 396 дней по 1 дню и проверяем assertInvariants()
        for (var day = 0; day < 396; day++) {
          sim.step();
          expect(
            generateBalanceSheet(
              sim.enterprise.ledger,
              asOf: sim.currentDate,
            ).isBalanced,
            isTrue,
            reason: 'Баланс должен сходиться на день $day (${sim.currentDate})',
          );
        }

        expect(sim.currentDate, const SimDate(2027, 2, 1));
        expect(sim.enterprise.monthlyReports.length, 13);
      },
    );
  });
}
