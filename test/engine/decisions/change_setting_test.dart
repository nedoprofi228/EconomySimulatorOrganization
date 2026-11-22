import 'package:economic_lab/engine/calendar.dart';
import 'package:economic_lab/engine/decisions/decision.dart';
import 'package:economic_lab/engine/decisions/decision_applier.dart';
import 'package:economic_lab/engine/settings/sim_settings.dart';
import 'package:economic_lab/engine/simulation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ChangeSetting & Decision Tests (T33)', () {
    test('Decision & ChangeSetting serialization round-trip', () {
      const decision = ChangeSetting(
        date: SimDate(2026, 4, 15),
        path: 'tax.vatPaymentDay',
        value: 20,
      );

      final json = decision.toJson();
      expect(json['type'], 'ChangeSetting');
      expect(json['path'], 'tax.vatPaymentDay');
      expect(json['value'], 20);

      final restored = Decision.fromJson(json);
      expect(restored, isA<ChangeSetting>());
      final change = restored as ChangeSetting;
      expect(change.date, const SimDate(2026, 4, 15));
      expect(change.path, 'tax.vatPaymentDay');
      expect(change.value, 20);
      expect(change, equals(decision));
    });

    test(
      'DecisionApplier correctly modifies settings across all categories',
      () {
        const applier = DecisionApplier();
        var settings = SimSettings.defaults();

        // Time
        settings = applier.applySettingChange(
          settings,
          const ChangeSetting(
            date: SimDate(2026, 1, 1),
            path: 'time.dayDurationSeconds',
            value: 12,
          ),
        );
        expect(settings.time.dayDurationSeconds, 12);

        // Tax
        settings = applier.applySettingChange(
          settings,
          const ChangeSetting(
            date: SimDate(2026, 1, 1),
            path: 'tax.isVatEnabled',
            value: false,
          ),
        );
        expect(settings.tax.isVatEnabled, isFalse);

        settings = applier.applySettingChange(
          settings,
          const ChangeSetting(
            date: SimDate(2026, 1, 1),
            path: 'tax.incomeTaxRateBp',
            value: 2500,
          ),
        );
        expect(settings.tax.incomeTaxRateBp, 2500);

        // Currency
        settings = applier.applySettingChange(
          settings,
          const ChangeSetting(
            date: SimDate(2026, 1, 1),
            path: 'currency.symbol',
            value: 'BYN',
          ),
        );
        expect(settings.currency.symbol, 'BYN');

        // Finance
        settings = applier.applySettingChange(
          settings,
          const ChangeSetting(
            date: SimDate(2026, 1, 1),
            path: 'finance.refinancingRate',
            value: 0.10,
          ),
        );
        expect(settings.finance.refinancingRate, 0.10);

        // Crisis
        settings = applier.applySettingChange(
          settings,
          const ChangeSetting(
            date: SimDate(2026, 1, 1),
            path: 'crisis.daysOverdueBeforeCrash',
            value: 60,
          ),
        );
        expect(settings.crisis.daysOverdueBeforeCrash, 60);
      },
    );

    test(
      'ChangeSetting submitted on Day 0 takes effect on Day 1 in Simulation',
      () {
        final sim = Simulation.fromPreset();
        expect(sim.currentDate, const SimDate(2026, 1, 1));
        expect(sim.enterprise.settings.time.dayDurationSeconds, 8);

        // Принимаем решение 1 января изменить длительность дня на 15 секунд
        sim.submitDecision(
          const ChangeSetting(
            date: SimDate(2026, 1, 1),
            path: 'time.dayDurationSeconds',
            value: 15,
          ),
        );

        expect(sim.decisions.length, 1);
        expect(sim.pendingDecisions.length, 1);
        // На 1 января настройка ещё не применилась
        expect(sim.enterprise.settings.time.dayDurationSeconds, 8);

        // Выполняем шаг дня 1 января
        sim.step();

        // Теперь 2 января
        expect(sim.currentDate, const SimDate(2026, 1, 2));
        // Выполняем шаг 2 января: при старте дня pendingDecisions с датой < 2 января вступают в силу!
        sim.step();

        expect(sim.enterprise.settings.time.dayDurationSeconds, 15);
        expect(sim.pendingDecisions, isEmpty);
        expect(sim.decisions.length, 1);
      },
    );

    test(
      'Simulation stateHash determinism with decision history and round-trip',
      () {
        final sim1 = Simulation.fromPreset(seed: 123);
        final sim2 = Simulation.fromPreset(seed: 123);

        sim1.submitDecision(
          const ChangeSetting(
            date: SimDate(2026, 1, 1),
            path: 'tax.vatPaymentDay',
            value: 25,
          ),
        );
        sim2.submitDecision(
          const ChangeSetting(
            date: SimDate(2026, 1, 1),
            path: 'tax.vatPaymentDay',
            value: 25,
          ),
        );

        sim1.runDays(5);
        sim2.runDays(5);

        expect(sim1.stateHash(), equals(sim2.stateHash()));

        // Serialization round-trip
        final json = sim1.toJson();
        final restored = Simulation.fromJson(json);
        expect(restored.stateHash(), equals(sim1.stateHash()));
        expect(restored.enterprise.settings.tax.vatPaymentDay, 25);
        expect(restored.decisions.length, 1);
      },
    );
  });
}
