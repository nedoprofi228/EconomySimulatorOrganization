import 'package:economic_lab/engine/accounting/accounts.dart';
import 'package:economic_lab/engine/accounting/ledger.dart';
import 'package:economic_lab/engine/calendar.dart';
import 'package:economic_lab/engine/money.dart';
import 'package:test/test.dart';

void main() {
  group('Accounts (T17)', () {
    test('standard accounts have correct codes, names, and types', () {
      expect(Account.a01.code, '01');
      expect(Account.a01.type, AccountType.active);
      expect(Account.a01.name, contains('Основные средства'));

      expect(Account.a02.code, '02');
      expect(Account.a02.type, AccountType.passive);

      // In Belarus, VAT on purchases is account 18 (NOT 19 as in RF)
      expect(Account.a18.code, '18');
      expect(Account.a18.type, AccountType.active);

      expect(Account.a51.code, '51');
      expect(Account.a51.type, AccountType.active);

      expect(Account.a67.code, '67');
      expect(Account.a67.type, AccountType.passive);

      expect(Account.a80.code, '80');
      expect(Account.a80.type, AccountType.passive);

      expect(Account.a90.code, '90');
      expect(Account.a90.type, AccountType.activePassive);
    });

    test(
      'subaccounts have parentCode and syntheticAccount resolves properly',
      () {
        expect(Account.a68Vat.isSubaccount, isTrue);
        expect(Account.a68Vat.parentCode, '68');
        expect(Account.a68Vat.syntheticAccount, Account.a68);

        expect(Account.a68IncomeTax.syntheticAccount, Account.a68);
        expect(Account.a68Pit.syntheticAccount, Account.a68);
        expect(Account.a76Insurance.syntheticAccount, Account.a76);
        expect(Account.a90Revenue.syntheticAccount, Account.a90);
        expect(Account.a90Cost.syntheticAccount, Account.a90);
        expect(Account.a90Vat.syntheticAccount, Account.a90);
        expect(Account.a91Interest.syntheticAccount, Account.a91);

        expect(Account.a51.isSubaccount, isFalse);
        expect(Account.a51.parentCode, isNull);
        expect(Account.a51.syntheticAccount, Account.a51);
      },
    );

    test('lookup accounts by code', () {
      expect(Account.fromCode('01'), Account.a01);
      expect(Account.fromCode('18'), Account.a18);
      expect(Account.fromCode('68.НДС'), Account.a68Vat);
      expect(Account.tryFromCode('999'), isNull);
      expect(() => Account.fromCode('999'), throwsArgumentError);
    });
  });

  group('Posting (T17)', () {
    test('serialization round-trip', () {
      const posting = Posting(
        id: 1,
        date: SimDate(2026, 1, 15),
        debit: Account.a10,
        credit: Account.a60,
        amount: Money(125580),
        description: 'Поступление муки',
        tags: ['inventory', 'flour'],
      );

      final json = posting.toJson();
      final restored = Posting.fromJson(json);

      expect(restored.id, posting.id);
      expect(restored.date, posting.date);
      expect(restored.debit, posting.debit);
      expect(restored.credit, posting.credit);
      expect(restored.amount, posting.amount);
      expect(restored.description, posting.description);
      expect(restored.tags, posting.tags);
    });
  });

  group('Ledger (T17)', () {
    late Ledger ledger;

    setUp(() {
      ledger = Ledger();
    });

    test('forbids non-positive amounts and self-postings', () {
      expect(
        () => ledger.post(
          date: const SimDate(2026, 1, 1),
          debit: Account.a51,
          credit: Account.a80,
          amount: Money.zero,
          description: 'Zero amount',
        ),
        throwsArgumentError,
      );

      expect(
        () => ledger.post(
          date: const SimDate(2026, 1, 1),
          debit: Account.a51,
          credit: Account.a80,
          amount: const Money(-500),
          description: 'Negative amount',
        ),
        throwsArgumentError,
      );

      expect(
        () => ledger.post(
          date: const SimDate(2026, 1, 1),
          debit: Account.a51,
          credit: Account.a51,
          amount: const Money(500),
          description: 'Self-posting',
        ),
        throwsArgumentError,
      );
    });

    test('postings list is immutable from outside', () {
      ledger.post(
        date: const SimDate(2026, 1, 1),
        debit: Account.a51,
        credit: Account.a80,
        amount: const Money(5500000),
        description: 'Уставный капитал',
      );

      expect(() => ledger.postings.clear(), throwsUnsupportedError);
    });

    test('double entry rule: debit equals credit for any period', () {
      // 1. Initial capital & credit
      ledger.post(
        date: const SimDate(2026, 1, 1),
        debit: Account.a51,
        credit: Account.a80,
        amount: const Money(5500000),
        description: 'Уставный капитал',
      );
      ledger.post(
        date: const SimDate(2026, 1, 1),
        debit: Account.a51,
        credit: Account.a67,
        amount: const Money(3000000),
        description: 'Долгосрочный кредит',
      );
      // 2. Buy equipment
      ledger.post(
        date: const SimDate(2026, 1, 2),
        debit: Account.a01,
        credit: Account.a51,
        amount: const Money(6500000),
        description: 'Покупка печи и оборудования',
      );
      // 3. Buy raw materials with VAT (10% on flour)
      // Cost 1000 Br + VAT 100 Br = 1100 Br
      ledger.post(
        date: const SimDate(2026, 1, 3),
        debit: Account.a10,
        credit: Account.a60,
        amount: const Money(100000),
        description: 'Поступление муки',
      );
      ledger.post(
        date: const SimDate(2026, 1, 3),
        debit: Account.a18,
        credit: Account.a60,
        amount: const Money(10000),
        description: 'Входной НДС по муке',
      );
      // 4. Pay supplier
      ledger.post(
        date: const SimDate(2026, 1, 4),
        debit: Account.a60,
        credit: Account.a51,
        amount: const Money(110000),
        description: 'Оплата поставщику',
      );

      final totalDebit = ledger.totalDebitTurnover();
      final totalCredit = ledger.totalCreditTurnover();

      expect(totalDebit, totalCredit);
      expect(
        totalDebit,
        const Money(5500000 + 3000000 + 6500000 + 100000 + 10000 + 110000),
      );
    });

    test(
      'trial balance rule: sum of debit balances strictly equals sum of credit balances',
      () {
        // Setup bakery initial balance (ECONOMIC_MODEL.md §11.7)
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
          description: 'Ввод остатка ОС',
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
          description: 'Ввод остатка на р/с',
        );
        ledger.post(
          date: const SimDate(2026, 1, 1),
          debit: Account.a00,
          credit: Account.a80,
          amount: const Money(5500000),
          description: 'Ввод остатка уставного капитала',
        );
        ledger.post(
          date: const SimDate(2026, 1, 1),
          debit: Account.a00,
          credit: Account.a67,
          amount: const Money(3000000),
          description: 'Ввод остатка кредита',
        );

        // Verify trial balance at day 1
        var tb = ledger.getTrialBalance(
          from: const SimDate(2026, 1, 1),
          to: const SimDate(2026, 1, 1),
        );
        expect(tb.isBalanced, isTrue);
        expect(tb.totalClosingDebit, const Money(8500000));
        expect(tb.totalClosingCredit, const Money(8500000));
        // Account 00 should be completely cleared (0)
        expect(ledger.getBalance(Account.a00).netAmount, Money.zero);

        // Perform a series of daily bakery operations
        // Day 2: Materials into production
        ledger.post(
          date: const SimDate(2026, 1, 2),
          debit: Account.a43,
          credit: Account.a10,
          amount: const Money(50000),
          description: 'Сырье в производство',
        );

        // Day 3: Sales for cash 210 Br (including 10% VAT = 19.09 -> 19 Br VAT, 191 Br revenue)
        ledger.post(
          date: const SimDate(2026, 1, 3),
          debit: Account.a50,
          credit: Account.a90Revenue,
          amount: const Money(21000),
          description: 'Розничная выручка',
        );
        ledger.post(
          date: const SimDate(2026, 1, 3),
          debit: Account.a90Vat,
          credit: Account.a68Vat,
          amount: const Money(1909),
          description: 'НДС с розничной выручки',
        );
        ledger.post(
          date: const SimDate(2026, 1, 3),
          debit: Account.a90Cost,
          credit: Account.a43,
          amount: const Money(12000),
          description: 'Списание себестоимости реализованной выпечки',
        );

        // Day 4: Cash transferred to bank account 50 -> 51
        ledger.post(
          date: const SimDate(2026, 1, 4),
          debit: Account.a51,
          credit: Account.a50,
          amount: const Money(21000),
          description: 'Инкассация выручки на р/с',
        );

        // Day 5: Loan payment: interest 35.00 Br, principal 67.53 Br (total annuity 102.53)
        ledger.post(
          date: const SimDate(2026, 1, 5),
          debit: Account.a91Interest,
          credit: Account.a67,
          amount: const Money(3500),
          description: 'Начислены проценты по кредиту',
        );
        ledger.post(
          date: const SimDate(2026, 1, 5),
          debit: Account.a67,
          credit: Account.a51,
          amount: const Money(10253),
          description: 'Погашение аннуитетного платежа',
        );

        // Re-check trial balance on 2026-01-05
        tb = ledger.getTrialBalance(
          from: const SimDate(2026, 1, 1),
          to: const SimDate(2026, 1, 5),
        );

        expect(tb.isBalanced, isTrue);
        expect(tb.totalPeriodDebit, tb.totalPeriodCredit);
        expect(tb.totalClosingDebit, tb.totalClosingCredit);
      },
    );

    test('turnovers and filtering for specific periods', () {
      // January postings
      ledger.post(
        date: const SimDate(2026, 1, 10),
        debit: Account.a51,
        credit: Account.a62,
        amount: const Money(50000),
        description: 'Оплата от покупателя Январь',
      );
      // February postings
      ledger.post(
        date: const SimDate(2026, 2, 10),
        debit: Account.a51,
        credit: Account.a62,
        amount: const Money(70000),
        description: 'Оплата от покупателя Февраль',
      );
      // March postings
      ledger.post(
        date: const SimDate(2026, 3, 10),
        debit: Account.a51,
        credit: Account.a62,
        amount: const Money(90000),
        description: 'Оплата от покупателя Март',
      );

      // Query only February
      final febDebit = ledger.getDebitTurnover(
        Account.a51,
        from: const SimDate(2026, 2, 1),
        to: const SimDate(2026, 2, 28),
      );
      expect(febDebit, const Money(70000));

      // Query Jan to Feb
      final janFebDebit = ledger.getDebitTurnover(
        Account.a51,
        from: const SimDate(2026, 1, 1),
        to: const SimDate(2026, 2, 28),
      );
      expect(janFebDebit, const Money(120000));

      // Query all
      final allDebit = ledger.getDebitTurnover(Account.a51);
      expect(allDebit, const Money(210000));
    });

    test('synthetic account rollup with subaccounts', () {
      // Post on different subaccounts of 68
      ledger.post(
        date: const SimDate(2026, 1, 20),
        debit: Account.a90Vat,
        credit: Account.a68Vat,
        amount: const Money(15000),
        description: 'НДС',
      );
      ledger.post(
        date: const SimDate(2026, 1, 20),
        debit: Account.a70,
        credit: Account.a68Pit,
        amount: const Money(8000),
        description: 'Подоходный налог',
      );
      ledger.post(
        date: const SimDate(2026, 1, 20),
        debit: Account.a99,
        credit: Account.a68IncomeTax,
        amount: const Money(12000),
        description: 'Налог на прибыль',
      );

      // Without subaccounts on synthetic 68
      expect(
        ledger.getCreditTurnover(Account.a68, includeSubaccounts: false),
        Money.zero,
      );

      // With subaccounts rolled up into 68
      expect(
        ledger.getCreditTurnover(Account.a68, includeSubaccounts: true),
        const Money(15000 + 8000 + 12000),
      );

      // Individual subaccount turnover
      expect(ledger.getCreditTurnover(Account.a68Vat), const Money(15000));
      expect(ledger.getCreditTurnover(Account.a68Pit), const Money(8000));
      expect(
        ledger.getCreditTurnover(Account.a68IncomeTax),
        const Money(12000),
      );
    });

    test(
      'balance calculation for active, passive, and active-passive accounts',
      () {
        // 51 is Active
        ledger.post(
          date: const SimDate(2026, 1, 1),
          debit: Account.a51,
          credit: Account.a80,
          amount: const Money(100000),
          description: 'Пополнение р/с',
        );
        ledger.post(
          date: const SimDate(2026, 1, 2),
          debit: Account.a60,
          credit: Account.a51,
          amount: const Money(40000),
          description: 'Расход с р/с',
        );

        final bal51 = ledger.getBalance(Account.a51);
        expect(bal51.debit, const Money(60000));
        expect(bal51.credit, Money.zero);
        expect(bal51.netAmount, const Money(60000));

        // 80 is Passive
        final bal80 = ledger.getBalance(Account.a80);
        expect(bal80.debit, Money.zero);
        expect(bal80.credit, const Money(100000));
        expect(bal80.netAmount, const Money(100000));
      },
    );

    test('serialization round-trip of Ledger', () {
      ledger.post(
        date: const SimDate(2026, 1, 1),
        debit: Account.a51,
        credit: Account.a80,
        amount: const Money(500000),
        description: 'Инвестиция',
        tags: const ['equity'],
      );
      ledger.post(
        date: const SimDate(2026, 1, 2),
        debit: Account.a10,
        credit: Account.a51,
        amount: const Money(200000),
        description: 'Мука',
        tags: const ['material'],
      );

      final json = ledger.toJson();
      final restored = Ledger.fromJson(json);

      expect(restored.postings.length, 2);
      expect(restored.postings[0].description, 'Инвестиция');
      expect(restored.postings[1].amount, const Money(200000));
      expect(restored.getBalance(Account.a51).netAmount, const Money(300000));
    });
  });
}
