import 'package:flutter_test/flutter_test.dart';
import 'package:economic_lab/engine/accounting/statements.dart';
import 'package:economic_lab/engine/calendar.dart';
import 'package:economic_lab/engine/decisions/decision.dart';
import 'package:economic_lab/engine/decisions/decision_applier.dart';
import 'package:economic_lab/engine/model/enterprise.dart';
import 'package:economic_lab/engine/model/supply_rule.dart';
import 'package:economic_lab/engine/presets/bakery_preset.dart';
import 'package:economic_lab/engine/reports/supply_forecast.dart';
import 'package:economic_lab/engine/simulation.dart';

void main() {
  group('U01: SupplyRule & 14-day Supply Forecast Engine Tests', () {
    late BakeryPreset preset;

    setUp(() {
      preset = BakeryPreset.defaultPreset();
    });

    test(
      '1) Default mode: isAutoOrderEnabled == true with empty supplyRules produces standard behavior',
      () {
        final sim = Simulation.fromPreset(seed: 42);
        expect(sim.enterprise.isAutoOrderEnabled, isTrue);
        expect(sim.enterprise.supplyRules, isEmpty);

        // Проверяем effectiveSupplyRule для муки и упаковки
        final flourRule = sim.enterprise.effectiveSupplyRule('flour');
        expect(flourRule.mode, SupplyMode.autoRop);
        expect(flourRule.safetyDays, 2);
        expect(flourRule.targetDays, 7);

        // Запускаем 30 дней и проверяем, что заказы размещаются штатно и баланс сходится
        sim.runDays(30);
        expect(sim.enterprise.orders, isNotEmpty);
        final balance = generateBalanceSheet(
          sim.enterprise.ledger,
          asOf: sim.currentDate,
        );
        expect(balance.isBalanced, isTrue);
      },
    );

    test(
      '2) Packaging stockout forecast without auto-order on 01.01.2026 and resolution with manual order',
      () {
        final sim = Simulation.fromPreset(seed: 42);
        // Выключаем глобальный автозаказ
        sim.applyDecisionNow(
          ToggleAutoOrder(date: sim.currentDate, isEnabled: false),
        );
        expect(sim.enterprise.isAutoOrderEnabled, isFalse);

        final forecast = buildSupplyForecast(
          enterprise: sim.enterprise,
          horizonDays: 14,
        );
        final packForecast = forecast.firstWhere(
          (f) => f.materialId == 'packaging',
        );

        expect(packForecast.currentStock, 2000.0);
        expect(packForecast.dailyConsumption, 650.0);
        expect(packForecast.effectiveRule.mode, SupplyMode.manual);

        // Без заказов: запас 2000 шт при расходе 650 шт/день:
        // Конец дня 0 (01.01): 1350
        // Конец дня 1 (02.01): 700
        // Конец дня 2 (03.01): 50 (belowRop)
        // Конец дня 3 (04.01): 0 (stockout!) — обнуление на 4-й день (dayOffset 3)
        expect(packForecast.hasStockoutRisk, isTrue);
        expect(packForecast.daysUntilStockout, 3);
        expect(packForecast.stockoutDate, const SimDate(2026, 1, 4));
        expect(packForecast.days[2].health, SupplyDayHealth.belowRop);
        expect(packForecast.days[3].health, SupplyDayHealth.stockout);

        // Теперь оформляем ручной заказ на 2000 шт (срок доставки упаковки — 3 дня, приедет 04.01)
        sim.enterprise.orderMaterial(materialId: 'packaging', quantity: 2000.0);
        final updatedForecast = buildSupplyForecast(
          enterprise: sim.enterprise,
          horizonDays: 14,
        );
        final updatedPack = updatedForecast.firstWhere(
          (f) => f.materialId == 'packaging',
        );

        expect(updatedPack.onOrderQty, 2000.0);
        expect(updatedPack.nearestDeliveryDate, const SimDate(2026, 1, 4));
        // На 4-й день (offset 3) запас пополняется на 2000 шт: 50 + 2000 - 650 = 1400 шт > 0
        expect(updatedPack.days[3].incomingQty, 2000.0);
        expect(updatedPack.days[3].health, SupplyDayHealth.belowRop);
        expect(updatedPack.days[3].projectedStockEnd, 1400.0);
        // В 4-й день просадки нет!
        expect(updatedPack.days[3].health, isNot(SupplyDayHealth.stockout));
      },
    );

    test(
      '3) SupplyMode.scheduled: orders placed strictly every intervalDays',
      () {
        final sim = Simulation.fromPreset(seed: 42);
        // Назначаем сахару периодический заказ каждые 4 дня по 100 кг
        const sugarRule = SupplyRule(
          materialId: 'sugar',
          mode: SupplyMode.scheduled,
          intervalDays: 4,
          orderQuantity: 100.0,
        );

        sim.applyDecisionNow(
          SetSupplyRule(date: sim.currentDate, rule: sugarRule),
        );
        expect(sim.enterprise.supplyRules['sugar'], equals(sugarRule));

        // На шаге 1 (день 0) должен быть оформлен первый заказ на 100 кг
        sim.step();
        final sugarOrders = sim.enterprise.orders
            .where((o) => o.materialId == 'sugar')
            .toList();
        expect(sugarOrders.length, 1);
        expect(sugarOrders.first.quantity, 100.0);

        // В дни 1, 2, 3 заказ не размещается
        sim.step(); // день 1
        sim.step(); // день 2
        sim.step(); // день 3
        expect(
          sim.enterprise.orders.where((o) => o.materialId == 'sugar').length,
          1,
        );

        // В день 4 (интервал 4 дня) размещается второй заказ
        sim.step(); // день 4
        expect(
          sim.enterprise.orders.where((o) => o.materialId == 'sugar').length,
          2,
        );
      },
    );

    test('4) SupplyMode.autoRop with custom safetyDays and orderQuantity', () {
      final sim = Simulation.fromPreset(seed: 42);
      // Кастомное правило для муки: страховой запас 4 дня, фиксированная партия 600 кг
      const customFlourRule = SupplyRule(
        materialId: 'flour',
        mode: SupplyMode.autoRop,
        safetyDays: 4,
        orderQuantity: 600.0,
      );

      sim.applyDecisionNow(
        SetSupplyRule(date: sim.currentDate, rule: customFlourRule),
      );
      final effective = sim.enterprise.effectiveSupplyRule('flour');
      expect(effective.safetyDays, 4);
      expect(effective.orderQuantity, 600.0);

      // Делаем шаг: для муки ROP = (2 + 4) * ~95.38 = ~572.3 кг
      // Стартовый запас 400 кг <= ROP -> срабатывает заказ партии 600 кг
      sim.step();
      final flourOrders = sim.enterprise.orders
          .where((o) => o.materialId == 'flour')
          .toList();
      expect(flourOrders, isNotEmpty);
      expect(flourOrders.first.quantity, 600.0);
    });

    test(
      '5) JSON round-trip Enterprise.toJson() / fromJson() and backward compatibility',
      () {
        final sim = Simulation.fromPreset(seed: 42);
        sim.enterprise.supplyRules['flour'] = const SupplyRule(
          materialId: 'flour',
          mode: SupplyMode.scheduled,
          intervalDays: 7,
          orderQuantity: 800.0,
        );

        final json = sim.enterprise.toJson();
        expect(json.containsKey('supplyRules'), isTrue);

        final restored = Enterprise.fromJson(json, preset: preset);
        expect(restored.supplyRules.containsKey('flour'), isTrue);
        final restoredRule = restored.supplyRules['flour']!;
        expect(restoredRule.mode, SupplyMode.scheduled);
        expect(restoredRule.intervalDays, 7);
        expect(restoredRule.orderQuantity, 800.0);

        // Обратная совместимость: если ключ supplyRules отсутствует в json старого сохранения
        final legacyJson = Map<String, dynamic>.from(json)
          ..remove('supplyRules');
        final legacyEnterprise = Enterprise.fromJson(
          legacyJson,
          preset: preset,
        );
        expect(legacyEnterprise.supplyRules, isEmpty);
        expect(
          legacyEnterprise.effectiveSupplyRule('flour').mode,
          SupplyMode.autoRop,
        );
      },
    );

    test('6) SetSupplyRule decision and ToggleAutoOrder interaction', () {
      final sim = Simulation.fromPreset(seed: 42);
      const applier = DecisionApplier();

      // Устанавливаем точечное ручное правило для масла
      const manualButter = SupplyRule(
        materialId: 'butter',
        mode: SupplyMode.manual,
      );
      applier.apply(
        sim.enterprise,
        SetSupplyRule(date: sim.currentDate, rule: manualButter),
      );
      expect(sim.enterprise.supplyRules['butter']?.mode, SupplyMode.manual);

      // Устанавливаем scheduled для муки
      const scheduledFlour = SupplyRule(
        materialId: 'flour',
        mode: SupplyMode.scheduled,
        intervalDays: 3,
      );
      applier.apply(
        sim.enterprise,
        SetSupplyRule(date: sim.currentDate, rule: scheduledFlour),
      );

      // Выключение автозаказа: сбрасывает все не-manual правила
      applier.apply(
        sim.enterprise,
        ToggleAutoOrder(date: sim.currentDate, isEnabled: false),
      );
      expect(sim.enterprise.isAutoOrderEnabled, isFalse);
      expect(sim.enterprise.supplyRules['butter']?.mode, SupplyMode.manual);
      expect(sim.enterprise.supplyRules.containsKey('flour'), isFalse);

      // Включение автозаказа: сбрасывает manual правила
      applier.apply(
        sim.enterprise,
        ToggleAutoOrder(date: sim.currentDate, isEnabled: true),
      );
      expect(sim.enterprise.isAutoOrderEnabled, isTrue);
      expect(sim.enterprise.supplyRules.containsKey('butter'), isFalse);
    });

    test(
      '7) autoRop с orderQuantity == null (или 0) использует targetDays, а нулевой план не даёт ложный stockout',
      () {
        final sim = Simulation.fromPreset(seed: 42);
        sim.enterprise.supplyRules['flour'] = const SupplyRule(
          materialId: 'flour',
          mode: SupplyMode.autoRop,
          safetyDays: 4,
          targetDays: 12,
          orderQuantity: null,
        );

        sim.step();

        final flourOrder = sim.enterprise.orders.firstWhere(
          (o) => o.materialId == 'flour',
        );
        // Потребление муки ~95.375 кг/день, target 12 дн. = ~1144.5 кг, остаток 400 -> заказ ~744.5 кг (> minBatch 500)
        expect(flourOrder.quantity, greaterThan(650.0));

        // Нулевой план производства + 0 остаток не должен давать ложный stockout
        final simZero = Simulation.fromPreset(seed: 42);
        simZero.enterprise.materialStock['flour'] = 0.0;
        final forecastsZero = buildSupplyForecast(
          enterprise: simZero.enterprise,
          overridePlans: const {'baton': 0, 'bun': 0, 'croissant': 0},
          overrideAutoOrder: false,
        );
        final flourZero = forecastsZero.firstWhere(
          (f) => f.materialId == 'flour',
        );
        expect(flourZero.hasStockoutRisk, isFalse);
        expect(
          flourZero.days.every((d) => d.health == SupplyDayHealth.ok),
          isTrue,
        );
      },
    );
  });
}
