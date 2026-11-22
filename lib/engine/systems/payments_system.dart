import '../accounting/accounts.dart';
import '../formulas/investments.dart';
import '../model/enterprise.dart';
import '../model/obligation.dart';
import '../money.dart';
import 'base_system.dart';
import 'payroll_system.dart';
import 'tax_system.dart';

/// Подсистема 8: Платежи по календарю (аренда, коммунальные, поставщики, зарплата, налоги, кредит).
class PaymentsSystem implements SimulationSubsystem {
  const PaymentsSystem();

  @override
  String get name => 'Payments';

  @override
  void step(Enterprise enterprise, int dayIndex, int seed) {
    // 0. Погашение ранее возникших просроченных обязательств при наличии денег
    _processOverdueObligations(enterprise);

    // 1. Выплаты по заработной плате (аванс 20-го, расчет и налоги 5-го) (§5, T24)
    const PayrollSystem().processPayments(enterprise, dayIndex, seed);

    // 2. Уплата НДС и налога на прибыль 22-го числа (§3, §4, T25)
    const TaxSystem().processPayments(enterprise, dayIndex, seed);

    // 3. Оплата поставщикам по наступившим срокам оплаты (§2, §11.3)
    _processSupplierPayments(enterprise);

    // 4. Оплата переменной электроэнергии 15-го числа (§11.2, F01)
    _processVariableElectricityPayment(enterprise);

    // 5. Регулярные постоянные расходы по календарю (§11.6, T27)
    _processFixedExpenses(enterprise);

    // 6. Аннуитетный платёж по кредиту 5-го числа (§11.7, T27)
    _processLoanPayment(enterprise);
  }

  /// Погашает ранее возникшие просроченные обязательства при появлении свободных денег.
  void _processOverdueObligations(Enterprise enterprise) {
    if (enterprise.availableCash <= Money.zero) return;

    for (final ob in enterprise.obligations) {
      if (ob.isFullyPaid) continue;
      if (enterprise.availableCash <= Money.zero) break;

      final toPay = enterprise.availableCash >= ob.remainingAmount
          ? ob.remainingAmount
          : enterprise.availableCash;

      if (toPay > Money.zero) {
        final debit = ob.id.startsWith('electricity_')
            ? Account.a76
            : switch (ob.type) {
                ObligationType.payrollSalary ||
                ObligationType.payrollAdvance => Account.a70,
                ObligationType.payrollIncomeTax => Account.a68Pit,
                ObligationType.payrollFszn => Account.a69,
                ObligationType.payrollInsurance => Account.a76Insurance,
                ObligationType.vatTax => Account.a68Vat,
                ObligationType.profitTax => Account.a68IncomeTax,
                ObligationType.loanAnnuity => Account.a67,
                ObligationType.supplierOrder => Account.a60,
                _ => Account.a60,
              };

        enterprise.ledger.post(
          date: enterprise.currentDate,
          debit: debit,
          credit: Account.a51,
          amount: toPay,
          description: 'Погашение обязательства: ${ob.description}',
          tags: ['overdue_payment', ob.id],
        );
        ob.paidAmount = ob.paidAmount + toPay;
        if (ob.isFullyPaid) {
          ob.isOverdue = false;
          ob.daysOverdue = 0;
        }
      }
    }
  }

  /// Оплата поставщикам сырья с контролем платёжеспособности (§11.3, T21, T28).
  void _processSupplierPayments(Enterprise enterprise) {
    for (final order in enterprise.orders) {
      if (!order.isPaid &&
          order.paymentDueDate.compareTo(enterprise.currentDate) <= 0) {
        final material = enterprise.preset.materials.firstWhere(
          (m) => m.id == order.materialId,
        );

        if (enterprise.availableCash >= order.totalCostGross) {
          order.isPaid = true;
          enterprise.ledger.post(
            date: enterprise.currentDate,
            debit: Account.a60,
            credit: Account.a51,
            amount: order.totalCostGross,
            description: 'Оплата поставщику: ${material.name}',
            tags: ['payment', 'supplier', order.materialId],
          );
        } else {
          final obId = 'order_${order.id}';
          if (!enterprise.obligations.any((o) => o.id == obId)) {
            enterprise.obligations.add(
              Obligation(
                id: obId,
                description: 'Оплата поставщику: ${material.name}',
                type: ObligationType.supplierOrder,
                dueDate: order.paymentDueDate,
                originalAmount: order.totalCostGross,
              ),
            );
          }
        }
      }
    }
  }

  /// Оплата накопленной переменной электроэнергии 15-го числа (§11.2, F01).
  void _processVariableElectricityPayment(Enterprise enterprise) {
    if (enterprise.currentDate.day != 15) return;
    if (enterprise.payableVariableElectricity <= Money.zero) return;

    final toPay = enterprise.payableVariableElectricity;
    if (enterprise.availableCash >= toPay) {
      enterprise.ledger.post(
        date: enterprise.currentDate,
        debit: Account.a76,
        credit: Account.a51,
        amount: toPay,
        description: 'Оплата переменной электроэнергии за прошлый месяц',
        tags: ['payment', 'electricity', 'variable_electricity'],
      );
    } else {
      final obId =
          'electricity_${enterprise.currentDate.year}_${enterprise.currentDate.month}';
      if (!enterprise.obligations.any((o) => o.id == obId)) {
        enterprise.obligations.add(
          Obligation(
            id: obId,
            description: 'Оплата переменной электроэнергии',
            type: ObligationType.utilities,
            dueDate: enterprise.currentDate,
            originalAmount: toPay,
          ),
        );
      }
    }
    enterprise.payableVariableElectricity = Money.zero;
  }

  /// Регулярные ежемесячные постоянные расходы (§11.6):
  /// - Аренда: 3 500 Br с НДС (предоплата 5-го)
  /// - Маркетинг: 300 Br (1-го)
  /// - Бухгалтерия: 700 Br (10-го)
  /// - Связь, ПО: 480 Br с НДС (10-го)
  /// - Коммунальные: 1 320 Br с НДС (15-го)
  /// - Плановое ТО: 200 Br (20-го)
  void _processFixedExpenses(Enterprise enterprise) {
    if (!enterprise.areFixedExpensesEnabled) return;

    for (final exp in enterprise.preset.fixedExpenses) {
      if (enterprise.currentDate.day == exp.paymentDueDay) {
        final isMarketing = exp.name.toLowerCase().contains('маркетинг');
        final isRent =
            exp.name.toLowerCase().contains('аренда') ||
            exp.name.toLowerCase().contains('rent');
        final isUtilities =
            exp.name.toLowerCase().contains('коммунал') ||
            exp.name.toLowerCase().contains('utilities');
        final debitAccount = isMarketing ? Account.a44 : Account.a26;

        var amountGross = exp.amountGross;
        // Применяем инфляцию и тарифные модификаторы к аренде и коммунальным (§1, §10, F03)
        if (isRent) {
          final rentMult =
              (enterprise.tariffMultipliers['rent'] ??
                  enterprise.tariffMultipliers['all'] ??
                  1.0) *
              enterprise.inflationMultiplier;
          amountGross = amountGross.multiplyRate(rentMult);
        } else if (isUtilities) {
          final utilMult =
              (enterprise.tariffMultipliers['utilities'] ??
                  enterprise.tariffMultipliers['all'] ??
                  1.0) *
              enterprise.inflationMultiplier;
          amountGross = amountGross.multiplyRate(utilMult);
        }

        final isVatEnabled = enterprise.settings.tax.isVatEnabled;
        // Начисление затрат и НДС на счёте 60
        if (isVatEnabled && exp.vatRateBp > 0) {
          final vat = amountGross.vatFromGross(exp.vatRateBp);
          final net = amountGross - vat;

          enterprise.ledger.post(
            date: enterprise.currentDate,
            debit: debitAccount,
            credit: Account.a60,
            amount: net,
            description: '${exp.name}: затраты',
            tags: ['fixed_expense', exp.name],
          );
          enterprise.ledger.post(
            date: enterprise.currentDate,
            debit: Account.a18,
            credit: Account.a60,
            amount: vat,
            description: 'НДС: ${exp.name}',
            tags: ['fixed_expense', 'vat', exp.name],
          );
        } else {
          enterprise.ledger.post(
            date: enterprise.currentDate,
            debit: debitAccount,
            credit: Account.a60,
            amount: amountGross,
            description: '${exp.name}: затраты',
            tags: ['fixed_expense', exp.name],
          );
        }

        // Оплата с расчётного счёта при наличии средств
        if (enterprise.availableCash >= amountGross) {
          enterprise.ledger.post(
            date: enterprise.currentDate,
            debit: Account.a60,
            credit: Account.a51,
            amount: amountGross,
            description: 'Оплата: ${exp.name}',
            tags: ['fixed_expense', 'payment', exp.name],
          );
        } else {
          // Денег не хватило — регистрируем обязательство
          final obType = exp.name.toLowerCase().contains('аренда')
              ? ObligationType.rent
              : (isMarketing
                    ? ObligationType.marketing
                    : (exp.name.toLowerCase().contains('бухгалтерия')
                          ? ObligationType.accountingService
                          : (exp.name.toLowerCase().contains('коммунальные')
                                ? ObligationType.utilities
                                : (exp.name.toLowerCase().contains('то')
                                      ? ObligationType.maintenance
                                      : ObligationType.telecomAndSoftware))));

          final obId =
              'fixed_${exp.name}_${enterprise.currentDate.year}_${enterprise.currentDate.month}';
          if (!enterprise.obligations.any((o) => o.id == obId)) {
            enterprise.obligations.add(
              Obligation(
                id: obId,
                description: exp.name,
                type: obType,
                dueDate: enterprise.currentDate,
                originalAmount: amountGross,
              ),
            );
          }
        }
      }
    }
  }

  /// Погашение кредита аннуитетными платежами 5-го числа (§11.7, T27).
  void _processLoanPayment(Enterprise enterprise) {
    if (enterprise.currentDate.day != 5) return;

    final scheduleResult = annuityLoanSchedule(
      principal: enterprise.preset.loanAmount,
      annualInterestRate: enterprise.preset.loanAnnualRate,
      termMonths: enterprise.preset.loanTermMonths,
    );
    if (scheduleResult.isUndefined) return;
    final schedule = scheduleResult.valueOrThrow;

    if (enterprise.loanPaymentsMade >= schedule.length) return;

    final item = schedule[enterprise.loanPaymentsMade];
    final totalPayment = item.interest + item.principalPaid;

    if (enterprise.availableCash >= totalPayment) {
      enterprise.loanPaymentsMade++;
      enterprise.loanPrincipal = item.remainingDebt;
      enterprise.accumulatedLoanPrincipalRepaid += item.principalPaid;
      enterprise.accumulatedLoanInterest += item.interest;

      // Проводки платежа по кредиту (§11.7):
      // 1. Уплата процентов (Дт 91.Проценты Кт 51)
      // 2. Погашение основного долга (Дт 67 Кт 51)
      if (item.interest > Money.zero) {
        enterprise.ledger.post(
          date: enterprise.currentDate,
          debit: Account.a91Interest,
          credit: Account.a51,
          amount: item.interest,
          description:
              'Уплата процентов по кредиту (платёж #${enterprise.loanPaymentsMade})',
          tags: ['loan', 'interest', 'annuity'],
        );
      }
      if (item.principalPaid > Money.zero) {
        enterprise.ledger.post(
          date: enterprise.currentDate,
          debit: Account.a67,
          credit: Account.a51,
          amount: item.principalPaid,
          description:
              'Погашение основного долга по кредиту (платёж #${enterprise.loanPaymentsMade})',
          tags: ['loan', 'principal', 'annuity'],
        );
      }
    } else {
      // Недостаточно денег для аннуитета — регистрируем обязательство
      final obId =
          'loan_annuity_${enterprise.currentDate.year}_${enterprise.currentDate.month}';
      if (!enterprise.obligations.any((o) => o.id == obId)) {
        enterprise.obligations.add(
          Obligation(
            id: obId,
            description:
                'Аннуитетный платёж по кредиту #${enterprise.loanPaymentsMade + 1}',
            type: ObligationType.loanAnnuity,
            dueDate: enterprise.currentDate,
            originalAmount: totalPayment,
            metadata: {
              'interest': item.interest.kopecks,
              'principal': item.principalPaid.kopecks,
            },
          ),
        );
      }
    }
  }
}
