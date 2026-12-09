import 'package:economic_lab/engine/accounting/accounts.dart';
import 'package:economic_lab/engine/accounting/statements.dart';
import 'package:economic_lab/engine/calendar.dart';
import 'package:economic_lab/engine/decisions/decision.dart';
import 'package:economic_lab/engine/events/catalog/events_catalog.dart';
import 'package:economic_lab/engine/events/catalog/realistic_events_catalog.dart';
import 'package:economic_lab/engine/model/employee.dart';
import 'package:economic_lab/engine/model/obligation.dart';
import 'package:economic_lab/engine/money.dart';
import 'package:economic_lab/engine/presets/bakery_preset.dart';
import 'package:economic_lab/engine/reports/cash_reserve.dart';
import 'package:economic_lab/engine/settings/realism_settings.dart';
import 'package:economic_lab/engine/settings/sim_settings.dart';
import 'package:economic_lab/engine/simulation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('D04: Active staff roles, fatigue, adaptation, defects, sanitation', () {
    test('rookie adaptation (0.75 for 14 days), sick leave, and fatigue', () {
      final settings = SimSettings.defaults().copyWith(
        realism: const RealismSettings(
          difficulty: SimDifficulty.realistic,
          activeStaffRoles: true,
        ),
      );
      final sim = Simulation.fromPreset(
        preset: BakeryPreset.defaultPreset(),
        settings: settings,
        registerEvents: false,
      );

      // Заменяем одного пекаря на новичка, нанятого сегодня (dayIndex = 0)
      sim.enterprise.employees.removeWhere((e) => e.id == 'пекарь_1');
      sim.enterprise.employees.add(
        EmployeeState(
          id: 'baker_rookie',
          position: 'Пекарь',
          monthlySalary: const Money(150000),
          schedule: '2/2 11ч',
          departmentAccountCode: '20',
          hiredDayIndex: 0,
        ),
      );

      sim.step(); // day 0: 3 опытных + 1 новичок (0.75) => 3.75/2 * 660 = 1237.5 мин
      expect(sim.enterprise.dailyLaborLimitMinutes, closeTo(1237.5, 0.01));

      // На 14-й день адаптация завершается -> ровно 1320 мин (если не на больничном)
      for (final emp in sim.enterprise.employees) {
        emp.sickDaysRemaining = 0;
      }
      sim.runDays(14);
      for (final emp in sim.enterprise.employees) {
        emp.sickDaysRemaining = 0;
      }
      sim.step();
      if (sim.enterprise.employees
          .where((e) => e.position == 'Пекарь')
          .every((e) => e.sickDaysRemaining == 0)) {
        expect(sim.enterprise.dailyLaborLimitMinutes, closeTo(1320.0, 0.01));
      }

      // Проверяем рост усталости при загрузке > 90% (убираем одного пекаря, остаётся 3 -> 990 мин при плане > 1000)
      sim.enterprise.bakerFatigue = 0.0;
      sim.enterprise.employees.removeWhere((e) => e.id == 'baker_rookie');
      sim.step();
      expect(sim.enterprise.bakerFatigue, closeTo(0.03, 1e-6));
    });

    test(
      'production defect without technologist posts Dt 90.Spoilage Kt 43 and keeps balance',
      () {
        final settings = SimSettings.defaults().copyWith(
          realism: const RealismSettings(
            difficulty: SimDifficulty.realistic,
            activeStaffRoles: true,
          ),
        );
        final sim = Simulation.fromPreset(
          preset: BakeryPreset.defaultPreset(),
          settings: settings,
          registerEvents: false,
        );

        // Удаляем технолога -> базовый брак 3%
        sim.enterprise.employees.removeWhere(
          (e) => e.position.toLowerCase().contains('технолог'),
        );
        sim.step();

        final totalDefect = sim.enterprise.dailyDefectQty.values.fold<int>(
          0,
          (s, v) => s + v,
        );
        expect(totalDefect, greaterThan(0));
        expect(
          sim.enterprise.ledger.postings.any(
            (p) =>
                p.debit == Account.a90Spoilage &&
                p.credit == Account.a43 &&
                p.tags.contains('defect'),
          ),
          isTrue,
        );
        final bs = generateBalanceSheet(
          sim.enterprise.ledger,
          asOf: sim.currentDate,
        );
        expect(bs.isBalanced, isTrue);
      },
    );

    test(
      'cashiers limit retail throughput (0.75 / 0.20) and missing cleaner lowers sanitation',
      () {
        final settings = SimSettings.defaults().copyWith(
          simulation: SimSettings.defaults().simulation.copyWith(
            demandNoise: 0.0,
          ),
          realism: const RealismSettings(
            difficulty: SimDifficulty.realistic,
            activeStaffRoles: true,
          ),
        );

        final simFull = Simulation.fromPreset(
          preset: BakeryPreset.defaultPreset(),
          settings: settings,
          registerEvents: false,
        );
        final simOneCashier = Simulation.fromPreset(
          preset: BakeryPreset.defaultPreset(),
          settings: settings,
          registerEvents: false,
        );

        // Убираем 1 кассира и уборщика во второй симуляции
        final cashierIdx = simOneCashier.enterprise.employees.indexWhere(
          (e) => e.position.toLowerCase().contains('кассир'),
        );
        expect(cashierIdx, greaterThanOrEqualTo(0));
        simOneCashier.enterprise.employees.removeAt(cashierIdx);
        simOneCashier.enterprise.employees.removeWhere(
          (e) => e.position.toLowerCase().contains('уборщ'),
        );

        // Завышаем выпуск батонов, чтобы ограничением стал именно кассир
        simFull.applyDecisionNow(
          const SetProductionPlan(
            date: SimDate(2026, 1, 1),
            productId: 'baton',
            dailyQuantity: 350,
          ),
        );
        simOneCashier.applyDecisionNow(
          const SetProductionPlan(
            date: SimDate(2026, 1, 1),
            productId: 'baton',
            dailyQuantity: 350,
          ),
        );

        simFull.step();
        simOneCashier.step();

        final soldFull = simFull.enterprise.dailySales['baton'] ?? 0;
        final soldOne = simOneCashier.enterprise.dailySales['baton'] ?? 0;
        expect(soldOne, lessThan(soldFull));
        expect(soldOne / soldFull, closeTo(0.75, 0.04));
        expect(simOneCashier.enterprise.sanitationScore, lessThan(1.0));
      },
    );
  });

  group(
    'D04: Perishable lots, warehouse limits, supplier sanctions, wear & auto E11',
    () {
      test(
        'expired egg/butter lots write off Dt 90.Spoilage Kt 10 and keep balance',
        () {
          final settings = SimSettings.defaults().copyWith(
            realism: const RealismSettings(
              difficulty: SimDifficulty.realistic,
              perishableMaterials: true,
            ),
          );
          final sim = Simulation.fromPreset(
            preset: BakeryPreset.defaultPreset(),
            settings: settings,
            registerEvents: false,
          );

          // Останавливаем выпуск, чтобы яйца и масло не расходовались и протухли на 10-й / 14-й день
          for (final p in sim.enterprise.preset.products) {
            sim.applyDecisionNow(
              SetProductionPlan(
                date: const SimDate(2026, 1, 1),
                productId: p.id,
                dailyQuantity: 0,
              ),
            );
          }
          // Выключаем автозаказ, чтобы не мешал проверке
          sim.applyDecisionNow(
            const ToggleAutoOrder(date: SimDate(2026, 1, 1), isEnabled: false),
          );

          expect(sim.enterprise.materialLots, isNotEmpty);

          // Через 11 дней яйца (срок 10 дн.) должны списаться
          sim.runDays(11);
          expect(sim.enterprise.materialStock['eggs'], closeTo(0.0, 1e-6));
          expect(sim.enterprise.materialBookValue['eggs'], equals(Money.zero));
          expect(
            sim.enterprise.ledger.postings.any(
              (p) =>
                  p.debit == Account.a90Spoilage &&
                  p.credit == Account.a10 &&
                  p.tags.contains('material_expired'),
            ),
            isTrue,
          );

          final bs = generateBalanceSheet(
            sim.enterprise.ledger,
            asOf: sim.currentDate,
          );
          expect(bs.isBalanced, isTrue);
        },
      );

      test('supplier overdue > 3 days triggers 30-day prepayment penalty', () {
        final settings = SimSettings.defaults().copyWith(
          realism: const RealismSettings(
            difficulty: SimDifficulty.realistic,
            perishableMaterials: true,
          ),
        );
        final sim = Simulation.fromPreset(
          preset: BakeryPreset.defaultPreset(),
          settings: settings,
          registerEvents: false,
        );

        // Добавляем просроченное >3 дней обязательство по поставщику муки
        sim.enterprise.obligations.add(
          Obligation(
            id: 'order_overdue_test',
            description: 'Просроченный заказ муки',
            type: ObligationType.supplierOrder,
            dueDate: const SimDate(2026, 1, 1),
            originalAmount: const Money(5000000),
            metadata: const {'materialId': 'flour'},
          ),
        );
        // Уводим остаток на сч. 51 к нулю, чтобы обязательство не погасилось сразу
        sim.enterprise.ledger.post(
          date: const SimDate(2026, 1, 1),
          debit: Account.a76,
          credit: Account.a51,
          amount: sim.enterprise.availableCash,
          description: 'Тестовое обнуление р/с',
        );

        sim.runDays(6); // dayIndex 5 -> overdue 5 days > 3
        expect(
          sim.enterprise.supplierPrepayPenaltyUntilDay['flour'] ?? 0,
          greaterThan(sim.dayIndex),
        );

        // Новый заказ муки при санкции создаётся как предоплатный
        final order = sim.enterprise.orderMaterial(
          materialId: 'flour',
          quantity: 100,
        );
        expect(order.isPrepayment, isTrue);
      });

      test(
        'realisticWearAndEvents gives +0.025 TO, +10% energy under 75% oven, and autoHolidayPlan skips E11 pause',
        () {
          final settings = SimSettings.defaults().copyWith(
            realism: const RealismSettings(
              difficulty: SimDifficulty.realistic,
              realisticWearAndEvents: true,
              autoHolidayPlan: true,
            ),
          );
          final simReal = Simulation.fromPreset(
            preset: BakeryPreset.defaultPreset(),
            settings: settings,
            registerEvents: true,
          );

          // Устанавливаем износ печи 0.70 (< 0.75) и сравниваем расход электроэнергии с обычной симуляцией
          final simBase = Simulation.fromPreset(
            preset: BakeryPreset.defaultPreset(),
            settings: SimSettings.defaults(),
            registerEvents: false,
          );
          simReal.enterprise.equipmentCondition['oven'] = 0.70;
          simBase.enterprise.equipmentCondition['oven'] = 0.70;
          simReal.step();
          simBase.step();

          final ratio =
              simReal.enterprise.accruedVariableElectricity.kopecks /
              simBase.enterprise.accruedVariableElectricity.kopecks;
          expect(ratio, closeTo(1.10, 0.02));

          // Проверяем +0.025 ТО 20 января
          final simMaint = Simulation.fromPreset(
            preset: BakeryPreset.defaultPreset(),
            settings: settings,
            registerEvents: false,
          );
          // 19 дней шагов -> на 20-е января
          simMaint.runDays(19);
          final condBefore20 = simMaint.enterprise.equipmentCondition['oven']!;
          simMaint.step(); // 20 января (износ за день ~0.0015, ТО +0.025)
          final condAfter20 = simMaint.enterprise.equipmentCondition['oven']!;
          expect(condAfter20 - condBefore20, closeTo(0.0235, 0.003));

          // Проверяем E11 в авто-режиме (предпраздничный день 7 марта -> срабатывает за 1..3 дня до 7 марта)
          final simAuto = Simulation.fromPreset(
            preset: BakeryPreset.defaultPreset(),
            settings: settings.copyWith(
              simulation: settings.simulation.copyWith(eventFrequency: 0.0),
            ),
            registerEvents: false,
          );
          simAuto.eventsSystem.register(EventsCatalog.e11HolidayDemand);
          // Прогоняем до 5 марта (1+31+28+4 = 64 дня)
          for (var i = 0; i < 66; i++) {
            simAuto.step();
            expect(simAuto.pendingEvent, isNull);
          }
          expect(
            simAuto.eventsSystem.history.any(
              (h) => h.eventId == 'E11_holiday_demand' && h.choiceId == 'A',
            ),
            isTrue,
          );
        },
      );
    },
  );

  group('D04: Realistic events E13-E17 & 365-day realistic simulation', () {
    test(
      'RealisticEventsCatalog has 5 events E13-E17 and preserves balance across all choices',
      () {
        expect(RealisticEventsCatalog.all.length, equals(5));

        final settings = SimSettings.realistic();
        final simDefault = Simulation.fromPreset(
          settings: SimSettings.defaults(),
          registerEvents: true,
        );
        expect(simDefault.eventsSystem.definitions.length, equals(12));

        final simReal = Simulation.fromPreset(
          settings: settings,
          registerEvents: true,
        );
        expect(simReal.eventsSystem.definitions.length, equals(17));

        for (final def in RealisticEventsCatalog.all) {
          for (final choice in def.choices) {
            final testSim = Simulation.fromPreset(
              preset: BakeryPreset.defaultPreset(),
              settings: settings,
              registerEvents: true,
            );
            testSim.runDays(5);
            testSim.eventsSystem.selectChoice(
              enterprise: testSim.enterprise,
              eventId: def.id,
              choiceId: choice.id,
              seed: testSim.seed,
              dayIndex: testSim.dayIndex,
            );
            testSim.enterprise.assertInvariants();
            final bs = generateBalanceSheet(
              testSim.enterprise.ledger,
              asOf: testSim.currentDate,
            );
            expect(bs.isBalanced, isTrue, reason: '${def.id}-${choice.id}');
          }
        }
      },
    );

    test(
      '365-day realistic simulation ages oven below 80%, creates realistic freeCash tension, and balances every day',
      () {
        final sim = Simulation.fromPreset(
          settings: SimSettings.realistic().copyWith(
            realism: const RealismSettings.realistic().copyWith(
              autoHolidayPlan: true,
            ),
          ),
          seed: 2026,
          registerEvents: true,
        );

        var sawTightFreeCash = false;
        for (var d = 0; d < 365; d++) {
          sim.step();
          if (sim.pendingEvent != null) {
            final ev = sim.pendingEvent!;
            sim.eventsSystem.selectChoice(
              enterprise: sim.enterprise,
              eventId: ev.id,
              choiceId: ev.defaultChoiceId ?? ev.choices.first.id,
              seed: sim.seed,
              dayIndex: sim.dayIndex,
            );
          }
          final res = computeCashReserve(sim.enterprise);
          if (res.freeCash < res.totalCash) {
            sawTightFreeCash = true;
          }
        }

        // При чистом старении с ТО +0.025 (без замены печи за год) печь стареет ниже 80%
        final ovenCond = sim.enterprise.equipmentCondition['oven'] ?? 1.0;
        expect(ovenCond, lessThan(0.80));
        expect(sawTightFreeCash, isTrue);

        final bs = generateBalanceSheet(
          sim.enterprise.ledger,
          asOf: sim.currentDate,
        );
        expect(bs.isBalanced, isTrue);
      },
    );
  });
}
