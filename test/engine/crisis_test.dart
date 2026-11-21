import 'package:flutter_test/flutter_test.dart';
import 'package:economic_lab/engine/accounting/accounts.dart';
import 'package:economic_lab/engine/formulas/liquidity.dart';
import 'package:economic_lab/engine/model/obligation.dart';
import 'package:economic_lab/engine/money.dart';
import 'package:economic_lab/engine/simulation.dart';
import 'package:economic_lab/engine/systems/obligations_calendar.dart';

void main() {
  group('Obligations, Arrears, and Crisis System (T28)', () {
    test(
      'FORMULAS_AUDIT Контрпример №2: пропущенный кассовый разрыв по траектории',
      () {
        // Начало периода: деньги 100 руб.
        // День 1: платёж 120 руб. -> дефицит 20 руб.
        // День 3: поступление 50 руб.
        // Баланс на конец дня 3 = 100 - 120 + 50 = +30 руб. (положителен!),
        // но в день 1 возникла неплатёжеспособность.
        final startingCash = const Money(10000); // 100.00 Br
        final flows = <({Money inflow, Money outflow})>[
          (
            inflow: Money.zero,
            outflow: const Money(12000),
          ), // День 1: -120 Br -> баланс -20 Br
          (
            inflow: Money.zero,
            outflow: Money.zero,
          ), // День 2: 0 Br -> баланс -20 Br
          (
            inflow: const Money(5000),
            outflow: Money.zero,
          ), // День 3: +50 Br -> баланс +30 Br
        ];

        final forecast = forecastCashGap(
          startingCash: startingCash,
          dailyCashFlows: flows,
        );

        // Контроль по конечной дате дал бы +30 Br (пропуск проблемы):
        expect(forecast.endingBalance, const Money(3000));

        // Контроль по траектории F214 точно выявляет дефицит:
        expect(forecast.hasShortfall, isTrue);
        expect(forecast.maximumShortfall, const Money(2000)); // 20.00 Br
        expect(forecast.firstShortfallDayIndex, 1);
        expect(forecast.lowestBalance, const Money(-2000)); // -20.00 Br
      },
    );

    test(
      '30-day forecast and Warning level (§9): cash shortfall triggers warning',
      () {
        final sim = Simulation.fromPreset(seed: 42);

        // В нормальном пресете (18 744.20 Br + продажи) разрыва нет:
        sim.step();
        expect(sim.enterprise.cashGapForecast?.hasShortfall, isFalse);
        expect(sim.enterprise.crisisLevel, CrisisLevel.none);

        // Уменьшаем деньги на счёте 51 до 500 Br:
        // 5-го января аренда 3 500 Br + кредит 1 025.33 Br вызовут разрыв
        final cashBal = sim.enterprise.ledger.getBalance(Account.a51).netAmount;
        final drainAmount = cashBal - const Money(50000); // оставим 500 Br
        sim.enterprise.ledger.post(
          date: sim.currentDate,
          debit: Account.a76,
          credit: Account.a51,
          amount: drainAmount,
          description: 'Тестовый вывод средств для создания прогноза разрыва',
        );

        // Пересчитываем прогноз
        final forecast = ObligationsCalendar.computeForecast(
          sim.enterprise,
          expectedDailyInflow: Money.zero, // без учета будущей выручки
        );
        expect(forecast.hasShortfall, isTrue);
        expect(forecast.maximumShortfall > Money.zero, isTrue);

        // На следующем шаге симуляции уровень становится Warning
        sim.step();
        expect(sim.enterprise.crisisLevel, CrisisLevel.warning);
        sim.enterprise.assertInvariants();
      },
    );

    test(
      'Overdue mandatory obligation triggers Critical level and daily penalties (1/360 refinancing rate)',
      () {
        final sim = Simulation.fromPreset(seed: 42);
        sim.enterprise.areFixedExpensesEnabled = false;
        sim.enterprise.isAutoOrderEnabled = false;
        // Ломаем тестомес, чтобы выпуск и продажи были 0 (выручка 0)
        sim.enterprise.brokenEquipment.add('mixer');

        // Обнуляем деньги, чтобы обязательство не было оплачено автоматически
        final initialCash = sim.enterprise.ledger
            .getBalance(Account.a51)
            .netAmount;
        if (initialCash > Money.zero) {
          sim.enterprise.ledger.post(
            date: sim.currentDate,
            debit: Account.a76,
            credit: Account.a51,
            amount: initialCash,
            description: 'Обнуление счёта',
          );
        }

        // Создаём обязательное обязательство (аренда 3 500 Br), срок — сегодня (день 0)
        final rentObligation = Obligation(
          id: 'rent_test_1',
          description: 'Аренда помещения 100 м²',
          type: ObligationType.rent,
          dueDate: sim.currentDate, // сегодня срок
          originalAmount: const Money(350000), // 3 500.00 Br
        );
        sim.enterprise.obligations.add(rentObligation);

        // День 0: срок наступил сегодня, просрочки ещё нет (daysOverdue == 0)
        sim.step();
        expect(rentObligation.daysOverdue, 0);

        // День 1: наступил день 1, теперь платёж просрочен на 1 день
        sim.step();
        expect(rentObligation.isOverdue, isTrue);
        expect(rentObligation.daysOverdue, 1);
        expect(sim.enterprise.hasOverdueMandatory, isTrue);
        expect(sim.enterprise.crisisLevel, CrisisLevel.critical);

        // Пеня за 1 день: 3 500 Br * (9.25% / 360) = 3500 * 0.000256944... = 0.8993 Br -> 90 коп.
        // Проверяем начисление пени (Дт 91 Кт 76):
        final penaltyPostings = sim.enterprise.ledger.postings
            .where((p) => p.hasTag('penalty'))
            .toList();
        expect(penaltyPostings, isNotEmpty);
        expect(penaltyPostings.first.amount, const Money(90)); // 0.90 Br
        expect(rentObligation.accumulatedPenalty, const Money(90));

        // Баланс сходится с точностью до копейки
        sim.enterprise.assertInvariants();
      },
    );

    test(
      'Scenario "нет денег 90 дней" -> крах ровно на 90-й день при сумме >= 10 000 Br (§9)',
      () {
        final sim = Simulation.fromPreset(seed: 42);
        sim.enterprise.areFixedExpensesEnabled = false;
        sim.enterprise.isAutoOrderEnabled = false;
        sim.enterprise.forceNoAvailableFinancing = true;

        // Убираем деньги со счёта 51 в 0
        final initialCash = sim.enterprise.ledger
            .getBalance(Account.a51)
            .netAmount;
        if (initialCash > Money.zero) {
          sim.enterprise.ledger.post(
            date: sim.currentDate,
            debit: Account.a76,
            credit: Account.a51,
            amount: initialCash,
            description: 'Обнуление счёта',
          );
        }

        // Регистрируем обязательство на сумму ровно 10 000 Br (1 000 000 коп.), срок — 2026-01-01
        final crashObligation = Obligation(
          id: 'debt_10000',
          description: 'Просроченная задолженность по налогам и аренде',
          type: ObligationType.vatTax, // обязательный платёж
          dueDate: sim.currentDate, // 2026-01-01
          originalAmount: const Money(1000000), // ровно 10 000.00 Br
        );
        sim.enterprise.obligations.add(crashObligation);

        // День 1 симуляции (выполняем 2026-01-01, дата становится 2026-01-02):
        sim.step();
        expect(crashObligation.daysOverdue, 0);

        // День 2 симуляции (выполняем 2026-01-02, дата становится 2026-01-03):
        // Просрочка = 1 день (2026-01-02 - 2026-01-01 = 1)
        sim.step();
        expect(crashObligation.daysOverdue, 1);
        expect(sim.enterprise.crisisLevel, CrisisLevel.critical);

        // Прогоняем до 89-го дня просрочки:
        // Сейчас daysOverdue = 1. Чтобы стало 89, нужно ещё 88 шагов.
        for (var i = 0; i < 88; i++) {
          sim.step();
        }
        expect(crashObligation.daysOverdue, 89);
        expect(
          sim.enterprise.crisisLevel,
          CrisisLevel.critical,
          reason: 'На 89-й день крах ещё НЕ наступил (daysOverdue < 90)',
        );

        // Шаг ровно в 90-й день просрочки:
        sim.step();
        expect(crashObligation.daysOverdue, 90);
        expect(
          sim.enterprise.crisisLevel,
          CrisisLevel.bankruptcy,
          reason:
              'Ровно на 90-й день при сумме >= 10 000 Br наступает финансовый крах!',
        );

        // Проверяем, что фундаментальный баланс активов и пассивов сходится после всех 90 дней
        sim.enterprise.assertInvariants();
      },
    );

    test(
      'Threshold amount check: 90 days overdue with sum < 10 000 Br does NOT cause bankruptcy (§9)',
      () {
        final sim = Simulation.fromPreset(seed: 42);
        sim.enterprise.areFixedExpensesEnabled = false;
        sim.enterprise.isAutoOrderEnabled = false;
        sim.enterprise.forceNoAvailableFinancing = true;
        // Отключаем начисление зарплаты и кредита, чтобы изолированно проверить долг 5 000 Br
        sim.enterprise.employees.clear();
        sim.enterprise.loanPrincipal = Money.zero;
        sim.enterprise.brokenEquipment.add('mixer');

        // Обнуляем деньги
        final initialCash = sim.enterprise.ledger
            .getBalance(Account.a51)
            .netAmount;
        if (initialCash > Money.zero) {
          sim.enterprise.ledger.post(
            date: sim.currentDate,
            debit: Account.a76,
            credit: Account.a51,
            amount: initialCash,
            description: 'Обнуление счёта',
          );
        }

        // Обязательство на сумму 5 000 Br (< 10 000 Br)
        final debt5000 = Obligation(
          id: 'debt_5000',
          description: 'Задолженность 5 000 Br',
          type: ObligationType.loanAnnuity,
          dueDate: sim.currentDate,
          originalAmount: const Money(500000), // 5 000.00 Br
        );
        sim.enterprise.obligations.add(debt5000);

        // Прогоняем 91 день
        for (var i = 0; i < 91; i++) {
          sim.step();
        }

        expect(debt5000.daysOverdue >= 90, isTrue);
        expect(
          sim.enterprise.totalOverdueAmount <
              sim.enterprise.settings.crisis.overdueThresholdAmount,
          isTrue,
        );
        // Сумма меньше порога 10 000 Br -> статус Critical, но НЕ Bankruptcy!
        expect(sim.enterprise.crisisLevel, CrisisLevel.critical);
        sim.enterprise.assertInvariants();
      },
    );

    test(
      'Available financing prevents bankruptcy even when overdue >= 90 days and >= 10 000 Br (§9)',
      () {
        final sim = Simulation.fromPreset(seed: 42);
        sim.enterprise.areFixedExpensesEnabled = false;
        sim.enterprise.isAutoOrderEnabled = false;

        // Обнуляем деньги
        final initialCash = sim.enterprise.ledger
            .getBalance(Account.a51)
            .netAmount;
        if (initialCash > Money.zero) {
          sim.enterprise.ledger.post(
            date: sim.currentDate,
            debit: Account.a76,
            credit: Account.a51,
            amount: initialCash,
            description: 'Обнуление счёта',
          );
        }

        // Оставляем доступное финансирование включённым (овердрафт до 10 000 Br не исчерпан):
        sim.enterprise.forceNoAvailableFinancing = false;
        expect(sim.enterprise.hasAvailableFinancing, isTrue);

        final debt10k = Obligation(
          id: 'debt_10k_financed',
          description: 'Долг 10 000 Br',
          type: ObligationType.rent,
          dueDate: sim.currentDate,
          originalAmount: const Money(1000000), // 10 000.00 Br
        );
        sim.enterprise.obligations.add(debt10k);

        // Прогоняем 91 день
        for (var i = 0; i < 91; i++) {
          sim.step();
        }

        expect(debt10k.daysOverdue >= 90, isTrue);
        // Так как есть доступное финансирование, банкротство не наступает:
        expect(sim.enterprise.hasAvailableFinancing, isTrue);
        expect(sim.enterprise.crisisLevel, CrisisLevel.critical);
        sim.enterprise.assertInvariants();
      },
    );
  });
}
