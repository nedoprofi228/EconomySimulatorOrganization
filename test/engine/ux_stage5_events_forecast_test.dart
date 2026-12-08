import 'package:economic_lab/engine/calendar.dart';
import 'package:economic_lab/engine/events/catalog/events_catalog.dart';
import 'package:economic_lab/engine/events/effect.dart';
import 'package:economic_lab/engine/events/effect_applier.dart';
import 'package:economic_lab/engine/model/material_order.dart';
import 'package:economic_lab/engine/money.dart';
import 'package:economic_lab/engine/simulation.dart';
import 'package:economic_lab/features/events/models/event_forecast.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Fix5: Clean Forecasts & All 12 Events (E01–E12) Polish', () {
    test(
      'E11 on Jan 4 (default seed 42): forecast disables random breakdowns so profit is positive (not -506 Br)',
      () {
        final sim = Simulation.fromPreset(seed: 42, registerEvents: true);
        // Прогоняем до срабатывания E11 на 3 января (пауза на 4 января)
        for (var i = 0; i < 5; i++) {
          if (sim.pendingEvent?.id == 'E11_holiday_demand') break;
          sim.step();
        }
        expect(sim.pendingEvent?.id, equals('E11_holiday_demand'));
        expect(sim.currentDate, equals(const SimDate(2026, 1, 4)));

        // Проверяем новую ключевую цифру даты кануна праздника
        expect(
          sim.pendingEvent!.keyFigures?['Канун праздника'],
          equals('6 января (Вт)'),
        );

        final fA = EventForecastHelper.forecastChoice(
          simulation: sim,
          eventId: 'E11_holiday_demand',
          choiceId: 'A',
          previewMode: true,
        );
        final fB = EventForecastHelper.forecastChoice(
          simulation: sim,
          eventId: 'E11_holiday_demand',
          choiceId: 'B',
          previewMode: true,
        );

        expect(
          fB.netProfit > Money.zero,
          isTrue,
          reason:
              'Без случайной поломки в прогнозе базовая январская прибыль должна быть положительной (факт: ${fB.netProfit})',
        );
        expect(
          fA.netProfit > Money.zero,
          isTrue,
          reason:
              'Прибыль варианта A в январе также должна быть положительной (факт: ${fA.netProfit})',
        );
      },
    );

    test(
      'E01 Choice C (agro_kombinat) sets exact 7-day deferral instead of double-subtracting to 0',
      () {
        final sim = Simulation.fromPreset(seed: 42, registerEvents: true);
        sim.eventsSystem.selectChoice(
          enterprise: sim.enterprise,
          eventId: 'E01_flour_price',
          choiceId: 'C',
          seed: sim.seed,
          dayIndex: sim.enterprise.dayIndex,
        );

        final order = sim.enterprise.orderMaterial(
          materialId: 'flour',
          quantity: 500,
        );
        // Срок поставки agro_kombinat = 3 дня, отсрочка = 7 дней (итого оплата через 10 дней от заказа)
        expect(order.deliveryDate, equals(sim.currentDate.addDays(3)));
        expect(order.paymentDueDate, equals(sim.currentDate.addDays(10)));
      },
    );

    test(
      'E02 DeliveryDelay targets butter when only butter order is in transit',
      () {
        final sim = Simulation.fromPreset(seed: 42, registerEvents: true);
        final butterOrder = MaterialOrder(
          id: 501,
          materialId: 'butter',
          quantity: 40,
          orderDate: sim.currentDate,
          deliveryDate: sim.currentDate.addDays(2),
          paymentDueDate: sim.currentDate.addDays(9),
          totalCostNet: const Money(60000),
          vatAmount: const Money(6000),
          totalCostGross: const Money(66000),
          isPrepayment: false,
        );
        sim.enterprise.orders.add(butterOrder);

        final desc = EventsCatalog.e02DeliveryDelay.buildDescription(
          sim.enterprise,
        );
        expect(desc, contains('сливочного масла'));

        sim.eventsSystem.selectChoice(
          enterprise: sim.enterprise,
          eventId: 'E02_delivery_delay',
          choiceId: 'A',
          seed: sim.seed,
          dayIndex: sim.enterprise.dayIndex,
        );

        expect(butterOrder.deliveryDate, equals(sim.currentDate.addDays(5)));
        expect(butterOrder.paymentDueDate, equals(sim.currentDate.addDays(12)));
      },
    );

    test(
      'E07 Choice B previewMode shows optimistic success branch with successProbability=0.40 without spoiling RNG',
      () {
        final sim = Simulation.fromPreset(seed: 42, registerEvents: true);
        final previewB = EventForecastHelper.forecastChoice(
          simulation: sim,
          eventId: 'E07_cafe_order',
          choiceId: 'B',
          previewMode: true,
        );
        final previewC = EventForecastHelper.forecastChoice(
          simulation: sim,
          eventId: 'E07_cafe_order',
          choiceId: 'C',
          previewMode: true,
        );

        expect(previewB.successProbability, equals(0.40));
        expect(previewB.probabilisticSuccess, isNull);
        // При успехе договор на 120 булочек/день увеличивает выручку по сравнению с отказом (C)
        expect(previewB.revenueNet > previewC.revenueNet, isTrue);
      },
    );

    test(
      'E09 Choice B oven_upgrade has proper Russian name and never suffers mechanical breakdown',
      () {
        final sim = Simulation.fromPreset(seed: 42, registerEvents: false);
        EffectApplier.apply(
          enterprise: sim.enterprise,
          effect: const EquipmentPurchase(
            spec: 'oven_upgrade',
            price: Money(600000),
            vatRateBp: 2000,
            prepay: true,
          ),
          currentDate: sim.currentDate,
        );

        final upgrade = sim.enterprise.equipment.firstWhere(
          (e) => e.id == 'oven_upgrade',
        );
        expect(upgrade.name, equals('Модернизация печи (теплоизоляция)'));

        sim.enterprise.equipmentCondition['oven_upgrade'] = 0.0;
        for (var s = 0; s < 200; s++) {
          sim.equipmentWearSystem.step(sim.enterprise, 0, s);
          expect(
            sim.enterprise.brokenEquipment.contains('oven_upgrade'),
            isFalse,
          );
        }
      },
    );

    test(
      'E12 Choice B LoanEarlyRepayment recalculates monthlyAnnuity downward',
      () {
        final sim = Simulation.fromPreset(seed: 42, registerEvents: false);
        final annuityBefore = sim.enterprise.loans.first.monthlyAnnuity;

        EffectApplier.apply(
          enterprise: sim.enterprise,
          effect: const LoanEarlyRepayment(amount: Money(500000)),
          currentDate: sim.currentDate,
        );

        expect(
          sim.enterprise.loans.first.monthlyAnnuity < annuityBefore,
          isTrue,
        );
        sim.enterprise.assertInvariants();
      },
    );
  });
}
