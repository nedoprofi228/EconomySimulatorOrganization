import 'package:economic_lab/engine/formulas/investments.dart';
import 'package:economic_lab/engine/money.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Investments, NPV, and Annuities Formulas (T16, F168–F189)', () {
    test(
      'Annuity: 30 000 Br at 14% for 36 months gives exactly 1 025.33 Br payment and full repayment',
      () {
        final principal = Money.parse('30000.00');
        const rate = 0.14;
        const term = 36;

        // 1. Проверка ежемесячного аннуитетного платежа
        final paymentResult = monthlyAnnuityPayment(
          principal: principal,
          annualInterestRate: rate,
          termMonths: term,
        );
        expect(paymentResult.isDefined, isTrue);
        expect(paymentResult.valueOrThrow, equals(Money.parse('1025.33')));

        // 2. Проверка полного графика погашения
        final scheduleResult = annuityLoanSchedule(
          principal: principal,
          annualInterestRate: rate,
          termMonths: term,
        );
        expect(scheduleResult.isDefined, isTrue);
        final schedule = scheduleResult.valueOrThrow;

        expect(schedule.length, equals(term));

        var totalPrincipalRepaid = Money.zero;
        for (final item in schedule) {
          totalPrincipalRepaid += item.principalPaid;
        }

        // Весь основной долг закрыт ровно до копейки
        expect(totalPrincipalRepaid, equals(principal));
        expect(schedule.last.remainingDebt, equals(Money.zero));
      },
    );

    test('F172 & F173: NPV calculation without double counting I0', () {
      // Начальная инвестиция I0 = 10 000 Br в t=0
      // Потоки CF: Год 1 = 4 000 Br, Год 2 = 5 000 Br, Год 3 = 6 000 Br
      // Ставка дисконтирования r = 10% (0.10)
      // PV = 4000/1.1 + 5000/1.21 + 6000/1.331
      // PV = 3636.3636 + 4132.2314 + 4507.8888 = 12 276.4838 -> 12 276.48 Br
      // NPV = 12 276.48 - 10 000.00 = +2 276.48 Br
      final i0 = Money.parse('10000.00');
      final cfs = [
        Money.parse('4000.00'),
        Money.parse('5000.00'),
        Money.parse('6000.00'),
      ];
      const r = 0.10;

      final npvResult = netPresentValue(
        initialInvestment: i0,
        cashFlows: cfs,
        discountRate: r,
      );
      expect(npvResult.isDefined, isTrue);
      expect(npvResult.valueOrThrow, equals(Money.parse('2276.48')));

      // F177: Profitability Index (PI) = PV / I0 = 12276.48 / 10000 = 1.2276
      final piResult = profitabilityIndex(
        initialInvestment: i0,
        cashFlows: cfs,
        discountRate: r,
      );
      expect(piResult.isDefined, isTrue);
      expect(piResult.valueOrThrow, closeTo(1.2276, 0.001));
    });

    test('F178 & F179: Simple and interpolated payback periods', () {
      // F178: Простой срок: 10 000 Br / 2 500 Br/год = 4.0 года
      final simplePb = simplePaybackPeriod(
        initialInvestment: Money.parse('10000.00'),
        annualCashFlow: Money.parse('2500.00'),
      );
      expect(simplePb.valueOrNull, closeTo(4.0, 0.0001));

      // F179: Неравномерные потоки:
      // I0 = 10 000 Br
      // Год 1: 3 000 Br (кумулятивно 3 000)
      // Год 2: 4 000 Br (кумулятивно 7 000)
      // Год 3: 5 000 Br (кумулятивно 12 000)
      // Окупаемость достигается на 3-м году: 2 года + (10 000 - 7 000) / 5 000 = 2.6 года!
      final unevenPb = paybackPeriod(
        initialInvestment: Money.parse('10000.00'),
        cashFlows: [
          Money.parse('3000.00'),
          Money.parse('4000.00'),
          Money.parse('5000.00'),
        ],
      );
      expect(unevenPb.isDefined, isTrue);
      expect(unevenPb.valueOrThrow, closeTo(2.6, 0.0001));

      // Проект не окупается
      final notPayback = paybackPeriod(
        initialInvestment: Money.parse('100000.00'),
        cashFlows: [Money.parse('1000.00'), Money.parse('2000.00')],
      );
      expect(notPayback.isUndefined, isTrue);
    });

    test('F168–F170: Reduced costs and project economic effect', () {
      final operating = Money.parse('50000.00');
      final capital = Money.parse('20000.00');
      const norm = 0.15;

      // F168: Зпр = 50 000 + 20 000 * 0.15 = 53 000.00 Br
      final zpr = reducedTotalCosts(
        annualOperatingCost: operating,
        capitalInvestment: capital,
        efficiencyNorm: norm,
      );
      expect(zpr, equals(Money.parse('53000.00')));

      // F169: Удельные: Сед = 5.00 Br, Q = 10 000 шт -> капитал на шт = 3000 / 10000 = 0.30 Br -> Зпр.ед = 5.30 Br
      final zprUnit = reducedUnitCosts(
        unitCost: Money.parse('5.00'),
        capitalInvestment: capital,
        quantity: 10000,
        efficiencyNorm: norm,
      );
      expect(zprUnit.valueOrNull, equals(Money.parse('5.30')));

      // F170: Эффект при цене 7.00 Br: Эед = 7.00 - 5.30 = 1.70 Br
      final effect = projectUnitEffect(
        unitPrice: Money.parse('7.00'),
        reducedUnitCost: zprUnit.valueOrThrow,
      );
      expect(effect, equals(Money.parse('1.70')));

      final totalEffect = projectTotalEffect(
        unitEffect: effect,
        quantity: 10000,
      );
      expect(totalEffect, equals(Money.parse('17000.00')));
    });

    test('F180 & F184: ROI and effective annual interest rate', () {
      final roi = returnOnInvestment(
        totalGain: Money.parse('125000.00'),
        totalInvestment: Money.parse('100000.00'),
      );
      expect(roi.valueOrNull, closeTo(25.0, 0.0001));

      // 12% годовых при ежемесячном начислении (m=12):
      // (1 + 0.12/12)^12 - 1 = (1.01)^12 - 1 ≈ 12.6825%
      final effRate = effectiveAnnualRate(
        nominalAnnualRate: 0.12,
        compoundingPeriodsPerYear: 12,
      );
      expect(effRate.valueOrNull, closeTo(0.126825, 0.0001));
    });
  });
}
