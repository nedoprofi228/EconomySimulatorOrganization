import '../accounting/accounts.dart';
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

    // 3.1. Санкции поставщиков при просрочке оплаты > 3 дней (§3.5)
    if (enterprise.settings.realism.perishableMaterials) {
      _checkSupplierPrepayPenalties(enterprise, dayIndex);
    }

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
        if (ob.type == ObligationType.loanAnnuity) {
          final loanId = ob.metadata?['loanId'] as String?;
          final interest = Money(ob.metadata?['interest'] as int? ?? 0);
          final accCode = ob.metadata?['accountCode'] as String? ?? '67';
          final creditAccount = accCode == '66' ? Account.a66 : Account.a67;

          final interestToPay = toPay >= interest ? interest : toPay;
          final principalToPay = toPay - interestToPay;

          if (interestToPay > Money.zero) {
            enterprise.ledger.post(
              date: enterprise.currentDate,
              debit: Account.a91Interest,
              credit: Account.a51,
              amount: interestToPay,
              description:
                  'Погашение просроченных процентов по кредиту (${ob.id})',
              tags: ['loan', 'interest', 'overdue_payment', ob.id],
            );
          }
          if (principalToPay > Money.zero) {
            enterprise.ledger.post(
              date: enterprise.currentDate,
              debit: creditAccount,
              credit: Account.a51,
              amount: principalToPay,
              description:
                  'Погашение просроченного основного долга по кредиту (${ob.id})',
              tags: ['loan', 'principal', 'overdue_payment', ob.id],
            );
          }

          // Обновляем остаток кредита
          for (final loan in enterprise.loans) {
            if (loan.id == loanId || enterprise.loans.length == 1) {
              loan.remainingPrincipal -= principalToPay;
              if (loan.remainingPrincipal <= Money.zero) {
                loan.remainingPrincipal = Money.zero;
                loan.remainingMonths = 0;
                loan.monthlyAnnuity = Money.zero;
              }
              break;
            }
          }
          enterprise.accumulatedLoanPrincipalRepaid += principalToPay;
          enterprise.accumulatedLoanInterest += interestToPay;

          ob.paidAmount = ob.paidAmount + toPay;
          if (ob.isFullyPaid) {
            ob.isOverdue = false;
            ob.daysOverdue = 0;
          }
          continue;
        }

        final debit =
            (ob.id.startsWith('electricity_') ||
                ob.id.startsWith('hire_recruitment_'))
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
          if (ob.type == ObligationType.supplierOrder) {
            for (final order in enterprise.orders) {
              if ('order_${order.id}' == ob.id) {
                order.isPaid = true;
                break;
              }
            }
          }
        }
      }
    }
  }

  /// Оплата поставщикам сырья с контролем платёжеспособности (§11.3, T21, T28).
  void _processSupplierPayments(Enterprise enterprise) {
    for (final order in enterprise.orders) {
      if (!order.isPaid &&
          order.paymentDueDate.compareTo(enterprise.currentDate) <= 0) {
        if (enterprise.obligations.any((o) => o.id == 'order_${order.id}')) {
          continue;
        }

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
                metadata: {'orderId': order.id, 'materialId': order.materialId},
              ),
            );
          }
        }
      }
    }
  }

  void _checkSupplierPrepayPenalties(Enterprise enterprise, int dayIndex) {
    for (final ob in enterprise.obligations) {
      if (ob.isFullyPaid || ob.type != ObligationType.supplierOrder) continue;
      final daysOverdue = enterprise.currentDate.dayIndex - ob.dueDate.dayIndex;
      if (daysOverdue > 3) {
        var matId = ob.metadata?['materialId'] as String?;
        if (matId == null && ob.id.startsWith('order_')) {
          final order = enterprise.orders
              .where((o) => 'order_${o.id}' == ob.id)
              .firstOrNull;
          matId = order?.materialId;
        }
        if (matId != null) {
          final currentUntil =
              enterprise.supplierPrepayPenaltyUntilDay[matId] ?? -1;
          final targetUntil = dayIndex + 30;
          if (targetUntil > currentUntil) {
            enterprise.supplierPrepayPenaltyUntilDay[matId] = targetUntil;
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
        if (exp.name.toLowerCase().contains('то') &&
            !(enterprise.equipmentMaintenanceEnabled['all'] ?? true)) {
          continue; // Пропускаем ТО при отключенном обслуживании (F05)
        }
        final isMarketing = exp.name.toLowerCase().contains('маркетинг');
        final isRent =
            exp.name.toLowerCase().contains('аренда') ||
            exp.name.toLowerCase().contains('rent');
        final isUtilities =
            exp.name.toLowerCase().contains('коммунал') ||
            exp.name.toLowerCase().contains('utilities');
        final debitAccount = isMarketing ? Account.a44 : Account.a26;

        var amountGross = exp.amountGross;
        // Применяем инфляцию и тарифные модификаторы (§1, §10, F03, F11)
        if (isRent) {
          if (enterprise.isHqOwned) {
            continue; // Собственное головное помещение: базовая аренда = 0
          }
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

        final isVatEnabled = enterprise.settings.tax.effectiveVatEnabled;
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

    // Обработка дополнительных регулярных расходов из событий (F05)
    for (final exp in enterprise.extraRecurringExpenses) {
      if (enterprise.currentDate.day == exp.dayOfMonth) {
        final isMarketing =
            exp.category.toLowerCase().contains('маркетинг') ||
            exp.category.toLowerCase().contains('marketing');
        final debitAccount = isMarketing ? Account.a44 : Account.a26;
        final isVatEnabled = enterprise.settings.tax.effectiveVatEnabled;

        if (isVatEnabled && exp.vatRateBp > 0) {
          final vat = exp.amountPerMonth.vatFromGross(exp.vatRateBp);
          final net = exp.amountPerMonth - vat;

          enterprise.ledger.post(
            date: enterprise.currentDate,
            debit: debitAccount,
            credit: Account.a60,
            amount: net,
            description: '${exp.category}: регулярные затраты',
            tags: ['fixed_expense', exp.category],
          );
          enterprise.ledger.post(
            date: enterprise.currentDate,
            debit: Account.a18,
            credit: Account.a60,
            amount: vat,
            description: 'НДС: ${exp.category}',
            tags: ['fixed_expense', 'vat', exp.category],
          );
        } else {
          enterprise.ledger.post(
            date: enterprise.currentDate,
            debit: debitAccount,
            credit: Account.a60,
            amount: exp.amountPerMonth,
            description: '${exp.category}: регулярные затраты',
            tags: ['fixed_expense', exp.category],
          );
        }

        if (enterprise.availableCash >= exp.amountPerMonth) {
          enterprise.ledger.post(
            date: enterprise.currentDate,
            debit: Account.a60,
            credit: Account.a51,
            amount: exp.amountPerMonth,
            description: 'Оплата: ${exp.category}',
            tags: ['payment', 'fixed_expense', exp.category],
          );
        } else {
          final obId =
              'extra_${exp.category}_${enterprise.currentDate.year}_${enterprise.currentDate.month}';
          if (!enterprise.obligations.any((o) => o.id == obId)) {
            enterprise.obligations.add(
              Obligation(
                id: obId,
                description: exp.category,
                type: ObligationType.custom,
                dueDate: enterprise.currentDate,
                originalAmount: exp.amountPerMonth,
              ),
            );
          }
        }
      }
    }

    // Дополнительная аренда расширенных площадей и филиалов (5-го числа)
    if (enterprise.currentDate.day == 5) {
      final extraRentBase = enterprise.totalExtraMonthlyRentGross;
      if (extraRentBase > Money.zero) {
        final rentMult =
            enterprise.tariffMultipliers['rent'] ??
            enterprise.tariffMultipliers['all'] ??
            1.0;
        final amountGross = extraRentBase.multiplyRate(rentMult);
        _postAndPayExpansionFixedExpense(
          enterprise: enterprise,
          name: 'Аренда расширенных площадей и филиалов',
          amountGross: amountGross,
          obType: ObligationType.rent,
          obIdPrefix: 'expansion_rent',
        );
      }
    }

    // Дополнительная коммуналка расширенных площадей и филиалов (15-го числа)
    if (enterprise.currentDate.day == 15) {
      final extraUtilBase = enterprise.totalExtraMonthlyUtilitiesGross;
      if (extraUtilBase > Money.zero) {
        final utilMult =
            (enterprise.tariffMultipliers['utilities'] ??
                enterprise.tariffMultipliers['all'] ??
                1.0) *
            enterprise.inflationMultiplier;
        final amountGross = extraUtilBase.multiplyRate(utilMult);
        _postAndPayExpansionFixedExpense(
          enterprise: enterprise,
          name: 'Коммунальные услуги филиалов и расширений',
          amountGross: amountGross,
          obType: ObligationType.utilities,
          obIdPrefix: 'expansion_utilities',
        );
      }
    }
  }

  void _postAndPayExpansionFixedExpense({
    required Enterprise enterprise,
    required String name,
    required Money amountGross,
    required ObligationType obType,
    required String obIdPrefix,
  }) {
    final isVatEnabled = enterprise.settings.tax.effectiveVatEnabled;
    if (isVatEnabled) {
      final vat = amountGross.vatFromGross(2000);
      final net = amountGross - vat;
      enterprise.ledger.post(
        date: enterprise.currentDate,
        debit: Account.a26,
        credit: Account.a60,
        amount: net,
        description: '$name: затраты',
        tags: ['fixed_expense', obIdPrefix],
      );
      enterprise.ledger.post(
        date: enterprise.currentDate,
        debit: Account.a18,
        credit: Account.a60,
        amount: vat,
        description: 'НДС: $name',
        tags: ['fixed_expense', 'vat', obIdPrefix],
      );
    } else {
      enterprise.ledger.post(
        date: enterprise.currentDate,
        debit: Account.a26,
        credit: Account.a60,
        amount: amountGross,
        description: '$name: затраты',
        tags: ['fixed_expense', obIdPrefix],
      );
    }

    if (enterprise.availableCash >= amountGross) {
      enterprise.ledger.post(
        date: enterprise.currentDate,
        debit: Account.a60,
        credit: Account.a51,
        amount: amountGross,
        description: 'Оплата: $name',
        tags: ['payment', 'fixed_expense', obIdPrefix],
      );
    } else {
      final obId =
          '${obIdPrefix}_${enterprise.currentDate.year}_${enterprise.currentDate.month}';
      if (!enterprise.obligations.any((o) => o.id == obId)) {
        enterprise.obligations.add(
          Obligation(
            id: obId,
            description: name,
            type: obType,
            dueDate: enterprise.currentDate,
            originalAmount: amountGross,
          ),
        );
      }
    }
  }

  /// Погашение кредитов аннуитетными платежами 5-го числа (§11.7, T27, F04).
  void _processLoanPayment(Enterprise enterprise) {
    if (enterprise.currentDate.day != 5) return;

    for (final loan in enterprise.loans) {
      if (loan.remainingPrincipal <= Money.zero || loan.remainingMonths <= 0) {
        continue;
      }

      final monthlyRate = loan.annualRate / 12.0;
      final interest = loan.remainingPrincipal.multiplyRate(monthlyRate);

      final Money principalPaid;
      final Money totalPayment;

      if (loan.remainingMonths == 1) {
        principalPaid = loan.remainingPrincipal;
        totalPayment = principalPaid + interest;
      } else {
        final maxPrincipal = loan.monthlyAnnuity > interest
            ? loan.monthlyAnnuity - interest
            : Money.zero;
        principalPaid = loan.remainingPrincipal > maxPrincipal
            ? maxPrincipal
            : loan.remainingPrincipal;
        totalPayment = principalPaid + interest;
      }

      final debitAccount = loan.accountCode == '66' ? Account.a66 : Account.a67;

      if (enterprise.availableCash >= totalPayment) {
        enterprise.loanPaymentsMade++;
        loan.remainingPrincipal -= principalPaid;
        loan.remainingMonths--;
        if (loan.remainingMonths <= 0 ||
            loan.remainingPrincipal <= Money.zero) {
          loan.remainingPrincipal = Money.zero;
          loan.remainingMonths = 0;
          loan.monthlyAnnuity = Money.zero;
        }
        enterprise.accumulatedLoanPrincipalRepaid += principalPaid;
        enterprise.accumulatedLoanInterest += interest;

        // Проводки платежа по кредиту (§11.7):
        // 1. Уплата процентов (Дт 91.Проценты Кт 51)
        // 2. Погашение основного долга (Дт 66/67 Кт 51)
        if (interest > Money.zero) {
          enterprise.ledger.post(
            date: enterprise.currentDate,
            debit: Account.a91Interest,
            credit: Account.a51,
            amount: interest,
            description:
                'Уплата процентов по кредиту (${loan.id}, платёж #${enterprise.loanPaymentsMade})',
            tags: ['loan', 'interest', 'annuity', loan.id],
          );
        }
        if (principalPaid > Money.zero) {
          enterprise.ledger.post(
            date: enterprise.currentDate,
            debit: debitAccount,
            credit: Account.a51,
            amount: principalPaid,
            description:
                'Погашение основного долга по кредиту (${loan.id}, платёж #${enterprise.loanPaymentsMade})',
            tags: ['loan', 'principal', 'annuity', loan.id],
          );
        }
      } else {
        // Недостаточно денег для аннуитета — регистрируем обязательство
        final obId =
            'loan_annuity_${loan.id}_${enterprise.currentDate.year}_${enterprise.currentDate.month}';
        if (!enterprise.obligations.any((o) => o.id == obId)) {
          enterprise.obligations.add(
            Obligation(
              id: obId,
              description:
                  'Аннуитетный платёж по кредиту (${loan.id}) #${enterprise.loanPaymentsMade + 1}',
              type: ObligationType.loanAnnuity,
              dueDate: enterprise.currentDate,
              originalAmount: totalPayment,
              metadata: {
                'loanId': loan.id,
                'interest': interest.kopecks,
                'principal': principalPaid.kopecks,
                'accountCode': loan.accountCode,
              },
            ),
          );
        }
      }
    }
  }
}
