import 'package:flutter_test/flutter_test.dart';
import 'package:economic_lab/engine/accounting/accounts.dart';
import 'package:economic_lab/engine/accounting/statements.dart';
import 'package:economic_lab/engine/calendar.dart';
import 'package:economic_lab/engine/money.dart';
import 'package:economic_lab/engine/settings/sim_settings.dart';
import 'package:economic_lab/engine/simulation.dart';

void main() {
  group('F10: Month Audit & Economic Model Verification (§11.8)', () {
    test(
      'Bakery preset 120-day benchmark audit: January 2026, Q1 close, and April tax payments',
      () {
        final defaultSettings = SimSettings.defaults();
        final settings = defaultSettings.copyWith(
          simulation: defaultSettings.simulation.copyWith(
            demandNoise: 0.0,
            purchaseInflationYearly: 0.0,
          ),
        );

        final sim = Simulation.fromPreset(
          settings: settings,
          seed: 42,
          registerEvents: false,
        );

        final ledger = sim.enterprise.ledger;

        // ---------------------------------------------------------------------
        // 1. Январь 2026 (31 день: с 1 по 31 января включительно)
        // ---------------------------------------------------------------------
        for (var d = 0; d < 31; d++) {
          final bal = generateBalanceSheet(ledger, asOf: sim.currentDate);
          expect(
            bal.isBalanced,
            isTrue,
            reason: 'Баланс должен сходиться каждый день (${sim.currentDate})',
          );
          expect(
            bal.totalAssets,
            equals(bal.totalLiabilitiesAndEquity),
            reason: 'Активы == Пассивы на ${sim.currentDate}',
          );
          // Остатки на складе неотрицательны
          for (final entry in sim.enterprise.materialStock.entries) {
            expect(
              entry.value,
              greaterThanOrEqualTo(0.0),
              reason: 'Запас материала ${entry.key} >= 0',
            );
          }
          for (final entry in sim.enterprise.finishedGoodsStock.entries) {
            expect(
              entry.value,
              greaterThanOrEqualTo(0),
              reason: 'Остаток продукции ${entry.key} >= 0',
            );
          }

          // Проверка: 22 января НДС НЕ должен платиться
          if (sim.currentDate.month == 1 && sim.currentDate.day == 22) {
            final vatPayments = ledger.postings
                .where(
                  (p) =>
                      p.date == const SimDate(2026, 1, 22) &&
                      p.debit.code == '68.НДС' &&
                      p.credit.code == '51',
                )
                .toList();
            expect(
              vatPayments,
              isEmpty,
              reason:
                  'НДС не должен уплачиваться в первом месяце квартала (22 января)',
            );
          }

          sim.step();
        }

        // На 31 января (после завершения всех 31 шагов января):
        final asOfJan31 = const SimDate(2026, 1, 31);

        // ФОТ и налоги с зарплаты:
        final bal70 = ledger.getBalance(
          Account.fromCode('70'),
          asOf: asOfJan31,
        );
        // Начисление ФОТ: Дт 20/26/44 Кт 70 на сумму 11 400.00 Br (кредитовый оборот)
        final fotAccrued = ledger.getCreditTurnover(
          Account.fromCode('70'),
          to: asOfJan31,
        );
        expect(
          fotAccrued,
          equals(const Money(1140000)),
          reason:
              'Начисленный ФОТ за месяц (кредитовый оборот сч. 70) = 11 400.00 Br',
        );

        // Аванс выплачен 20 января: 4 560.00 Br
        final advanceTurnover = ledger.getDebitTurnover(
          Account.fromCode('70'),
          to: const SimDate(2026, 1, 20),
        );
        expect(
          advanceTurnover,
          equals(const Money(456000)),
          reason: 'Выплаченный аванс 20.01 = 4 560.00 Br (40% от 11 400 Br)',
        );

        // Остаток задолженности к выплате 5 февраля «на руки»: 11 400 - 1 482 (подоходный) - 114 (1% ФСЗН) - 4 560 = 5 244.00 Br
        expect(
          bal70.credit,
          equals(const Money(524400)),
          reason:
              'Остаток задолженности «на руки» на 31.01 к выплате 5 февраля = 5 244.00 Br',
        );

        // Подоходный налог 13%: 1 482.00 Br на сч. 68.Подоходный
        final balPit = ledger.getBalance(
          Account.fromCode('68.Подоходный'),
          asOf: asOfJan31,
        );
        expect(
          balPit.credit,
          equals(const Money(148200)),
          reason: 'Подоходный налог 13% = 1 482.00 Br',
        );

        // ФСЗН: 34% нанимателя (3 876.00 Br) + 1% работника (114.00 Br) = 3 990.00 Br на сч. 69
        final bal69 = ledger.getBalance(
          Account.fromCode('69'),
          asOf: asOfJan31,
        );
        expect(
          bal69.credit,
          equals(const Money(399000)),
          reason: 'Взносы в ФСЗН (34% + 1%) = 3 990.00 Br',
        );

        // Белгосстрах 0.6%: 68.40 Br
        final bal76 = ledger.getBalance(
          Account.fromCode('76'),
          asOf: asOfJan31,
        );
        expect(
          bal76.credit.kopecks,
          greaterThanOrEqualTo(6840),
          reason: 'Начислен Белгосстрах 0.6% = 68.40 Br',
        );

        // Амортизация за январь: 950.00 Br на сч. 02
        final bal02 = ledger.getBalance(
          Account.fromCode('02'),
          asOf: asOfJan31,
        );
        expect(
          bal02.credit,
          equals(const Money(95000)),
          reason: 'Амортизация за месяц = 950.00 Br (§11.8)',
        );

        // Счета затрат закрыты на 90: сальдо 20, 26, 44 = 0
        final bal20 = ledger.getBalance(
          Account.fromCode('20'),
          asOf: asOfJan31,
        );
        final bal26 = ledger.getBalance(
          Account.fromCode('26'),
          asOf: asOfJan31,
        );
        final bal44 = ledger.getBalance(
          Account.fromCode('44'),
          asOf: asOfJan31,
        );
        expect(
          bal20.netAmount,
          equals(Money.zero),
          reason: 'Счёт 20 закрыт в 0',
        );
        expect(
          bal26.netAmount,
          equals(Money.zero),
          reason: 'Счёт 26 закрыт в 0',
        );
        expect(
          bal44.netAmount,
          equals(Money.zero),
          reason: 'Счёт 44 закрыт в 0',
        );

        // Отчёты за январь 2026:
        final pnl = generateIncomeStatement(
          ledger,
          from: const SimDate(2026, 1, 1),
          to: asOfJan31,
        );
        final marginal = generateMarginalStatement(
          ledger,
          from: const SimDate(2026, 1, 1),
          to: asOfJan31,
        );

        // Сверка маржинального отчёта и ОПиУ:
        // 1. Постоянные затраты ≈ 21 911 Br (с поправкой ±100 Br на 31 день)
        expect(
          marginal.fixedCosts.kopecks,
          inInclusiveRange(2181100, 2201100),
          reason:
              'Постоянные затраты ≈ 21 911 Br (факт: ${marginal.fixedCosts})',
        );

        // 2. Коэффициент маржинального дохода ≈ 70% (в диапазоне [0.66, 0.74])
        expect(
          marginal.contributionMarginRatio,
          inInclusiveRange(0.66, 0.74),
          reason:
              'Кмд ≈ 70% (факт: ${(marginal.contributionMarginRatio * 100).toStringAsFixed(1)}%)',
        );

        // 3. Прибыль от реализации в маржинальном отчёте равна прибыли от реализации в ОПиУ до копейки
        expect(
          marginal.operatingProfit,
          equals(pnl.operatingProfit),
          reason: 'operatingProfit в MarginalStatement == IncomeStatement',
        );

        // 4. Проценты по кредиту за январь ≈ 350 Br
        expect(
          pnl.interestExpense,
          equals(const Money(35000)),
          reason:
              'Проценты по кредиту 30 000 Br при 14% годовых за 31 день ≈ 350.00 Br',
        );

        // 5. В январе налог на прибыль = 0 (квартальный налог)
        expect(
          pnl.incomeTax,
          equals(Money.zero),
          reason: 'Налог на прибыль за январь не начисляется (квартальный)',
        );

        // ---------------------------------------------------------------------
        // 2. Февраль и Март 2026 (до 31 марта включительно)
        // ---------------------------------------------------------------------
        while (!(sim.currentDate.month == 4 && sim.currentDate.day == 1)) {
          final bal = generateBalanceSheet(ledger, asOf: sim.currentDate);
          expect(bal.isBalanced, isTrue);

          // Проверка: 22 февраля и 22 марта НДС также НЕ платится
          if ((sim.currentDate.month == 2 || sim.currentDate.month == 3) &&
              sim.currentDate.day == 22) {
            final vatPayments = ledger.postings
                .where(
                  (p) =>
                      p.date == sim.currentDate &&
                      p.debit.code == '68.НДС' &&
                      p.credit.code == '51',
                )
                .toList();
            expect(
              vatPayments,
              isEmpty,
              reason:
                  'НДС не должен уплачиваться в середине квартала (${sim.currentDate})',
            );
          }

          sim.step();
        }

        // Конец Q1: 31 марта
        final asOfMar31 = const SimDate(2026, 3, 31);

        // 1. Произошёл зачёт входного НДС (Дт 68.НДС Кт 18): сальдо сч. 18 обнулилось или зачтено
        final bal18AtQ1 = ledger.getBalance(
          Account.fromCode('18'),
          asOf: asOfMar31,
        );
        expect(
          bal18AtQ1.netAmount,
          equals(Money.zero),
          reason: 'Входной НДС на сч. 18 полностью зачтён в конце квартала',
        );

        // 2. Начислен налог на прибыль за Q1 (20% от прибыли до налогообложения)
        final pnlQ1 = generateIncomeStatement(
          ledger,
          from: const SimDate(2026, 1, 1),
          to: asOfMar31,
        );
        final balIncomeTaxQ1 = ledger.getBalance(
          Account.fromCode('68.Прибыль'),
          asOf: asOfMar31,
        );
        expect(
          balIncomeTaxQ1.credit > Money.zero,
          isTrue,
          reason: 'Начислен налог на прибыль за Q1',
        );
        expect(
          balIncomeTaxQ1.credit,
          equals(pnlQ1.incomeTax),
          reason: 'Сальдо 68.Прибыль совпадает с pnlQ1.incomeTax',
        );

        // ---------------------------------------------------------------------
        // 3. Апрель 2026: проверка 15.04 и уплаты налогов 22.04
        // ---------------------------------------------------------------------
        while (!(sim.currentDate.month == 4 && sim.currentDate.day == 24)) {
          if (sim.currentDate.month == 4 && sim.currentDate.day == 15) {
            // Остаток основного долга по кредиту на 15.04 = 27 251.04 Br (§11.8)
            expect(
              sim.enterprise.loanPrincipal,
              equals(const Money(2725104)),
              reason:
                  'Остаток основного долга по кредиту на 15.04 ровно 27 251.04 Br (§11.8)',
            );

            // Счёт 76 по электроэнергии: нет бесконтрольного накопления
            final bal76On15 = ledger.getBalance(
              Account.fromCode('76'),
              asOf: sim.currentDate,
            );
            // Задолженность 76 состоит только из текущих обязательств за апрель
            expect(
              (bal76On15.credit - bal76On15.debit) < const Money(300000),
              isTrue,
              reason:
                  'Счёт 76 не накапливается бесконтрольно, оплачивается ежемесячно',
            );
          }

          sim.step();
        }

        // 22 апреля: уплата налогов за Q1
        final asOfApr22 = const SimDate(2026, 4, 22);

        // Налог на прибыль за Q1 уплачен: сальдо сч. 68.Прибыль = 0
        final balIncomeTaxApr22 = ledger.getBalance(
          Account.fromCode('68.Прибыль'),
          asOf: asOfApr22,
        );
        expect(
          balIncomeTaxApr22.credit - balIncomeTaxApr22.debit,
          equals(Money.zero),
          reason: 'Налог на прибыль за Q1 полностью уплачен 22 апреля',
        );

        // НДС за Q1 уплачен 22 апреля
        final vatAprPayments = ledger.postings
            .where(
              (p) =>
                  p.date == asOfApr22 &&
                  p.debit.code == '68.НДС' &&
                  p.credit.code == '51',
            )
            .toList();
        expect(
          vatAprPayments,
          isNotEmpty,
          reason: 'НДС за первый квартал уплачен 22 апреля',
        );
      },
    );
  });
}
