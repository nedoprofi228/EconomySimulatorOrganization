import '../accounting/accounts.dart';
import '../crisis/anticrisis_applier.dart';
import '../formulas/investments.dart';
import '../model/enterprise.dart';
import '../model/loan.dart';
import '../model/obligation.dart';
import '../model/pending_hire.dart';
import '../model/supply_rule.dart';
import '../money.dart';
import '../settings/sim_settings.dart';
import 'decision.dart';

/// Применяет управленческие решения к сущностям симуляции (ARCHITECTURE.md §3).
class DecisionApplier {
  const DecisionApplier();

  /// Применяет любое управленческое решение [decision] к [enterprise].
  void apply(Enterprise enterprise, Decision decision) {
    switch (decision) {
      case final ChangeSetting change:
        enterprise.settings = applySettingChange(enterprise.settings, change);
      case final SetPrice setPrice:
        _applySetPrice(enterprise, setPrice);
      case final SetProductionPlan setPlan:
        _applySetProductionPlan(enterprise, setPlan);
      case final OrderMaterial order:
        _applyOrderMaterial(enterprise, order);
      case final ToggleAutoOrder toggle:
        _applyToggleAutoOrder(enterprise, toggle);
      case final SetSupplyRule setRule:
        _applySetSupplyRule(enterprise, setRule);
      case final HireEmployee hire:
        _applyHire(enterprise, hire);
      case final FireEmployee fire:
        _applyFire(enterprise, fire);
      case final RepairEquipment repair:
        _applyRepair(enterprise, repair);
      case final TakeLoan loan:
        _applyTakeLoan(enterprise, loan);
      case final RepayLoanEarly repay:
        _applyRepayLoan(enterprise, repay);
      case final ApplyAnticrisisDecision anticrisis:
        AnticrisisApplier.applyMeasure(
          enterprise: enterprise,
          measureId: anticrisis.measureId,
          date: anticrisis.date,
        );
      case final SetEveningDiscount discount:
        enterprise.eveningDiscountPercent = discount.discountPercent.clamp(
          0.0,
          0.40,
        );
    }
  }

  void _applySetPrice(Enterprise enterprise, SetPrice decision) {
    enterprise.retailPrices[decision.productId] = decision.price;
  }

  void _applySetProductionPlan(
    Enterprise enterprise,
    SetProductionPlan decision,
  ) {
    enterprise.productionPlan[decision.productId] = decision.dailyQuantity;
  }

  void _applyOrderMaterial(Enterprise enterprise, OrderMaterial decision) {
    enterprise.orderMaterial(
      materialId: decision.materialId,
      quantity: decision.quantity,
    );
  }

  void _applyToggleAutoOrder(Enterprise enterprise, ToggleAutoOrder decision) {
    enterprise.isAutoOrderEnabled = decision.isEnabled;
    if (decision.isEnabled) {
      enterprise.supplyRules.removeWhere((_, r) => r.mode == SupplyMode.manual);
    } else {
      enterprise.supplyRules.removeWhere((_, r) => r.mode != SupplyMode.manual);
    }
  }

  void _applySetSupplyRule(Enterprise enterprise, SetSupplyRule decision) {
    enterprise.supplyRules[decision.rule.materialId] = decision.rule;
  }

  void _applyHire(Enterprise enterprise, HireEmployee decision) {
    String schedule = decision.schedule ?? '2/2, 08:00–20:00';
    String dept = decision.departmentAccountCode ?? '26';

    for (final cfg in enterprise.preset.employees) {
      if (cfg.position == decision.position) {
        schedule = decision.schedule ?? cfg.schedule;
        dept = decision.departmentAccountCode ?? cfg.departmentAccountCode;
        break;
      }
    }

    const recruitmentCost = Money(30000); // 300 Br затраты на подбор (§5.4)
    if (enterprise.availableCash >= recruitmentCost) {
      enterprise.ledger.post(
        date: enterprise.currentDate,
        debit: Account.a26,
        credit: Account.a51,
        amount: recruitmentCost,
        description: 'Затраты на подбор персонала: ${decision.position}',
        tags: ['hire', 'recruitment', decision.position],
      );
    } else {
      enterprise.ledger.post(
        date: enterprise.currentDate,
        debit: Account.a26,
        credit: Account.a76,
        amount: recruitmentCost,
        description: 'Затраты на подбор персонала: ${decision.position}',
        tags: ['hire', 'recruitment', decision.position],
      );
      final obId =
          'hire_recruitment_${enterprise.currentDate.year}_${enterprise.currentDate.month}_${enterprise.currentDate.day}_${enterprise.pendingHires.length + 1}';
      enterprise.obligations.add(
        Obligation(
          id: obId,
          description: 'Оплата подбора персонала: ${decision.position}',
          type: ObligationType.custom,
          dueDate: enterprise.currentDate,
          originalAmount: recruitmentCost,
        ),
      );
    }

    final effectiveDate = decision.date.compareTo(enterprise.currentDate) > 0
        ? decision.date
        : enterprise.currentDate;
    final id = 'pending_hire_${enterprise.pendingHires.length + 1}';
    enterprise.pendingHires.add(
      PendingHire(
        id: id,
        position: decision.position,
        monthlySalary: decision.monthlySalary,
        schedule: schedule,
        departmentAccountCode: dept,
        startDate: effectiveDate.addDays(7),
      ),
    );
  }

  void _applyFire(Enterprise enterprise, FireEmployee decision) {
    final empIndex = enterprise.employees.indexWhere(
      (e) => e.id == decision.employeeId,
    );
    if (empIndex == -1) return;

    final emp = enterprise.employees[empIndex];
    final debitAccount = emp.departmentAccountCode == '20'
        ? Account.a20
        : (emp.departmentAccountCode == '44' ? Account.a44 : Account.a26);
    final severance = emp.monthlySalary; // 1 оклад выходного пособия (§5.4)

    if (severance > Money.zero) {
      enterprise.ledger.post(
        date: enterprise.currentDate,
        debit: debitAccount,
        credit: Account.a70,
        amount: severance,
        description: 'Выходное пособие при увольнении: ${emp.position}',
        tags: ['payroll', 'severance', emp.id],
      );

      if (enterprise.availableCash >= severance) {
        enterprise.ledger.post(
          date: enterprise.currentDate,
          debit: Account.a70,
          credit: Account.a51,
          amount: severance,
          description: 'Выплата выходного пособия: ${emp.position}',
          tags: ['payroll', 'payment', 'severance', emp.id],
        );
      } else {
        final obId = 'severance_${emp.id}';
        enterprise.obligations.add(
          Obligation(
            id: obId,
            description: 'Выходное пособие: ${emp.position}',
            type: ObligationType.payrollSalary,
            dueDate: enterprise.currentDate,
            originalAmount: severance,
          ),
        );
      }
    }

    enterprise.employees.removeAt(empIndex);
  }

  void _applyRepair(Enterprise enterprise, RepairEquipment decision) {
    final eqId = decision.equipmentId;
    final isBroken = enterprise.brokenEquipment.contains(eqId);

    if (isBroken) {
      enterprise.brokenEquipment.remove(eqId);
      enterprise.equipmentRepairDays.remove(eqId);
      final cur = enterprise.equipmentCondition[eqId] ?? 0.8;
      enterprise.equipmentCondition[eqId] = (cur + 0.15).clamp(0.0, 1.0);

      const repairCost = Money(100000); // 1 000 Br плановый ремонт
      enterprise.ledger.post(
        date: enterprise.currentDate,
        debit: Account.a26,
        credit: Account.a76,
        amount: repairCost,
        description: 'Ремонт оборудования ($eqId): затраты',
        tags: ['repair', eqId],
      );
      if (enterprise.availableCash >= repairCost) {
        enterprise.ledger.post(
          date: enterprise.currentDate,
          debit: Account.a76,
          credit: Account.a51,
          amount: repairCost,
          description: 'Оплата ремонта оборудования ($eqId)',
          tags: ['repair', 'payment', eqId],
        );
      } else {
        enterprise.obligations.add(
          Obligation(
            id: 'manual_repair_${eqId}_${enterprise.currentDate.year}_${enterprise.currentDate.month}_${enterprise.currentDate.day}_${enterprise.obligations.length + 1}',
            description: 'Оплата ремонта оборудования ($eqId)',
            type: ObligationType.maintenance,
            dueDate: enterprise.currentDate,
            originalAmount: repairCost,
          ),
        );
      }
    } else {
      // Профилактическое обслуживание
      final cur = enterprise.equipmentCondition[eqId] ?? 0.9;
      enterprise.equipmentCondition[eqId] = (cur + 0.10).clamp(0.0, 1.0);

      const maintCost = Money(20000); // 200 Br ТО
      enterprise.ledger.post(
        date: enterprise.currentDate,
        debit: Account.a26,
        credit: Account.a76,
        amount: maintCost,
        description: 'Техобслуживание оборудования ($eqId): затраты',
        tags: ['maintenance', eqId],
      );
      if (enterprise.availableCash >= maintCost) {
        enterprise.ledger.post(
          date: enterprise.currentDate,
          debit: Account.a76,
          credit: Account.a51,
          amount: maintCost,
          description: 'Оплата техобслуживания ($eqId)',
          tags: ['maintenance', 'payment', eqId],
        );
      } else {
        enterprise.obligations.add(
          Obligation(
            id: 'manual_maint_${eqId}_${enterprise.currentDate.year}_${enterprise.currentDate.month}_${enterprise.currentDate.day}_${enterprise.obligations.length + 1}',
            description: 'Оплата техобслуживания ($eqId)',
            type: ObligationType.maintenance,
            dueDate: enterprise.currentDate,
            originalAmount: maintCost,
          ),
        );
      }
    }
  }

  void _applyTakeLoan(Enterprise enterprise, TakeLoan decision) {
    final creditAccount = decision.termMonths <= 12 ? Account.a66 : Account.a67;
    enterprise.ledger.post(
      date: enterprise.currentDate,
      debit: Account.a51,
      credit: creditAccount,
      amount: decision.amount,
      description: 'Получение кредита в банке',
      tags: ['loan', 'credit_received'],
    );

    final annualRate = decision.annualRateBp > 0
        ? decision.annualRateBp / 10000.0
        : enterprise.preset.loanAnnualRate;

    final annuityRes = monthlyAnnuityPayment(
      principal: decision.amount,
      annualInterestRate: annualRate,
      termMonths: decision.termMonths,
    );
    final annuity = annuityRes.isDefined ? annuityRes.valueOrThrow : Money.zero;

    final loanId = 'loan_${enterprise.loans.length + 1}';
    enterprise.loans.add(
      LoanState(
        id: loanId,
        originalPrincipal: decision.amount,
        remainingPrincipal: decision.amount,
        annualRate: annualRate,
        totalTermMonths: decision.termMonths,
        remainingMonths: decision.termMonths,
        monthlyAnnuity: annuity,
        paymentDay: 5,
        accountCode: decision.termMonths <= 12 ? '66' : '67',
      ),
    );
  }

  void _applyRepayLoan(Enterprise enterprise, RepayLoanEarly decision) {
    final bal67 = enterprise.ledger.getBalance(Account.a67);
    final debt67 = bal67.credit - bal67.debit;
    final bal66 = enterprise.ledger.getBalance(Account.a66);
    final debt66 = bal66.credit - bal66.debit;

    var remainingToPay = decision.amount;
    if (debt66 > Money.zero && remainingToPay > Money.zero) {
      final pay66 = remainingToPay > debt66 ? debt66 : remainingToPay;
      enterprise.ledger.post(
        date: enterprise.currentDate,
        debit: Account.a66,
        credit: Account.a51,
        amount: pay66,
        description: 'Досрочное погашение краткосрочного кредита',
        tags: ['loan', 'early_repayment'],
      );
      remainingToPay -= pay66;
    }
    if (debt67 > Money.zero && remainingToPay > Money.zero) {
      final pay67 = remainingToPay > debt67 ? debt67 : remainingToPay;
      enterprise.ledger.post(
        date: enterprise.currentDate,
        debit: Account.a67,
        credit: Account.a51,
        amount: pay67,
        description: 'Досрочное погашение долгосрочного кредита',
        tags: ['loan', 'early_repayment'],
      );
    }

    var toReduce = decision.amount;
    for (final loan in enterprise.loans) {
      if (toReduce <= Money.zero) break;
      if (loan.remainingPrincipal <= Money.zero) continue;

      final reduce = toReduce >= loan.remainingPrincipal
          ? loan.remainingPrincipal
          : toReduce;
      loan.remainingPrincipal -= reduce;
      toReduce -= reduce;

      if (loan.remainingPrincipal <= Money.zero) {
        loan.remainingPrincipal = Money.zero;
        loan.remainingMonths = 0;
        loan.monthlyAnnuity = Money.zero;
      } else if (loan.remainingMonths > 0) {
        final newAnnuity = monthlyAnnuityPayment(
          principal: loan.remainingPrincipal,
          annualInterestRate: loan.annualRate,
          termMonths: loan.remainingMonths,
        );
        if (newAnnuity.isDefined) {
          loan.monthlyAnnuity = newAnnuity.valueOrThrow;
        }
      }
    }
  }

  /// Применяет [ChangeSetting] к объекту настроек [SimSettings].
  SimSettings applySettingChange(SimSettings settings, ChangeSetting change) {
    final updated = settings.toJson();
    final parts = change.path.split('.');
    if (parts.length == 2) {
      final sec = Map<String, dynamic>.from(
        updated[parts[0]] as Map<String, dynamic>? ?? {},
      );
      sec[parts[1]] = change.value is Money
          ? (change.value as Money).kopecks
          : change.value;
      updated[parts[0]] = sec;
    }
    return SimSettings.fromJson(updated);
  }
}
