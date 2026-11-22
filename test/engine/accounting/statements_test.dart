import 'package:economic_lab/engine/accounting/accounts.dart';
import 'package:economic_lab/engine/accounting/ledger.dart';
import 'package:economic_lab/engine/accounting/statements.dart';
import 'package:economic_lab/engine/calendar.dart';
import 'package:economic_lab/engine/money.dart';
import 'package:economic_lab/engine/simulation.dart';
import 'package:test/test.dart';

void main() {
  group('Accounting Statements (T18)', () {
    late Ledger ledger;

    setUp(() {
      ledger = Ledger();

      // Setup realistic bakery initial balances on 01.01.2026 (§11.7)
      // Assets:
      //  01: 65 000.00 Br
      //  10:  1 255.80 Br
      //  51: 18 744.20 Br
      // Liabilities & Equity:
      //  80: 55 000.00 Br
      //  67: 30 000.00 Br
      // Total 85 000.00 Br
      ledger.post(
        date: const SimDate(2026, 1, 1),
        debit: Account.a01,
        credit: Account.a00,
        amount: const Money(6500000),
        description: 'Ввод остатка ОС (печь и витрины)',
      );
      ledger.post(
        date: const SimDate(2026, 1, 1),
        debit: Account.a10,
        credit: Account.a00,
        amount: const Money(125580),
        description: 'Ввод остатка материалов',
      );
      ledger.post(
        date: const SimDate(2026, 1, 1),
        debit: Account.a51,
        credit: Account.a00,
        amount: const Money(1874420),
        description: 'Ввод остатка на расчётном счёте',
      );
      ledger.post(
        date: const SimDate(2026, 1, 1),
        debit: Account.a00,
        credit: Account.a80,
        amount: const Money(5500000),
        description: 'Ввод уставного капитала',
      );
      ledger.post(
        date: const SimDate(2026, 1, 1),
        debit: Account.a00,
        credit: Account.a67,
        amount: const Money(3000000),
        description: 'Ввод остатка долгосрочного кредита',
      );

      // 18 further transactions in January 2026:
      // 1. Purchase flour 500.00 Br (without VAT) + 10% VAT 50.00 Br = 550.00 Br
      ledger.post(
        date: const SimDate(2026, 1, 3),
        debit: Account.a10,
        credit: Account.a60,
        amount: const Money(50000),
        description: 'Поставка муки',
      );
      ledger.post(
        date: const SimDate(2026, 1, 3),
        debit: Account.a18,
        credit: Account.a60,
        amount: const Money(5000),
        description: 'Входной НДС 10% по муке',
      );

      // 2. Pay supplier for flour
      ledger.post(
        date: const SimDate(2026, 1, 4),
        debit: Account.a60,
        credit: Account.a51,
        amount: const Money(55000),
        description: 'Оплата поставщику муки',
      );

      // 3. Raw materials released into production
      ledger.post(
        date: const SimDate(2026, 1, 5),
        debit: Account.a43,
        credit: Account.a10,
        amount: const Money(60000),
        description: 'Сырьё списано в готовую выпечку',
      );

      // 4. Retail cash sales: 440.00 Br (including 10% VAT 40.00 Br)
      ledger.post(
        date: const SimDate(2026, 1, 6),
        debit: Account.a50,
        credit: Account.a90Revenue,
        amount: const Money(44000),
        description: 'Розничная выручка в кассу',
      );
      ledger.post(
        date: const SimDate(2026, 1, 6),
        debit: Account.a90Vat,
        credit: Account.a68Vat,
        amount: const Money(4000),
        description: 'НДС 10% с наличной выручки',
      );

      // 5. Retail card sales: 660.00 Br (including 10% VAT 60.00 Br)
      ledger.post(
        date: const SimDate(2026, 1, 6),
        debit: Account.a57,
        credit: Account.a90Revenue,
        amount: const Money(66000),
        description: 'Розничная выручка по картам',
      );
      ledger.post(
        date: const SimDate(2026, 1, 6),
        debit: Account.a90Vat,
        credit: Account.a68Vat,
        amount: const Money(6000),
        description: 'НДС 10% с карточной выручки',
      );

      // 6. Cash deposit from register into bank account (internal transfer 50 -> 51)
      ledger.post(
        date: const SimDate(2026, 1, 7),
        debit: Account.a51,
        credit: Account.a50,
        amount: const Money(40000),
        description: 'Инкассация наличной выручки на расчётный счёт',
      );

      // 7. Acquiring funds credited to bank account (660 Br - 1.6% fee 10.56 Br = 649.44 Br)
      ledger.post(
        date: const SimDate(2026, 1, 7),
        debit: Account.a51,
        credit: Account.a57,
        amount: const Money(64944),
        description: 'Зачисление эквайринга за вычетом комиссии',
      );
      ledger.post(
        date: const SimDate(2026, 1, 7),
        debit: Account.a90Selling,
        credit: Account.a57,
        amount: const Money(1056),
        description: 'Комиссия банка за эквайринг (1.6%)',
      );

      // 8. Cost of goods sold write-off
      ledger.post(
        date: const SimDate(2026, 1, 8),
        debit: Account.a90Cost,
        credit: Account.a43,
        amount: const Money(35000),
        description: 'Списание себестоимости реализованной продукции',
      );

      // 9. Spoilage write-off (unsold baked items)
      ledger.post(
        date: const SimDate(2026, 1, 8),
        debit: Account.a90Spoilage,
        credit: Account.a43,
        amount: const Money(2000),
        description: 'Списание непроданной вчерашней выпечки',
      );

      // 10. Rent expense for January (200.00 Br without VAT + 40.00 Br VAT = 240.00 Br)
      ledger.post(
        date: const SimDate(2026, 1, 10),
        debit: Account.a90Admin,
        credit: Account.a76,
        amount: const Money(20000),
        description: 'Аренда помещения за январь',
      );
      ledger.post(
        date: const SimDate(2026, 1, 10),
        debit: Account.a18,
        credit: Account.a76,
        amount: const Money(4000),
        description: 'Входной НДС 20% по аренде',
      );
      ledger.post(
        date: const SimDate(2026, 1, 10),
        debit: Account.a76,
        credit: Account.a51,
        amount: const Money(24000),
        description: 'Оплата аренды с расчётного счёта',
      );

      // 11. Accrue employee salaries (180.00 Br)
      ledger.post(
        date: const SimDate(2026, 1, 15),
        debit: Account.a90Admin,
        credit: Account.a70,
        amount: const Money(18000),
        description: 'Начислена заработная плата',
      );
      // Employer social charges: FSZN 34% (61.20 Br) and Belgosstrakh 0.6% (1.08 Br)
      ledger.post(
        date: const SimDate(2026, 1, 15),
        debit: Account.a90Admin,
        credit: Account.a69,
        amount: const Money(6120),
        description: 'Начислены взносы ФСЗН нанимателя (34%)',
      );
      ledger.post(
        date: const SimDate(2026, 1, 15),
        debit: Account.a90Admin,
        credit: Account.a76Insurance,
        amount: const Money(108),
        description: 'Начислен страховой взнос Белгосстрах (0.6%)',
      );

      // Employee withholdings: PIT 13% (23.40 Br) and FSZN 1% (1.80 Br)
      ledger.post(
        date: const SimDate(2026, 1, 15),
        debit: Account.a70,
        credit: Account.a68Pit,
        amount: const Money(2340),
        description: 'Удержан подоходный налог (13%)',
      );
      ledger.post(
        date: const SimDate(2026, 1, 15),
        debit: Account.a70,
        credit: Account.a69,
        amount: const Money(180),
        description: 'Удержан взнос в ФСЗН с работника (1%)',
      );

      // Pay salary net to employee (180.00 - 23.40 - 1.80 = 154.80 Br)
      ledger.post(
        date: const SimDate(2026, 1, 16),
        debit: Account.a70,
        credit: Account.a51,
        amount: const Money(15480),
        description: 'Выплачена зарплата сотрудникам с р/с',
      );

      // 12. Depreciation of equipment for month (95.00 Br)
      ledger.post(
        date: const SimDate(2026, 1, 31),
        debit: Account.a90Admin,
        credit: Account.a02,
        amount: const Money(9500),
        description: 'Начислена амортизация оборудования',
      );

      // 13. Loan interest accrual (35.00 Br) and payment (annuity 102.53 Br: 35.00 interest + 67.53 principal)
      ledger.post(
        date: const SimDate(2026, 1, 31),
        debit: Account.a91Interest,
        credit: Account.a67,
        amount: const Money(3500),
        description: 'Начислены проценты по кредиту',
      );
      ledger.post(
        date: const SimDate(2026, 1, 31),
        debit: Account.a67,
        credit: Account.a51,
        amount: const Money(10253),
        description: 'Списание аннуитетного платежа по кредиту',
      );

      // 14. Month close: close nominal subaccounts 90 and 91 to 99
      // Revenue credit: 1 100.00 Br -> close to 99
      ledger.post(
        date: const SimDate(2026, 1, 31),
        debit: Account.a90Revenue,
        credit: Account.a99,
        amount: const Money(110000),
        description: 'Закрытие выручки на фин. результат',
      );
      // VAT debit: 100.00 Br -> close to 99
      ledger.post(
        date: const SimDate(2026, 1, 31),
        debit: Account.a99,
        credit: Account.a90Vat,
        amount: const Money(10000),
        description: 'Закрытие НДС на фин. результат',
      );
      // Cost debit: 350.00 Br -> close to 99
      ledger.post(
        date: const SimDate(2026, 1, 31),
        debit: Account.a99,
        credit: Account.a90Cost,
        amount: const Money(35000),
        description: 'Закрытие себестоимости на фин. результат',
      );
      // Spoilage debit: 20.00 Br -> close to 99
      ledger.post(
        date: const SimDate(2026, 1, 31),
        debit: Account.a99,
        credit: Account.a90Spoilage,
        amount: const Money(2000),
        description: 'Закрытие списаний порчи на фин. результат',
      );
      // Admin debit: 200.00 + 180.00 + 61.20 + 1.08 + 95.00 = 537.28 Br -> close to 99
      ledger.post(
        date: const SimDate(2026, 1, 31),
        debit: Account.a99,
        credit: Account.a90Admin,
        amount: const Money(53728),
        description: 'Закрытие управленческих затрат на фин. результат',
      );
      // Selling debit: 10.56 Br -> close to 99
      ledger.post(
        date: const SimDate(2026, 1, 31),
        debit: Account.a99,
        credit: Account.a90Selling,
        amount: const Money(1056),
        description: 'Закрытие коммерческих расходов на фин. результат',
      );
      // Interest debit: 35.00 Br -> close to 99
      ledger.post(
        date: const SimDate(2026, 1, 31),
        debit: Account.a99,
        credit: Account.a91Interest,
        amount: const Money(3500),
        description: 'Закрытие процентов по кредиту на фин. результат',
      );

      // Profit before tax = 1100 - 100 - 350 - 20 - 537.28 - 10.56 - 35 = 47.16 Br (4 716 kopecks)
      // Income tax 20%: 47.16 * 0.20 = 9.432 -> 9.43 Br (943 kopecks)
      ledger.post(
        date: const SimDate(2026, 1, 31),
        debit: Account.a99,
        credit: Account.a68IncomeTax,
        amount: const Money(943),
        description: 'Начислен налог на прибыль (20%)',
      );
    });

    test('Balance Sheet balances strictly (Assets == Liabilities + Equity)', () {
      final balanceSheet = generateBalanceSheet(
        ledger,
        asOf: const SimDate(2026, 1, 31),
      );

      expect(balanceSheet.isBalanced, isTrue);
      expect(balanceSheet.totalAssets, balanceSheet.totalLiabilitiesAndEquity);
      expect(balanceSheet.imbalance, Money.zero);

      // Fixed assets net: 65 000.00 - 95.00 = 64 905.00 Br
      expect(balanceSheet.fixedAssetsGross, const Money(6500000));
      expect(balanceSheet.accumulatedDepreciation, const Money(9500));
      expect(balanceSheet.fixedAssetsNet, const Money(6490500));

      // Inventories: Materials (1255.80 + 500 - 600 = 1155.80 Br) + Finished Goods (600 - 350 - 20 = 230 Br) = 1385.80 Br
      expect(balanceSheet.materials, const Money(115580));
      expect(balanceSheet.finishedGoods, const Money(23000));
      expect(balanceSheet.totalInventories, const Money(138580));

      // Cash: Account 50 (440 - 400 = 40 Br) + Account 51 (18744.20 - 550 + 400 + 649.44 - 240 - 154.80 - 102.53 = 18746.31 Br)
      expect(balanceSheet.cashRegister, const Money(4000));
      expect(balanceSheet.bankAccount, const Money(1874631));
      expect(balanceSheet.totalCash, const Money(1878631));

      // Total assets
      expect(
        balanceSheet.totalAssets,
        balanceSheet.nonCurrentAssets + balanceSheet.currentAssets,
      );
    });

    test(
      'Income Statement net profit matches balance sheet retained profit / 99 account change',
      () {
        final incomeStatement = generateIncomeStatement(
          ledger,
          from: const SimDate(2026, 1, 1),
          to: const SimDate(2026, 1, 31),
        );

        // Gross revenue: 1 100.00 Br
        expect(incomeStatement.revenueGross, const Money(110000));
        // VAT on sales: 100.00 Br
        expect(incomeStatement.vatOnSales, const Money(10000));
        // Net revenue: 1 000.00 Br
        expect(incomeStatement.revenueNet, const Money(100000));

        // Cost of sales: 350.00 + 20.00 = 370.00 Br
        expect(incomeStatement.costOfGoodsSold, const Money(37000));
        // Gross profit: 1 000.00 - 370.00 = 630.00 Br
        expect(incomeStatement.grossProfit, const Money(63000));

        // Admin expenses: 537.28 Br
        expect(incomeStatement.administrativeExpenses, const Money(53728));
        // Selling expenses: 10.56 Br
        expect(incomeStatement.sellingExpenses, const Money(1056));

        // Operating profit: 630.00 - 537.28 - 10.56 = 82.16 Br
        expect(incomeStatement.operatingProfit, const Money(8216));

        // Interest expense: 35.00 Br
        expect(incomeStatement.interestExpense, const Money(3500));

        // Profit before tax: 82.16 - 35.00 = 47.16 Br
        expect(incomeStatement.profitBeforeTax, const Money(4716));

        // Income tax: 9.43 Br
        expect(incomeStatement.incomeTax, const Money(943));

        // Net profit: 47.16 - 9.43 = 37.73 Br
        expect(incomeStatement.netProfit, const Money(3773));

        // Verify that Net Profit EXACTLY equals account 99 net balance on 31.01.2026
        final bal99 = ledger.getBalance(
          Account.a99,
          asOf: const SimDate(2026, 1, 31),
        );
        expect(bal99.credit, const Money(3773));
        expect(bal99.debit, Money.zero);
        expect(bal99.credit, incomeStatement.netProfit);
      },
    );

    test(
      'Cash Flow Statement ending cash strictly matches ending balance of accounts 50 + 51',
      () {
        final cashFlow = generateCashFlowStatement(
          ledger,
          from: const SimDate(2026, 1, 1),
          to: const SimDate(2026, 1, 31),
        );

        final bal50 = ledger.getBalance(
          Account.a50,
          asOf: const SimDate(2026, 1, 31),
        );
        final bal51 = ledger.getBalance(
          Account.a51,
          asOf: const SimDate(2026, 1, 31),
        );
        final totalEndingCash = bal50.debit + bal51.debit;

        expect(cashFlow.endingCash, totalEndingCash);
        expect(cashFlow.endingCash, const Money(4000 + 1874631));

        // Beginning cash on 01.01 before operations:
        // Note: Initial cash posting was on 01.01.2026, so within period [01.01, 31.01]
        // beginning cash is 0, net change is 18 786.31, ending cash is 18 786.31.
        expect(
          cashFlow.endingCash,
          cashFlow.beginningCash + cashFlow.netCashFlow,
        );
      },
    );

    test(
      'Marginal Statement computes correct contribution margin and operational results',
      () {
        final marginal = generateMarginalStatement(
          ledger,
          from: const SimDate(2026, 1, 1),
          to: const SimDate(2026, 1, 31),
        );

        // Revenue net: 1 000.00 Br
        expect(marginal.revenueNet, const Money(100000));

        // Variable costs: raw materials (350.00) + spoilage (20.00) + acquiring fee (10.56) = 380.56 Br
        expect(marginal.variableCosts, const Money(38056));

        // Contribution margin = 1 000.00 - 380.56 = 619.44 Br
        expect(marginal.contributionMargin, const Money(61944));

        // Fixed costs: rent (200.00) + payroll (180.00) + social (61.20 + 1.08) + depreciation (95.00) = 537.28 Br
        expect(marginal.fixedCosts, const Money(53728));

        // Operating profit: 619.44 - 537.28 = 82.16 Br
        expect(marginal.operatingProfit, const Money(8216));

        // Profit before tax: 82.16 - 35.00 = 47.16 Br
        expect(marginal.profitBeforeTax, const Money(4716));

        // Net profit = 37.73 Br
        expect(marginal.netProfit, const Money(3773));
      },
    );

    test('Cash Flow Statement handles negative bank balance (overdraft)', () {
      final l = Ledger();
      // Начальный остаток 100 Br на сч. 51
      l.post(
        date: const SimDate(2026, 1, 1),
        debit: Account.a51,
        credit: Account.a00,
        amount: const Money(10000),
        description: 'Ввод остатка',
      );
      // Оплата поставщику 250 Br (уход в овердрафт на -150 Br)
      l.post(
        date: const SimDate(2026, 1, 5),
        debit: Account.a60,
        credit: Account.a51,
        amount: const Money(25000),
        description: 'Оплата поставщику',
      );

      final cfs = generateCashFlowStatement(
        l,
        from: const SimDate(2026, 1, 2),
        to: const SimDate(2026, 1, 10),
      );

      expect(cfs.beginningCash, const Money(10000));
      expect(cfs.endingCash, const Money(-15000));
      expect(cfs.netCashFlow, const Money(-25000));
      expect(cfs.endingCash, equals(cfs.beginningCash + cfs.netCashFlow));
    });

    test(
      'Cash Flow Statement classifies CapEx and disposal cash into investing activity',
      () {
        final l = Ledger();
        l.post(
          date: const SimDate(2026, 1, 1),
          debit: Account.a51,
          credit: Account.a00,
          amount: const Money(500000),
          description: 'Ввод остатка',
        );
        // Покупка ОС с тегом capex: Дт 60 Кт 51
        l.post(
          date: const SimDate(2026, 1, 10),
          debit: Account.a60,
          credit: Account.a51,
          amount: const Money(300000),
          description: 'Оплата оборудования',
          tags: ['capex'],
        );
        // Продажа старого ОС с тегом disposal_cash: Дт 51 Кт 62
        l.post(
          date: const SimDate(2026, 1, 15),
          debit: Account.a51,
          credit: Account.a62,
          amount: const Money(100000),
          description: 'Поступление от продажи оборудования',
          tags: ['disposal_cash'],
        );

        final cfs = generateCashFlowStatement(
          l,
          from: const SimDate(2026, 1, 2),
          to: const SimDate(2026, 1, 20),
        );

        expect(cfs.investingOutflows, const Money(300000));
        expect(cfs.investingInflows, const Money(100000));
        expect(cfs.netInvestingCashFlow, const Money(-200000));
        expect(cfs.operatingOutflows, Money.zero);
        expect(cfs.operatingInflows, Money.zero);
        expect(cfs.endingCash, equals(cfs.beginningCash + cfs.netCashFlow));
      },
    );

    test(
      'Bakery January simulation marginal statement: CMD ratio in [0.65, 0.75], operating profit matches P&L',
      () {
        final sim = Simulation.fromPreset();
        sim.runDays(31);

        expect(sim.enterprise.monthlyReports.length, equals(1));
        final janReport = sim.enterprise.monthlyReports.first;
        final marginal = janReport.marginalStatement;
        final pnl = janReport.incomeStatement;

        // Коэффициент маржинального дохода Кмд ≈ 0.68..0.72 (около 70%)
        expect(
          marginal.contributionMarginRatio,
          greaterThanOrEqualTo(0.65),
          reason: 'Кмд должен быть >= 0.65',
        );
        expect(
          marginal.contributionMarginRatio,
          lessThanOrEqualTo(0.75),
          reason: 'Кмд должен быть <= 0.75',
        );

        // Фундаментальное равенство операционной прибыли:
        expect(
          marginal.operatingProfit,
          equals(pnl.operatingProfit),
          reason:
              'Операционная прибыль в маржинальном отчёте строго равна ОПиУ',
        );
        expect(
          marginal.profitBeforeTax,
          equals(pnl.profitBeforeTax),
          reason: 'Прибыль до налогообложения строго равна ОПиУ',
        );
        expect(
          marginal.netProfit,
          equals(pnl.netProfit),
          reason: 'Чистая прибыль строго равна ОПиУ',
        );

        // Постоянные затраты содержат ФОТ и взносы всех сотрудников (~15 344 Br),
        // аренду (~2 917 Br без НДС), коммуналку (~1 100 Br без НДС), маркетинг,
        // бухгалтерию, связь, ТО и амортизацию (950 Br) -> около 21 911 Br
        expect(
          marginal.fixedCosts.kopecks,
          greaterThan(2100000),
          reason: 'Постоянные затраты пекарни за месяц должны быть > 21 000 Br',
        );
        expect(
          marginal.fixedCosts.kopecks,
          lessThan(2300000),
          reason: 'Постоянные затраты пекарни за месяц должны быть < 23 000 Br',
        );
      },
    );
  });
}
