import 'package:economic_lab/engine/accounting/accounts.dart';
import 'package:economic_lab/engine/accounting/statements.dart';
import 'package:economic_lab/engine/calendar.dart';
import 'package:economic_lab/engine/money.dart';
import 'package:economic_lab/engine/reports/operation_feed.dart';
import 'package:economic_lab/engine/simulation.dart';
import 'package:test/test.dart';

void main() {
  group('T29: Month close, operation feed, 12-month simulation', () {
    test(
      'January month close: accounts 20, 26, 44 close to 90, 90/91 close to 99',
      () {
        final sim = Simulation.fromPreset();

        // Запускаем 31 день января
        sim.runDays(31);

        expect(sim.currentDate, equals(const SimDate(2026, 2, 1)));
        expect(sim.enterprise.monthlyReports.length, equals(1));

        final janReport = sim.enterprise.monthlyReports.first;
        expect(janReport.month, equals(const SimDate(2026, 1, 1)));
        expect(janReport.totalProduced, greaterThan(0));
        expect(janReport.totalSold, greaterThan(0));
        expect(janReport.endingCash > Money.zero, isTrue);
        expect(janReport.balanceSheet.isBalanced, isTrue);

        // Счета затрат 20, 26, 44 должны быть полностью закрыты на 90
        final bal20 = sim.enterprise.ledger.getBalance(Account.a20).netAmount;
        final bal26 = sim.enterprise.ledger.getBalance(Account.a26).netAmount;
        final bal44 = sim.enterprise.ledger.getBalance(Account.a44).netAmount;
        expect(bal20, equals(Money.zero), reason: 'Счёт 20 должен быть закрыт');
        expect(bal26, equals(Money.zero), reason: 'Счёт 26 должен быть закрыт');
        expect(bal44, equals(Money.zero), reason: 'Счёт 44 должен быть закрыт');

        // Финансовые результаты синтетических счетов 90 и 91 реформированы на 99
        var net90 = Money.zero;
        for (final a in Account.values.where(
          (acc) => acc.syntheticCode == '90',
        )) {
          final b = sim.enterprise.ledger.getBalance(a);
          net90 = net90 + (b.credit - b.debit);
        }
        expect(
          net90,
          equals(Money.zero),
          reason: 'Синтетический счёт 90 должен быть закрыт в ноль',
        );

        var net91 = Money.zero;
        for (final a in Account.values.where(
          (acc) => acc.syntheticCode == '91',
        )) {
          final b = sim.enterprise.ledger.getBalance(a);
          net91 = net91 + (b.credit - b.debit);
        }
        expect(
          net91,
          equals(Money.zero),
          reason: 'Синтетический счёт 91 должен быть закрыт в ноль',
        );

        // Счёт 99 содержит финансовый результат
        final bal99 = sim.enterprise.ledger.getBalance(Account.a99);
        expect(
          bal99.credit - bal99.debit,
          equals(janReport.incomeStatement.netProfit),
        );
      },
    );

    test('OperationFeed: generation from ledger and weekly aggregation', () {
      final sim = Simulation.fromPreset();
      sim.runDays(14); // 2 недели

      final feed = OperationFeed.fromLedger(sim.enterprise.ledger);
      expect(feed, isNotEmpty);

      // Проверяем наличие ключевых типов операций
      final types = feed.map((i) => i.type).toSet();
      expect(types.contains(FeedItemType.sales), isTrue);
      expect(types.contains(FeedItemType.supplies), isTrue);

      // Агрегация по неделям
      final weeklyGroups = OperationFeed.aggregateByWeek(
        feed,
        simulationStart: const SimDate(2026, 1, 1),
      );

      expect(weeklyGroups.length, equals(2));
      expect(weeklyGroups[0].weekNumber, equals(1));
      expect(weeklyGroups[1].weekNumber, equals(2));

      for (final wg in weeklyGroups) {
        expect(wg.totalRevenue >= Money.zero, isTrue);
        expect(wg.totalExpenses >= Money.zero, isTrue);
        expect(wg.netCashFlow, equals(wg.totalRevenue - wg.totalExpenses));
        expect(wg.items, isNotEmpty);
      }
    });

    test('Monthly snapshots on the 1st of each month', () {
      final sim = Simulation.fromPreset();
      sim.runDays(32); // 01.01 ... 02.02

      // На 1-е января и 1-е февраля сделаны снимки
      expect(sim.monthlySnapshots.length, equals(2));
    });

    test(
      '12-month default simulation: daily balance holds, Annual P&L = sum of 12 months',
      () {
        final sim = Simulation.fromPreset(seed: 42);

        // Запускаем полный 2026 год (365 дней)
        sim.runDays(365);

        expect(sim.currentDate, equals(const SimDate(2027, 1, 1)));
        expect(sim.enterprise.monthlyReports.length, equals(12));

        // Годовой ОПиУ с 01.01.2026 по 31.12.2026
        final annualIncome = generateIncomeStatement(
          sim.enterprise.ledger,
          from: const SimDate(2026, 1, 1),
          to: const SimDate(2026, 12, 31),
        );

        // Суммируем помесячные отчёты
        var sumRevGross = Money.zero;
        var sumVat = Money.zero;
        var sumRevNet = Money.zero;
        var sumCost = Money.zero;
        var sumGrossProfit = Money.zero;
        var sumAdmin = Money.zero;
        var sumSelling = Money.zero;
        var sumOpProfit = Money.zero;
        var sumInterest = Money.zero;
        var sumPbt = Money.zero;
        var sumIncomeTax = Money.zero;
        var sumNetProfit = Money.zero;

        for (final report in sim.enterprise.monthlyReports) {
          final is_ = report.incomeStatement;
          sumRevGross = sumRevGross + is_.revenueGross;
          sumVat = sumVat + is_.vatOnSales;
          sumRevNet = sumRevNet + is_.revenueNet;
          sumCost = sumCost + is_.costOfGoodsSold;
          sumGrossProfit = sumGrossProfit + is_.grossProfit;
          sumAdmin = sumAdmin + is_.administrativeExpenses;
          sumSelling = sumSelling + is_.sellingExpenses;
          sumOpProfit = sumOpProfit + is_.operatingProfit;
          sumInterest = sumInterest + is_.interestExpense;
          sumPbt = sumPbt + is_.profitBeforeTax;
          sumIncomeTax = sumIncomeTax + is_.incomeTax;
          sumNetProfit = sumNetProfit + is_.netProfit;

          // Каждый месячный баланс должен быть строго сбалансирован
          expect(report.balanceSheet.isBalanced, isTrue);
        }

        // Проверяем совпадение до копейки по каждой строке
        expect(
          sumRevGross,
          equals(annualIncome.revenueGross),
          reason: 'Выручка валовая',
        );
        expect(sumVat, equals(annualIncome.vatOnSales), reason: 'НДС с продаж');
        expect(
          sumRevNet,
          equals(annualIncome.revenueNet),
          reason: 'Выручка чистая',
        );
        expect(
          sumCost,
          equals(annualIncome.costOfGoodsSold),
          reason: 'Себестоимость',
        );
        expect(
          sumGrossProfit,
          equals(annualIncome.grossProfit),
          reason: 'Валовая прибыль',
        );
        expect(
          sumAdmin,
          equals(annualIncome.administrativeExpenses),
          reason: 'Управленческие расходы',
        );
        expect(
          sumSelling,
          equals(annualIncome.sellingExpenses),
          reason: 'Коммерческие расходы',
        );
        expect(
          sumOpProfit,
          equals(annualIncome.operatingProfit),
          reason: 'Прибыль от реализации',
        );
        expect(
          sumInterest,
          equals(annualIncome.interestExpense),
          reason: 'Проценты по кредиту',
        );
        expect(
          sumPbt,
          equals(annualIncome.profitBeforeTax),
          reason: 'Прибыль до налогообложения',
        );
        expect(
          sumIncomeTax,
          equals(annualIncome.incomeTax),
          reason: 'Налог на прибыль',
        );
        expect(
          sumNetProfit,
          equals(annualIncome.netProfit),
          reason: 'Чистая прибыль',
        );
      },
    );
  });
}
