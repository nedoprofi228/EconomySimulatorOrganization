import 'package:flutter_test/flutter_test.dart';
import 'package:economic_lab/content/book/lessons/lessons_catalog.dart';
import 'package:economic_lab/engine/accounting/accounts.dart';
import 'package:economic_lab/engine/accounting/statements.dart';
import 'package:economic_lab/engine/calendar.dart';
import 'package:economic_lab/engine/decisions/decision.dart';
import 'package:economic_lab/engine/forecast.dart';
import 'package:economic_lab/engine/formulas/costs.dart';
import 'package:economic_lab/engine/formulas/pricing.dart';
import 'package:economic_lab/engine/money.dart';
import 'package:economic_lab/engine/presets/bakery_preset.dart';
import 'package:economic_lab/engine/reports/monthly_report.dart';
import 'package:economic_lab/engine/settings/sim_settings.dart';
import 'package:economic_lab/engine/simulation.dart';

void main() {
  group('T50: Демонстрационный сценарий E (ТЗ §15.E)', () {
    test(
      'Сценарий E: полный цикл учебной демонстрации на зачёте от начала до конца',
      () {
        // Инициализация симуляции пекарни
        final sim = Simulation.fromPreset(
          preset: BakeryPreset.defaultPreset(),
          settings: SimSettings.defaults(),
          seed: 42,
          registerEvents: true,
        );

        // ---------------------------------------------------------------------
        // 1. Показать эффект повышения цены и возможного снижения спроса
        // ---------------------------------------------------------------------
        final basePrice = sim.enterprise.retailPrices['baton'];
        expect(basePrice, const Money(210)); // базовая цена 2,10 Br

        // Принимаем решение: повысить цену на батон нарезной с 2,10 Br до 2,50 Br
        const newPrice = Money(250);
        final priceDecision = SetPrice(
          date: sim.currentDate,
          productId: 'baton',
          price: newPrice,
        );
        sim.submitDecision(priceDecision);

        // Шаг 1: день принятия решения
        sim.step();

        // Шаг 2: со следующего дня новая цена вступает в силу
        sim.step();
        expect(
          sim.enterprise.retailPrices['baton'],
          newPrice,
          reason: 'Новая отпускная цена должна вступить в силу',
        );

        // Проверяем формулу дуговой эластичности спроса по цене (F196):
        // При росте цены с 2,10 Br до 2,50 Br спрос снижается
        final elasticity = arcElasticity(
          q1: 280,
          q2: 240,
          p1: const Money(210),
          p2: const Money(250),
        );
        expect(elasticity.isDefined, isTrue);
        expect(
          elasticity.valueOrThrow,
          lessThan(0.0),
          reason: 'Коэффициент эластичности отрицательный',
        );

        // Решение зафиксировано в истории симуляции
        expect(sim.decisions, contains(priceDecision));

        // ---------------------------------------------------------------------
        // 2. Ускорить время до события (симуляция до события)
        // ---------------------------------------------------------------------
        // Моделируем ускорение симуляции до первого наступившего игрового события
        var daysToEvent = 0;
        while (sim.pendingEvent == null && daysToEvent < 15) {
          sim.step();
          daysToEvent++;
        }

        // Событие прервало ход симуляции (автопауза)
        expect(
          sim.pendingEvent,
          isNotNull,
          reason: 'Событие должно вызвать паузу',
        );
        final triggeredEvent = sim.pendingEvent!;
        final eventDef = sim.eventsSystem.getDefinition(triggeredEvent.id);
        expect(eventDef, isNotNull);

        // Выбор варианта действия студентом/пользователем
        final choiceId = eventDef!.choices.first.id;
        sim.eventsSystem.selectChoice(
          enterprise: sim.enterprise,
          eventId: triggeredEvent.id,
          choiceId: choiceId,
          seed: sim.seed,
          dayIndex: sim.dayIndex,
        );
        sim.pendingEvent = null;

        // Бухгалтерский баланс строго сходится после выбора
        expect(
          generateBalanceSheet(
            sim.enterprise.ledger,
            asOf: sim.currentDate,
          ).isBalanced,
          isTrue,
        );
        expect(() => sim.enterprise.assertInvariants(), returnsNormally);

        // ---------------------------------------------------------------------
        // 3. Объяснить расчёт себестоимости в книге (L01)
        // ---------------------------------------------------------------------
        final lesson = getLessonById('L01_cost_price');
        expect(lesson, isNotNull);
        expect(lesson!.title, 'Себестоимость продукции');

        // Проверяем формулу F148 (себестоимость единицы) на параметрах пекарни
        // Месячные постоянные расходы: ~6 200 Br, переменные на 1 батон: ~0,59 Br, плановый выпуск: 9 900 батонов
        final calculatedCost = unitCostSimplified(
          fixedProductionCosts: Money.fromByn(6200),
          unitVariableCost: Money.fromByn(0.59),
          quantityProduced: 9900,
        );
        expect(calculatedCost.isDefined, isTrue);
        // 0.59 + 6200 / 9900 = 0.59 + 0.626 = 1.22 Br
        expect(calculatedCost.valueOrThrow.kopecks, inInclusiveRange(120, 125));

        // ---------------------------------------------------------------------
        // 4. Сравнить два сценария («Что будет, если?»)
        // ---------------------------------------------------------------------
        final stateHashBeforeScenarios = sim.stateHash();

        final baseForecast = runForecast(
          simulation: sim,
          days: 30,
          modifiers: const ScenarioModifiers(),
        );

        final optimisticForecast = runForecast(
          simulation: sim,
          days: 30,
          modifiers: const ScenarioModifiers(
            demandChange: 0.15,
            retailPriceChange: 0.05,
          ),
        );

        final pessimisticForecast = runForecast(
          simulation: sim,
          days: 30,
          modifiers: const ScenarioModifiers(
            demandChange: -0.20,
            rawMaterialPriceChange: 0.10,
            fixedCostsChange: 0.05,
          ),
        );

        // Сравнение сценариев: оптимистичный дает больше выручки и прибыли, пессимистичный — меньше
        expect(
          optimisticForecast.totalRevenue.kopecks,
          greaterThan(baseForecast.totalRevenue.kopecks),
        );
        expect(
          pessimisticForecast.totalRevenue.kopecks,
          lessThan(baseForecast.totalRevenue.kopecks),
        );
        expect(
          optimisticForecast.totalNetProfit.kopecks,
          greaterThan(baseForecast.totalNetProfit.kopecks),
        );
        expect(
          pessimisticForecast.totalNetProfit.kopecks,
          lessThan(baseForecast.totalNetProfit.kopecks),
        );

        // Гарантия чистоты: прогноз не меняет основное состояние симуляции
        expect(sim.stateHash(), stateHashBeforeScenarios);

        // ---------------------------------------------------------------------
        // 5. Открыть финансовые отчёты и историю причин
        // ---------------------------------------------------------------------
        // Движемся до конца месяца, чтобы сформировать полный комплект отчётности
        while (sim.currentDate.day != 1 || sim.dayIndex < 28) {
          sim.step();
        }

        final report = MonthlyReport.generate(
          sim.enterprise,
          month: const SimDate(2026, 1, 1),
        );

        // 1) Бухгалтерский баланс (Активы = Пассивы)
        expect(report.balanceSheet.isBalanced, isTrue);
        expect(
          report.balanceSheet.totalAssets,
          equals(report.balanceSheet.totalLiabilitiesAndEquity),
        );

        // 2) Отчёт о прибылях и убытках (ОПиУ)
        expect(report.incomeStatement.revenueGross.kopecks, greaterThan(0));
        expect(report.incomeStatement.costOfGoodsSold.kopecks, greaterThan(0));

        // 3) Отчёт о движении денежных средств (ДДС)
        expect(
          report.cashFlowStatement.endingCash,
          equals(
            sim.enterprise.ledger.getBalance(Account.a50).debit +
                sim.enterprise.ledger.getBalance(Account.a51).debit,
          ),
        );

        // 4) Маржинальный отчёт (CVP)
        expect(
          report.marginalStatement.contributionMargin.kopecks,
          greaterThan(0),
        );
        expect(
          report.marginalStatement.contributionMarginRatio,
          greaterThan(0.0),
        );

        // 5) История причин (полный аудит в журнале проводок)
        expect(sim.enterprise.ledger.postings, isNotEmpty);
        expect(sim.decisions, isNotEmpty);
      },
    );

    test(
      'Плавность симуляции на скорости ×64 (производительность дневного шага)',
      () {
        final sim = Simulation.fromPreset(
          preset: BakeryPreset.defaultPreset(),
          settings: SimSettings.defaults(),
          seed: 12345,
          registerEvents: true,
        );

        // Прогоняем 100 виртуальных дней симуляции с замером времени шага
        const testDays = 100;
        final stopwatch = Stopwatch()..start();

        for (var day = 0; day < testDays; day++) {
          sim.step();
        }
        stopwatch.stop();

        final totalMs = stopwatch.elapsedMilliseconds;
        final avgMsPerStep = totalMs / testDays;

        // Каждый дневной шаг симуляции автоматически выполняет проверку инвариантов
        // sim.enterprise.assertInvariants() (включая равенство баланса).
        expect(
          generateBalanceSheet(
            sim.enterprise.ledger,
            asOf: sim.currentDate,
          ).isBalanced,
          isTrue,
        );

        // 1 виртуальный день на скорости ×64 в UI тикает каждые ~15-50 мс.
        // Шаг чистого движка должен выполняться быстрее 15 мс (бюджет 60 fps).
        expect(
          avgMsPerStep,
          lessThan(15.0),
          reason:
              'Среднее время шага $avgMsPerStep мс должно быть < 15 мс для плавной симуляции ×64',
        );
      },
    );
  });
}
