import '../accounting/accounts.dart';
import '../accounting/statements.dart';
import '../calendar.dart';
import '../model/enterprise.dart';
import '../model/obligation.dart';
import '../money.dart';
import 'base_system.dart';

/// Подсистема 8 & 13: НДС и налог на прибыль (§3, §4).
///
/// Реализует:
/// 1. В последний день налогового периода (квартал или месяц):
///    - Зачёт входного НДС (Дт 68.НДС Кт 18) на сумму min(входной НДС, исходящий НДС).
///    - Превышение входного НДС остаётся на счёте 18 и переносится на следующий период.
///    - Начисление налога на прибыль за квартал (Дт 99 Кт 68.Прибыль) нарастающим итогом
///      с начала года с учётом переноса убытков.
/// 2. 22-го числа месяца, следующего за периодом:
///    - Уплата НДС в бюджет: Дт 68.НДС Кт 51.
///    - Уплата налога на прибыль в бюджет: Дт 68.Прибыль Кт 51.
class TaxSystem implements SimulationSubsystem {
  const TaxSystem();

  @override
  String get name => 'Tax';

  @override
  void step(Enterprise enterprise, int dayIndex, int seed) {
    processPayments(enterprise, dayIndex, seed);
    processQuarterAccruals(enterprise, dayIndex, seed);
  }

  /// Уплата налогов по календарю 22-го числа (Шаг 8 симуляции).
  void processPayments(Enterprise enterprise, int dayIndex, int seed) {
    final curDate = enterprise.currentDate;
    final taxSettings = enterprise.settings.tax;

    // Уплата налогов производится 22-го числа (§3, §4)
    if (curDate.day != taxSettings.vatPaymentDay) return;

    // 1. Уплата НДС в бюджет (Дт 68.НДС Кт 51)
    // Уплачивается ТОЛЬКО зафиксированный налог за закрытый период (§3, F01)
    final vatPayable = enterprise.vatPayableForClosedPeriod;
    if (vatPayable > Money.zero) {
      if (enterprise.availableCash >= vatPayable) {
        enterprise.ledger.post(
          date: curDate,
          debit: Account.a68Vat,
          credit: Account.a51,
          amount: vatPayable,
          description: 'Уплата НДС в бюджет за закрытый налоговый период',
          tags: ['payment', 'tax', 'vat_payment'],
        );
      } else {
        final obId = 'vat_${curDate.year}_${curDate.month}';
        if (!enterprise.obligations.any((o) => o.id == obId)) {
          enterprise.obligations.add(
            Obligation(
              id: obId,
              description: 'Уплата НДС в бюджет',
              type: ObligationType.vatTax,
              dueDate: curDate,
              originalAmount: vatPayable,
            ),
          );
        }
      }
      enterprise.vatPayableForClosedPeriod = Money.zero;
    }

    // 2. Уплата налога на прибыль в бюджет (Дт 68.Прибыль Кт 51)
    // Уплачивается ТОЛЬКО налог за закрытый квартал (§4, F01)
    final incomeTaxPayable = enterprise.incomeTaxPayableForClosedPeriod;
    if (incomeTaxPayable > Money.zero) {
      if (enterprise.availableCash >= incomeTaxPayable) {
        enterprise.ledger.post(
          date: curDate,
          debit: Account.a68IncomeTax,
          credit: Account.a51,
          amount: incomeTaxPayable,
          description: 'Уплата налога на прибыль в бюджет за отчётный квартал',
          tags: ['payment', 'tax', 'income_tax_payment'],
        );
      } else {
        final obId = 'profit_tax_${curDate.year}_${curDate.month}';
        if (!enterprise.obligations.any((o) => o.id == obId)) {
          enterprise.obligations.add(
            Obligation(
              id: obId,
              description: 'Уплата налога на прибыль в бюджет',
              type: ObligationType.profitTax,
              dueDate: curDate,
              originalAmount: incomeTaxPayable,
            ),
          );
        }
      }
      enterprise.incomeTaxPayableForClosedPeriod = Money.zero;
    }
  }

  /// Начисления налогов и зачёт НДС на конец налогового периода (Шаг 13 симуляции).
  void processQuarterAccruals(Enterprise enterprise, int dayIndex, int seed) {
    final curDate = enterprise.currentDate;
    final isLastDay = curDate.addDays(1).month != curDate.month;
    if (!isLastDay) return;

    final taxSettings = enterprise.settings.tax;
    final isQuarterEnd =
        curDate.month == 3 ||
        curDate.month == 6 ||
        curDate.month == 9 ||
        curDate.month == 12;

    // 1. Зачёт входного НДС по приобретённым ценностям (§3; при УСН НДС не исчисляется)
    if (taxSettings.effectiveVatEnabled) {
      final isVatPeriodEnd = !taxSettings.vatPeriodQuarter || isQuarterEnd;
      if (isVatPeriodEnd) {
        final inputVat = enterprise.ledger.getBalance(Account.a18).debit;
        final outputVat = enterprise.ledger.getBalance(Account.a68Vat).credit;

        if (inputVat > Money.zero && outputVat > Money.zero) {
          final deductibleVat = inputVat < outputVat ? inputVat : outputVat;
          enterprise.ledger.post(
            date: curDate,
            debit: Account.a68Vat,
            credit: Account.a18,
            amount: deductibleVat,
            description:
                'Зачёт входного НДС по приобретённым ценностям за ${isQuarterEnd ? '${curDate.month ~/ 3} квартал' : '${curDate.month} месяц'}',
            tags: ['accrual', 'tax', 'vat_offset'],
          );
        }

        // Фиксация суммы НДС к уплате за закрытый период (ECONOMIC_MODEL.md §3, F01)
        final currentCredit68 = enterprise.ledger
            .getBalance(Account.a68Vat)
            .credit;
        final unpaidVatObligations = enterprise.obligations
            .where((o) => o.type == ObligationType.vatTax && !o.isFullyPaid)
            .fold(Money.zero, (sum, o) => sum + o.remainingAmount);
        final netVat = currentCredit68 > unpaidVatObligations
            ? currentCredit68 - unpaidVatObligations
            : Money.zero;
        enterprise.vatPayableForClosedPeriod = netVat;
      }
    }

    // 2. Начисление налога на прибыль (ОСН) или налога при УСН (6% от выручки) за квартал
    if (isQuarterEnd) {
      final fromDate = SimDate(curDate.year, 1, 1);
      final stmt = generateIncomeStatement(
        enterprise.ledger,
        from: fromDate,
        to: curDate,
      );

      if (taxSettings.isUsn) {
        // При УСН (гл. 32 НК РБ): налог считается от валовой выручки с начала года.
        final grossRevenue = stmt.revenueNet;
        if (grossRevenue > Money.zero) {
          final totalUsnCumulative = grossRevenue.percentBp(
            taxSettings.usnRateBp,
          );
          final taxDue =
              totalUsnCumulative - enterprise.cumulativeYearlyIncomeTaxAccrued;
          if (taxDue > Money.zero) {
            final rateLabel = (taxSettings.usnRateBp / 100).toStringAsFixed(
              taxSettings.usnRateBp % 100 == 0 ? 0 : 1,
            );
            enterprise.ledger.post(
              date: curDate,
              debit: Account.a99,
              credit: Account.a68IncomeTax,
              amount: taxDue,
              description:
                  'Начисление налога при УСН ($rateLabel% от выручки) за ${curDate.month ~/ 3} квартал',
              tags: ['accrual', 'tax', 'usn_tax_accrual', 'income_tax_accrual'],
            );
            enterprise.cumulativeYearlyIncomeTaxAccrued =
                enterprise.cumulativeYearlyIncomeTaxAccrued + taxDue;
            enterprise.incomeTaxPayableForClosedPeriod =
                enterprise.incomeTaxPayableForClosedPeriod + taxDue;
          }
        }
        return;
      }

      var taxableProfit = stmt.profitBeforeTax;

      // Зачёт накопленных убытков прошлых лет (перенос убытка)
      if (taxSettings.lossCarryforward &&
          enterprise.accumulatedLossCarryforward > Money.zero) {
        if (taxableProfit > Money.zero) {
          final lossOffset =
              taxableProfit < enterprise.accumulatedLossCarryforward
              ? taxableProfit
              : enterprise.accumulatedLossCarryforward;
          taxableProfit = taxableProfit - lossOffset;
          // Фиксация списания в конце года (§4, F01)
          if (curDate.month == 12) {
            enterprise.accumulatedLossCarryforward =
                enterprise.accumulatedLossCarryforward - lossOffset;
          }
        }
      }

      // При убытке налоговая база равна 0, налог не начисляется
      if (taxableProfit > Money.zero) {
        final Money totalTaxCumulative;
        if (taxableProfit > taxSettings.incomeTaxHighThreshold) {
          final baseTax = taxSettings.incomeTaxHighThreshold.percentBp(
            taxSettings.incomeTaxRateBp,
          );
          final excessTax = (taxableProfit - taxSettings.incomeTaxHighThreshold)
              .percentBp(taxSettings.incomeTaxHighRateBp);
          totalTaxCumulative = baseTax + excessTax;
        } else {
          totalTaxCumulative = taxableProfit.percentBp(
            taxSettings.incomeTaxRateBp,
          );
        }

        final taxDue =
            totalTaxCumulative - enterprise.cumulativeYearlyIncomeTaxAccrued;
        if (taxDue > Money.zero) {
          enterprise.ledger.post(
            date: curDate,
            debit: Account.a99,
            credit: Account.a68IncomeTax,
            amount: taxDue,
            description:
                'Начисление налога на прибыль за ${curDate.month ~/ 3} квартал',
            tags: ['accrual', 'tax', 'income_tax_accrual'],
          );
          enterprise.cumulativeYearlyIncomeTaxAccrued =
              enterprise.cumulativeYearlyIncomeTaxAccrued + taxDue;
          enterprise.incomeTaxPayableForClosedPeriod =
              enterprise.incomeTaxPayableForClosedPeriod + taxDue;
        }
      }
    }
  }

  /// Сброс налоговой базы налога на прибыль в начале нового календарного года.
  void resetYearlyTaxBase(Enterprise enterprise) {
    enterprise.cumulativeYearlyIncomeTaxAccrued = Money.zero;
  }
}
