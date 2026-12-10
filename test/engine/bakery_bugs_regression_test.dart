import 'package:economic_lab/engine/cases/cases_catalog.dart';
import 'package:economic_lab/engine/money.dart';
import 'package:economic_lab/engine/reports/cash_reserve.dart';
import 'package:economic_lab/engine/settings/sim_settings.dart';
import 'package:economic_lab/engine/simulation.dart';
import 'package:economic_lab/engine/systems/obligations_calendar.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Regression: early false loss & phantom Day-1 cash gap', () {
    test(
      'computeEstimatedFullMonthProfit is zero at month start and positive mid-month for profitable bakery',
      () {
        final sim = Simulation.fromPreset(
          settings: SimSettings.defaults(),
          seed: 42,
          registerEvents: false,
        );

        // День 0 (1 января до первого шага): 0 отработанных дней -> 0 Br, без ложного минуса
        expect(computeEstimatedFullMonthProfit(sim.enterprise), Money.zero);

        // После 1-го, 10-го, 15-го и 20-го дня (даже после разовой аренды 5-го числа)
        // прибыльная пекарня прогнозирует плюс за месяц
        for (final targetDay in [1, 10, 15, 20]) {
          while (sim.dayIndex < targetDay) {
            sim.step();
          }
          final est = computeEstimatedFullMonthProfit(sim.enterprise);
          expect(
            est > Money.zero,
            isTrue,
            reason:
                'На день $targetDay ожидаемая прибыль прибыльной пекарни должна быть > 0, получили $est',
          );
        }

        // После закрытия января (1 февраля, 0 отработанных дней февраля) -> снова 0 Br
        while (sim.dayIndex < 31) {
          sim.step();
        }
        expect(sim.currentDate.month, 2);
        expect(sim.currentDate.day, 1);
        expect(computeEstimatedFullMonthProfit(sim.enterprise), Money.zero);
      },
    );

    test(
      'ObligationsCalendar.computeForecast does not include phantom Dec payroll on Jan 5 and avoids Day-1 E10 in Realistic & Case 2',
      () {
        final realisticSim = Simulation.fromPreset(
          settings: SimSettings.realistic(),
          seed: 42,
          registerEvents: true,
        );
        realisticSim.step();
        final forecast = ObligationsCalendar.computeForecast(
          realisticSim.enterprise,
          horizonDays: 7,
          forCashForecast: true,
        );
        expect(forecast.hasShortfall, isFalse);
        expect(realisticSim.pendingEvent?.id, isNot('E10_cash_gap'));

        final case2Sim = createSimulationForCase(
          CasesCatalog.case02Shock,
          seed: 42,
        );
        case2Sim.step();
        expect(case2Sim.pendingEvent?.id, isNot('E10_cash_gap'));

        // Но в Кейсе 4 (кризисный старт: 2 800 Br и просрочка 3 400 Br) дефицит реальный
        final case4Sim = createSimulationForCase(
          CasesCatalog.case04Crisis,
          seed: 42,
        );
        case4Sim.step();
        expect(
          ObligationsCalendar.computeForecast(
            case4Sim.enterprise,
            horizonDays: 7,
          ).hasShortfall,
          isTrue,
        );
      },
    );
  });
}
