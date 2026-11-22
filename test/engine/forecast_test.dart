import 'package:economic_lab/engine/accounting/statements.dart';
import 'package:economic_lab/engine/calendar.dart';
import 'package:economic_lab/engine/decisions/decision.dart';
import 'package:economic_lab/engine/forecast.dart';
import 'package:economic_lab/engine/money.dart';
import 'package:economic_lab/engine/simulation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Forecast Engine Tests (T34, ARCHITECTURE §5)', () {
    test(
      'runForecast computes 30-day projection and DOES NOT modify original simulation (stateHash unchanged)',
      () {
        final sim = Simulation.fromPreset(seed: 42);

        // Снимаем хэш до запуска прогноза
        final hashBefore = sim.stateHash();
        final dateBefore = sim.currentDate;
        final cashBefore = sim.enterprise.totalCash;
        final dayIndexBefore = sim.dayIndex;

        // Запуск 30-дневного прогноза с предложенным решением
        final report = runForecast(
          simulation: sim,
          days: 30,
          proposedDecisions: [
            const SetPrice(
              date: SimDate(2026, 1, 1),
              productId: 'baton',
              price: Money(290),
            ),
            const SetProductionPlan(
              date: SimDate(2026, 1, 1),
              productId: 'baton',
              dailyQuantity: 250,
            ),
          ],
        );

        // Проверяем, что исходная симуляция осталась нетронутой:
        expect(sim.stateHash(), equals(hashBefore));
        expect(sim.currentDate, equals(dateBefore));
        expect(sim.enterprise.totalCash, equals(cashBefore));
        expect(sim.dayIndex, equals(dayIndexBefore));
        expect(sim.decisions, isEmpty);
        expect(sim.pendingDecisions, isEmpty);

        // Проверяем характеристики сформированного отчёта прогноза:
        expect(report.forecastDays, equals(30));
        expect(report.startDate, equals(const SimDate(2026, 1, 1)));
        expect(report.endDate, equals(const SimDate(2026, 1, 31)));
        expect(report.dailyTrajectory.length, equals(30));
        expect(report.startCash, equals(cashBefore));
        expect(report.endCash, isNotNull);
        expect(report.totalRevenue > Money.zero, isTrue);
        expect(report.bankruptcyOccurred, isFalse);

        // Проверяем структуру точек траектории
        final day1 = report.dailyTrajectory.first;
        expect(day1.date, equals(const SimDate(2026, 1, 2)));
        expect(day1.dayIndex, equals(1));
        expect(day1.cash, isNotNull);
        expect(day1.revenue, isNotNull);
        expect(day1.netProfit, isNotNull);
      },
    );

    test(
      'compareForecast compares baseline vs proposed decisions without mutating stateHash',
      () {
        final sim = Simulation.fromPreset(seed: 123);
        final hashBefore = sim.stateHash();

        // Сравниваем базовый сценарий с повышением цены на батон с 2.10 Br до 3.00 Br
        final comparison = compareForecast(
          simulation: sim,
          days: 30,
          proposedDecisions: [
            const SetPrice(
              date: SimDate(2026, 1, 1),
              productId: 'baton',
              price: Money(300),
            ),
          ],
        );

        // Исходное состояние симуляции не изменилось
        expect(sim.stateHash(), equals(hashBefore));

        // Проверяем вычисление дельт
        expect(
          comparison.deltaCash,
          equals(
            comparison.withDecisions.endCash - comparison.baseline.endCash,
          ),
        );
        expect(
          comparison.deltaRevenue,
          equals(
            comparison.withDecisions.totalRevenue -
                comparison.baseline.totalRevenue,
          ),
        );
        expect(
          comparison.deltaNetProfit,
          equals(
            comparison.withDecisions.totalNetProfit -
                comparison.baseline.totalNetProfit,
          ),
        );

        // Дельта выручки не нулевая, так как цена изменилась
        expect(comparison.deltaRevenue, isNot(equals(Money.zero)));
      },
    );

    test(
      'runForecast is deterministic: same inputs produce identical forecast reports',
      () {
        final sim = Simulation.fromPreset(seed: 777);

        final report1 = runForecast(
          simulation: sim,
          days: 30,
          proposedDecisions: [
            const SetPrice(
              date: SimDate(2026, 1, 1),
              productId: 'baton',
              price: Money(250),
            ),
          ],
        );

        final report2 = runForecast(
          simulation: sim,
          days: 30,
          proposedDecisions: [
            const SetPrice(
              date: SimDate(2026, 1, 1),
              productId: 'baton',
              price: Money(250),
            ),
          ],
        );

        expect(report1.endCash, equals(report2.endCash));
        expect(report1.totalRevenue, equals(report2.totalRevenue));
        expect(report1.totalNetProfit, equals(report2.totalNetProfit));
        expect(
          report1.dailyTrajectory.length,
          equals(report2.dailyTrajectory.length),
        );

        for (var i = 0; i < report1.dailyTrajectory.length; i++) {
          expect(
            report1.dailyTrajectory[i].cash,
            equals(report2.dailyTrajectory[i].cash),
          );
          expect(
            report1.dailyTrajectory[i].revenue,
            equals(report2.dailyTrajectory[i].revenue),
          );
        }
      },
    );

    test('ForecastReport serializes and deserializes to JSON cleanly', () {
      final sim = Simulation.fromPreset();
      final report = runForecast(simulation: sim, days: 7);

      final json = report.toJson();
      expect(json['forecastDays'], equals(7));
      expect(json['startDate'], isNotNull);
      expect(json['endDate'], isNotNull);
      expect(json['dailyTrajectory'], isA<List<dynamic>>());
      expect((json['dailyTrajectory'] as List<dynamic>).length, equals(7));
      expect(json['startCash'], equals(report.startCash.kopecks));
      expect(json['endCash'], equals(report.endCash.kopecks));
      expect(json['totalRevenue'], equals(report.totalRevenue.kopecks));
      expect(json['totalNetProfit'], equals(report.totalNetProfit.kopecks));
    });

    test(
      'ScenarioModifiers alter forecast metrics deterministically and compute minCash & returnOnSales',
      () {
        final sim = Simulation.fromPreset(seed: 123);
        final baseline = runForecast(simulation: sim, days: 30);

        final pessimistic = runForecast(
          simulation: sim,
          days: 30,
          modifiers: const ScenarioModifiers(
            demandChange: -0.15,
            rawMaterialPriceChange: 0.10,
          ),
        );

        final optimistic = runForecast(
          simulation: sim,
          days: 30,
          modifiers: const ScenarioModifiers(
            demandChange: 0.15,
            rawMaterialPriceChange: -0.05,
          ),
        );

        // В пессимистичном выручка и прибыль ниже базового:
        expect(pessimistic.totalRevenue < baseline.totalRevenue, isTrue);
        expect(pessimistic.totalNetProfit < baseline.totalNetProfit, isTrue);

        // В оптимистичном выручка и прибыль выше базового:
        expect(optimistic.totalRevenue > baseline.totalRevenue, isTrue);
        expect(optimistic.totalNetProfit > baseline.totalNetProfit, isTrue);

        // Проверяем новые геттеры
        expect(baseline.minCash, isA<Money>());
        expect(baseline.returnOnSales, isA<double>());
        expect(baseline.totalRevenueNet, isA<Money>());
        expect(baseline.totalRevenueNet <= baseline.totalRevenue, isTrue);
      },
    );

    test(
      'runForecast for 45 days crossing month boundary (Jan 15 -> Mar 1): totalNetProfit strictly matches generateIncomeStatement without duplication on 31.01',
      () {
        final sim = Simulation.fromPreset(seed: 42);
        // Запускаем симуляцию до 15 января (14 дней: 1..14 янв)
        sim.runDays(14);
        expect(sim.currentDate, equals(const SimDate(2026, 1, 15)));

        // 45 дней прогноза: с 15 января по 1 марта 2026
        final report = runForecast(simulation: sim, days: 45);

        expect(report.forecastDays, equals(45));
        expect(report.startDate, equals(const SimDate(2026, 1, 15)));
        expect(report.endDate, equals(const SimDate(2026, 3, 1)));
        expect(report.dailyTrajectory.length, equals(45));

        // Выполняем точный параллельный прогон копии симуляции на 45 дней
        final simCopy = Simulation.fromJson(sim.toJson());
        simCopy.runDays(45);
        final directPnl = generateIncomeStatement(
          simCopy.enterprise.ledger,
          from: const SimDate(2026, 1, 15),
          to: const SimDate(2026, 2, 28),
        );

        // Итоговая прибыль совпадает до единой копейки
        expect(report.totalNetProfit, equals(directPnl.netProfit));

        // Проверяем непрерывность на переходе через 31 января
        // Индекс 16: день 31 января (step 17, date advances to 2026-02-01)
        // Индекс 17: день 1 февраля (step 18, date advances to 2026-02-02)
        final ptJan31 = report.dailyTrajectory[16];
        final ptFeb01 = report.dailyTrajectory[17];
        expect(ptJan31.date, equals(const SimDate(2026, 2, 1)));
        expect(ptFeb01.date, equals(const SimDate(2026, 2, 2)));

        // Накопленная прибыль не должна удваиваться на 31.01 -> 01.02
        // Разница между днями должна быть порядка суточного результата (десятки/сотни Br), а не удвоением всей месячной прибыли
        final diff = ptFeb01.netProfit - ptJan31.netProfit;
        expect(
          diff.toByn().abs(),
          lessThan(1000.0),
          reason: 'Нет искусственного скачка/удвоения на границе месяца',
        );
      },
    );
  });
}
