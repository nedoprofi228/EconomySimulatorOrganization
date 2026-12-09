import 'dart:math';

import '../accounting/accounts.dart';
import '../calendar.dart';
import '../formulas/investments.dart';
import '../model/employee.dart';
import '../model/enterprise.dart';
import '../model/equipment.dart';
import '../model/material_lot.dart';
import '../model/obligation.dart';
import '../model/pending_hire.dart';
import '../money.dart';
import 'active_contract.dart';
import 'effect.dart';

/// Применитель экономических эффектов событий (EVENTS.md §2).
///
/// Применяет чистые DTO-эффекты через существующие подсистемы и механизмы:
/// двойную запись [Ledger], параметры состояния [Enterprise], контракты и обязательства.
class EffectApplier {
  const EffectApplier();

  /// Применяет указанный [effect] к состоянию [enterprise] на дату [currentDate].
  static void apply({
    required Enterprise enterprise,
    required Effect effect,
    required SimDate currentDate,
  }) {
    switch (effect) {
      // 1. Снабжение и материалы
      case MaterialPriceChange():
        if (effect.percent == 0.0) {
          enterprise.materialPriceMultipliers.remove(effect.materialId);
        } else {
          enterprise.materialPriceMultipliers[effect.materialId] =
              1.0 + effect.percent;
        }

      case SupplierSwitch():
        enterprise.switchedSuppliers[effect.materialId] = effect.supplierId;
        if (effect.priceChangePercent != null) {
          if (effect.priceChangePercent == 0.0) {
            enterprise.materialPriceMultipliers.remove(effect.materialId);
          } else {
            enterprise.materialPriceMultipliers[effect.materialId] =
                1.0 + effect.priceChangePercent!;
          }
        }

      case SupplierTermsChange():
        if (effect.extraDeferralDays == 0) {
          enterprise.extraSupplierDeferralDays.remove(effect.supplierId);
        } else {
          enterprise.extraSupplierDeferralDays[effect.supplierId] =
              effect.extraDeferralDays;
        }

      case DeliveryDelay():
        for (final order in enterprise.orders) {
          if (order.materialId == effect.materialId && !order.isDelivered) {
            order.deliveryDate = order.deliveryDate.addDays(effect.days);
            order.paymentDueDate = order.paymentDueDate.addDays(effect.days);
          }
        }

      case SpotPurchase():
        final gross = effect.pricePerUnit.multiplyRate(effect.qty);
        final vat = gross.vatFromGross(effect.vatRateBp);
        final net = gross - vat;

        // Дт 10 (Сырьё) Кт 60 (Поставщики)
        enterprise.ledger.post(
          date: currentDate,
          debit: Account.a10,
          credit: Account.a60,
          amount: net,
          description: 'Спотовая закупка сырья (${effect.materialId})',
          tags: ['spot_purchase', 'materials', effect.materialId],
        );

        // Дт 18 (Входной НДС) Кт 60 (Поставщики)
        if (vat > Money.zero) {
          enterprise.ledger.post(
            date: currentDate,
            debit: Account.a18,
            credit: Account.a60,
            amount: vat,
            description: 'Входной НДС по спотовой закупке',
            tags: ['vat_in', 'materials'],
          );
        }

        // Оплата сразу: Дт 60 Кт 51 (при нехватке средств — обязательство)
        if (effect.prepay) {
          if (enterprise.availableCash >= gross) {
            enterprise.ledger.post(
              date: currentDate,
              debit: Account.a60,
              credit: Account.a51,
              amount: gross,
              description: 'Оплата спотовой закупки сырья',
              tags: ['payment', 'supplier', effect.materialId],
            );
          } else {
            enterprise.obligations.add(
              Obligation(
                id: 'spot_${effect.materialId}_${currentDate.year}_${currentDate.month}_${currentDate.day}_${enterprise.obligations.length + 1}',
                description:
                    'Оплата спотовой закупки сырья (${effect.materialId})',
                type: ObligationType.supplierOrder,
                dueDate: currentDate,
                originalAmount: gross,
              ),
            );
          }
        }

        // Приход сырья на склад
        enterprise.materialStock[effect.materialId] =
            (enterprise.materialStock[effect.materialId] ?? 0.0) + effect.qty;
        enterprise.materialBookValue[effect.materialId] =
            (enterprise.materialBookValue[effect.materialId] ?? Money.zero) +
            net;
        final shelfLife = kPerishableShelfLifeDays[effect.materialId];
        if (enterprise.settings.realism.perishableMaterials &&
            shelfLife != null &&
            effect.qty > 0) {
          enterprise.materialLots.add(
            MaterialLot(
              materialId: effect.materialId,
              qty: effect.qty,
              totalCostNet: net,
              receivedDayIndex: enterprise.dayIndex,
              shelfLifeDays: shelfLife,
            ),
          );
        }

      // 2. Спрос, цены и репутация
      case DemandShift():
        final key = effect.all ? 'all' : (effect.productId ?? 'all');
        if (effect.percent == 0.0) {
          enterprise.demandMultipliers.remove(key);
        } else {
          final current = enterprise.demandMultipliers[key] ?? 1.0;
          final next = current * (1.0 + effect.percent);
          if ((next - 1.0).abs() < 1e-9) {
            enterprise.demandMultipliers.remove(key);
          } else {
            enterprise.demandMultipliers[key] = next;
          }
        }

      case ElasticityShift():
        final key = effect.all ? 'all' : (effect.productId ?? 'all');
        if (effect.factor == 1.0) {
          enterprise.elasticityMultipliers.remove(key);
        } else {
          final current = enterprise.elasticityMultipliers[key] ?? 1.0;
          final next = current * effect.factor;
          if ((next - 1.0).abs() < 1e-9) {
            enterprise.elasticityMultipliers.remove(key);
          } else {
            enterprise.elasticityMultipliers[key] = next;
          }
        }

      case ReputationChange():
        enterprise.reputationCoeff = (enterprise.reputationCoeff + effect.delta)
            .clamp(0.1, 2.0);

      case PriceChange():
        if (effect.all) {
          for (final p in enterprise.preset.products) {
            final oldP = enterprise.retailPrices[p.id] ?? p.retailPriceWithVat;
            final newKopecks = (oldP.kopecks * (1.0 + effect.percent)).round();
            enterprise.retailPrices[p.id] = Money(newKopecks);
          }
        } else if (effect.productId != null) {
          final p = enterprise.preset.products
              .where((item) => item.id == effect.productId)
              .firstOrNull;
          if (p != null) {
            final oldP = enterprise.retailPrices[p.id] ?? p.retailPriceWithVat;
            final newKopecks = (oldP.kopecks * (1.0 + effect.percent)).round();
            enterprise.retailPrices[p.id] = Money(newKopecks);
          }
        }

      case PlanChange():
        if (effect.all) {
          for (final p in enterprise.preset.products) {
            final oldPlan =
                enterprise.productionPlan[p.id] ?? p.baseDemandDaily;
            final newPlan = (oldPlan * (1.0 + effect.percent)).round();
            enterprise.productionPlan[p.id] = newPlan < 0 ? 0 : newPlan;
          }
        } else if (effect.productId != null) {
          final p = enterprise.preset.products
              .where((item) => item.id == effect.productId)
              .firstOrNull;
          if (p != null) {
            final oldPlan =
                enterprise.productionPlan[p.id] ?? p.baseDemandDaily;
            final newPlan = (oldPlan * (1.0 + effect.percent)).round();
            enterprise.productionPlan[p.id] = newPlan < 0 ? 0 : newPlan;
          }
        }

      // 3. Оборудование и ремонт
      case CapacityLoss():
        enterprise.equipmentCapacityMultipliers[effect.equipmentId] =
            (1.0 + effect.percent).clamp(0.0, 1.0);

      case RepairOrder():
        final gross = effect.cost;
        final vat = gross.vatFromGross(effect.vatRateBp);
        final net = gross - vat;

        // Дт 26 Кт 60
        enterprise.ledger.post(
          date: currentDate,
          debit: Account.a26,
          credit: Account.a60,
          amount: net,
          description: 'Расходы на ремонт оборудования (${effect.equipmentId})',
          tags: ['repair', effect.equipmentId],
        );

        if (vat > Money.zero) {
          // Дт 18 Кт 60
          enterprise.ledger.post(
            date: currentDate,
            debit: Account.a18,
            credit: Account.a60,
            amount: vat,
            description: 'Входной НДС по ремонту оборудования',
            tags: ['vat_in', 'repair'],
          );
        }

        // Оплата: Дт 60 Кт 51 (при нехватке средств — обязательство)
        if (enterprise.availableCash >= gross) {
          enterprise.ledger.post(
            date: currentDate,
            debit: Account.a60,
            credit: Account.a51,
            amount: gross,
            description: 'Оплата ремонта оборудования',
            tags: ['payment', 'repair', effect.equipmentId],
          );
        } else {
          enterprise.obligations.add(
            Obligation(
              id: 'repair_order_${effect.equipmentId}_${currentDate.year}_${currentDate.month}_${currentDate.day}_${enterprise.obligations.length + 1}',
              description:
                  'Оплата ремонта оборудования (${effect.equipmentId})',
              type: ObligationType.maintenance,
              dueDate: currentDate,
              originalAmount: gross,
            ),
          );
        }

        if (effect.daysToFix == 0) {
          final curCond =
              enterprise.equipmentCondition[effect.equipmentId] ?? 0.8;
          enterprise.equipmentCondition[effect.equipmentId] = min(
            1.0,
            curCond + effect.conditionAfter,
          );
          enterprise.equipmentCapacityMultipliers.remove(effect.equipmentId);
          enterprise.brokenEquipment.remove(effect.equipmentId);
          enterprise.equipmentRepairDays.remove(effect.equipmentId);
          enterprise.equipmentRepairTargetCondition.remove(effect.equipmentId);
        } else {
          enterprise.brokenEquipment.add(effect.equipmentId);
          enterprise.equipmentRepairDays[effect.equipmentId] = effect.daysToFix;
          enterprise.equipmentRepairTargetCondition[effect.equipmentId] = effect
              .conditionAfter
              .clamp(0.0, 1.0);
        }

      case EquipmentPurchase():
        final gross = effect.price;
        final vat = gross.vatFromGross(effect.vatRateBp);
        final net = gross - vat;

        // Дт 08 Кт 60
        enterprise.ledger.post(
          date: currentDate,
          debit: Account.a08,
          credit: Account.a60,
          amount: net,
          description: 'Приобретение оборудования (${effect.spec})',
          tags: ['capex', effect.spec],
        );

        if (vat > Money.zero) {
          // Дт 18 Кт 60
          enterprise.ledger.post(
            date: currentDate,
            debit: Account.a18,
            credit: Account.a60,
            amount: vat,
            description: 'Входной НДС по приобретению оборудования',
            tags: ['vat_in', 'capex'],
          );
        }

        if (effect.prepay) {
          // Дт 60 Кт 51
          enterprise.ledger.post(
            date: currentDate,
            debit: Account.a60,
            credit: Account.a51,
            amount: gross,
            description: 'Оплата поставщику за оборудование',
            tags: ['payment', 'capex', effect.spec],
          );
        }

        // Ввод в эксплуатацию: Дт 01 Кт 08
        enterprise.ledger.post(
          date: currentDate,
          debit: Account.a01,
          credit: Account.a08,
          amount: net,
          description: 'Ввод в эксплуатацию оборудования (${effect.spec})',
          tags: ['fixed_assets', 'commissioning'],
        );

        final eqId = effect.spec == 'oven_deck_new' ? 'oven' : effect.spec;
        enterprise.equipmentCondition[eqId] = 1.0;
        enterprise.equipmentCapacityMultipliers.remove(eqId);
        enterprise.brokenEquipment.remove(eqId);

        // Обновляем список активных основных средств
        enterprise.equipment.removeWhere((e) => e.id == eqId);
        final usefulYears = eqId.contains('oven') ? 10 : 7;
        final monthlyDepr = Money((net.kopecks / (usefulYears * 12)).round());
        final eqName = eqId == 'oven_upgrade'
            ? 'Модернизация печи (теплоизоляция)'
            : (eqId.contains('oven')
                  ? 'Печь подовая (новая)'
                  : 'Оборудование (${effect.spec})');
        enterprise.equipment.add(
          EquipmentState(
            id: eqId,
            name: eqName,
            cost: net,
            usefulLifeYears: usefulYears,
            commissionedDate: currentDate,
            method: 'linear',
            monthlyDepreciation: monthlyDepr,
            residualValue: net,
            debitAccountCode: eqId == 'fridge' ? '44' : '26',
          ),
        );

      case EquipmentDisposal():
        final gross = effect.salePriceGross;
        final vat = gross.vatFromGross(effect.vatRateBp);

        // Находим выбывающее оборудование в enterprise.equipment
        final eq = enterprise.equipment
            .where(
              (e) =>
                  e.id == effect.equipmentId ||
                  (effect.equipmentId == 'oven' && e.id == 'oven_deck') ||
                  (effect.equipmentId == 'oven_deck' && e.id == 'oven'),
            )
            .firstOrNull;

        if (eq != null) {
          final cost = eq.cost;
          final residual = eq.residualValue;
          final accumulated = cost - residual;

          // 1. Списание накопленной амортизации: Дт 02 Кт 01
          if (accumulated > Money.zero) {
            enterprise.ledger.post(
              date: currentDate,
              debit: Account.a02,
              credit: Account.a01,
              amount: accumulated,
              description:
                  'Списание накопленной амортизации при выбытии ОС (${eq.name})',
              tags: ['disposal', 'depreciation', eq.id],
            );
          }

          // 2. Списание остаточной стоимости: Дт 91 Кт 01
          if (residual > Money.zero) {
            enterprise.ledger.post(
              date: currentDate,
              debit: Account.a91,
              credit: Account.a01,
              amount: residual,
              description:
                  'Списание остаточной стоимости при выбытии ОС (${eq.name})',
              tags: ['disposal', 'residual_value', eq.id],
            );
          }

          enterprise.equipment.remove(eq);
        }

        // 3. Реализация ОС: Дт 62 Кт 91 на gross (выручка с НДС)
        enterprise.ledger.post(
          date: currentDate,
          debit: Account.a62,
          credit: Account.a91,
          amount: gross,
          description:
              'Доход от реализации выбывающего ОС (${effect.equipmentId})',
          tags: ['disposal', effect.equipmentId],
        );

        // 4. НДС: Дт 91 Кт 68.НДС на vat
        if (vat > Money.zero) {
          enterprise.ledger.post(
            date: currentDate,
            debit: Account.a91,
            credit: Account.a68Vat,
            amount: vat,
            description: 'НДС при реализации ОС',
            tags: ['vat_out', 'disposal'],
          );
        }

        // 5. Оплата покупателем: Дт 51 Кт 62 на gross
        enterprise.ledger.post(
          date: currentDate,
          debit: Account.a51,
          credit: Account.a62,
          amount: gross,
          description: 'Поступление средств от продажи оборудования',
          tags: ['disposal_cash'],
        );

        enterprise.equipmentCondition.remove(effect.equipmentId);
        enterprise.equipmentCapacityMultipliers.remove(effect.equipmentId);
        enterprise.brokenEquipment.remove(effect.equipmentId);
        enterprise.equipmentRepairDays.remove(effect.equipmentId);

      // 4. Расходы и тарифы
      case OneOffExpense():
        final gross = effect.amount;
        final vat = gross.vatFromGross(effect.vatRateBp);
        final net = gross - vat;
        final expAcc = effect.category == 'marketing'
            ? Account.a44
            : Account.a26;

        enterprise.ledger.post(
          date: currentDate,
          debit: expAcc,
          credit: Account.a60,
          amount: net,
          description: 'Разовый хозяйственный расход (${effect.category})',
          tags: ['expense', effect.category],
        );

        if (vat > Money.zero) {
          enterprise.ledger.post(
            date: currentDate,
            debit: Account.a18,
            credit: Account.a60,
            amount: vat,
            description: 'Входной НДС по разовому расходу',
            tags: ['vat_in', effect.category],
          );
        }

        if (effect.prepay) {
          if (enterprise.availableCash >= gross) {
            enterprise.ledger.post(
              date: currentDate,
              debit: Account.a60,
              credit: Account.a51,
              amount: gross,
              description: 'Оплата разового расхода (${effect.category})',
              tags: ['payment', effect.category],
            );
          } else {
            enterprise.obligations.add(
              Obligation(
                id: 'oneoff_${effect.category}_${currentDate.year}_${currentDate.month}_${currentDate.day}_${enterprise.obligations.length + 1}',
                description: 'Оплата разового расхода (${effect.category})',
                type: ObligationType.custom,
                dueDate: currentDate,
                originalAmount: gross,
              ),
            );
          }
        }

      case RecurringExpense():
        enterprise.extraRecurringExpenses.add(effect);

      case MaintenanceToggle():
        if (effect.all) {
          enterprise.equipmentMaintenanceEnabled['all'] = effect.enabled;
        } else if (effect.equipmentId != null) {
          enterprise.equipmentMaintenanceEnabled[effect.equipmentId!] =
              effect.enabled;
        }

      case EnergyIntensityChange():
        final key = effect.all ? 'all' : (effect.productId ?? 'all');
        enterprise.energyIntensityMultipliers[key] = 1.0 + effect.percent;

      case TariffChange():
        enterprise.tariffMultipliers[effect.tariff] = 1.0 + effect.percent;

      // 5. Персонал
      case EmployeeLeaves():
        var removed = 0;
        enterprise.employees.removeWhere((emp) {
          if (removed < effect.count &&
              emp.position.toLowerCase() == effect.roleId.toLowerCase()) {
            removed++;
            return true;
          }
          return false;
        });

      case HireEmployeeEffect():
        if (effect.recruitingCost != null &&
            effect.recruitingCost! > Money.zero) {
          enterprise.ledger.post(
            date: currentDate,
            debit: Account.a26,
            credit: Account.a51,
            amount: effect.recruitingCost!,
            description:
                'Расходы на поиск и найм сотрудника (${effect.roleId})',
            tags: ['hr', 'recruiting'],
          );
        }
        final deptCode =
            effect.roleId.toLowerCase().contains('пекарь') ||
                effect.roleId.toLowerCase().contains('baker')
            ? '20'
            : (effect.roleId.toLowerCase().contains('продавец') ? '44' : '26');
        if (effect.delayDays > 0) {
          enterprise.pendingHires.add(
            PendingHire(
              id: 'hire_${effect.roleId}_${currentDate.year}_${currentDate.month}_${currentDate.day}_${enterprise.pendingHires.length + 1}',
              position: effect.roleId,
              monthlySalary: effect.salary,
              schedule: '2/2 12ч',
              departmentAccountCode: deptCode,
              startDate: currentDate.addDays(effect.delayDays),
            ),
          );
        } else {
          enterprise.employees.add(
            EmployeeState(
              id: 'emp_${enterprise.nextEmployeeId++}',
              position: effect.roleId,
              monthlySalary: effect.salary,
              schedule: '2/2 12ч',
              departmentAccountCode: deptCode,
              hiredDayIndex: enterprise.dayIndex,
            ),
          );
        }

      case SalaryChange():
        for (final emp in enterprise.employees) {
          if (emp.position.toLowerCase() == effect.roleId.toLowerCase()) {
            final newSal = (emp.monthlySalary.kopecks * (1.0 + effect.percent))
                .round();
            emp.monthlySalary = Money(newSal);
          }
        }

      case LaborCapacityBonus():
        enterprise.laborCapacityBonuses[effect.roleId] =
            (enterprise.laborCapacityBonuses[effect.roleId] ?? 1.0) *
            (1.0 + effect.percent);

      // 6. B2B договоры
      case ContractStart():
        final contract = ActiveContract(
          contractId: effect.contractId,
          productId: effect.productId,
          qtyPerDay: effect.qtyPerDay,
          priceNet: effect.priceNet,
          vatRateBp: effect.vatRateBp,
          totalDays: effect.days,
          daysRemaining: effect.days,
          paymentDelayDays: effect.paymentDelayDays,
          prepayPercent: effect.prepayPercent,
        );

        if (effect.prepayPercent > 0.0) {
          final totalNet = effect.priceNet.multiplyRate(
            (effect.qtyPerDay * effect.days).toDouble(),
          );
          final vat = totalNet.vatOnNet(effect.vatRateBp);
          final totalGross = totalNet + vat;
          final prepayGross = totalGross.multiplyRate(effect.prepayPercent);

          enterprise.ledger.post(
            date: currentDate,
            debit: Account.a51,
            credit: Account.a62,
            amount: prepayGross,
            description: 'Предоплата по B2B-договору (${effect.contractId})',
            tags: ['b2b_prepay', effect.contractId],
          );
          contract.accumulatedReceivableGross =
              contract.accumulatedReceivableGross - prepayGross;
        }

        enterprise.activeContracts.add(contract);

      case ContractPaymentDelay():
        for (final c in enterprise.activeContracts) {
          if (c.contractId == effect.contractId) {
            c.paymentDelayDays += effect.days;
            if (c.paymentDueDate != null) {
              c.paymentDueDate = c.paymentDueDate!.addDays(effect.days);
            }
          }
        }

      case ContractDiscountForEarlyPay():
        for (final c in enterprise.activeContracts) {
          if (c.contractId == effect.contractId) {
            c.discountPercent = effect.discountPercent;
            c.discountPaymentDaysRemaining = effect.payInDays;
          }
        }

      // 7. Финансы
      case OverdraftOpen():
        enterprise.isOverdraftEnabled = true;

      case LoanEarlyRepayment():
        final repay = effect.amount <= enterprise.loanPrincipal
            ? effect.amount
            : enterprise.loanPrincipal;
        if (repay > Money.zero) {
          enterprise.ledger.post(
            date: currentDate,
            debit: Account.a67,
            credit: Account.a51,
            amount: repay,
            description: 'Досрочное погашение основного долга по кредиту',
            tags: ['loan', 'early_repayment'],
          );
          enterprise.loanPrincipal = enterprise.loanPrincipal - repay;
          enterprise.accumulatedLoanPrincipalRepaid =
              enterprise.accumulatedLoanPrincipalRepaid + repay;
          if (enterprise.loans.isNotEmpty) {
            final loan = enterprise.loans.first;
            if (loan.remainingPrincipal <= Money.zero) {
              loan.remainingPrincipal = Money.zero;
              loan.remainingMonths = 0;
              loan.monthlyAnnuity = Money.zero;
            } else if (loan.remainingMonths > 0) {
              final recalculated = monthlyAnnuityPayment(
                principal: loan.remainingPrincipal,
                annualInterestRate: loan.annualRate,
                termMonths: loan.remainingMonths,
              );
              if (recalculated.isDefined) {
                loan.monthlyAnnuity = recalculated.valueOrThrow;
              }
            }
          }
        }

      case RateChange():
        if (effect.target == 'refinancing') {
          enterprise.refinancingRateModifier += effect.deltaPp;
        } else if (effect.target == 'overdraft') {
          enterprise.overdraftRateModifier += effect.deltaPp;
        } else if (effect.target == 'newLoans') {
          enterprise.newLoansRateModifier += effect.deltaPp;
        }

      case RevertPlanChange():
        effect.previousPlan.forEach((productId, plan) {
          enterprise.productionPlan[productId] = plan;
        });

      // 8. Мета-эффекты
      case EventProbabilityModifier():
        enterprise.eventProbabilityModifiers[effect.eventId] = effect.deltaP;

      case Note():
        // Запись в историю / ленту
        break;
    }
  }
}
