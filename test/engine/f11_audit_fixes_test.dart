import 'package:flutter_test/flutter_test.dart';
import 'package:economic_lab/engine/accounting/accounts.dart';
import 'package:economic_lab/engine/calendar.dart';
import 'package:economic_lab/engine/crisis/anticrisis_applier.dart';
import 'package:economic_lab/engine/events/catalog/events_catalog.dart';
import 'package:economic_lab/engine/events/effect.dart';
import 'package:economic_lab/engine/events/effect_applier.dart';
import 'package:economic_lab/engine/model/employee.dart';
import 'package:economic_lab/engine/money.dart';
import 'package:economic_lab/engine/settings/sim_settings.dart';
import 'package:economic_lab/engine/simulation.dart';
import 'package:economic_lab/engine/systems/resources_system.dart';

void main() {
  group('F11: Финальные точечные исправления аудита', () {
    group('1. ResourcesSystem: график 2/2, бонусы E06-B и наличие оборудования', () {
      test(
        'Лимит труда пекарей по единому графику 2/2: 4->1320, 3->990, 2->660, 1->330, 0->0',
        () {
          final sim = Simulation.fromPreset(registerEvents: true);
          const resources = ResourcesSystem();

          void setBakers(int count) {
            sim.enterprise.employees.removeWhere(
              (e) =>
                  e.position.toLowerCase() == 'пекарь' ||
                  e.id.toLowerCase().contains('baker'),
            );
            for (var i = 1; i <= count; i++) {
              sim.enterprise.employees.add(
                EmployeeState(
                  id: 'baker_$i',
                  position: 'Пекарь',
                  monthlySalary: const Money(150000),
                  schedule: '11 ч',
                  departmentAccountCode: '20',
                ),
              );
            }
            resources.step(sim.enterprise, 0, 42);
          }

          setBakers(4);
          expect(sim.enterprise.dailyLaborLimitMinutes, equals(1320.0));

          setBakers(3);
          expect(sim.enterprise.dailyLaborLimitMinutes, equals(990.0));

          setBakers(2);
          expect(sim.enterprise.dailyLaborLimitMinutes, equals(660.0));

          setBakers(1);
          expect(sim.enterprise.dailyLaborLimitMinutes, equals(330.0));

          setBakers(0);
          expect(sim.enterprise.dailyLaborLimitMinutes, equals(0.0));
        },
      );

      test(
        'E06-B бонус laborCapacityBonuses[\'Пекарь\'] (+10%) на 3 пекарях дает 1089 мин',
        () {
          final sim = Simulation.fromPreset(registerEvents: true);
          const resources = ResourcesSystem();

          // 3 пекаря
          sim.enterprise.employees.removeWhere(
            (e) =>
                e.position.toLowerCase() == 'пекарь' ||
                e.id.toLowerCase().contains('baker'),
          );
          for (var i = 1; i <= 3; i++) {
            sim.enterprise.employees.add(
              EmployeeState(
                id: 'baker_$i',
                position: 'Пекарь',
                monthlySalary: const Money(150000),
                schedule: '11 ч',
                departmentAccountCode: '20',
              ),
            );
          }

          // Применяем бонус E06-B
          EffectApplier.apply(
            enterprise: sim.enterprise,
            effect: const LaborCapacityBonus(roleId: 'Пекарь', percent: 0.10),
            currentDate: sim.currentDate,
          );

          resources.step(sim.enterprise, 0, 42);
          // 3 / 2 = 1.5 на смене; 1.5 * 660 * 1.10 = 1089.0
          expect(sim.enterprise.dailyLaborLimitMinutes, equals(1089.0));
        },
      );

      test(
        'Продажа расстойки через AnticrisisApplier снижает мощность печи на 50% (330 ед)',
        () {
          final sim = Simulation.fromPreset(registerEvents: true);
          const resources = ResourcesSystem();

          // До продажи
          resources.step(sim.enterprise, 0, 42);
          expect(sim.enterprise.dailyOvenCapacity, equals(660.0));

          // Продажа расстойки
          AnticrisisApplier.applyMeasure(
            enterprise: sim.enterprise,
            measureId: 'sell_equipment',
          );
          expect(
            sim.enterprise.equipment.any((e) => e.id == 'proofer'),
            isFalse,
          );

          resources.step(sim.enterprise, 1, 42);
          expect(sim.enterprise.dailyOvenCapacity, equals(330.0));
        },
      );

      test(
        'Отсутствие или поломка тестомеса или печи обнуляет мощность печи',
        () {
          final sim = Simulation.fromPreset(registerEvents: true);
          const resources = ResourcesSystem();

          // Поломка тестомеса
          sim.enterprise.brokenEquipment.add('mixer');
          resources.step(sim.enterprise, 0, 42);
          expect(sim.enterprise.dailyOvenCapacity, equals(0.0));
          sim.enterprise.brokenEquipment.remove('mixer');

          // Удаление тестомеса
          sim.enterprise.equipment.removeWhere((e) => e.id == 'mixer');
          resources.step(sim.enterprise, 0, 42);
          expect(sim.enterprise.dailyOvenCapacity, equals(0.0));
        },
      );
    });

    group('2. E07: Себестоимость B2B-договора и триггер E08', () {
      test(
        'Сквозной тест через sim.step(): отгрузки создают ненулевые проводки Дт 90.Cost Кт 43',
        () {
          final sim = Simulation.fromPreset(
            settings: SimSettings.defaults().copyWith(
              simulation: SimSettings.defaults().simulation.copyWith(
                demandNoise: 0.0,
                purchaseInflationYearly: 0.0,
                eventFrequency: 0.0,
              ),
            ),
            seed: 42,
            registerEvents: true,
          );

          // Стартуем контракт E07 (120 булочек/день по 1.20 Br, 30 дней)
          sim.eventsSystem.selectChoice(
            enterprise: sim.enterprise,
            eventId: 'E07_cafe_order',
            choiceId: 'A',
            seed: sim.seed,
            dayIndex: sim.enterprise.dayIndex,
          );

          expect(sim.enterprise.activeContracts.length, equals(1));

          // Шагаем 5 дней поставок
          for (var i = 0; i < 5; i++) {
            sim.step();
            expect(sim.enterprise.assertInvariants, returnsNormally);
          }

          // Проверяем наличие проводок списания себестоимости по B2B контракту
          final cogsB2b = sim.enterprise.ledger.postings
              .where(
                (p) =>
                    p.debit == Account.a90Cost &&
                    p.credit == Account.a43 &&
                    p.tags.contains('contract_cafe_utro'),
              )
              .toList();

          expect(cogsB2b, isNotEmpty);
          for (final p in cogsB2b) {
            expect(p.amount > Money.zero, isTrue);
          }

          // Выручка по B2B также проведена
          final revB2b = sim.enterprise.ledger.postings
              .where(
                (p) =>
                    p.debit == Account.a62 &&
                    p.credit == Account.a90Revenue &&
                    p.tags.contains('contract_cafe_utro'),
              )
              .toList();
          expect(revB2b.length, equals(5));
        },
      );
    });

    group('3. RecurringExpense и овердрафт', () {
      test(
        'E03-C не создает фиктивное Obligation, списывает маркетинг 1-го числа, сч 60 сбалансирован',
        () {
          final sim = Simulation.fromPreset(
            settings: SimSettings.defaults().copyWith(
              simulation: SimSettings.defaults().simulation.copyWith(
                demandNoise: 0.0,
                purchaseInflationYearly: 0.0,
                eventFrequency: 0.0,
              ),
            ),
            seed: 42,
          );

          // Выбираем вариант C в E03: 600 Br разово + 300 Br ежемесячно 1-го числа
          final def = EventsCatalog.e03NewCompetitor;
          final choiceC = def.choices.firstWhere((c) => c.id == 'C');
          for (final eff in choiceC.effects) {
            EffectApplier.apply(
              enterprise: sim.enterprise,
              effect: eff,
              currentDate: sim.currentDate,
            );
          }

          // Не должно быть пустого Obligation в enterprise.obligations от RecurringExpense!
          expect(
            sim.enterprise.obligations.any(
              (o) => o.id.startsWith('rec_marketing'),
            ),
            isFalse,
            reason:
                'RecurringExpense не должен немедленно создавать ложное Obligation без расхода',
          );

          // Прогоняем 31 день января до 1 февраля 2026 года
          for (var i = 0; i < 31; i++) {
            sim.step();
          }
          expect(sim.currentDate, equals(const SimDate(2026, 2, 1)));

          // 1 февраля должен списаться дополнительный маркетинг 300 Br через PaymentsSystem
          sim.step(); // Шаг 1 февраля
          expect(sim.currentDate, equals(const SimDate(2026, 2, 2)));

          final extraMktPosting = sim.enterprise.ledger.postings
              .where(
                (p) =>
                    p.date == const SimDate(2026, 2, 1) &&
                    p.description.contains('marketing: регулярные затраты'),
              )
              .toList();
          expect(extraMktPosting, isNotEmpty);

          // Счёт 60 сбалансирован (дебет == кредит по поставщикам)
          final bal60 = sim.enterprise.ledger.getBalance(Account.a60);
          expect(
            bal60.debit,
            equals(Money.zero),
            reason: 'Счёт 60 не должен уходить в дебет',
          );
        },
      );

      test(
        'При исчерпанном лимите овердрафта RecurringExpense создает просрочку, а не уходит за лимит',
        () {
          final sim = Simulation.fromPreset(registerEvents: true);
          sim.enterprise.isOverdraftEnabled = true;
          // Загоняем остаток денег глубоко в овердрафт на -10 000 Br
          sim.enterprise.ledger.post(
            date: sim.currentDate,
            debit: Account.a99,
            credit: Account.a51,
            amount: const Money(15000000), // обнуляем и загоняем в минус
            description: 'Тестовый сброс ликвидности',
          );

          expect(sim.enterprise.availableCash, equals(Money.zero));

          // Добавляем RecurringExpense на маркетинг 1-го числа
          sim.enterprise.extraRecurringExpenses.add(
            const RecurringExpense(
              category: 'marketing',
              amountPerMonth: Money(30000),
              vatRateBp: 2000,
              dayOfMonth: 1,
              permanent: true,
            ),
          );

          // Переходим к 1-му числу следующего месяца
          while (sim.currentDate.day != 1) {
            sim.enterprise.advanceDay();
          }

          // PaymentsSystem не должен списать деньги, а должен создать обязательство в obligations
          final cashBefore = sim.enterprise.totalCash;
          sim.paymentsSystem.step(
            sim.enterprise,
            sim.enterprise.dayIndex,
            sim.seed,
          );

          expect(sim.enterprise.totalCash, equals(cashBefore));
          expect(
            sim.enterprise.obligations.any(
              (o) => o.id.startsWith('extra_marketing'),
            ),
            isTrue,
          );
        },
      );
    });

    group('4. E04-C: Порядок эффектов и простой 5 дней на монтаж новой печи', () {
      test(
        'После выбора C в течение 5 дней dailyOvenCapacity == 0.0, на 6-й день восстанавливается 660.0',
        () {
          final sim = Simulation.fromPreset(registerEvents: true);
          const resources = ResourcesSystem();

          // Выбираем вариант C в E04
          sim.eventsSystem.selectChoice(
            enterprise: sim.enterprise,
            eventId: 'E04_oven_breakdown',
            choiceId: 'C',
            seed: sim.seed,
            dayIndex: sim.enterprise.dayIndex,
          );

          // День применения (день 0) и следующие 4 дня (всего 5 дней) мощность печи равна 0
          for (var d = 0; d < 5; d++) {
            resources.step(sim.enterprise, sim.enterprise.dayIndex, sim.seed);
            expect(
              sim.enterprise.dailyOvenCapacity,
              equals(0.0),
              reason: 'В день $d монтажа новой печи мощность должна быть 0',
            );
            sim.eventsSystem.step(
              sim.enterprise,
              sim.enterprise.dayIndex,
              sim.seed,
            );
            sim.enterprise.advanceDay();
          }

          // На 6-й день временный эффект CapacityLoss(-100%, 5 дней) откатывается
          sim.eventsSystem.step(
            sim.enterprise,
            sim.enterprise.dayIndex,
            sim.seed,
          );
          resources.step(sim.enterprise, sim.enterprise.dayIndex, sim.seed);
          expect(sim.enterprise.dailyOvenCapacity, equals(660.0));
        },
      );
    });

    group('5. Инфляция: аренда не индексируется, коммунальные индексируются', () {
      test(
        'Через 12 месяцев аренда остается 3 500 Br, а коммунальные вырастают на 6%',
        () {
          final sim = Simulation.fromPreset(
            settings: SimSettings.defaults().copyWith(
              simulation: SimSettings.defaults().simulation.copyWith(
                demandNoise: 0.0,
                purchaseInflationYearly: 0.06,
              ),
            ),
          );

          // Прогоняем 365 дней до 1 января 2027 года
          sim.runDays(365);
          expect(sim.currentDate, equals(const SimDate(2027, 1, 1)));

          // Шаг 1 января (применяется инфляция 6%)
          sim.step();
          expect(sim.enterprise.inflationMultiplier, closeTo(1.06, 0.001));

          // Прогоняем до 5 января (аренда)
          sim.runDays(4);
          expect(sim.currentDate, equals(const SimDate(2027, 1, 6)));

          final rentPosting = sim.enterprise.ledger.postings.firstWhere(
            (p) =>
                p.date == const SimDate(2027, 1, 5) &&
                p.tags.contains('payment') &&
                p.description.contains('Аренда'),
          );
          expect(
            rentPosting.amount,
            equals(const Money(350000)),
            reason: 'Аренда не индексируется инфляцией (ECONOMIC_MODEL §1)',
          );

          // Прогоняем до 15 января (коммунальные)
          sim.runDays(10);
          expect(sim.currentDate, equals(const SimDate(2027, 1, 16)));

          final utilPosting = sim.enterprise.ledger.postings.firstWhere(
            (p) =>
                p.date == const SimDate(2027, 1, 15) &&
                p.tags.contains('payment') &&
                p.description.contains('Коммунальные'),
          );
          expect(
            utilPosting.amount,
            equals(const Money(139920)),
            reason:
                'Коммунальные индексируются инфляцией 6%: 1 320 * 1.06 = 1 399.20 Br',
          );
        },
      );
    });
  });
}
