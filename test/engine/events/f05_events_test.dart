import 'package:economic_lab/engine/accounting/accounts.dart';
import 'package:economic_lab/engine/accounting/ledger.dart';
import 'package:economic_lab/engine/calendar.dart';
import 'package:economic_lab/engine/events/active_contract.dart';
import 'package:economic_lab/engine/events/catalog/events_catalog.dart';
import 'package:economic_lab/engine/events/effect.dart';
import 'package:economic_lab/engine/events/effect_applier.dart';
import 'package:economic_lab/engine/model/enterprise.dart';
import 'package:economic_lab/engine/model/material_order.dart';
import 'package:economic_lab/engine/model/obligation.dart';
import 'package:economic_lab/engine/money.dart';
import 'package:economic_lab/engine/simulation.dart';
import 'package:economic_lab/engine/systems/accruals_system.dart';
import 'package:economic_lab/engine/systems/crisis_system.dart';
import 'package:economic_lab/engine/systems/day_start_system.dart';
import 'package:economic_lab/engine/systems/events_system.dart';
import 'package:economic_lab/engine/systems/payments_system.dart';
import 'package:economic_lab/engine/systems/sales_system.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('F05: Events engine and catalog E01-E12 fixes', () {
    late Simulation sim;
    late Enterprise enterprise;

    setUp(() {
      sim = Simulation.fromPreset(seed: 42);
      enterprise = sim.enterprise;
    });

    test('1. buildDescription for all 12 events contains 0 { and 0 }', () {
      // Подготовим окружение предприятия, чтобы условные триггеры имели данные
      enterprise.brokenEquipment.add('oven');
      enterprise.orders.add(
        MaterialOrder(
          id: 101,
          materialId: 'flour',
          quantity: 500,
          orderDate: enterprise.currentDate,
          deliveryDate: enterprise.currentDate.addDays(2),
          paymentDueDate: enterprise.currentDate.addDays(16),
          totalCostNet: const Money(57500),
          vatAmount: const Money(5750),
          totalCostGross: const Money(63250),
          isPrepayment: false,
        ),
      );

      for (final event in EventsCatalog.all) {
        final desc = event.buildDescription(
          enterprise,
          customSubstitutions: event.id == 'E09_electricity_tariff'
              ? {'rate': '12'}
              : null,
        );
        expect(
          desc.contains('{') || desc.contains('}'),
          isFalse,
          reason:
              'Event ${event.id} description contains unresolved placeholders: "$desc"',
        );
      }
    });

    test(
      '2. E05 MaintenanceToggle does NOT disable rent, utilities or accounting',
      () {
        const paymentsSystem = PaymentsSystem();

        // Применяем E05-A (отключение ТО)
        EffectApplier.apply(
          enterprise: enterprise,
          effect: const MaintenanceToggle(all: true, enabled: false, days: 30),
          currentDate: enterprise.currentDate,
        );

        expect(enterprise.areFixedExpensesEnabled, isTrue);
        expect(enterprise.equipmentMaintenanceEnabled['all'], isFalse);

        // 5-го числа списывается аренда
        enterprise.currentDate = const SimDate(2026, 2, 5);
        paymentsSystem.step(enterprise, 35, 42);

        final rentPostings = enterprise.ledger.postings.where(
          (Posting r) => r.description.toLowerCase().contains('аренда'),
        );
        expect(rentPostings, isNotEmpty);

        // 20-го числа плановое ТО должно быть пропущено
        enterprise.currentDate = const SimDate(2026, 2, 20);
        paymentsSystem.step(enterprise, 50, 42);

        final toPostings = enterprise.ledger.postings.where(
          (Posting r) =>
              r.description.toLowerCase().contains('то оборудования') ||
              r.description.contains('Плановое ТО'),
        );
        expect(toPostings, isEmpty);
      },
    );

    test(
      '3. E04 Choice C: old oven disposed with full accounting, new oven added with -15% energy',
      () {
        final choiceC = EventsCatalog.e04OvenBreakdown.choices.firstWhere(
          (c) => c.id == 'C',
        );

        // Зададим накопленную амортизацию для старой печи в реестре и Главной книге
        final oldOven = enterprise.equipment.firstWhere(
          (eq) => eq.id == 'oven',
        );
        oldOven.residualValue = const Money(2000000);
        enterprise.ledger.post(
          date: enterprise.currentDate,
          debit: Account.a26,
          credit: Account.a02,
          amount: const Money(800000),
          description: 'Начисленная ранее амортизация печи',
        );

        for (final effect in choiceC.effects) {
          EffectApplier.apply(
            enterprise: enterprise,
            effect: effect,
            currentDate: enterprise.currentDate,
          );
        }

        // Новая печь добавлена с id == 'oven'
        final oven = enterprise.equipment.firstWhere((eq) => eq.id == 'oven');
        expect(oven, isNotNull);
        expect(enterprise.energyIntensityMultipliers['all'], equals(0.85));

        // Проводки по списанию старой печи (Дт 02 Кт 01 и Дт 91 Кт 01)
        final d02 = enterprise.ledger.postings.where(
          (Posting r) => r.debit == Account.a02 && r.credit == Account.a01,
        );
        final d91 = enterprise.ledger.postings.where(
          (Posting r) => r.debit == Account.a91 && r.credit == Account.a01,
        );
        expect(d02, isNotEmpty);
        expect(d91, isNotEmpty);
        enterprise.assertInvariants();
      },
    );

    test(
      '4. E08 triggers at 15% probability when contract payment is due and delays payment',
      () {
        final eventsSystem = EventsSystem(definitions: EventsCatalog.all);

        // Добавим завершённый контракт со сроком оплаты сегодня
        enterprise.activeContracts.add(
          ActiveContract(
            contractId: 'E07_contract',
            productId: 'bun',
            qtyPerDay: 120,
            priceNet: const Money(120),
            vatRateBp: 1000,
            totalDays: 30,
            daysRemaining: 0,
            paymentDelayDays: 30,
            paymentDueDate: enterprise.currentDate,
            isPaid: false,
            accumulatedReceivableGross: const Money(475200),
          ),
        );

        // Найдём seed, при котором 15% бросок успешен
        var triggered = false;
        for (var seed = 0; seed < 100; seed++) {
          final check = EventsCatalog.e08PaymentDelay.triggerCheck!(
            enterprise,
            1,
            seed,
          );
          if (check) {
            triggered = true;
            eventsSystem.step(enterprise, 1, seed);
            expect(eventsSystem.pendingEvent?.id, equals('E08_payment_delay'));
            // Оплата НЕ должна произойти, пока висит pendingEvent E08
            expect(enterprise.activeContracts.first.isPaid, isFalse);
            break;
          }
        }
        expect(triggered, isTrue);
      },
    );

    test(
      '5. E07 condition checks free labor and oven; shipment posts cogs to 90.Cost',
      () {
        // Проверка условия E07
        expect(EventsCatalog.e07CafeOrder.condition(enterprise), isTrue);

        // Заполним все мощности пекарни, чтобы условие стало false
        enterprise.productionPlan['baton'] = 10000;
        expect(EventsCatalog.e07CafeOrder.condition(enterprise), isFalse);
        enterprise.productionPlan['baton'] = 400; // восстановим

        // Добавим контракт и проверим отгрузку
        final eventsSystem = EventsSystem(definitions: EventsCatalog.all);
        enterprise.activeContracts.add(
          ActiveContract(
            contractId: 'E07_contract',
            productId: 'bun',
            qtyPerDay: 120,
            priceNet: const Money(120),
            vatRateBp: 1000,
            totalDays: 30,
            daysRemaining: 30,
            paymentDelayDays: 30,
          ),
        );

        enterprise.finishedGoodsStock['bun'] = 200;
        enterprise.finishedGoodsBookValue['bun'] = const Money(
          10000,
        ); // 50 коп/шт

        const SalesSystem().step(enterprise, 1, 42);
        eventsSystem.step(enterprise, 1, 42);

        // Проверяем списание сч. 43 на сч. 90.Себестоимость
        final cogs = enterprise.ledger.postings.where(
          (Posting r) => r.debit == Account.a90Cost && r.credit == Account.a43,
        );
        expect(cogs, isNotEmpty);
        expect(enterprise.finishedGoodsStock['bun'], equals(80));
      },
    );

    test(
      '6. E06-A HireEmployeeEffect with delayDays queues PendingHire and activates in 7 days',
      () {
        final choiceA = EventsCatalog.e06BakerLeaves.choices.firstWhere(
          (c) => c.id == 'A',
        );

        final initialEmployeesCount = enterprise.employees.length;

        for (final effect in choiceA.effects) {
          EffectApplier.apply(
            enterprise: enterprise,
            effect: effect,
            currentDate: enterprise.currentDate,
          );
        }

        expect(enterprise.pendingHires, isNotEmpty);
        // 1 пекарь уволился, новый пока в очереди на выход
        expect(enterprise.employees.length, equals(initialEmployeesCount - 1));

        // Через 7 дней обрабатываем PendingHires через DayStartSystem
        final targetDate = enterprise.currentDate.addDays(7);
        enterprise.currentDate = targetDate;
        const DayStartSystem().step(enterprise, 7, 42);

        expect(enterprise.pendingHires, isEmpty);
        // Число сотрудников восстановилось
        expect(enterprise.employees.length, equals(initialEmployeesCount));
      },
    );

    test('7. Temporary PlanChange restores exact previous plan on revert', () {
      final eventsSystem = EventsSystem(definitions: EventsCatalog.all);
      final initialBatonPlan = enterprise.productionPlan['baton']!;

      eventsSystem.selectChoice(
        enterprise: enterprise,
        eventId: 'E10_cash_gap',
        choiceId: 'C',
        seed: 42,
        dayIndex: 1,
      );

      expect(enterprise.productionPlan['baton'], lessThan(initialBatonPlan));

      // Перематываем время до истечения срока временного эффекта (14 дней)
      eventsSystem.step(enterprise, 16, 42);

      expect(enterprise.productionPlan['baton'], equals(initialBatonPlan));
    });

    test(
      '8. RecurringExpense adds to extraRecurringExpenses and processes in PaymentsSystem',
      () {
        const paymentsSystem = PaymentsSystem();

        EffectApplier.apply(
          enterprise: enterprise,
          effect: const RecurringExpense(
            category: 'marketing',
            amountPerMonth: Money(10000),
            vatRateBp: 2000,
            dayOfMonth: 1,
          ),
          currentDate: enterprise.currentDate,
        );

        expect(enterprise.extraRecurringExpenses, isNotEmpty);

        // Переход на 1-е число месяца для запуска PaymentsSystem
        enterprise.currentDate = const SimDate(2026, 2, 1);
        paymentsSystem.step(enterprise, 31, 42);

        final marketingRecords = enterprise.ledger.postings.where(
          (Posting r) => r.hasTag('marketing'),
        );
        expect(marketingRecords, isNotEmpty);
      },
    );

    test(
      '9. RateChange applies modifiers to CrisisSystem and AccrualsSystem',
      () {
        enterprise.refinancingRateModifier = 2.0;
        enterprise.overdraftRateModifier = 3.0;

        // Добавим просроченное обязательство для начисления пени
        enterprise.obligations.add(
          Obligation(
            id: 'supplier_test_due',
            description: 'Долг поставщику',
            type: ObligationType.supplierOrder,
            dueDate: enterprise.currentDate.addDays(-2),
            originalAmount: const Money(100000),
            isOverdue: true,
            daysOverdue: 2,
          ),
        );

        const crisis = CrisisSystem();
        crisis.step(enterprise, 1, 42);

        final penaltyPostings = enterprise.ledger.postings.where(
          (Posting r) => r.hasTag('penalty'),
        );
        expect(penaltyPostings, isNotEmpty);

        // Выводим остаток счета в минус (овердрафт)
        enterprise.ledger.post(
          date: enterprise.currentDate,
          debit: Account.a60,
          credit: Account.a51,
          amount: const Money(2000000), // 20 000 Br при остатке 15 000 Br
          description: 'Овердрафт',
        );

        const accruals = AccrualsSystem();
        accruals.step(enterprise, 1, 42);

        final interestPostings = enterprise.ledger.postings.where(
          (Posting r) =>
              r.debit == Account.a91Interest && r.credit == Account.a66,
        );
        expect(interestPostings, isNotEmpty);
      },
    );

    test('10. E12 Choice B isAvailable is false if cash <= 10 000 Br', () {
      enterprise.isOverdraftEnabled = false;
      final choiceB = EventsCatalog.e12RefinancingRate.choices.firstWhere(
        (c) => c.id == 'B',
      );

      // Снижаем остаток денег ниже 10 000 Br (с 18 744 Br до ≈ 4 744 Br)
      enterprise.ledger.post(
        date: enterprise.currentDate,
        debit: Account.a60,
        credit: Account.a51,
        amount: const Money(1400000),
        description: 'Расход',
      );
      expect(choiceB.isAvailable!(enterprise), isFalse);

      // Пополняем счёт на 20 000 Br
      enterprise.ledger.post(
        date: enterprise.currentDate,
        debit: Account.a51,
        credit: Account.a80,
        amount: const Money(2000000),
        description: 'Взнос капитала',
      );

      expect(choiceB.isAvailable!(enterprise), isTrue);
    });
  });
}
