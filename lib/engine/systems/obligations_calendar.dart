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
  static List<Obligation> getScheduledObligationsForDate(
    Enterprise enterprise,
    SimDate date,
  ) {
    final list = <Obligation>[];

    // 1. Постоянные ежемесячные расходы (§11.6)
    if (enterprise.areFixedExpensesEnabled) {
      if (date.day == 1) {
        list.add(
          Obligation(
            id: 'marketing_${date.year}_${date.month}',
            description: 'Расходы на маркетинг',
            type: ObligationType.marketing,
            dueDate: date,
            originalAmount: const Money(30000), // 300.00 Br
          ),
        );
      } else if (date.day == 5) {
        list.add(
          Obligation(
            id: 'rent_${date.year}_${date.month}',
            description: 'Аренда 100 м²',
            type: ObligationType.rent,
            dueDate: date,
            originalAmount: const Money(350000), // 3 500.00 Br
          ),
        );
      } else if (date.day == 10) {
        list.add(
          Obligation(
            id: 'accounting_${date.year}_${date.month}',
            description: 'Бухгалтерия на аутсорсе',
            type: ObligationType.accountingService,
            dueDate: date,
            originalAmount: const Money(70000), // 700.00 Br
          ),
        );
        list.add(
          Obligation(
            id: 'telecom_${date.year}_${date.month}',
            description: 'Связь, касса, ПО, санобработка',
            type: ObligationType.telecomAndSoftware,
            dueDate: date,
            originalAmount: const Money(48000), // 480.00 Br
          ),
        );
      } else if (date.day == 15) {
        list.add(
          Obligation(
            id: 'utilities_${date.year}_${date.month}',
            description: 'Коммунальные + базовая электроэнергия',
            type: ObligationType.utilities,
            dueDate: date,
            originalAmount: const Money(132000), // 1 320.00 Br
          ),
        );
      } else if (date.day == 20) {
        list.add(
          Obligation(
            id: 'maintenance_${date.year}_${date.month}',
            description: 'Плановое ТО оборудования',
            type: ObligationType.maintenance,
            dueDate: date,
            originalAmount: const Money(20000), // 200.00 Br
          ),
        );
      }
    }

    // 2. Аннуитетный платёж по кредиту 5-го числа (§11.7)
    if (date.day == 5 && enterprise.loanPrincipal > Money.zero) {
      list.add(
        Obligation(
          id: 'loan_annuity_${date.year}_${date.month}',
          description: 'Аннуитетный платёж по кредиту',
          type: ObligationType.loanAnnuity,
          dueDate: date,
          originalAmount: const Money(102533), // 1 025.33 Br
        ),
      );
    }

    // 3. Выплаты по оплате труда и налогам (§5, §11.5)
    if (date.day == 20) {
      // Аванс 40% от ФОТ (11 400 * 0.4 = 4 560 Br)
      list.add(
        Obligation(
          id: 'payroll_advance_${date.year}_${date.month}',
          description: 'Аванс по заработной плате (40%)',
          type: ObligationType.payrollAdvance,
          dueDate: date,
          originalAmount: const Money(456000), // 4 560.00 Br
        ),
      );
    } else if (date.day == 5) {
      // Окончательный расчёт за предыдущий месяц:
      // Зарплата на руки: 5 244 Br
      // Подоходный: 1 482 Br
      // ФСЗН: 3 990 Br
      // Белгосстрах: 68.40 Br
      list.add(
        Obligation(
          id: 'payroll_salary_${date.year}_${date.month}',
          description: 'Заработная плата (окончательный расчёт)',
          type: ObligationType.payrollSalary,
          dueDate: date,
          originalAmount: const Money(524400), // 5 244.00 Br
        ),
      );
      list.add(
        Obligation(
          id: 'payroll_pit_${date.year}_${date.month}',
          description: 'Подоходный налог с заработной платы',
          type: ObligationType.payrollIncomeTax,
          dueDate: date,
          originalAmount: const Money(148200), // 1 482.00 Br
        ),
      );
      list.add(
        Obligation(
          id: 'payroll_fszn_${date.year}_${date.month}',
          description: 'Взносы в ФСЗН (34% + 1%)',
          type: ObligationType.payrollFszn,
          dueDate: date,
          originalAmount: const Money(399000), // 3 990.00 Br
        ),
      );
      list.add(
        Obligation(
          id: 'payroll_insurance_${date.year}_${date.month}',
          description: 'Страховые взносы в Белгосстрах (0,6%)',
          type: ObligationType.payrollInsurance,
          dueDate: date,
          originalAmount: const Money(6840), // 68.40 Br
        ),
      );
    }

    // 4. Поставки сырья (заказы с наступившим сроком оплаты)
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
  }) {
    final startingCash = enterprise.ledger.getBalance(Account.a51).netAmount;
    final dailyFlows = <({Money inflow, Money outflow})>[];

    // Оценка среднедневного чистого поступления денег
    // (по умолчанию опорная выручка пресета за вычетом эквайринга ≈ 1 240.83 Br)
    final dailyInflow =
        expectedDailyInflow ??
        (enterprise.dailySales.values.every((v) => v == 0) &&
                enterprise.dayIndex == 0
            ? const Money(124083)
            : const Money(124083));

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
