import 'package:economic_lab/engine/accounting/accounts.dart';
import 'package:economic_lab/engine/calendar.dart';
import 'package:economic_lab/engine/events/effect.dart';
import 'package:economic_lab/engine/events/effect_applier.dart';
import 'package:economic_lab/engine/events/event_definition.dart';
import 'package:economic_lab/engine/model/enterprise.dart';
import 'package:economic_lab/engine/model/material_order.dart';
import 'package:economic_lab/engine/money.dart';
import 'package:economic_lab/engine/simulation.dart';
import 'package:economic_lab/engine/systems/events_system.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('T40: Event Engine (Движок событий)', () {
    late Enterprise enterprise;

    setUp(() {
      final sim = Simulation.fromPreset(seed: 42);
      enterprise = sim.enterprise;
    });

    test(
      'Precondition check: event does not trigger when condition is false',
      () {
        final eventsSystem = EventsSystem();
        final def = EventDefinition(
          id: 'cond_test',
          title: 'Условие тест',
          category: EventCategory.equipment,
          severity: EventSeverity.critical,
          kind: EventKind.trigger,
          descriptionTemplate: 'Описание',
          defaultChoiceId: 'ok',
          condition: (e) => e.employees.length > 100, // Условие заведомо ложно
          choices: const [
            EventChoice(
              id: 'ok',
              title: 'Понятно',
              description: 'Принять к сведению',
              risk: RiskInfo(level: RiskLevel.low, description: 'Без риска'),
              explanation: 'Тестовое объяснение',
              effects: [],
            ),
          ],
        );
        eventsSystem.register(def);

        eventsSystem.step(enterprise, 1, 42);
        expect(eventsSystem.pendingEvent, isNull);
      },
    );

    test('Precondition check: event triggers when condition is true', () {
      final eventsSystem = EventsSystem();
      final def = EventDefinition(
        id: 'cond_true',
        title: 'Условие истинно',
        category: EventCategory.demand,
        severity: EventSeverity.warning,
        kind: EventKind.trigger,
        descriptionTemplate: 'Описание',
        defaultChoiceId: 'c1',
        condition: (e) => e.employees.isNotEmpty,
        choices: const [
          EventChoice(
            id: 'c1',
            title: 'Действие',
            description: 'Выполнить действие',
            risk: RiskInfo(level: RiskLevel.low, description: 'Без риска'),
            explanation: 'Тест',
            effects: [],
          ),
        ],
      );
      eventsSystem.register(def);

      eventsSystem.step(enterprise, 1, 42);
      expect(eventsSystem.pendingEvent, isNotNull);
      expect(eventsSystem.pendingEvent!.id, equals('cond_true'));
    });

    test(
      'Priority queue: critical > warning > opportunity > info, ties broken by id',
      () {
        final eventsSystem = EventsSystem();
        const choice = EventChoice(
          id: 'c1',
          title: 'Ок',
          description: 'Ок',
          risk: RiskInfo(level: RiskLevel.low, description: 'Нет'),
          explanation: 'Ок',
          effects: [],
        );

        final infoDef = EventDefinition(
          id: 'z_info',
          title: 'Инфо',
          category: EventCategory.demand,
          severity: EventSeverity.info,
          kind: EventKind.trigger,
          descriptionTemplate: 'Инфо',
          defaultChoiceId: 'c1',
          condition: (_) => true,
          pauseRequired: true,
          choices: const [choice],
        );
        final oppDef = EventDefinition(
          id: 'z_opp',
          title: 'Возможность',
          category: EventCategory.demand,
          severity: EventSeverity.opportunity,
          kind: EventKind.trigger,
          descriptionTemplate: 'Возможность',
          defaultChoiceId: 'c1',
          condition: (_) => true,
          choices: const [choice],
        );
        final warnDef = EventDefinition(
          id: 'z_warn',
          title: 'Предупреждение',
          category: EventCategory.demand,
          severity: EventSeverity.warning,
          kind: EventKind.trigger,
          descriptionTemplate: 'Предупреждение',
          defaultChoiceId: 'c1',
          condition: (_) => true,
          choices: const [choice],
        );
        final critDefA = EventDefinition(
          id: 'crit_b',
          title: 'Критическое Б',
          category: EventCategory.equipment,
          severity: EventSeverity.critical,
          kind: EventKind.trigger,
          descriptionTemplate: 'Крит Б',
          defaultChoiceId: 'c1',
          condition: (_) => true,
          choices: const [choice],
        );
        final critDefB = EventDefinition(
          id: 'crit_a',
          title: 'Критическое А',
          category: EventCategory.equipment,
          severity: EventSeverity.critical,
          kind: EventKind.trigger,
          descriptionTemplate: 'Крит А',
          defaultChoiceId: 'c1',
          condition: (_) => true,
          choices: const [choice],
        );

        eventsSystem.registerAll([
          infoDef,
          oppDef,
          warnDef,
          critDefA,
          critDefB,
        ]);

        // All 5 trigger simultaneously on day 1. Priority should pick crit_a (critical, lower id)
        eventsSystem.step(enterprise, 1, 42);
        expect(eventsSystem.pendingEvent, isNotNull);
        expect(eventsSystem.pendingEvent!.id, equals('crit_a'));
      },
    );

    test('Global cooldown: 10 days between random events with decisions', () {
      final eventsSystem = EventsSystem();
      const choice = EventChoice(
        id: 'c1',
        title: 'Принять',
        description: 'Принять решение',
        risk: RiskInfo(level: RiskLevel.low, description: 'Нет'),
        explanation: 'Решение принято',
        effects: [],
      );

      final rand1 = EventDefinition(
        id: 'rand_1',
        title: 'Случайное 1',
        category: EventCategory.demand,
        severity: EventSeverity.opportunity,
        kind: EventKind.random,
        descriptionTemplate: 'Случайное 1',
        defaultChoiceId: 'c1',
        pBase: 1.0,
        cooldown: 30,
        pauseRequired: true,
        condition: (_) => true,
        choices: const [choice],
      );
      final rand2 = EventDefinition(
        id: 'rand_2',
        title: 'Случайное 2',
        category: EventCategory.demand,
        severity: EventSeverity.opportunity,
        kind: EventKind.random,
        descriptionTemplate: 'Случайное 2',
        defaultChoiceId: 'c1',
        pBase: 1.0,
        pauseRequired: true,
        condition: (_) => true,
        choices: const [choice],
      );

      eventsSystem.registerAll([rand1, rand2]);

      // Day 1: rand_1 triggers (alphabetical tie-breaker)
      eventsSystem.step(enterprise, 1, 42);
      expect(eventsSystem.pendingEvent?.id, equals('rand_1'));

      // Player selects choice to clear pendingEvent
      eventsSystem.selectChoice(
        enterprise: enterprise,
        eventId: 'rand_1',
        choiceId: 'c1',
        seed: 42,
        dayIndex: 1,
      );
      expect(eventsSystem.pendingEvent, isNull);

      // Days 2 to 10: rand_2 must NOT trigger because 10 days cooldown is active (dayIndex - 1 < 10)
      for (var d = 2; d <= 10; d++) {
        eventsSystem.step(enterprise, d, 42);
        expect(
          eventsSystem.pendingEvent,
          isNull,
          reason: 'Cooldown active on day $d',
        );
      }

      // Day 11: cooldown expired (11 - 1 >= 10) -> rand_2 triggers
      eventsSystem.step(enterprise, 11, 42);
      expect(eventsSystem.pendingEvent?.id, equals('rand_2'));
    });

    test('Triggered critical events bypass the 10-day global cooldown', () {
      final eventsSystem = EventsSystem();
      const choice = EventChoice(
        id: 'c1',
        title: 'Принять',
        description: 'Принять решение',
        risk: RiskInfo(level: RiskLevel.low, description: 'Нет'),
        explanation: 'Решение принято',
        effects: [],
      );

      final rand1 = EventDefinition(
        id: 'rand_1',
        title: 'Случайное 1',
        category: EventCategory.demand,
        severity: EventSeverity.opportunity,
        kind: EventKind.random,
        descriptionTemplate: 'Случайное 1',
        defaultChoiceId: 'c1',
        pBase: 1.0,
        cooldown: 30,
        pauseRequired: true,
        condition: (_) => true,
        choices: const [choice],
      );
      final critTrigger = EventDefinition(
        id: 'crit_trig',
        title: 'Авария',
        category: EventCategory.equipment,
        severity: EventSeverity.critical,
        kind: EventKind.trigger,
        descriptionTemplate: 'Авария',
        defaultChoiceId: 'fix',
        minDay: 3,
        pauseRequired: true,
        condition: (_) => true,
        choices: const [
          EventChoice(
            id: 'fix',
            title: 'Чинить',
            description: 'Ремонт',
            risk: RiskInfo(level: RiskLevel.high, description: 'Высокий'),
            explanation: 'Аварийный ремонт',
            effects: [],
          ),
        ],
      );

      eventsSystem.registerAll([rand1, critTrigger]);

      // Day 1: rand_1 triggers
      eventsSystem.step(enterprise, 1, 42);
      expect(eventsSystem.pendingEvent?.id, equals('rand_1'));
      eventsSystem.selectChoice(
        enterprise: enterprise,
        eventId: 'rand_1',
        choiceId: 'c1',
        seed: 42,
        dayIndex: 1,
      );

      // Day 3: critTrigger fires despite cooldown because it is critical trigger
      eventsSystem.step(enterprise, 3, 42);
      expect(eventsSystem.pendingEvent?.id, equals('crit_trig'));
    });

    test('Delayed scheduled effects apply strictly on target day', () {
      final eventsSystem = EventsSystem();
      final eventWithScheduled = EventDefinition(
        id: 'tax_audit',
        title: 'Налоговая проверка',
        category: EventCategory.tariff,
        severity: EventSeverity.warning,
        kind: EventKind.trigger,
        descriptionTemplate: 'Проверка',
        defaultChoiceId: 'audit_choice',
        condition: (_) => true,
        choices: const [
          EventChoice(
            id: 'audit_choice',
            title: 'Ждать результатов',
            description: 'Ожидание',
            risk: RiskInfo(level: RiskLevel.medium, description: 'Средний'),
            explanation: 'Результаты проверки',
            effects: [],
            scheduled: [
              ScheduledEffect(
                delayDays: 5,
                effect: OneOffExpense(
                  category: 'audit_fine',
                  amount: Money(50000), // 500.00 Br штраф
                  vatRateBp: 0,
                ),
              ),
            ],
          ),
        ],
      );

      eventsSystem.register(eventWithScheduled);

      // Day 1: Event triggers and choice is made
      eventsSystem.step(enterprise, 1, 42);
      eventsSystem.selectChoice(
        enterprise: enterprise,
        eventId: 'tax_audit',
        choiceId: 'audit_choice',
        seed: 42,
        dayIndex: 1,
      );
      expect(eventsSystem.scheduledEffects.length, equals(1));
      expect(eventsSystem.scheduledEffects.first.targetDayIndex, equals(6));

      final initialCash = enterprise.ledger.getBalance(Account.a51).netAmount;

      // Days 2 to 5: Scheduled effect not yet applied
      for (var d = 2; d <= 5; d++) {
        eventsSystem.step(enterprise, d, 42);
        expect(eventsSystem.scheduledEffects.length, equals(1));
        expect(
          enterprise.ledger.getBalance(Account.a51).netAmount,
          equals(initialCash),
        );
      }

      // Day 6: Scheduled effect applies
      eventsSystem.step(enterprise, 6, 42);
      expect(eventsSystem.scheduledEffects.isEmpty, isTrue);
      expect(
        enterprise.ledger.getBalance(Account.a51).netAmount,
        equals(initialCash - const Money(50000)),
      );
      enterprise.assertInvariants();
    });

    test('Temporary effects revert automatically after duration', () {
      final eventsSystem = EventsSystem();
      final tempEvent = EventDefinition(
        id: 'promo_event',
        title: 'Рекламная акция',
        category: EventCategory.demand,
        severity: EventSeverity.opportunity,
        kind: EventKind.trigger,
        descriptionTemplate: 'Акция',
        defaultChoiceId: 'promo_go',
        condition: (_) => true,
        choices: const [
          EventChoice(
            id: 'promo_go',
            title: 'Запустить',
            description: 'Запуск рекламы',
            risk: RiskInfo(level: RiskLevel.low, description: 'Нет'),
            explanation: 'Рост спроса',
            effects: [DemandShift(percent: 0.25, days: 3)],
          ),
        ],
      );

      eventsSystem.register(tempEvent);

      // Day 1: Trigger and select
      eventsSystem.step(enterprise, 1, 42);
      eventsSystem.selectChoice(
        enterprise: enterprise,
        eventId: 'promo_event',
        choiceId: 'promo_go',
        seed: 42,
        dayIndex: 1,
      );

      expect(enterprise.demandMultipliers['all'], equals(1.25));
      expect(eventsSystem.temporaryEffects.length, equals(1));
      expect(eventsSystem.temporaryEffects.first.expiryDayIndex, equals(4));

      // Day 2 and 3: Active
      eventsSystem.step(enterprise, 2, 42);
      expect(enterprise.demandMultipliers['all'], equals(1.25));
      eventsSystem.step(enterprise, 3, 42);
      expect(enterprise.demandMultipliers['all'], equals(1.25));

      // Day 4: Expires and reverts
      eventsSystem.step(enterprise, 4, 42);
      expect(enterprise.demandMultipliers['all'], isNull);
      expect(eventsSystem.temporaryEffects.isEmpty, isTrue);
    });

    test('Probabilistic choice outcome determinism and fallback', () {
      final eventsSystem = EventsSystem();
      final probEvent = EventDefinition(
        id: 'court_case',
        title: 'Судебный иск',
        category: EventCategory.tariff,
        severity: EventSeverity.warning,
        kind: EventKind.trigger,
        descriptionTemplate: 'Судебное разбирательство',
        defaultChoiceId: 'dispute',
        condition: (_) => true,
        choices: const [
          EventChoice(
            id: 'dispute',
            title: 'Судиться',
            description: 'Подать возражение',
            risk: RiskInfo(
              level: RiskLevel.medium,
              description: 'Риск проигрыша',
            ),
            explanation: 'Результаты суда',
            probability: 0.6, // 60% успех
            effects: [ReputationChange(delta: 0.1, days: 0)],
            fallbackEffects: [
              OneOffExpense(
                category: 'legal_fine',
                amount: Money(100000), // 1000 Br проигрыш
                vatRateBp: 0,
              ),
            ],
          ),
        ],
      );

      eventsSystem.register(probEvent);

      // Run on seed 42, day 1
      eventsSystem.step(enterprise, 1, 42);
      eventsSystem.selectChoice(
        enterprise: enterprise,
        eventId: 'court_case',
        choiceId: 'dispute',
        seed: 42,
        dayIndex: 1,
      );

      final entry1 = eventsSystem.history.first;
      expect(entry1.probabilisticSuccess, isNotNull);

      // Now run again with identical seed 42 on clean state
      final sim2 = Simulation.fromPreset(seed: 42);
      final eventsSystem2 = EventsSystem();
      eventsSystem2.register(probEvent);
      eventsSystem2.step(sim2.enterprise, 1, 42);
      eventsSystem2.selectChoice(
        enterprise: sim2.enterprise,
        eventId: 'court_case',
        choiceId: 'dispute',
        seed: 42,
        dayIndex: 1,
      );

      final entry2 = eventsSystem2.history.first;
      expect(entry2.probabilisticSuccess, equals(entry1.probabilisticSuccess));
    });

    group('EffectApplier Accounting Invariants & Effects', () {
      const curDate = SimDate(2026, 1, 15);

      test('SpotPurchase preserves balance and updates raw materials', () {
        EffectApplier.apply(
          enterprise: enterprise,
          effect: const SpotPurchase(
            materialId: 'flour',
            qty: 500,
            pricePerUnit: Money(150), // 1.50 Br
            vatRateBp: 2000,
          ),
          currentDate: curDate,
        );

        expect(enterprise.materialStock['flour'], equals(900.0)); // 400 + 500
        enterprise.assertInvariants();
      });

      test('RepairOrder preserves accounting balance', () {
        EffectApplier.apply(
          enterprise: enterprise,
          effect: const RepairOrder(
            equipmentId: 'oven_deck',
            cost: Money(45000), // 450.00 Br
            vatRateBp: 2000,
            daysToFix: 1,
            conditionAfter: 0.95,
          ),
          currentDate: curDate,
        );

        enterprise.assertInvariants();
      });

      test(
        'EquipmentPurchase preserves balance and records equipment condition',
        () {
          EffectApplier.apply(
            enterprise: enterprise,
            effect: const EquipmentPurchase(
              spec: 'oven_extra',
              price: Money(1200000), // 12 000 Br
              vatRateBp: 2000,
              prepay: true,
            ),
            currentDate: curDate,
          );

          expect(enterprise.equipmentCondition['oven_extra'], equals(1.0));
          enterprise.assertInvariants();
        },
      );

      test('EquipmentDisposal preserves balance and removes equipment', () {
        enterprise.equipmentCondition['test_eq'] = 1.0;
        EffectApplier.apply(
          enterprise: enterprise,
          effect: const EquipmentDisposal(
            equipmentId: 'test_eq',
            salePriceGross: Money(300000), // 3 000 Br
            vatRateBp: 2000,
          ),
          currentDate: curDate,
        );

        expect(enterprise.equipmentCondition.containsKey('test_eq'), isFalse);
        enterprise.assertInvariants();
      });

      test('OneOffExpense preserves balance', () {
        EffectApplier.apply(
          enterprise: enterprise,
          effect: const OneOffExpense(
            category: 'consulting',
            amount: Money(25000),
            vatRateBp: 2000,
          ),
          currentDate: curDate,
        );

        enterprise.assertInvariants();
      });

      test('LoanEarlyRepayment preserves balance and reduces debt', () {
        final debtBefore = enterprise.loanPrincipal;
        EffectApplier.apply(
          enterprise: enterprise,
          effect: const LoanEarlyRepayment(
            amount: Money(500000), // 5 000 Br
          ),
          currentDate: curDate,
        );

        expect(
          enterprise.loanPrincipal,
          equals(debtBefore - const Money(500000)),
        );
        enterprise.assertInvariants();
      });

      test(
        'HireEmployeeEffect adds employee and records recruiting expense',
        () {
          final empCountBefore = enterprise.employees.length;
          EffectApplier.apply(
            enterprise: enterprise,
            effect: const HireEmployeeEffect(
              roleId: 'Пекарь',
              salary: Money(160000),
              recruitingCost: Money(20000),
              delayDays: 0,
            ),
            currentDate: curDate,
          );

          expect(enterprise.employees.length, equals(empCountBefore + 1));
          enterprise.assertInvariants();
        },
      );

      test(
        'DeliveryDelay postpones delivery and payment dates of active order',
        () {
          enterprise.orders.add(
            MaterialOrder(
              id: 999,
              materialId: 'flour',
              quantity: 500,
              orderDate: curDate,
              deliveryDate: curDate.addDays(2),
              paymentDueDate: curDate.addDays(16),
              totalCostNet: const Money(75000),
              vatAmount: const Money(15000),
              totalCostGross: const Money(90000),
              isPrepayment: false,
            ),
          );

          EffectApplier.apply(
            enterprise: enterprise,
            effect: const DeliveryDelay(materialId: 'flour', days: 4),
            currentDate: curDate,
          );

          final order = enterprise.orders.firstWhere((o) => o.id == 999);
          expect(order.deliveryDate, equals(curDate.addDays(6)));
          expect(order.paymentDueDate, equals(curDate.addDays(20)));
        },
      );

      test('ContractStart registers active contract', () {
        EffectApplier.apply(
          enterprise: enterprise,
          effect: const ContractStart(
            contractId: 'contract_cafe_1',
            productId: 'croissant',
            qtyPerDay: 50,
            priceNet: Money(220),
            days: 30,
            paymentDelayDays: 14,
            prepayPercent: 0.2,
          ),
          currentDate: curDate,
        );

        expect(enterprise.activeContracts.length, equals(1));
        final c = enterprise.activeContracts.first;
        expect(c.contractId, equals('contract_cafe_1'));
        expect(c.qtyPerDay, equals(50));
        expect(c.daysRemaining, equals(30));
      });
    });

    test('Simulation determinism & Save/Load with events system active', () {
      final sim1 = Simulation.fromPreset(seed: 12345);
      final sim2 = Simulation.fromPreset(seed: 12345);

      // Register an event in both
      final def = EventDefinition(
        id: 'test_event',
        title: 'Тестовое событие',
        category: EventCategory.demand,
        severity: EventSeverity.opportunity,
        kind: EventKind.random,
        descriptionTemplate: 'Событие {date}',
        defaultChoiceId: 'c1',
        pBase: 1.0,
        pauseRequired: true,
        condition: (_) => true,
        choices: const [
          EventChoice(
            id: 'c1',
            title: 'Вариант 1',
            description: 'Описание 1',
            risk: RiskInfo(level: RiskLevel.low, description: 'Нет риска'),
            explanation: 'Объяснение 1',
            effects: [ReputationChange(delta: 0.05, days: 0)],
          ),
        ],
      );
      sim1.eventsSystem.register(def);
      sim2.eventsSystem.register(def);

      // Run 5 days on sim1
      for (var d = 0; d < 5; d++) {
        if (sim1.pendingEvent != null) {
          sim1.eventsSystem.selectChoice(
            enterprise: sim1.enterprise,
            eventId: sim1.pendingEvent!.id,
            choiceId: 'c1',
            seed: sim1.seed,
            dayIndex: sim1.enterprise.dayIndex,
          );
        }
        sim1.step();
      }

      // Run 5 days on sim2
      for (var d = 0; d < 5; d++) {
        if (sim2.pendingEvent != null) {
          sim2.eventsSystem.selectChoice(
            enterprise: sim2.enterprise,
            eventId: sim2.pendingEvent!.id,
            choiceId: 'c1',
            seed: sim2.seed,
            dayIndex: sim2.enterprise.dayIndex,
          );
        }
        sim2.step();
      }

      expect(sim1.stateHash(), equals(sim2.stateHash()));

      // Save sim1 to JSON and restore
      final json = sim1.toJson();
      final restored = Simulation.fromJson(json, eventDefinitions: [def]);

      expect(restored.stateHash(), equals(sim1.stateHash()));
    });
  });
}
