import 'package:flutter_test/flutter_test.dart';
import 'package:economic_lab/engine/money.dart';

void main() {
  group('Money - Constructors and Basic Properties', () {
    test('creates with integer kopecks and properties match', () {
      const m = Money(250);
      expect(m.kopecks, 250);
      expect(m.isPositive, isTrue);
      expect(m.isNegative, isFalse);
      expect(m.isZero, isFalse);

      const zero = Money.zero;
      expect(zero.kopecks, 0);
      expect(zero.isZero, isTrue);
      expect(zero.isPositive, isFalse);
      expect(zero.isNegative, isFalse);

      const neg = Money(-150);
      expect(neg.kopecks, -150);
      expect(neg.isNegative, isTrue);
      expect(neg.isPositive, isFalse);
      expect(neg.abs(), const Money(150));
    });

    test('Money.fromKopecks factory works identically', () {
      expect(Money.fromKopecks(500), const Money(500));
      expect(Money.fromKopecks(-500), const Money(-500));
    });

    test('toByn converts kopecks to rubles as double', () {
      expect(const Money(210).toByn(), 2.10);
      expect(const Money(0).toByn(), 0.0);
      expect(const Money(-350).toByn(), -3.50);
      expect(const Money(5).toByn(), 0.05);
    });
  });

  group('Money.parse', () {
    test('parses valid positive and negative strings with period or comma', () {
      expect(Money.parse('2.10'), const Money(210));
      expect(Money.parse('2,10'), const Money(210));
      expect(Money.parse('0'), const Money(0));
      expect(Money.parse('0.00'), const Money(0));
      expect(Money.parse('0,05'), const Money(5));
      expect(Money.parse('50'), const Money(5000));
      expect(Money.parse('-15.50'), const Money(-1550));
      expect(Money.parse('-15,50'), const Money(-1550));
      expect(Money.parse('-0.05'), const Money(-5));
      expect(Money.parse('  12.34  '), const Money(1234));
    });

    test(
      'throws FormatException on invalid format or too many decimal places',
      () {
        expect(() => Money.parse(''), throwsFormatException);
        expect(() => Money.parse('abc'), throwsFormatException);
        expect(() => Money.parse('2.10.5'), throwsFormatException);
        expect(() => Money.parse('2.105'), throwsFormatException);
        expect(() => Money.parse('-0.005'), throwsFormatException);
      },
    );

    test('Money.tryParse returns null on invalid input', () {
      expect(Money.tryParse('2.10'), const Money(210));
      expect(Money.tryParse('invalid'), isNull);
    });
  });

  group('Money.fromByn with rounding', () {
    test('rounds half-away-from-zero on fractional kopecks', () {
      expect(Money.fromByn(2.675), const Money(268));
      expect(Money.fromByn(1.005), const Money(101));
      expect(Money.fromByn(-2.675), const Money(-268));
      expect(Money.fromByn(-1.005), const Money(-101));
      expect(Money.fromByn(2.10), const Money(210));
      expect(Money.fromByn(0), const Money(0));
    });
  });

  group('Money - Arithmetic Operations', () {
    test('addition, subtraction and negation', () {
      expect(const Money(100) + const Money(50), const Money(150));
      expect(const Money(100) - const Money(50), const Money(50));
      expect(const Money(50) - const Money(100), const Money(-50));
      expect(-const Money(150), const Money(-150));
      expect(-const Money(-150), const Money(150));
    });

    test('multiplication by integer', () {
      expect(const Money(100) * 3, const Money(300));
      expect(const Money(100) * -2, const Money(-200));
      expect(const Money(100) * 0, Money.zero);
    });

    test(
      'multiplyRate with dimensionless double rate and half-away-from-zero',
      () {
        // 100 kop * 0.005 = 0.5 -> 1 kop
        expect(const Money(100).multiplyRate(0.005), const Money(1));
        // -100 kop * 0.005 = -0.5 -> -1 kop
        expect(const Money(-100).multiplyRate(0.005), const Money(-1));
        // symmetry test: round(-x) == -round(x)
        expect(const Money(100).multiplyRate(1.15), const Money(115));
        expect(const Money(-100).multiplyRate(1.15), const Money(-115));
        expect(const Money(100).multiplyRate(0.0049), const Money(0));
        expect(const Money(-100).multiplyRate(0.0049), const Money(0));
      },
    );

    test('percentBp with basis points (integer arithmetic)', () {
      // 10% = 1000 bp
      expect(const Money(1000).percentBp(1000), const Money(100));
      // 34.6% = 3460 bp on 11400 Br (1140000 kopecks) -> 3944.40 Br = 394440 kopecks
      expect(const Money(1140000).percentBp(3460), const Money(394440));
      // 0.6% = 60 bp on 11400 Br -> 68.40 Br = 6840 kopecks
      expect(const Money(1140000).percentBp(60), const Money(6840));
      // 1% = 100 bp on 11400 Br -> 114.00 Br = 11400 kopecks
      expect(const Money(1140000).percentBp(100), const Money(11400));
      // Half-up rounding on basis points: 100 kop * 50 bp (0.5%) = 0.5 kop -> 1 kop
      expect(const Money(100).percentBp(50), const Money(1));
      // Negative symmetry:
      expect(const Money(-100).percentBp(50), const Money(-1));
    });
  });

  group('Money - VAT Operations (basis points)', () {
    test('2.10 Br with VAT 10% gives 0.19 VAT and 1.91 net; sum == gross', () {
      const gross = Money(210); // 2.10 Br
      const rate10 = 1000; // 10% = 1000 bp

      final vat = gross.vatFromGross(rate10);
      final net = gross.netFromGross(rate10);

      expect(vat, const Money(19)); // 0.19 Br
      expect(net, const Money(191)); // 1.91 Br
      expect(net + vat, gross); // 1.91 + 0.19 == 2.10 Br
    });

    test('vatOnNet(191, 1000) == 19', () {
      const net = Money(191);
      expect(net.vatOnNet(1000), const Money(19));
    });

    test(
      'net + vat == gross invariant holds for all sums 0..100 000 at 10% and 20%',
      () {
        const rates = [1000, 2000]; // 10% and 20%
        for (final rate in rates) {
          for (var kopecks = 0; kopecks <= 100000; kopecks += 137) {
            final g = Money(kopecks);
            final v = g.vatFromGross(rate);
            final n = g.netFromGross(rate);
            expect(
              n + v,
              g,
              reason: 'Failed for $kopecks kopecks at rate $rate bp',
            );
          }
        }
      },
    );
  });

  group('Money.allocate', () {
    test(
      'allocates 100 kopecks among weights [1, 1, 1] deterministically to [34, 33, 33]',
      () {
        final parts = const Money(100).allocate([1, 1, 1]);
        expect(parts, [const Money(34), const Money(33), const Money(33)]);
        expect(parts.reduce((a, b) => a + b), const Money(100));
      },
    );

    test('allocates negative amounts symmetrically', () {
      final parts = const Money(-100).allocate([1, 1, 1]);
      expect(parts, [const Money(-34), const Money(-33), const Money(-33)]);
      expect(parts.reduce((a, b) => a + b), const Money(-100));
    });

    test('allocates with unequal weights and preserves exact sum', () {
      final parts = const Money(1000).allocate([3, 7]);
      expect(parts, [const Money(300), const Money(700)]);
      expect(parts.reduce((a, b) => a + b), const Money(1000));

      final complexParts = const Money(210).allocate([25, 75]);
      expect(complexParts, [const Money(53), const Money(157)]);
      expect(complexParts.reduce((a, b) => a + b), const Money(210));
    });

    test('throws ArgumentError on invalid weights', () {
      expect(() => const Money(100).allocate([]), throwsArgumentError);
      expect(() => const Money(100).allocate([0, 0]), throwsArgumentError);
      expect(() => const Money(100).allocate([-1, 2]), throwsArgumentError);
    });
  });

  group('Money - Comparisons', () {
    test('operators <, <=, >, >= and compareTo work manually', () {
      const m1 = Money(100);
      const m2 = Money(200);
      const m3 = Money(100);

      expect(m1 < m2, isTrue);
      expect(m1 <= m2, isTrue);
      expect(m1 <= m3, isTrue);
      expect(m2 > m1, isTrue);
      expect(m2 >= m1, isTrue);
      expect(m1 >= m3, isTrue);
      expect(m1.compareTo(m2), isNegative);
      expect(m2.compareTo(m1), isPositive);
      expect(m1.compareTo(m3), 0);
    });
  });

  group('Money - JSON Serialization', () {
    test(
      'toJson returns integer kopecks and fromJson parses it with type check',
      () {
        const m = Money(12345);
        final json = m.toJson();
        expect(json, 12345);
        expect(Money.fromJson(json), m);
      },
    );

    test('fromJson throws FormatException on non-integer input', () {
      expect(() => Money.fromJson('123'), throwsFormatException);
      expect(() => Money.fromJson(12.34), throwsFormatException);
      expect(() => Money.fromJson(null), throwsFormatException);
      expect(() => Money.fromJson([]), throwsFormatException);
    });
  });
}
