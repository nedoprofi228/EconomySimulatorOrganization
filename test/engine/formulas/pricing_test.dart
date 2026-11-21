import 'package:economic_lab/engine/formulas/pricing.dart';
import 'package:economic_lab/engine/money.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Pricing and demand formulas', () {
    test(
      'costPlusPrice and markupPercentage calculate cost-plus correctly',
      () {
        final cost = Money.parse('10.00');
        final price = costPlusPrice(unitCost: cost, markupRate: 0.25);
        expect(price, equals(Money.parse('12.50')));

        final markup = markupPercentage(price: price, unitCost: cost);
        expect(markup.isDefined, isTrue);
        expect(markup.valueOrThrow, closeTo(25.0, 0.0001));

        // Boundary: cost <= 0
        expect(
          markupPercentage(price: price, unitCost: Money.zero).isUndefined,
          isTrue,
        );
      },
    );

    test('pointElasticity calculates elasticity from small variations', () {
      final res = pointElasticity(
        deltaQ: -10,
        baseQ: 100,
        deltaP: Money.parse('2.00'),
        baseP: Money.parse('10.00'),
      );
      expect(res.isDefined, isTrue);
      // (-10/100) / (2/10) = -0.10 / 0.20 = -0.50
      expect(res.valueOrThrow, closeTo(-0.5, 0.0001));

      // Boundaries
      expect(
        pointElasticity(
          deltaQ: -10,
          baseQ: 0,
          deltaP: Money.parse('2.00'),
          baseP: Money.parse('10.00'),
        ).isUndefined,
        isTrue,
      );
      expect(
        pointElasticity(
          deltaQ: -10,
          baseQ: 100,
          deltaP: Money.zero,
          baseP: Money.parse('10.00'),
        ).isUndefined,
        isTrue,
      );
    });

    test(
      'arcElasticity computes midpoint elasticity between two price points',
      () {
        // Q1 = 100, Q2 = 80, P1 = 10.00 Br, P2 = 12.00 Br
        // numQ = (80 - 100) / 180 = -20 / 180 = -1/9 = -0.11111...
        // denP = (12 - 10) / 22 = 2 / 22 = 1/11 = 0.090909...
        // E = (-1/9) / (1/11) = -11/9 = -1.222222...
        final res = arcElasticity(
          q1: 100,
          q2: 80,
          p1: Money.parse('10.00'),
          p2: Money.parse('12.00'),
        );
        expect(res.isDefined, isTrue);
        expect(res.valueOrThrow, closeTo(-11.0 / 9.0, 0.0001));

        // Equal prices -> undefined
        expect(
          arcElasticity(
            q1: 100,
            q2: 80,
            p1: Money.parse('10.00'),
            p2: Money.parse('10.00'),
          ).isUndefined,
          isTrue,
        );

        // Total quantity <= 0 -> undefined
        expect(
          arcElasticity(
            q1: 0,
            q2: 0,
            p1: Money.parse('10.00'),
            p2: Money.parse('12.00'),
          ).isUndefined,
          isTrue,
        );
      },
    );

    test('LinearDemandCurve calibates from bakery reference point (§11.1)', () {
      // Батон нарезной: Q0 = 280, P0 = 2.10 Br, E = -0.8
      final curveResult = LinearDemandCurve.fromReferencePoint(
        q0: 280,
        p0: Money.parse('2.10'),
        elasticity: -0.8,
      );
      expect(curveResult.isDefined, isTrue);
      final curve = curveResult.valueOrThrow;

      // b = -(-0.8) * 280 / 2.10 = 224 / 2.10 = 106.66666666666667
      // a = 280 + 106.66666666666667 * 2.10 = 504.0
      expect(curve.b, closeTo(106.666667, 0.0001));
      expect(curve.a, closeTo(504.0, 0.0001));

      // At reference price: demand equals reference quantity
      expect(curve.rawDemand(Money.parse('2.10')), closeTo(280.0, 0.0001));
      expect(curve.discreteDemand(Money.parse('2.10')), equals(280));

      // Price raised by 10 kopecks (to 2.20 Br):
      // 504 - 106.666667 * 2.20 = 269.333333 -> 269
      expect(curve.rawDemand(Money.parse('2.20')), closeTo(269.333333, 0.0001));
      expect(curve.discreteDemand(Money.parse('2.20')), equals(269));

      // Price reduced to 2.00 Br:
      // 504 - 106.666667 * 2.00 = 290.666667 -> 291
      expect(curve.rawDemand(Money.parse('2.00')), closeTo(290.666667, 0.0001));
      expect(curve.discreteDemand(Money.parse('2.00')), equals(291));

      // Very high price: demand clamped at 0
      expect(curve.discreteDemand(Money.parse('10.00')), equals(0));

      // Boundaries for reference point
      expect(
        LinearDemandCurve.fromReferencePoint(
          q0: 0,
          p0: Money.parse('2.10'),
          elasticity: -0.8,
        ).isUndefined,
        isTrue,
      );
      expect(
        LinearDemandCurve.fromReferencePoint(
          q0: 280,
          p0: Money.zero,
          elasticity: -0.8,
        ).isUndefined,
        isTrue,
      );
    });

    test('F218: economic index, growth rate, and increase rate', () {
      final cur = Money.parse('120.00');
      final bas = Money.parse('100.00');

      final idx = economicIndex(current: cur, base: bas);
      expect(idx.valueOrNull, closeTo(1.20, 0.0001));

      final growth = growthRate(current: cur, base: bas);
      expect(growth.valueOrNull, closeTo(120.0, 0.0001));

      final increase = increaseRate(current: cur, base: bas);
      expect(increase.valueOrNull, closeTo(20.0, 0.0001));

      // Boundary: base <= 0
      expect(economicIndex(current: cur, base: Money.zero).isUndefined, isTrue);

      // Numeric versions for quantities
      final numIdx = economicIndexNum(current: 300, base: 250);
      expect(numIdx.valueOrNull, closeTo(1.20, 0.0001));

      final numGrowth = growthRateNum(current: 300, base: 250);
      expect(numGrowth.valueOrNull, closeTo(120.0, 0.0001));

      final numIncrease = increaseRateNum(current: 300, base: 250);
      expect(numIncrease.valueOrNull, closeTo(20.0, 0.0001));

      expect(economicIndexNum(current: 100, base: 0).isUndefined, isTrue);
    });
  });
}
