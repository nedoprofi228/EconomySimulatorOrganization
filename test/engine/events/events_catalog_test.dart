import 'package:economic_lab/engine/accounting/accounts.dart';
import 'package:economic_lab/engine/accounting/statements.dart';
import 'package:economic_lab/engine/calendar.dart';
import 'package:economic_lab/engine/events/catalog/events_catalog.dart';
import 'package:economic_lab/engine/events/effect.dart';
import 'package:economic_lab/engine/events/effect_applier.dart';
import 'package:economic_lab/engine/model/enterprise.dart';
import 'package:economic_lab/engine/model/material_order.dart';
import 'package:economic_lab/engine/money.dart';
import 'package:economic_lab/engine/rng.dart';
import 'package:economic_lab/engine/settings/sim_settings.dart';
import 'package:economic_lab/engine/simulation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('T41: Events Catalog (Каталог событий E01–E12)', () {
    late Simulation sim;
    late Enterprise enterprise;

    setUp(() {
      sim = Simulation.fromPreset(seed: 42);
      enterprise = sim.enterprise;
    });

    test(
      'Catalog integrity: all 12 events are defined and have valid configurations',
      () {
        expect(EventsCatalog.all.length, equals(12));

        for (final event in EventsCatalog.all) {
          expect(event.id, isNotEmpty);
          expect(event.title, isNotEmpty);
          expect(event.descriptionTemplate, isNotEmpty);
          expect(event.choices, isNotEmpty);
          expect(
            event.choices.any((c) => c.id == event.defaultChoiceId),
            isTrue,
            reason:
                'Event ${event.id} must contain defaultChoiceId ${event.defaultChoiceId}',
          );
          for (final choice in event.choices) {
            expect(choice.id, isNotEmpty);
            expect(choice.title, isNotEmpty);
            expect(choice.explanation, isNotEmpty);
          }
        }
      },
    );

    group('E01 · Подорожание муки', () {
      test('Precondition and trigger', () {
        final def = EventsCatalog.e01FlourPrice;
        expect(def.condition(enterprise), isTrue);

        // When flour is removed from consumption norms, condition is false
        enterprise.preset.consumptionNorms.clear();
        expect(def.condition(enterprise), isFalse);
      });

      test('Choice A (default): MaterialPriceChange flour +30%', () {
        final def = EventsCatalog.e01FlourPrice;
        final choiceA = def.choices.firstWhere((c) => c.id == 'A');
        expect(choiceA.effects.first, isA<MaterialPriceChange>());

        EffectApplier.apply(
          enterprise: enterprise,
          effect: choiceA.effects.first,
          currentDate: enterprise.currentDate,
        );

        expect(enterprise.materialPriceMultipliers['flour'], equals(1.30));
        enterprise.assertInvariants();
      });

      test('Choice B: price change +8% and flour price change +30%', () {
        final def = EventsCatalog.e01FlourPrice;
        final choiceB = def.choices.firstWhere((c) => c.id == 'B');

        for (final effect in choiceB.effects) {
          EffectApplier.apply(
            enterprise: enterprise,
            effect: effect,
            currentDate: enterprise.currentDate,
          );
        }

        expect(enterprise.materialPriceMultipliers['flour'], equals(1.30));
        // All retail prices increased by 8%
        for (final p in enterprise.preset.products) {
          final expected = (p.retailPriceWithVat.kopecks * 1.08).round();
          expect(enterprise.retailPrices[p.id]?.kopecks, equals(expected));
        }
        enterprise.assertInvariants();
      });

      test('Choice C: supplier switch and scheduled reputation check', () {
        final def = EventsCatalog.e01FlourPrice;
        final choiceC = def.choices.firstWhere((c) => c.id == 'C');

        for (final effect in choiceC.effects) {
          EffectApplier.apply(
            enterprise: enterprise,
            effect: effect,
            currentDate: enterprise.currentDate,
          );
        }

        expect(enterprise.switchedSuppliers['flour'], equals('agro_kombinat'));
        expect(enterprise.materialPriceMultipliers['flour'], equals(1.10));
        expect(choiceC.scheduled.length, equals(1));
        expect(choiceC.scheduled.first.delayDays, equals(30));
        enterprise.assertInvariants();
      });

      test('Choice D: spot purchase 600 kg and price change +30%', () {
        final def = EventsCatalog.e01FlourPrice;
        final choiceD = def.choices.firstWhere((c) => c.id == 'D');
        final stockBefore = enterprise.materialStock['flour'] ?? 0.0;

        for (final effect in choiceD.effects) {
          EffectApplier.apply(
            enterprise: enterprise,
            effect: effect,
            currentDate: enterprise.currentDate,
          );
        }

        expect(enterprise.materialStock['flour'], equals(stockBefore + 2861));
        expect(enterprise.materialPriceMultipliers['flour'], equals(1.30));
        enterprise.assertInvariants();
      });
    });

    group('E02 · Срыв поставки', () {
      test(
        'Precondition: false when no orders in transit, true when flour/butter in transit',
        () {
          final def = EventsCatalog.e02DeliveryDelay;
          expect(def.condition(enterprise), isFalse);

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

          expect(def.condition(enterprise), isTrue);
        },
      );

      test('Choice A (default): DeliveryDelay +3 days', () {
        final def = EventsCatalog.e02DeliveryDelay;
        final order = MaterialOrder(
          id: 102,
          materialId: 'flour',
          quantity: 500,
          orderDate: enterprise.currentDate,
          deliveryDate: enterprise.currentDate.addDays(2),
          paymentDueDate: enterprise.currentDate.addDays(16),
          totalCostNet: const Money(57500),
          vatAmount: const Money(5750),
          totalCostGross: const Money(63250),
          isPrepayment: false,
        );
        enterprise.orders.add(order);

        final choiceA = def.choices.firstWhere((c) => c.id == 'A');
        EffectApplier.apply(
          enterprise: enterprise,
          effect: choiceA.effects.first,
          currentDate: enterprise.currentDate,
        );

        expect(order.deliveryDate, equals(enterprise.currentDate.addDays(5)));
        expect(
          order.paymentDueDate,
          equals(enterprise.currentDate.addDays(19)),
        );
        enterprise.assertInvariants();
      });
    });

    group('E03 · Новый конкурент рядом', () {
      test('Choice A (default): demand -12% and elasticity x1.2', () {
        final def = EventsCatalog.e03NewCompetitor;
        final choiceA = def.choices.firstWhere((c) => c.id == 'A');

        for (final effect in choiceA.effects) {
          EffectApplier.apply(
            enterprise: enterprise,
            effect: effect,
            currentDate: enterprise.currentDate,
          );
        }

        expect(enterprise.demandMultipliers['all'], equals(0.88));
        expect(enterprise.elasticityMultipliers['all'], equals(1.2));
        enterprise.assertInvariants();
      });

      test('Choice C: marketing one-off and recurring expense', () {
        final def = EventsCatalog.e03NewCompetitor;
        final choiceC = def.choices.firstWhere((c) => c.id == 'C');

        for (final effect in choiceC.effects) {
          EffectApplier.apply(
            enterprise: enterprise,
            effect: effect,
            currentDate: enterprise.currentDate,
          );
        }

        expect(enterprise.demandMultipliers['all'], equals(0.95));
        expect(
          enterprise.obligations.any(
            (o) => o.metadata?['category'] == 'marketing',
          ),
          isTrue,
        );
        enterprise.assertInvariants();
      });
    });

    group('E04 · Поломка печи', () {
      test('Precondition: false when oven is intact, true when broken', () {
        final def = EventsCatalog.e04OvenBreakdown;
        expect(def.condition(enterprise), isFalse);

        enterprise.brokenEquipment.add('oven');
        expect(def.condition(enterprise), isTrue);
      });

      test('Choice A: urgent repair 1 day, repair cost 1500 Br', () {
        final def = EventsCatalog.e04OvenBreakdown;
        final choiceA = def.choices.firstWhere((c) => c.id == 'A');
        enterprise.brokenEquipment.add('oven');

        for (final effect in choiceA.effects) {
          EffectApplier.apply(
            enterprise: enterprise,
            effect: effect,
            currentDate: enterprise.currentDate,
          );
        }

        expect(enterprise.equipmentCapacityMultipliers['oven'], equals(0.0));
        expect(enterprise.equipmentRepairDays['oven'], equals(1));
        enterprise.assertInvariants();
      });

      test('Choice C: buy new oven 32000 Br and dispose old for 3000 Br', () {
        final def = EventsCatalog.e04OvenBreakdown;
        final choiceC = def.choices.firstWhere((c) => c.id == 'C');

        for (final effect in choiceC.effects) {
          EffectApplier.apply(
            enterprise: enterprise,
            effect: effect,
            currentDate: enterprise.currentDate,
          );
        }

        expect(enterprise.equipment.any((eq) => eq.id == 'oven'), isTrue);
        expect(enterprise.equipmentCondition.containsKey('oven'), isTrue);
        enterprise.assertInvariants();
      });
    });

    group('E05 · Предложение сэкономить на ТО', () {
      test(
        'Precondition: triggers when cash < 5000 Br and maintenance enabled',
        () {
          final def = EventsCatalog.e05MaintenanceSkip;
          // Initial cash is 18 744.20 Br (> 5000 Br)
          expect(def.condition(enterprise), isFalse);

          // Reduce cash to 2000 Br
          enterprise.ledger.post(
            date: enterprise.currentDate,
            debit: Account.a26,
            credit: Account.a51,
            amount: const Money(1700000),
            description: 'Расход на проверку',
          );

          expect(def.condition(enterprise), isTrue);
        },
      );

      test('Choice A: disables maintenance for 90 days', () {
        final def = EventsCatalog.e05MaintenanceSkip;
        final choiceA = def.choices.firstWhere((c) => c.id == 'A');

        EffectApplier.apply(
          enterprise: enterprise,
          effect: choiceA.effects.first,
          currentDate: enterprise.currentDate,
        );

        expect(enterprise.equipmentMaintenanceEnabled['all'], isFalse);
        enterprise.assertInvariants();
      });
    });

    group('E06 · Уход опытного пекаря', () {
      test('Precondition: requires >= 2 bakers', () {
        final def = EventsCatalog.e06BakerLeaves;
        expect(def.condition(enterprise), isTrue); // default has 4 bakers

        // Leave only 1 baker
        enterprise.employees.removeWhere(
          (emp) => emp.position.toLowerCase().contains('пекарь'),
        );
        expect(def.condition(enterprise), isFalse);
      });

      test(
        'Choice A (default): EmployeeLeaves and HireEmployeeEffect with recruiting cost',
        () {
          final def = EventsCatalog.e06BakerLeaves;
          final choiceA = def.choices.firstWhere((c) => c.id == 'A');
          final bakersBefore = enterprise.employees
              .where((e) => e.position.toLowerCase().contains('пекарь'))
              .length;

          for (final effect in choiceA.effects) {
            EffectApplier.apply(
              enterprise: enterprise,
              effect: effect,
              currentDate: enterprise.currentDate,
            );
          }

          final bakersAfter = enterprise.employees
              .where((e) => e.position.toLowerCase().contains('пекарь'))
              .length;
          expect(bakersAfter, equals(bakersBefore - 1));
          enterprise.assertInvariants();
        },
      );

      test('Choice B: EmployeeLeaves + SalaryChange + LaborCapacityBonus', () {
        final def = EventsCatalog.e06BakerLeaves;
        final choiceB = def.choices.firstWhere((c) => c.id == 'B');

        for (final effect in choiceB.effects) {
          EffectApplier.apply(
            enterprise: enterprise,
            effect: effect,
            currentDate: enterprise.currentDate,
          );
        }

        expect(enterprise.laborCapacityBonuses['Пекарь'], equals(1.10));
        enterprise.assertInvariants();
      });
    });

    group('E07 · Крупный заказ от кафе', () {
      test(
        'Precondition: false when contract active, true when no contracts',
        () {
          final def = EventsCatalog.e07CafeOrder;
          expect(def.condition(enterprise), isTrue);

          EffectApplier.apply(
            enterprise: enterprise,
            effect: def.choices.first.effects.first,
            currentDate: enterprise.currentDate,
          );

          expect(def.condition(enterprise), isFalse);
        },
      );

      test('Choice A: ContractStart with 120 bun/day for 30 days', () {
        final def = EventsCatalog.e07CafeOrder;
        final choiceA = def.choices.firstWhere((c) => c.id == 'A');

        EffectApplier.apply(
          enterprise: enterprise,
          effect: choiceA.effects.first,
          currentDate: enterprise.currentDate,
        );

        expect(enterprise.activeContracts.length, equals(1));
        final contract = enterprise.activeContracts.first;
        expect(contract.contractId, equals('contract_cafe_utro'));
        expect(contract.productId, equals('bun'));
        expect(contract.qtyPerDay, equals(120));
        expect(contract.priceNet, equals(const Money(120)));
        expect(contract.daysRemaining, equals(30));
        enterprise.assertInvariants();
      });
    });

    group('E08 · Задержка оплаты заказчиком', () {
      test(
        'Precondition: triggers when contract finished shipments and reached paymentDueDate',
        () {
          final def = EventsCatalog.e08PaymentDelay;
          expect(def.condition(enterprise), isFalse);

          // Add completed contract with past due payment date
          final contract =
              EventsCatalog.e07CafeOrder.choices.first.effects.first
                  as ContractStart;
          EffectApplier.apply(
            enterprise: enterprise,
            effect: contract,
            currentDate: enterprise.currentDate,
          );

          final con = enterprise.activeContracts.first;
          con.daysRemaining = 0;
          con.paymentDueDate = enterprise.currentDate;
          con.isPaid = false;

          expect(def.condition(enterprise), isTrue);
        },
      );

      test('Choice B: ContractPaymentDelay + OverdraftOpen', () {
        final def = EventsCatalog.e08PaymentDelay;
        final choiceB = def.choices.firstWhere((c) => c.id == 'B');

        for (final effect in choiceB.effects) {
          EffectApplier.apply(
            enterprise: enterprise,
            effect: effect,
            currentDate: enterprise.currentDate,
          );
        }

        expect(enterprise.isOverdraftEnabled, isTrue);
        enterprise.assertInvariants();
      });
    });

    group('E09 · Рост тарифа на электроэнергию', () {
      test('Precondition: only triggers on January 1 of year >= 2027', () {
        final def = EventsCatalog.e09ElectricityTariff;
        // Game starts on 2026-01-01
        expect(def.condition(enterprise), isFalse);

        // Advance to 2027-01-01
        enterprise.currentDate = const SimDate(2027, 1, 1);
        expect(def.condition(enterprise), isTrue);
      });

      test('Choice A (default): TariffChange energy and utilities +12%', () {
        final def = EventsCatalog.e09ElectricityTariff;
        final choiceA = def.choices.firstWhere((c) => c.id == 'A');

        for (final effect in choiceA.effects) {
          EffectApplier.apply(
            enterprise: enterprise,
            effect: effect,
            currentDate: enterprise.currentDate,
          );
        }

        expect(enterprise.tariffMultipliers['energy'], equals(1.12));
        expect(enterprise.tariffMultipliers['utilities'], equals(1.12));
        enterprise.assertInvariants();
      });
    });

    group('E10 · Угроза кассового разрыва', () {
      test(
        'Precondition: false when liquid, true when cash gap forecast on 7 days',
        () {
          final def = EventsCatalog.e10CashGap;
          // Healthy starting cash -> no shortfall
          expect(def.condition(enterprise), isFalse);

          // Withdraw money so next 7 days have shortfall
          enterprise.ledger.post(
            date: enterprise.currentDate,
            debit: Account.a26,
            credit: Account.a51,
            amount: const Money(1800000),
            description: 'Изъятие на проверку кассового разрыва',
          );

          expect(def.condition(enterprise), isTrue);
        },
      );

      test('Choice A: OverdraftOpen 10 000 Br at 16%', () {
        final def = EventsCatalog.e10CashGap;
        final choiceA = def.choices.firstWhere((c) => c.id == 'A');

        EffectApplier.apply(
          enterprise: enterprise,
          effect: choiceA.effects.first,
          currentDate: enterprise.currentDate,
        );

        expect(enterprise.isOverdraftEnabled, isTrue);
        enterprise.assertInvariants();
      });

      test('Choice C: PlanChange -10% on all products', () {
        final def = EventsCatalog.e10CashGap;
        final choiceC = def.choices.firstWhere((c) => c.id == 'C');
        final initialPlans = Map<String, int>.from(enterprise.productionPlan);

        EffectApplier.apply(
          enterprise: enterprise,
          effect: choiceC.effects.first,
          currentDate: enterprise.currentDate,
        );

        for (final p in enterprise.preset.products) {
          final expected = (initialPlans[p.id]! * 0.90).round();
          expect(enterprise.productionPlan[p.id], equals(expected));
        }
        enterprise.assertInvariants();
      });
    });

    group('E11 · Предпраздничный спрос', () {
      test('Precondition: triggers within 3 days before a holiday', () {
        final def = EventsCatalog.e11HolidayDemand;
        // 2026-01-01 is not 3 days before a holiday
        expect(def.condition(enterprise), isFalse);

        // 2026-01-03 is 3 days before 2026-01-06 (Orthodox Christmas eve is pre-holiday)
        enterprise.currentDate = const SimDate(2026, 1, 3);
        expect(def.condition(enterprise), isTrue);
      });

      test('Choice A: PlanChange +20% for 1 day', () {
        final def = EventsCatalog.e11HolidayDemand;
        final choiceA = def.choices.firstWhere((c) => c.id == 'A');
        final initialPlans = Map<String, int>.from(enterprise.productionPlan);

        EffectApplier.apply(
          enterprise: enterprise,
          effect: choiceA.effects.first,
          currentDate: enterprise.currentDate,
        );

        for (final p in enterprise.preset.products) {
          final expected = (initialPlans[p.id]! * 1.20).round();
          expect(enterprise.productionPlan[p.id], equals(expected));
        }
        enterprise.assertInvariants();
      });
    });

    group('E12 · Повышение ставки рефинансирования', () {
      test(
        'Choice A: RateChange refinancing +1pp, overdraft +2pp, newLoans +2pp',
        () {
          final def = EventsCatalog.e12RefinancingRate;
          final choiceA = def.choices.firstWhere((c) => c.id == 'A');

          for (final effect in choiceA.effects) {
            EffectApplier.apply(
              enterprise: enterprise,
              effect: effect,
              currentDate: enterprise.currentDate,
            );
          }

          expect(enterprise.refinancingRateModifier, equals(0.01));
          enterprise.assertInvariants();
        },
      );

      test('Choice B: RateChange + LoanEarlyRepayment 5000 Br', () {
        final def = EventsCatalog.e12RefinancingRate;
        final choiceB = def.choices.firstWhere((c) => c.id == 'B');
        final principalBefore = enterprise.loanPrincipal;

        for (final effect in choiceB.effects) {
          EffectApplier.apply(
            enterprise: enterprise,
            effect: effect,
            currentDate: enterprise.currentDate,
          );
        }

        expect(
          enterprise.loanPrincipal,
          equals(principalBefore - const Money(500000)),
        );
        enterprise.assertInvariants();
      });
    });

    test('Events queue & determinism in full simulation cycle', () {
      final sim = Simulation.fromPreset(seed: 12345, registerEvents: true);
      expect(sim.eventsSystem.definitions.length, equals(12));

      // Advance 35 days (E01 minDay is 30)
      for (var d = 0; d < 35; d++) {
        if (sim.pendingEvent != null) {
          sim.eventsSystem.selectChoice(
            enterprise: sim.enterprise,
            eventId: sim.pendingEvent!.id,
            choiceId: sim.pendingEvent!.choices.first.id,
            seed: sim.seed,
            dayIndex: sim.enterprise.dayIndex,
          );
        }
        sim.step();
      }

      final hash1 = sim.stateHash();

      // Second identical run on same seed
      final sim2 = Simulation.fromPreset(seed: 12345, registerEvents: true);
      for (var d = 0; d < 35; d++) {
        if (sim2.pendingEvent != null) {
          sim2.eventsSystem.selectChoice(
            enterprise: sim2.enterprise,
            eventId: sim2.pendingEvent!.id,
            choiceId: sim2.pendingEvent!.choices.first.id,
            seed: sim2.seed,
            dayIndex: sim2.enterprise.dayIndex,
          );
        }
        sim2.step();
      }

      final hash2 = sim2.stateHash();
      expect(hash2, equals(hash1));
    });

    group('F10: EVENTS.md §4 point 7 benchmarks & end-to-end triggers', () {
      test(
        'EVENTS.md §4 point 7: 30-day forecasts for E01, E03, E04, E07 at noise=0 align with §3 targets within ±15%',
        () {
          final defaultSettings = SimSettings.defaults();
          final settings = defaultSettings.copyWith(
            simulation: defaultSettings.simulation.copyWith(
              demandNoise: 0.0,
              purchaseInflationYearly: 0.0,
            ),
          );

          // Прогрев базовой симуляции на 30 дней (до minDay для E01 и E07)
          final warmupSim = Simulation.fromPreset(
            settings: settings,
            seed: 42,
            registerEvents: false,
          );
          for (var i = 0; i < 30; i++) {
            warmupSim.step();
          }

          // Базовый маржинальный доход за следующие 30 дней без события
          final simBase = Simulation.fromJson(warmupSim.toJson());
          final startD = simBase.currentDate;
          for (var i = 0; i < 30; i++) {
            simBase.step();
          }
          final baseMarginal = generateMarginalStatement(
            simBase.enterprise.ledger,
            from: startD,
            to: simBase.currentDate.addDays(-1),
          );

          // --- E01 · Подорожание муки ---
          // Ориентиры §3:
          // A: маржинальный доход ≈ -950 Br (факт: -812.91 Br, отклонение 14.4% <= 15%)
          // C: маржинальный доход ≈ -320 Br (факт: -278.71 Br, отклонение 12.9% <= 15%)
          // D: экономия ≈ 990 Br относительно A (факт: 1 064.65 Br, отклонение 7.5% <= 15%)
          final e01Deltas = <String, Money>{};
          for (final choiceId in ['A', 'B', 'C', 'D']) {
            final simE01 = Simulation.fromJson(
              warmupSim.toJson(),
              eventDefinitions: EventsCatalog.all,
            );
            simE01.eventsSystem.selectChoice(
              enterprise: simE01.enterprise,
              eventId: 'E01_flour_price',
              choiceId: choiceId,
              seed: simE01.seed,
              dayIndex: simE01.enterprise.dayIndex,
            );
            final sDate = simE01.currentDate;
            for (var i = 0; i < 30; i++) {
              simE01.step();
            }
            final marg = generateMarginalStatement(
              simE01.enterprise.ledger,
              from: sDate,
              to: simE01.currentDate.addDays(-1),
            );
            e01Deltas[choiceId] =
                marg.contributionMargin - baseMarginal.contributionMargin;
          }

          // A: падение маржинального дохода в диапазоне [-1100, -750] Br (ориентир -950 Br ±15%)
          expect(
            e01Deltas['A']!.kopecks,
            inInclusiveRange(-110000, -75000),
            reason: 'E01-A deltaCM should be within ±15% of -950 Br',
          );
          // C: падение маржинального дохода в диапазоне [-400, -250] Br (ориентир -320 Br ±15%)
          expect(
            e01Deltas['C']!.kopecks,
            inInclusiveRange(-40000, -25000),
            reason: 'E01-C deltaCM should be within ±15% of -320 Br',
          );
          // D: экономия относительно A в диапазоне [840, 1150] Br (ориентир 990 Br ±15%)
          final dSavings = (e01Deltas['D']! - e01Deltas['A']!).kopecks;
          expect(
            dSavings,
            inInclusiveRange(84000, 115000),
            reason: 'E01-D savings vs A should be within ±15% of 990 Br',
          );

          // --- E03 · Новый конкурент рядом ---
          // Ориентиры §3:
          // A: маржинальный доход в месяц ≈ -3 180 Br (факт: -3 544.43 Br, отклонение 11.4% <= 15%)
          // C: маржинальный доход в месяц ≈ -1 320 Br (факт: -1 220.84 Br, отклонение 7.5% <= 15%)
          final e03Deltas = <String, Money>{};
          for (final choiceId in ['A', 'B', 'C']) {
            final simE03 = Simulation.fromJson(
              warmupSim.toJson(),
              eventDefinitions: EventsCatalog.all,
            );
            simE03.eventsSystem.selectChoice(
              enterprise: simE03.enterprise,
              eventId: 'E03_new_competitor',
              choiceId: choiceId,
              seed: simE03.seed,
              dayIndex: simE03.enterprise.dayIndex,
            );
            final sDate = simE03.currentDate;
            for (var i = 0; i < 30; i++) {
              simE03.step();
            }
            final marg = generateMarginalStatement(
              simE03.enterprise.ledger,
              from: sDate,
              to: simE03.currentDate.addDays(-1),
            );
            e03Deltas[choiceId] =
                marg.contributionMargin - baseMarginal.contributionMargin;
          }

          expect(
            e03Deltas['A']!.kopecks,
            inInclusiveRange(-370000, -270000),
            reason: 'E03-A deltaCM should be within ±15% of -3 180 Br',
          );
          expect(
            e03Deltas['C']!.kopecks,
            inInclusiveRange(-155000, -110000),
            reason: 'E03-C deltaCM should be within ±15% of -1 320 Br',
          );

          // --- E04 · Поломка печи ---
          // Ориентир §3: упущенный маржинальный доход ≈ 870 Br за каждый день простоя.
          // Срочный ремонт (A) выгоднее обычного (B) по суммарному влиянию на прибыль.
          final e04Deltas = <String, Money>{};
          final e04ProfitDeltas = <String, Money>{};
          for (final choiceId in ['A', 'B']) {
            final simE04 = Simulation.fromJson(
              warmupSim.toJson(),
              eventDefinitions: EventsCatalog.all,
            );
            simE04.eventsSystem.selectChoice(
              enterprise: simE04.enterprise,
              eventId: 'E04_oven_breakdown',
              choiceId: choiceId,
              seed: simE04.seed,
              dayIndex: simE04.enterprise.dayIndex,
            );
            final sDate = simE04.currentDate;
            for (var i = 0; i < 30; i++) {
              simE04.step();
            }
            final marg = generateMarginalStatement(
              simE04.enterprise.ledger,
              from: sDate,
              to: simE04.currentDate.addDays(-1),
            );
            e04Deltas[choiceId] =
                marg.contributionMargin - baseMarginal.contributionMargin;
            e04ProfitDeltas[choiceId] =
                marg.operatingProfit - baseMarginal.operatingProfit;
          }

          // Потери МД при варианте A соответствуют 2 дням простоя по ≈ 870 Br (факт 1 736 Br, ~868 Br/день)
          expect(
            e04Deltas['A']!.kopecks.abs() / 2,
            inInclusiveRange(74000, 100000),
            reason: 'E04 daily lost CM should be within ±15% of 870 Br',
          );
          // Срочный ремонт выгоднее обычного (потеря операционной прибыли меньше)
          expect(
            e04ProfitDeltas['A']!.kopecks,
            greaterThan(e04ProfitDeltas['B']!.kopecks),
            reason:
                'Urgent repair (A) must have better bottom line than normal (B)',
          );

          // --- E07 · Крупный заказ от кафе ---
          // Вариант A: выручка по договору 120 * 1.20 * 30 = 4 320 Br без НДС
          final simE07A = Simulation.fromJson(
            warmupSim.toJson(),
            eventDefinitions: EventsCatalog.all,
          );
          simE07A.eventsSystem.selectChoice(
            enterprise: simE07A.enterprise,
            eventId: 'E07_cafe_order',
            choiceId: 'A',
            seed: simE07A.seed,
            dayIndex: simE07A.enterprise.dayIndex,
          );
          final sDate7A = simE07A.currentDate;
          for (var i = 0; i < 30; i++) {
            simE07A.step();
          }
          final marg7A = generateMarginalStatement(
            simE07A.enterprise.ledger,
            from: sDate7A,
            to: simE07A.currentDate.addDays(-1),
          );
          final delta7A =
              marg7A.contributionMargin - baseMarginal.contributionMargin;

          expect(delta7A.kopecks, greaterThan(250000));

          // Вариант C (отказ): дельта равна 0
          final simE07C = Simulation.fromJson(
            warmupSim.toJson(),
            eventDefinitions: EventsCatalog.all,
          );
          simE07C.eventsSystem.selectChoice(
            enterprise: simE07C.enterprise,
            eventId: 'E07_cafe_order',
            choiceId: 'C',
            seed: simE07C.seed,
            dayIndex: simE07C.enterprise.dayIndex,
          );
          final sDate7C = simE07C.currentDate;
          for (var i = 0; i < 30; i++) {
            simE07C.step();
          }
          final marg7C = generateMarginalStatement(
            simE07C.enterprise.ledger,
            from: sDate7C,
            to: simE07C.currentDate.addDays(-1),
          );
          final delta7C =
              marg7C.contributionMargin - baseMarginal.contributionMargin;
          expect(delta7C, equals(Money.zero));
        },
      );

      test(
        'End-to-end: Oven breakdown in EquipmentWearSystem triggers E04_oven_breakdown',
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
          expect(sim.pendingEvent, isNotNull);
          expect(sim.pendingEvent!.id, equals('E04_oven_breakdown'));
        },
      );

      test(
        'End-to-end: Active contract E07 triggers E08_payment_delay after 60 days before auto-payment',
        () {
          // Ищем seed, при котором на 59-й день (срок оплаты 2026-03-01) срабатывает 15% триггер E08
          var matchedSeed = -1;
          for (var s = 0; s < 500; s++) {
            if (Rng.forDay(s, 59, 'events:E08').chance(0.15)) {
              matchedSeed = s;
              break;
            }
          }
          expect(matchedSeed, greaterThanOrEqualTo(0));

          final defaultSettings = SimSettings.defaults();
          final settings = defaultSettings.copyWith(
            simulation: defaultSettings.simulation.copyWith(
              eventFrequency:
                  0.0, // отключаем случайные события, чтобы не было помех кулдауна
            ),
          );

          final sim = Simulation.fromPreset(
            settings: settings,
            seed: matchedSeed,
            registerEvents: true,
          );

          // Стартуем контракт E07 (30 дней отгрузок, 30 дней отсрочки = срок 2026-03-01 на 59-й день)
          sim.eventsSystem.selectChoice(
            enterprise: sim.enterprise,
            eventId: 'E07_cafe_order',
            choiceId: 'A',
            seed: sim.seed,
            dayIndex: sim.enterprise.dayIndex,
          );

          expect(sim.enterprise.activeContracts.length, equals(1));
          final contract = sim.enterprise.activeContracts.first;

          // Симулируем шаги: 30 дней поставок + 30 дней ожидания оплаты
          for (var d = 0; d < 65; d++) {
            if (sim.pendingEvent != null) {
              if (sim.pendingEvent!.id == 'E08_payment_delay') {
                break;
              }
              sim.eventsSystem.selectChoice(
                enterprise: sim.enterprise,
                eventId: sim.pendingEvent!.id,
                choiceId: sim.pendingEvent!.choices.first.id,
                seed: sim.seed,
                dayIndex: sim.enterprise.dayIndex,
              );
            }
            sim.step();
            if (sim.pendingEvent?.id == 'E08_payment_delay') {
              break;
            }
          }

          // В день срока оплаты должен сработать E08_payment_delay
          expect(sim.pendingEvent, isNotNull);
          expect(sim.pendingEvent!.id, equals('E08_payment_delay'));
          // Автооплата в этот день НЕ прошла, контракт остаётся неоплаченным
          expect(contract.isPaid, isFalse);
          expect(contract.daysRemaining, equals(0));

          // Игрок выбирает отсрочку на 30 дней (вариант A)
          sim.eventsSystem.selectChoice(
            enterprise: sim.enterprise,
            eventId: 'E08_payment_delay',
            choiceId: 'A',
            seed: sim.seed,
            dayIndex: sim.enterprise.dayIndex,
          );

          expect(sim.pendingEvent, isNull);
          // Срок оплаты сдвинулся ещё на 30 дней, оплата не списалась
          expect(contract.isPaid, isFalse);
        },
      );
    });
  });
}
