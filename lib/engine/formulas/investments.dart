import 'dart:math' as math;
import '../money.dart';
import 'result.dart';

/// Элемент графика погашения кредита аннуитетными платежами.
class LoanRepaymentScheduleItem {
  /// Номер месяца (начиная с 1).
  final int monthIndex;

  /// Ежемесячный аннуитетный платёж.
  final Money payment;

  /// Процентная часть платежа.
  final Money interest;

  /// Основной долг в составе платежа.
  final Money principalPaid;

  /// Остаток основного долга на конец месяца.
  final Money remainingDebt;

  const LoanRepaymentScheduleItem({
    required this.monthIndex,
    required this.payment,
    required this.interest,
    required this.principalPaid,
    required this.remainingDebt,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LoanRepaymentScheduleItem &&
          runtimeType == other.runtimeType &&
          monthIndex == other.monthIndex &&
          payment == other.payment &&
          interest == other.interest &&
          principalPaid == other.principalPaid &&
          remainingDebt == other.remainingDebt;

  @override
  int get hashCode =>
      Object.hash(monthIndex, payment, interest, principalPaid, remainingDebt);

  @override
  String toString() =>
      'LoanRepaymentScheduleItem(month: $monthIndex, payment: $payment, '
      'interest: $interest, principal: $principalPaid, debt: $remainingDebt)';
}

/// F168: Приведённые общие затраты: Зпр = Сза_год + К * Ен.
Money reducedTotalCosts({
  required Money annualOperatingCost,
  required Money capitalInvestment,
  double efficiencyNorm = 1.0,
}) {
  return annualOperatingCost + capitalInvestment.multiplyRate(efficiencyNorm);
}

/// F169: Удельные приведённые затраты: Зпр.ед = Сед + К * Ен / Q.
FormulaResult<Money> reducedUnitCosts({
  required Money unitCost,
  required Money capitalInvestment,
  required int quantity,
  double efficiencyNorm = 1.0,
}) {
  if (quantity <= 0) {
    return const FormulaResult.undefined(
      'Объём выпуска должен быть строго больше 0',
    );
  }
  final capitalPart = capitalInvestment.multiplyRate(efficiencyNorm / quantity);
  return FormulaResult.value(unitCost + capitalPart);
}

/// F170: Проектный экономический эффект на единицу: Эед = Цена - Зпр.ед.
Money projectUnitEffect({
  required Money unitPrice,
  required Money reducedUnitCost,
}) {
  return unitPrice - reducedUnitCost;
}

/// F170: Общий проектный экономический эффект: Эобщ = Эед * Q.
Money projectTotalEffect({required Money unitEffect, required int quantity}) {
  return unitEffect * quantity;
}

/// F171: Чистый денежный поток периода: CF_t = Поступления_t - Выплаты_t.
Money netCashFlow({required Money cashInflows, required Money cashOutflows}) {
  return cashInflows - cashOutflows;
}

/// F172 & F173: Чистый дисконтированный доход (NPV) с начальной инвестицией в t=0:
/// NPV = -I0 + Σ_{t=1..T} CF_t / (1 + r)^t.
///
/// ВАЖНО: во избежание двойного счёта I0 передаётся отдельно и не должен
/// дублироваться в списке потоков [cashFlows] за последующие периоды.
FormulaResult<Money> netPresentValue({
  required Money initialInvestment,
  required List<Money> cashFlows,
  required double discountRate,
}) {
  if (discountRate <= -1.0) {
    return const FormulaResult.undefined(
      'Ставка дисконтирования должна быть строго больше -100%',
    );
  }
  if (initialInvestment < Money.zero) {
    return const FormulaResult.undefined(
      'Начальная инвестиция не может быть отрицательной',
    );
  }

  var pvKopecks = 0.0;
  for (var t = 0; t < cashFlows.length; t++) {
    final period = t + 1;
    final discountFactor = math.pow(1.0 + discountRate, period).toDouble();
    pvKopecks += cashFlows[t].kopecks / discountFactor;
  }

  final npvKopecks = pvKopecks - initialInvestment.kopecks;
  return FormulaResult.value(Money(npvKopecks.round()));
}

/// F174: Приведённая стоимость потока при меняющихся ставках дисконтирования:
/// PV(CF_t) = CF_t / Π_{k=1..t} (1 + r_k).
FormulaResult<Money> presentValueVariableRates({
  required Money cashFlow,
  required List<double> discountRates,
}) {
  var discountFactor = 1.0;
  for (final r in discountRates) {
    if (r <= -1.0) {
      return const FormulaResult.undefined(
        'Ставка дисконтирования должна быть строго больше -100%',
      );
    }
    discountFactor *= (1.0 + r);
  }
  return FormulaResult.value(
    Money((cashFlow.kopecks / discountFactor).round()),
  );
}

/// F175: Приведённая стоимость доходов (потоков после t=0): PVдоходов = Σ CF_t / (1+r)^t.
FormulaResult<Money> presentValueOfInflows({
  required List<Money> cashFlows,
  required double discountRate,
}) {
  if (discountRate <= -1.0) {
    return const FormulaResult.undefined(
      'Ставка дисконтирования должна быть строго больше -100%',
    );
  }
  var pvKopecks = 0.0;
  for (var t = 0; t < cashFlows.length; t++) {
    final period = t + 1;
    final discountFactor = math.pow(1.0 + discountRate, period).toDouble();
    pvKopecks += cashFlows[t].kopecks / discountFactor;
  }
  return FormulaResult.value(Money(pvKopecks.round()));
}

/// F177: Индекс доходности инвестиций (Profitability Index - PI):
/// PI = PV_чистых_поступлений / I0.
FormulaResult<double> profitabilityIndex({
  required Money initialInvestment,
  required List<Money> cashFlows,
  required double discountRate,
}) {
  if (initialInvestment <= Money.zero) {
    return const FormulaResult.undefined(
      'Первоначальные инвестиции должны быть строго больше 0',
    );
  }
  final pvResult = presentValueOfInflows(
    cashFlows: cashFlows,
    discountRate: discountRate,
  );
  return pvResult.map((pv) => pv.kopecks / initialInvestment.kopecks);
}

/// F178: Простой срок окупаемости: Ток = I0 / CF_ежегодный.
FormulaResult<double> simplePaybackPeriod({
  required Money initialInvestment,
  required Money annualCashFlow,
}) {
  if (annualCashFlow <= Money.zero) {
    return const FormulaResult.undefined(
      'Ежегодный денежный поток должен быть строго больше 0',
    );
  }
  return FormulaResult.value(
    initialInvestment.kopecks / annualCashFlow.kopecks,
  );
}

/// F179: Срок окупаемости неравномерных потоков (с линейной интерполяцией):
/// t* = min { t : Σ CF_k >= I0 }.
///
/// Если [discountRate] задана (> 0), рассчитывается дисконтированный срок окупаемости (DPP).
FormulaResult<double> paybackPeriod({
  required Money initialInvestment,
  required List<Money> cashFlows,
  double discountRate = 0.0,
}) {
  if (initialInvestment <= Money.zero) {
    return const FormulaResult.undefined(
      'Первоначальные инвестиции должны быть строго больше 0',
    );
  }

  var cumulativeKopecks = 0.0;
  final targetKopecks = initialInvestment.kopecks.toDouble();

  for (var t = 0; t < cashFlows.length; t++) {
    final period = t + 1;
    final discountFactor = math.pow(1.0 + discountRate, period).toDouble();
    final cfKopecks = cashFlows[t].kopecks / discountFactor;

    final prevCumulative = cumulativeKopecks;
    cumulativeKopecks += cfKopecks;

    if (cumulativeKopecks >= targetKopecks) {
      if (cfKopecks <= 0) {
        return FormulaResult.value(period.toDouble());
      }
      final fraction = (targetKopecks - prevCumulative) / cfKopecks;
      return FormulaResult.value(t + fraction);
    }
  }

  return const FormulaResult.undefined(
    'Проект не окупается за рассматриваемый горизонт планирования',
  );
}

/// F180: Условная доходность инвестиций (ROI):
/// ROI_% = (Суммарный_эффект - Инвестиции) / Инвестиции * 100.
FormulaResult<double> returnOnInvestment({
  required Money totalGain,
  required Money totalInvestment,
}) {
  if (totalInvestment <= Money.zero) {
    return const FormulaResult.undefined(
      'Сумма инвестиций должна быть строго больше 0',
    );
  }
  return FormulaResult.value(
    (totalGain.kopecks - totalInvestment.kopecks) /
        totalInvestment.kopecks *
        100.0,
  );
}

/// ECONOMIC_MODEL §11.7, §12: Ежемесячный аннуитетный платёж по кредиту:
/// A = S * i / (1 - (1 + i)^(-n)),
/// где S — сумма кредита, i = r / 12 — месячная процентная ставка, n — число месяцев.
///
/// Пример ТЗ (§11.7): кредит 30 000 Br, 14% годовых, 36 месяцев -> аннуитет 1 025,33 Br.
FormulaResult<Money> monthlyAnnuityPayment({
  required Money principal,
  required double annualInterestRate,
  required int termMonths,
}) {
  if (principal <= Money.zero) {
    return const FormulaResult.undefined(
      'Сумма кредита должна быть строго больше 0',
    );
  }
  if (annualInterestRate < 0.0) {
    return const FormulaResult.undefined(
      'Процентная ставка не может быть отрицательной',
    );
  }
  if (termMonths <= 0) {
    return const FormulaResult.undefined(
      'Срок кредита в месяцах должен быть строго больше 0',
    );
  }

  if (annualInterestRate == 0.0) {
    final kopecks = (principal.kopecks + termMonths ~/ 2) ~/ termMonths;
    return FormulaResult.value(Money(kopecks));
  }

  final monthlyRate = annualInterestRate / 12.0;
  final discountFactor = math.pow(1.0 + monthlyRate, -termMonths).toDouble();
  final annuityCoeff = monthlyRate / (1.0 - discountFactor);

  final paymentKopecks = (principal.kopecks * annuityCoeff).round();
  return FormulaResult.value(Money(paymentKopecks));
}

/// ECONOMIC_MODEL §11.7: Полный ежемесячный график погашения кредита аннуитетными платежами.
///
/// Гарантирует:
/// - в последний месяц остаток долга полностью погашается до копейки;
/// - платёж в каждый месяц = процент + погашение основного долга.
FormulaResult<List<LoanRepaymentScheduleItem>> annuityLoanSchedule({
  required Money principal,
  required double annualInterestRate,
  required int termMonths,
}) {
  final annuityResult = monthlyAnnuityPayment(
    principal: principal,
    annualInterestRate: annualInterestRate,
    termMonths: termMonths,
  );

  return annuityResult.map((annuityPayment) {
    final monthlyRate = annualInterestRate / 12.0;
    final schedule = <LoanRepaymentScheduleItem>[];
    var currentDebt = principal;

    for (var m = 1; m <= termMonths; m++) {
      final interest = currentDebt.multiplyRate(monthlyRate);

      final Money principalPaid;
      final Money payment;

      if (m == termMonths) {
        // Последний месяц: основной долг закрывается ровно в 0
        principalPaid = currentDebt;
        payment = principalPaid + interest;
        currentDebt = Money.zero;
      } else {
        principalPaid = annuityPayment - interest;
        payment = annuityPayment;
        currentDebt -= principalPaid;
      }

      schedule.add(
        LoanRepaymentScheduleItem(
          monthIndex: m,
          payment: payment,
          interest: interest,
          principalPaid: principalPaid,
          remainingDebt: currentDebt,
        ),
      );
    }

    return schedule;
  });
}

/// F184: Эффективная годовая ставка при m начислениях в год:
/// i_эфф = (1 + j / m)^m - 1.
FormulaResult<double> effectiveAnnualRate({
  required double nominalAnnualRate,
  required int compoundingPeriodsPerYear,
}) {
  if (compoundingPeriodsPerYear <= 0) {
    return const FormulaResult.undefined(
      'Число периодов начисления в году должно быть строго больше 0',
    );
  }
  final base = 1.0 + nominalAnnualRate / compoundingPeriodsPerYear;
  final eff = math.pow(base, compoundingPeriodsPerYear).toDouble() - 1.0;
  return FormulaResult.value(eff);
}
