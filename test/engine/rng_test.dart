import 'package:flutter_test/flutter_test.dart';
import 'package:economic_lab/engine/rng.dart';

void main() {
  group('Rng - Determinism and Streams', () {
    test('same inputs produce identical sequence', () {
      final rng1 = Rng.forDay(42, 10, 'demand');
      final rng2 = Rng.forDay(42, 10, 'demand');

      final seq1 = List.generate(50, (_) => rng1.nextDouble());
      final seq2 = List.generate(50, (_) => rng2.nextDouble());

      expect(seq1, equals(seq2));
    });

    test('different streams on same day produce different sequences', () {
      final rngDemand = Rng.forDay(42, 10, 'demand');
      final rngEvents = Rng.forDay(42, 10, 'events');
      final rngStaff = Rng.forDay(42, 10, 'staff');

      final seqDemand = List.generate(20, (_) => rngDemand.nextDouble());
      final seqEvents = List.generate(20, (_) => rngEvents.nextDouble());
      final seqStaff = List.generate(20, (_) => rngStaff.nextDouble());

      expect(seqDemand, isNot(equals(seqEvents)));
      expect(seqDemand, isNot(equals(seqStaff)));
      expect(seqEvents, isNot(equals(seqStaff)));
    });

    test('different days produce different sequences', () {
      final rngDay1 = Rng.forDay(42, 1, 'demand');
      final rngDay2 = Rng.forDay(42, 2, 'demand');

      final seq1 = List.generate(20, (_) => rngDay1.nextDouble());
      final seq2 = List.generate(20, (_) => rngDay2.nextDouble());

      expect(seq1, isNot(equals(seq2)));
    });

    test('different seeds produce different sequences', () {
      final rngSeed1 = Rng.forDay(100, 1, 'demand');
      final rngSeed2 = Rng.forDay(200, 1, 'demand');

      final seq1 = List.generate(20, (_) => rngSeed1.nextDouble());
      final seq2 = List.generate(20, (_) => rngSeed2.nextDouble());

      expect(seq1, isNot(equals(seq2)));
    });
  });

  group('Rng - Statistical Uniformity', () {
    test('average of 100,000 nextDouble is within [0.49, 0.51]', () {
      final rng = Rng.forDay(12345, 1, 'benchmark');
      var sum = 0.0;
      const count = 100000;

      for (var i = 0; i < count; i++) {
        final val = rng.nextDouble();
        expect(val, greaterThanOrEqualTo(0.0));
        expect(val, lessThan(1.0));
        sum += val;
      }

      final mean = sum / count;
      expect(mean, greaterThanOrEqualTo(0.49));
      expect(mean, lessThanOrEqualTo(0.51));
    });

    test('uniform(a, b) generates values within [a, b)', () {
      final rng = Rng.forDay(777, 5, 'uniform');
      for (var i = 0; i < 1000; i++) {
        final val = rng.uniform(-10.0, 25.0);
        expect(val, greaterThanOrEqualTo(-10.0));
        expect(val, lessThan(25.0));
      }
    });

    test('nextInt(max) generates integers within [0, max)', () {
      final rng = Rng.forDay(999, 3, 'nextInt');
      const max = 7;
      final counts = List.filled(max, 0);

      for (var i = 0; i < 70000; i++) {
        final val = rng.nextInt(max);
        expect(val, greaterThanOrEqualTo(0));
        expect(val, lessThan(max));
        counts[val]++;
      }

      // Check roughly uniform distribution across all 7 bins (~10,000 each)
      for (var i = 0; i < max; i++) {
        expect(counts[i], greaterThan(8500));
        expect(counts[i], lessThan(11500));
      }

      expect(() => rng.nextInt(0), throwsArgumentError);
      expect(() => rng.nextInt(-5), throwsArgumentError);
    });

    test('chance(p) respects boundary and probability values', () {
      final rng = Rng.forDay(888, 7, 'chance');
      expect(rng.chance(0.0), isFalse);
      expect(rng.chance(-0.5), isFalse);
      expect(rng.chance(1.0), isTrue);
      expect(rng.chance(1.5), isTrue);

      var trueCount = 0;
      const iterations = 50000;
      for (var i = 0; i < iterations; i++) {
        if (rng.chance(0.2)) {
          trueCount++;
        }
      }

      final empiricalP = trueCount / iterations;
      // 0.2 ± 0.015
      expect(empiricalP, greaterThan(0.185));
      expect(empiricalP, lessThan(0.215));
    });
  });
}
