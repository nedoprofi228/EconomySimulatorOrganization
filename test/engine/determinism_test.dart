import 'package:economic_lab/engine/simulation.dart';
import 'package:test/test.dart';

void main() {
  group('Simulation Determinism & Architecture Framework (T20)', () {
    test(
      '400 days in single cycle == 400 days in chunks 1/7/31 == with save/load in between',
      () {
        const seed = 42;
        const totalDays = 400;

        // Run 1: 400 days in a single runDays(400) call
        final sim1 = Simulation.fromPreset(seed: seed);
        sim1.runDays(totalDays);
        final hash1 = sim1.stateHash();
        final date1 = sim1.currentDate;

        // Run 2: 400 days in chunks of [1, 7, 31, ...]
        final sim2 = Simulation.fromPreset(seed: seed);
        var daysRemaining = totalDays;
        final chunks = [1, 7, 31];
        var chunkIdx = 0;

        while (daysRemaining > 0) {
          final chunkSize = chunks[chunkIdx % chunks.length];
          final daysToRun = daysRemaining < chunkSize
              ? daysRemaining
              : chunkSize;
          if (daysToRun == 1) {
            sim2.step();
          } else {
            sim2.runDays(daysToRun);
          }
          daysRemaining -= daysToRun;
          chunkIdx++;
        }

        final hash2 = sim2.stateHash();
        final date2 = sim2.currentDate;

        expect(date2, date1);
        expect(
          hash2,
          hash1,
          reason:
              'Chunked simulation must have identical stateHash to single-run',
        );

        // Run 3: 400 days with save to JSON at day 150 and load from JSON
        final sim3 = Simulation.fromPreset(seed: seed);
        sim3.runDays(150);

        // Save state
        final savedJson = sim3.toJson();

        // Restore state
        final simRestored = Simulation.fromJson(savedJson);

        // Continue remaining 250 days
        simRestored.runDays(totalDays - 150);

        final hash3 = simRestored.stateHash();
        final date3 = simRestored.currentDate;

        expect(date3, date1);
        expect(
          hash3,
          hash1,
          reason: 'Simulation restored from save must have identical stateHash',
        );
      },
    );

    test('stateHash changes when simulation advances', () {
      final sim = Simulation.fromPreset(seed: 42);
      final hash0 = sim.stateHash();

      sim.step();
      final hash1 = sim.stateHash();

      expect(hash1, isNot(equals(hash0)));
    });

    test(
      'different seeds produce different simulation initial states or progression',
      () {
        final simA = Simulation.fromPreset(seed: 42);
        final simB = Simulation.fromPreset(seed: 99);

        expect(simA.seed, 42);
        expect(simB.seed, 99);
        expect(simA.stateHash(), isNot(equals(simB.stateHash())));
      },
    );
  });
}
