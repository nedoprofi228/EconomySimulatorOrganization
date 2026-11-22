import '../accounting/accounts.dart';
import '../model/employee.dart';
import '../model/enterprise.dart';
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

    final count =
        enterprise.employees
            .where((e) => e.position == decision.position)
            .length +
        1;
    final id = '${decision.position.toLowerCase()}_$count';

    enterprise.employees.add(
      EmployeeState(
        id: id,
        position: decision.position,
        monthlySalary: decision.monthlySalary,
        schedule: schedule,
        departmentAccountCode: dept,
      ),
    );
  }

  void _applyFire(Enterprise enterprise, FireEmployee decision) {
    enterprise.employees.removeWhere((e) => e.id == decision.employeeId);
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
      enterprise.ledger.post(
        date: enterprise.currentDate,
        debit: Account.a76,
        credit: Account.a51,
        amount: repairCost,
        description: 'Оплата ремонта оборудования ($eqId)',
        tags: ['repair', 'payment', eqId],
      );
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
      enterprise.ledger.post(
        date: enterprise.currentDate,
        debit: Account.a76,
        credit: Account.a51,
        amount: maintCost,
        description: 'Оплата техобслуживания ($eqId)',
        tags: ['maintenance', 'payment', eqId],
      );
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
