import '../accounting/accounts.dart';
import '../calendar.dart';
import '../formulas/liquidity.dart';
import '../model/enterprise.dart';
import '../model/obligation.dart';
import '../money.dart';

/// Календарь финансовых обязательств предприятия и построение прогноза ликвидности (F214).
class ObligationsCalendar {
  const ObligationsCalendar();

  /// Возвращает список плановых обязательств предприятия на конкретную дату [date].
  ///
  /// При [forCashForecast] = `true` для стартового месяца симуляции не добавляет
  /// фиктивный окончательный расчёт зарплаты 5-го числа, если за предыдущий месяц
  /// начислений на счетах 70/68/69/76 не было.
  static List<Obligation> getScheduledObligationsForDate(
    Enterprise enterprise,
    SimDate date, {
    bool forCashForecast = false,
  }) {
    final list = <Obligation>[];

    // 1. Постоянные ежемесячные расходы (§11.6, F04)
    if (enterprise.areFixedExpensesEnabled) {
      for (final exp in enterprise.preset.fixedExpenses) {
        if (date.day == exp.paymentDueDay) {
          final isMaintenance = exp.name.toLowerCase().contains('то');
          if (isMaintenance &&
              !(enterprise.equipmentMaintenanceEnabled['all'] ?? true)) {
            continue;
          }

          var amountGross = exp.amountGross;
          final isRent =
              exp.name.toLowerCase().contains('аренда') ||
              exp.name.toLowerCase().contains('rent');
          final isUtilities =
              exp.name.toLowerCase().contains('коммунал') ||
              exp.name.toLowerCase().contains('utilities');

          if (isRent) {
            final rentMult =
                (enterprise.tariffMultipliers['rent'] ??
                enterprise.tariffMultipliers['all'] ??
                1.0);
            amountGross = amountGross.multiplyRate(rentMult);
          } else if (isUtilities) {
            final utilMult =
                (enterprise.tariffMultipliers['utilities'] ??
                    enterprise.tariffMultipliers['all'] ??
                    1.0) *
                enterprise.inflationMultiplier;
            amountGross = amountGross.multiplyRate(utilMult);
          }

          final obType = isRent
              ? ObligationType.rent
              : (exp.name.toLowerCase().contains('маркетинг')
                    ? ObligationType.marketing
                    : (exp.name.toLowerCase().contains('бухгалтерия')
                          ? ObligationType.accountingService
                          : (isUtilities
                                ? ObligationType.utilities
                                : (isMaintenance
                                      ? ObligationType.maintenance
                                      : ObligationType.telecomAndSoftware))));

          final desc = exp.name.toLowerCase().contains('маркетинг')
              ? 'Расходы на маркетинг'
              : exp.name;

          list.add(
            Obligation(
              id: '${obType.name}_${date.year}_${date.month}',
              description: desc,
              type: obType,
              dueDate: date,
              originalAmount: amountGross,
            ),
          );
        }
      }
    }

    // 2. Аннуитетные платежи по кредитам 5-го числа (§11.7, F04)
    for (final loan in enterprise.loans) {
      if (date.day == loan.paymentDay &&
          loan.remainingPrincipal > Money.zero &&
          loan.remainingMonths > 0) {
        final loanDesc = enterprise.loans.length > 1
            ? 'Аннуитетный платёж по кредиту (${loan.id})'
            : 'Аннуитетный платёж по кредиту';
        list.add(
          Obligation(
            id: 'loan_annuity_${loan.id}_${date.year}_${date.month}',
            description: loanDesc,
            type: ObligationType.loanAnnuity,
            dueDate: date,
            originalAmount: loan.monthlyAnnuity,
            metadata: {'loanId': loan.id, 'accountCode': loan.accountCode},
          ),
        );
      }
    }

    // 3. Выплаты по оплате труда и налогам (§5, §11.5, F04)
    final totalFOT = enterprise.employees.fold<Money>(
      Money.zero,
      (sum, e) => sum + e.monthlySalary,
    );

    if (date.day == 20) {
      // Аванс по заработной плате: advanceShare * ФОТ
      final advanceShare = enterprise.settings.payroll.advanceShare;
      final advanceAmount = totalFOT.multiplyRate(advanceShare);
      if (advanceAmount > Money.zero) {
        list.add(
          Obligation(
            id: 'payroll_advance_${date.year}_${date.month}',
            description:
                'Аванс по заработной плате (${(advanceShare * 100).round()}%)',
            type: ObligationType.payrollAdvance,
            dueDate: date,
            originalAmount: advanceAmount,
          ),
        );
      }
    } else if (date.day == 5) {
      // Окончательный расчёт за предыдущий месяц:
      // Проверяем реальные кредитовые сальдо счетов 70, 68.Подоходный, 69, 76.Белгосстрах
      final bal70 = enterprise.ledger.getBalance(Account.a70);
      final net70 = bal70.credit - bal70.debit;
      final balPit = enterprise.ledger.getBalance(Account.a68Pit);
      final netPit = balPit.credit - balPit.debit;
      final balFszn = enterprise.ledger.getBalance(Account.a69);
      final netFszn = balFszn.credit - balFszn.debit;
      final balIns = enterprise.ledger.getBalance(Account.a76Insurance);
      final netIns = balIns.credit - balIns.debit;

      final isCurrentOrPastMonth =
          date.year == enterprise.currentDate.year &&
          date.month == enterprise.currentDate.month;
      final isStartMonthWithoutAccruals =
          forCashForecast &&
          date.year == enterprise.preset.startDate.year &&
          date.month == enterprise.preset.startDate.month &&
          net70 <= Money.zero &&
          netPit <= Money.zero &&
          netFszn <= Money.zero &&
          netIns <= Money.zero;

      if (!isStartMonthWithoutAccruals) {
        final salaryToHand = (isCurrentOrPastMonth && net70 > Money.zero)
            ? net70
            : totalFOT.multiplyRate(0.46);
        final pitAmount = (isCurrentOrPastMonth && netPit > Money.zero)
            ? netPit
            : totalFOT.multiplyRate(0.13);
        final fsznAmount = (isCurrentOrPastMonth && netFszn > Money.zero)
            ? netFszn
            : totalFOT.multiplyRate(0.35);
        final insAmount = (isCurrentOrPastMonth && netIns > Money.zero)
            ? netIns
            : totalFOT.multiplyRate(0.006);

        if (salaryToHand > Money.zero) {
          list.add(
            Obligation(
              id: 'payroll_salary_${date.year}_${date.month}',
              description: 'Заработная плата (окончательный расчёт)',
              type: ObligationType.payrollSalary,
              dueDate: date,
              originalAmount: salaryToHand,
            ),
          );
        }
        if (pitAmount > Money.zero) {
          list.add(
            Obligation(
              id: 'payroll_pit_${date.year}_${date.month}',
              description: 'Подоходный налог с заработной платы',
              type: ObligationType.payrollIncomeTax,
              dueDate: date,
              originalAmount: pitAmount,
            ),
          );
        }
        if (fsznAmount > Money.zero) {
          list.add(
            Obligation(
              id: 'payroll_fszn_${date.year}_${date.month}',
              description: 'Взносы в ФСЗН (34% + 1%)',
              type: ObligationType.payrollFszn,
              dueDate: date,
              originalAmount: fsznAmount,
            ),
          );
        }
        if (insAmount > Money.zero) {
          list.add(
            Obligation(
              id: 'payroll_insurance_${date.year}_${date.month}',
              description: 'Страховые взносы в Белгосстрах (0,6%)',
              type: ObligationType.payrollInsurance,
              dueDate: date,
              originalAmount: insAmount,
            ),
          );
        }
      }
    }

    // 4. Налоги за закрытый период 22-го числа (§3, §4, F01, F04)
    if (date.day == 22) {
      if (enterprise.vatPayableForClosedPeriod > Money.zero) {
        list.add(
          Obligation(
            id: 'tax_vat_${date.year}_${date.month}',
            description: 'Уплата НДС в бюджет за закрытый период',
            type: ObligationType.vatTax,
            dueDate: date,
            originalAmount: enterprise.vatPayableForClosedPeriod,
          ),
        );
      }
      if (enterprise.incomeTaxPayableForClosedPeriod > Money.zero) {
        list.add(
          Obligation(
            id: 'tax_profit_${date.year}_${date.month}',
            description: 'Уплата налога на прибыль за закрытый квартал',
            type: ObligationType.profitTax,
            dueDate: date,
            originalAmount: enterprise.incomeTaxPayableForClosedPeriod,
          ),
        );
      }
    }

    // 5. Поставки сырья (заказы с наступившим сроком оплаты)
    for (final order in enterprise.orders) {
      if (!order.isPaid && order.paymentDueDate == date) {
        list.add(
          Obligation(
            id: 'order_${order.id}',
            description: 'Оплата поставщику сырья (${order.materialId})',
            type: ObligationType.supplierOrder,
            dueDate: date,
            originalAmount: order.totalCostGross,
            metadata: {'orderId': order.id, 'materialId': order.materialId},
          ),
        );
      }
    }

    return list;
  }

  /// Рассчитывает 30-дневный прогноз кассовых разрывов (F214, FORMULAS_AUDIT Контрпример №2).
  ///
  /// Для каждого дня $t \in [1 \dots horizonDays]$ суммирует ожидаемые входящие потоки
  /// (выручка от продаж и инкассация эквайринга) и исходящие потоки обязательств
  /// (аренда, ФОТ, налоги, кредит, поставщики, просроченная задолженность).
  static CashGapForecast computeForecast(
    Enterprise enterprise, {
    int horizonDays = 30,
    Money? expectedDailyInflow,
    bool forCashForecast = false,
  }) {
    final startingCash = enterprise.ledger.getBalance(Account.a51).netAmount;
    final dailyFlows = <({Money inflow, Money outflow})>[];

    // Оценка среднедневного чистого поступления денег
    final dailyInflow =
        expectedDailyInflow ??
        () {
          var estGross = Money.zero;
          var estMatCostGross = Money.zero;
          for (final p in enterprise.preset.products) {
            final price = enterprise.retailPrices[p.id] ?? p.retailPriceWithVat;
            final baseDemand = p.baseDemandDaily;
            final demandMult =
                (enterprise.demandMultipliers[p.id] ??
                    enterprise.demandMultipliers['all'] ??
                    1.0) *
                enterprise.reputationCoeff;
            final units = (baseDemand * demandMult).round();
            estGross += price * units;
            if (forCashForecast && units > 0) {
              final norms =
                  enterprise.preset.consumptionNorms[p.id] ?? const {};
              for (final entry in norms.entries) {
                if (entry.value <= 0) continue;
                final mat = enterprise.preset.materials
                    .where((m) => m.id == entry.key)
                    .firstOrNull;
                if (mat == null) continue;
                final unitGross = enterprise.settings.tax.isVatEnabled
                    ? mat.priceNet + mat.priceNet.percentBp(mat.vatRateBp)
                    : mat.priceNet;
                estMatCostGross += Money(
                  (units * entry.value * unitGross.kopecks).round(),
                );
              }
            }
          }
          final acquiringDeduction = estGross.percentBp(120);
          final afterAcq = estGross > acquiringDeduction
              ? estGross - acquiringDeduction
              : estGross;
          if (!forCashForecast) return afterAcq;
          return afterAcq > estMatCostGross
              ? afterAcq - estMatCostGross
              : Money.zero;
        }();

    // Накопленная просроченная задолженность, подлежащая немедленному погашению
    var overdueCatchUp = Money.zero;
    for (final ob in enterprise.obligations) {
      if (!ob.isFullyPaid && ob.isOverdue) {
        overdueCatchUp = overdueCatchUp + ob.remainingAmount;
      }
    }

    // Деньги в пути (эквайринг со счёта 57, зачисляемый завтра)
    final pendingCardCash = enterprise.ledger.getBalance(Account.a57).netAmount;

    for (var d = 1; d <= horizonDays; d++) {
      final forecastDate = enterprise.currentDate.addDays(d);

      // Входящий поток:
      // В день 1 зачисляется эквайринг за вчера со счета 57 (минус комиссия 1.6%)
      // плюс наличные сегодняшнего дня; в остальные дни — плановая чистая выручка.
      Money inflow;
      if (d == 1) {
        final fee = pendingCardCash.percentBp(160);
        final netCard = pendingCardCash > fee
            ? pendingCardCash - fee
            : Money.zero;
        inflow = netCard + dailyInflow.percentBp(2500); // 25% наличные
      } else {
        inflow = dailyInflow;
      }

      // Исходящий поток: плановые обязательства на дату forecastDate
      final scheduled = getScheduledObligationsForDate(
        enterprise,
        forecastDate,
        forCashForecast: forCashForecast,
      );
      var outflow = Money.zero;
      for (final ob in scheduled) {
        outflow = outflow + ob.originalAmount;
      }

      // В день 1 добавляем непогашенную просрочку
      if (d == 1) {
        outflow = outflow + overdueCatchUp;
      }

      dailyFlows.add((inflow: inflow, outflow: outflow));
    }

    return forecastCashGap(
      startingCash: startingCash,
      dailyCashFlows: dailyFlows,
    );
  }
}
