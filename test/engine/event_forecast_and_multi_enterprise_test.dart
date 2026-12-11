import 'package:economic_lab/engine/calendar.dart';
import 'package:economic_lab/engine/forecast.dart';
import 'package:economic_lab/engine/money.dart';
import 'package:economic_lab/engine/presets/furniture_preset.dart';
import 'package:economic_lab/engine/presets/textile_preset.dart';
import 'package:economic_lab/engine/settings/realism_settings.dart';
import 'package:economic_lab/engine/settings/sim_settings.dart';
import 'package:economic_lab/engine/settings/tax_settings.dart';
import 'package:economic_lab/engine/simulation.dart';
import 'package:economic_lab/features/events/models/event_forecast.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Calendar-month forecast alignment & period tax normalization', () {
    test(
      'calendarMonthForecastDays includes every monthly accrual date exactly once for all days of 2026 and leap year 2028',
      () {
        for (final year in [2026, 2028]) {
          final daysInYear = SimDate.isLeapYear(year) ? 366 : 365;
          var date = SimDate(year, 1, 1);
          for (var i = 0; i < daysInYear; i++) {
            final len = calendarMonthForecastDays(date);
            expect(len, inInclusiveRange(28, 31));

            var count5 = 0;
            var count10 = 0;
            var count15 = 0;
            var count20 = 0;
            var count22 = 0;
            var countMonthEnd = 0;

            for (var offset = 0; offset < len; offset++) {
              final d = date.addDays(offset);
              if (d.day == 5) count5++;
              if (d.day == 10) count10++;
              if (d.day == 15) count15++;
              if (d.day == 20) count20++;
              if (d.day == 22) count22++;
              if (d.isLastDayOfMonth) countMonthEnd++;
            }

            expect(count5, equals(1), reason: 'day 5 count for $date');
            expect(count10, equals(1), reason: 'day 10 count for $date');
            expect(count15, equals(1), reason: 'day 15 count for $date');
            expect(count20, equals(1), reason: 'day 20 count for $date');
            expect(count22, equals(1), reason: 'day 22 count for $date');
            expect(
              countMonthEnd,
              equals(1),
              reason: 'isLastDayOfMonth count for $date',
            );

            date = date.addDays(1);
          }
        }
      },
    );

    test(
      'EventForecastHelper avoids Jan 1 zero-payroll, Jan 31 double-payroll, May 6 zero-rent, and Jun 30 / Dec 31 quarterly-tax distortions',
      () {
        final sim = Simulation.fromPreset(seed: 42, registerEvents: false);
        final checkDates = <SimDate>{
          const SimDate(2026, 1, 1),
          const SimDate(2026, 1, 31),
          const SimDate(2026, 5, 6),
          const SimDate(2026, 6, 30),
          const SimDate(2026, 7, 1),
          const SimDate(2026, 12, 31),
        };

        for (var day = 0; day < 366; day++) {
          if (checkDates.contains(sim.currentDate)) {
            final ef = EventForecastHelper.forecastBeforeEvent(simulation: sim);

            // Полные месячные постоянные расходы пекарни ~22 000–23 500 Br
            // (никогда не 6 400 Br без ФОТ и никогда не 39 300 Br с двойным ФОТ).
            expect(
              ef.otherExpenses >= const Money(2150000) &&
                  ef.otherExpenses <= const Money(2400000),
              isTrue,
              reason:
                  'Некорректные прочие расходы на ${sim.currentDate}: ${ef.otherExpenses}',
            );

            // Тождество ОПиУ до копейки
            expect(
              ef.revenueNet -
                  ef.rawMaterialsCost -
                  ef.otherExpenses +
                  ef.otherIncome -
                  ef.incomeTax,
              equals(ef.netProfit),
              reason: 'Нарушено тождество ОПиУ на ${sim.currentDate}',
            );

            // Налог за 1 месяц равен ровно 20% от прибыли до налогообложения этого периода
            // (а не 3-месячному квартальному налогу 1 571–2 093 Br на 30 июня / 31 декабря)
            final pbt =
                ef.revenueNet -
                ef.rawMaterialsCost -
                ef.otherExpenses +
                ef.otherIncome;
            final expectedTax = pbt > Money.zero
                ? pbt.percentBp(2000)
                : Money.zero;
            expect(
              ef.incomeTax,
              equals(expectedTax),
              reason:
                  'Налог должен соответствовать 20% прибыли периода на ${sim.currentDate}: ${ef.incomeTax}',
            );
            expect(
              ef.incomeTax <= const Money(80000),
              isTrue,
              reason:
                  'Завышен налог за 1 месяц на ${sim.currentDate}: ${ef.incomeTax}',
            );

            // Прибыль базовой пекарни на 30 июня и 31 декабря остаётся положительной
            if (sim.currentDate == const SimDate(2026, 6, 30) ||
                sim.currentDate == const SimDate(2026, 12, 31)) {
              expect(
                ef.netProfit > Money.zero,
                isTrue,
                reason:
                    'Ложный убыток на конец квартала ${sim.currentDate}: ${ef.netProfit}',
              );
            }
          }
          sim.step(allowRandomBreakdowns: false);
        }
      },
    );

    test('EventForecastHelper computes 6% USN revenue tax in USN mode', () {
      final usnSettings = SimSettings.defaults().copyWith(
        tax: const TaxSettings(taxSystem: 'usn'),
      );
      final sim = Simulation.fromPreset(
        settings: usnSettings,
        seed: 42,
        registerEvents: false,
      );
      final ef = EventForecastHelper.forecastBeforeEvent(simulation: sim);
      expect(ef.incomeTax, equals(ef.revenueNet.percentBp(600)));
      expect(
        ef.revenueNet -
            ef.rawMaterialsCost -
            ef.otherExpenses +
            ef.otherIncome -
            ef.incomeTax,
        equals(ef.netProfit),
      );
    });
  });

  group('Multi-enterprise forecasts & industry/realistic event catalogs', () {
    test(
      'EventForecastHelper resolves Furniture (F01), Textile (T01), and Realistic (E13) event choices',
      () {
        final furnSim = Simulation.fromPreset(
          preset: FurniturePreset.create(),
          seed: 42,
          registerEvents: true,
        );
        furnSim.runDays(10);
        final f01A = EventForecastHelper.forecastChoice(
          simulation: furnSim,
          eventId: 'F01_ldsp_price_surge',
          choiceId: 'A',
          previewMode: true,
        );
        final f01B = EventForecastHelper.forecastChoice(
          simulation: furnSim,
          eventId: 'F01_ldsp_price_surge',
          choiceId: 'B',
          previewMode: true,
        );
        expect(
          f01A.revenueNet != f01B.revenueNet ||
              f01A.netProfit != f01B.netProfit,
          isTrue,
          reason: 'F01 варианты A и B должны давать разные прогнозы',
        );

        final textSim = Simulation.fromPreset(
          preset: TextilePreset.create(),
          seed: 42,
          registerEvents: true,
        );
        textSim.runDays(10);
        final t01A = EventForecastHelper.forecastChoice(
          simulation: textSim,
          eventId: 'T01_fabric_price_rise',
          choiceId: 'A',
          previewMode: true,
        );
        final t01B = EventForecastHelper.forecastChoice(
          simulation: textSim,
          eventId: 'T01_fabric_price_rise',
          choiceId: 'B',
          previewMode: true,
        );
        expect(
          t01A.revenueNet != t01B.revenueNet ||
              t01A.netProfit != t01B.netProfit,
          isTrue,
          reason: 'T01 варианты A и B должны давать разные прогнозы',
        );

        final realSim = Simulation.fromPreset(
          settings: SimSettings.defaults().copyWith(
            realism: const RealismSettings.realistic(),
          ),
          seed: 42,
          registerEvents: true,
        );
        realSim.runDays(10);
        final e13A = EventForecastHelper.forecastChoice(
          simulation: realSim,
          eventId: 'E13_sanitary_inspection',
          choiceId: 'A',
          previewMode: true,
        );
        final e13B = EventForecastHelper.forecastChoice(
          simulation: realSim,
          eventId: 'E13_sanitary_inspection',
          choiceId: 'B',
          previewMode: true,
        );
        expect(
          e13A.netProfit != e13B.netProfit || e13A.endCash != e13B.endCash,
          isTrue,
          reason: 'E13 варианты A и B должны давать разные прогнозы',
        );
      },
    );

    test(
      'runForecast uses preset effective VAT rate (20% Furniture/Textile, 0% USN)',
      () {
        for (final preset in [
          FurniturePreset.create(),
          TextilePreset.create(),
        ]) {
          final sim = Simulation.fromPreset(preset: preset, seed: 42);
          sim.runDays(5);
          final rf = runForecast(
            simulation: sim,
            days: 15,
            allowRandomBreakdowns: false,
          );
          final expectedNet =
              rf.totalRevenue - rf.totalRevenue.vatFromGross(2000);
          expect(
            (rf.totalRevenueNet - expectedNet).kopecks.abs(),
            lessThanOrEqualTo(500),
            reason:
                '${preset.enterpriseName}: НДС 20% должен применяться вместо 10%',
          );
        }

        final usnSim = Simulation.fromPreset(
          settings: SimSettings.defaults().copyWith(
            tax: const TaxSettings(taxSystem: 'usn'),
          ),
          seed: 42,
        );
        final usnRf = runForecast(
          simulation: usnSim,
          days: 15,
          allowRandomBreakdowns: false,
        );
        expect(usnRf.totalRevenueNet, equals(usnRf.totalRevenue));
      },
    );

    test(
      'Furniture CNC saw and Textile cutting table defer automatic repair when breakdown event will trigger',
      () {
        for (final entry in {
          'cnc_saw': FurniturePreset.create(),
          'cutting_table': TextilePreset.create(),
        }.entries) {
          final sim = Simulation.fromPreset(
            preset: entry.value,
            seed: 42,
            registerEvents: true,
          );
          sim.enterprise.equipmentCondition[entry.key] = 0.0;
          final repairPostingsBefore = sim.enterprise.ledger.postings
              .where((p) => p.tags.contains('repair'))
              .length;

          // Запускаем шаги пока не сломается ключевой станок
          var triggered = false;
          for (var i = 0; i < 60; i++) {
            sim.step();
            if (sim.pendingEvent?.id == 'F02_cnc_breakdown' ||
                sim.pendingEvent?.id == 'T02_cutting_breakdown') {
              triggered = true;
              break;
            }
            if (sim.pendingEvent != null) {
              sim.eventsSystem.selectChoice(
                enterprise: sim.enterprise,
                eventId: sim.pendingEvent!.id,
                choiceId: sim.pendingEvent!.defaultChoiceId ?? 'A',
                seed: sim.seed,
                dayIndex: sim.dayIndex,
              );
            }
          }

          expect(triggered, isTrue, reason: 'Breakdown event for ${entry.key}');
          final primaryRepairPostingsAfter = sim.enterprise.ledger.postings
              .where(
                (p) => p.tags.contains('repair') && p.tags.contains(entry.key),
              )
              .length;
          expect(
            primaryRepairPostingsAfter,
            equals(repairPostingsBefore),
            reason:
                'Авто-ремонт ${entry.key} не должен списываться до выбора игрока в событии поломки',
          );
        }
      },
    );
  });
}
