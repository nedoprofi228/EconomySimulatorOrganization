import 'package:economic_lab/engine/accounting/accounts.dart';
import 'package:economic_lab/engine/calendar.dart';
import 'package:economic_lab/engine/decisions/decision.dart';
import 'package:economic_lab/engine/decisions/decision_applier.dart';
import 'package:economic_lab/engine/events/effect.dart';
import 'package:economic_lab/engine/events/effect_applier.dart';
import 'package:economic_lab/engine/events/event_definition.dart';
import 'package:economic_lab/engine/money.dart';
import 'package:economic_lab/engine/rng.dart';
import 'package:economic_lab/engine/settings/sim_settings.dart';
import 'package:economic_lab/engine/simulation.dart';
import 'package:economic_lab/features/events/models/event_forecast.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Stage 2 (Fix2): Events, Breakdowns, Forecast & Accounting Fixes', () {
    test('EquipmentWearSystem never breaks passive furniture', () {
      for (var seed = 0; seed < 300; seed++) {
        final sim = Simulation.fromPreset(seed: seed, registerEvents: false);
        sim.enterprise.equipmentCondition['furniture'] = 0.0;
        sim.equipmentWearSystem.step(sim.enterprise, 0, seed);
        expect(
          sim.enterprise.brokenEquipment.contains('furniture'),
          isFalse,
          reason: 'Пассивная мебель не должна аварийно ломаться (seed=$seed)',
        );
      }
    });

    test(
      'Oven breakdown with E04 active does NOT charge duplicate auto-repair, restores condition >= 0.95, and has exact 1-day downtime for Choice A',
      () {
        var matchedSeed = -1;
        for (var s = 0; s < 200; s++) {
          if (Rng.forDay(s, 0, 'breakdowns').chance(0.021)) {
            matchedSeed = s;
            break;
          }
        }
        expect(matchedSeed, greaterThanOrEqualTo(0));

        final sim = Simulation.fromPreset(
          seed: matchedSeed,
          registerEvents: true,
        );
        sim.enterprise.equipmentCondition['oven'] = 0.0;

        sim.step();

        expect(sim.enterprise.isEquipmentBroken('oven'), isTrue);
        expect(sim.pendingEvent?.id, equals('E04_oven_breakdown'));

        // Авторемонт не должен был списать расходы до выбора игрока
        final repairPostingsBeforeChoice = sim.enterprise.ledger.postings
            .where((p) => p.tags.contains('repair') && p.tags.contains('oven'))
            .toList();
        expect(repairPostingsBeforeChoice, isEmpty);

        // Игрок выбирает A: Срочный ремонт (1 день простоя, 1 500 Br, conditionAfter=0.95)
        sim.eventsSystem.selectChoice(
          enterprise: sim.enterprise,
          eventId: 'E04_oven_breakdown',
          choiceId: 'A',
          seed: sim.seed,
          dayIndex: sim.enterprise.dayIndex,
        );

        // Должен быть ровно 1 ремонт (Дт 26 Кт 60 на 1 250 Br без НДС)
        final repairExpensePostings = sim.enterprise.ledger.postings
            .where(
              (p) =>
                  p.debit == Account.a26 &&
                  p.tags.contains('repair') &&
                  p.tags.contains('oven'),
            )
            .toList();
        expect(repairExpensePostings.length, equals(1));
        expect(repairExpensePostings.first.amount, equals(const Money(125000)));

        // День 1 простоя: выпуск 0, в конце дня ремонт завершается и состояние >= 0.95
        sim.step();
        expect(sim.enterprise.dailyOvenCapacity, equals(0.0));
        expect(sim.enterprise.isEquipmentBroken('oven'), isFalse);
        expect(
          sim.enterprise.equipmentCondition['oven'],
          greaterThanOrEqualTo(0.95),
        );

        // После завершения временного CapacityLoss(days: 1) печь возвращается к полной мощности
        sim.step();
        sim.step();
        expect(sim.enterprise.dailyOvenCapacity, greaterThan(0.0));
        sim.enterprise.assertInvariants();
      },
    );

    test(
      'E11_holiday_demand Choice A schedules +20% plan onto actual pre-holiday day (March 7) and increases profit vs Choice B',
      () {
        final settings = SimSettings.defaults().copyWith(
          simulation: SimSettings.defaults().simulation.copyWith(
            demandNoise: 0.0,
            eventFrequency: 0.0,
          ),
        );
        final sim = Simulation.fromPreset(
          settings: settings,
          seed: 42,
          registerEvents: true,
        );

        // Проходим до срабатывания E11 перед 8 Марта (4 марта -> пауза на 5 марта)
        while (sim.currentDate.compareTo(const SimDate(2026, 3, 10)) < 0) {
          if (sim.pendingEvent?.id == 'E11_holiday_demand' &&
              sim.currentDate.month == 3) {
            break;
          }
          if (sim.pendingEvent != null) {
            sim.eventsSystem.selectChoice(
              enterprise: sim.enterprise,
              eventId: sim.pendingEvent!.id,
              choiceId: sim.pendingEvent!.defaultChoiceId ?? 'A',
              seed: sim.seed,
              dayIndex: sim.enterprise.dayIndex,
            );
          }
          sim.step();
        }

        expect(sim.pendingEvent?.id, equals('E11_holiday_demand'));
        expect(sim.currentDate, equals(const SimDate(2026, 3, 5)));

        // Прогноз сравнения Choice A vs Choice B (по умолчанию)
        final comparison = EventForecastHelper.computeComparison(
          simulation: sim,
          event: sim.pendingEvent!,
          selectedChoiceId: 'A',
        );

        expect(
          comparison.withDecision.netProfit >
              comparison.withoutDecision.netProfit,
          isTrue,
          reason:
              'Увеличение плана на +20% в предпраздничный день должно увеличивать прибыль, '
              'а не снижать её (with=${comparison.withDecision.netProfit}, without=${comparison.withoutDecision.netProfit})',
        );

        // Проверяем тождество ОПиУ и разделение сырья от ФОТ пекарей
        final f = comparison.withDecision;
        expect(
          f.revenueNet -
              f.rawMaterialsCost -
              f.otherExpenses +
              f.otherIncome -
              f.incomeTax,
          equals(f.netProfit),
        );
        // Сырьё + списания за 30 дней ~10-12 тыс. Br, а не ~18.5 тыс. Br с ФОТ пекарей
        expect(f.rawMaterialsCost < const Money(1400000), isTrue);
      },
    );

    test(
      'EventForecastHelper accounts for otherIncome (E04 Choice C) identically',
      () {
        final sim = Simulation.fromPreset(seed: 42, registerEvents: true);
        sim.enterprise.brokenEquipment.add('oven');

        final forecastC = EventForecastHelper.forecastChoice(
          simulation: sim,
          eventId: 'E04_oven_breakdown',
          choiceId: 'C',
        );

        expect(forecastC.otherIncome > Money.zero, isTrue);
        expect(
          forecastC.revenueNet -
              forecastC.rawMaterialsCost -
              forecastC.otherExpenses +
              forecastC.otherIncome -
              forecastC.incomeTax,
          equals(forecastC.netProfit),
        );
      },
    );

    test(
      'B2B early payment discount closes AR account 62 completely via Dt 91 Kt 62',
      () {
        final settings = SimSettings.defaults().copyWith(
          simulation: SimSettings.defaults().simulation.copyWith(
            demandNoise: 0.0,
            eventFrequency: 0.0,
          ),
        );
        final sim = Simulation.fromPreset(
          settings: settings,
          seed: 42,
          registerEvents: true,
        );

        EffectApplier.apply(
          enterprise: sim.enterprise,
          effect: const ContractStart(
            contractId: 'test_b2b',
            productId: 'bun',
            qtyPerDay: 50,
            priceNet: Money(120),
            days: 2,
            paymentDelayDays: 2,
            prepayPercent: 0.0,
          ),
          currentDate: sim.currentDate,
        );

        // 2 дня отгрузок
        sim.step();
        sim.step();

        // Применяем скидку 5% за досрочную оплату
        EffectApplier.apply(
          enterprise: sim.enterprise,
          effect: const ContractDiscountForEarlyPay(
            contractId: 'test_b2b',
            discountPercent: 0.05,
            payInDays: 5,
          ),
          currentDate: sim.currentDate,
        );

        // Ждём оплаты
        for (var i = 0; i < 4; i++) {
          sim.step();
        }

        expect(sim.enterprise.activeContracts.first.isPaid, isTrue);
        expect(
          sim.enterprise.ledger.getBalance(Account.a62).netAmount,
          equals(Money.zero),
          reason: 'Счёт 62 должен полностью закрыться после списания скидки',
        );
        expect(
          sim.enterprise.ledger.postings.any(
            (p) => p.debit == Account.a91 && p.credit == Account.a62,
          ),
          isTrue,
        );
        sim.enterprise.assertInvariants();
      },
    );

    test(
      'Expiring temporary DemandShift preserves permanent E03 competitor shift',
      () {
        final sim = Simulation.fromPreset(seed: 42, registerEvents: false);

        // Постоянное падение спроса от конкурента E03 (-12% -> 0.88)
        EffectApplier.apply(
          enterprise: sim.enterprise,
          effect: const DemandShift(all: true, percent: -0.12, permanent: true),
          currentDate: sim.currentDate,
        );
        expect(sim.enterprise.demandMultipliers['all'], closeTo(0.88, 1e-6));

        // Временный всплеск спроса (+25% на 2 дня) через EventsSystem
        final promoDef = EventDefinition(
          id: 'temp_promo',
          title: 'Акция',
          category: EventCategory.demand,
          severity: EventSeverity.opportunity,
          kind: EventKind.trigger,
          descriptionTemplate: 'Акция',
          defaultChoiceId: 'A',
          condition: (_) => true,
          choices: const [
            EventChoice(
              id: 'A',
              title: 'Запустить',
              description: 'Временный рост',
              risk: RiskInfo(level: RiskLevel.low, description: 'Низкий'),
              explanation: 'Рост',
              effects: [DemandShift(all: true, percent: 0.25, days: 2)],
            ),
          ],
        );
        sim.eventsSystem.register(promoDef);
        sim.eventsSystem.selectChoice(
          enterprise: sim.enterprise,
          eventId: 'temp_promo',
          choiceId: 'A',
          seed: 42,
          dayIndex: 1,
        );
        expect(sim.enterprise.demandMultipliers['all'], closeTo(1.10, 1e-6));

        // Истекает на 3-й день -> должен вернуться к 0.88, а не к 1.0!
        sim.eventsSystem.step(sim.enterprise, 3, 42);
        expect(sim.enterprise.demandMultipliers['all'], closeTo(0.88, 1e-6));
      },
    );

    test(
      'SpotPurchase, RepairOrder, OneOffExpense and RepairEquipment create Obligation when cash is insufficient',
      () {
        final sim = Simulation.fromPreset(seed: 42, registerEvents: false);
        // Обнуляем доступные деньги на р/с
        final cash = sim.enterprise.ledger.getBalance(Account.a51).netAmount;
        sim.enterprise.ledger.post(
          date: sim.currentDate,
          debit: Account.a99,
          credit: Account.a51,
          amount: cash,
          description: 'Обнуление р/с для теста',
        );
        expect(sim.enterprise.availableCash, equals(Money.zero));

        EffectApplier.apply(
          enterprise: sim.enterprise,
          effect: const SpotPurchase(
            materialId: 'flour',
            qty: 100,
            pricePerUnit: Money(150),
            vatRateBp: 1000,
            prepay: true,
          ),
          currentDate: sim.currentDate,
        );
        EffectApplier.apply(
          enterprise: sim.enterprise,
          effect: const RepairOrder(
            equipmentId: 'oven',
            cost: Money(100000),
            vatRateBp: 2000,
            daysToFix: 1,
            conditionAfter: 0.95,
          ),
          currentDate: sim.currentDate,
        );
        EffectApplier.apply(
          enterprise: sim.enterprise,
          effect: const OneOffExpense(
            category: 'marketing',
            amount: Money(50000),
            vatRateBp: 2000,
            prepay: true,
          ),
          currentDate: sim.currentDate,
        );
        const DecisionApplier().apply(
          sim.enterprise,
          RepairEquipment(date: sim.currentDate, equipmentId: 'mixer'),
        );

        expect(
          sim.enterprise.ledger.getBalance(Account.a51).netAmount,
          equals(Money.zero),
        );
        expect(sim.enterprise.obligations.length, equals(4));
        sim.enterprise.assertInvariants();
      },
    );
  });
}
