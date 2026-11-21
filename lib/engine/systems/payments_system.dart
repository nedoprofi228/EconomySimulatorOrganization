import '../accounting/accounts.dart';
import '../formulas/investments.dart';
import '../model/enterprise.dart';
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
    // 1. Выплаты по заработной плате (аванс 20-го, расчет и налоги 5-го) (§5, T24)
    const PayrollSystem().processPayments(enterprise, dayIndex, seed);

    // 2. Уплата НДС и налога на прибыль 22-го числа (§3, §4, T25)
    const TaxSystem().processPayments(enterprise, dayIndex, seed);

    // 3. Оплата поставщикам по наступившим срокам оплаты (§2, §11.3)
    for (final order in enterprise.orders) {
      if (!order.isPaid &&
          order.paymentDueDate.compareTo(enterprise.currentDate) <= 0) {
        order.isPaid = true;

        final material = enterprise.preset.materials.firstWhere(
          (m) => m.id == order.materialId,
        );

        // Проводка: Дт 60 Кт 51 — Оплата поставщику сырья
        enterprise.ledger.post(
          date: enterprise.currentDate,
          debit: Account.a60,
          credit: Account.a51,
          amount: order.totalCostGross,
          description: 'Оплата поставщику: ${material.name}',
          tags: ['payment', 'supplier', order.materialId],
        );
      }
    }

    // 4. Регулярные постоянные расходы по календарю (§11.6, T27)
    _processFixedExpenses(enterprise);

    // 5. Аннуитетный платёж по кредиту 5-го числа (§11.7, T27)
    _processLoanPayment(enterprise);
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
        final debitAccount = isMarketing ? Account.a44 : Account.a26;

        if (exp.vatRateBp > 0) {
          final vat = exp.amountGross.vatFromGross(exp.vatRateBp);
          final net = exp.amountGross - vat;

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
          enterprise.ledger.post(
            date: enterprise.currentDate,
            debit: Account.a60,
            credit: Account.a51,
            amount: exp.amountGross,
            description: 'Оплата: ${exp.name}',
            tags: ['fixed_expense', 'payment', exp.name],
          );
        } else {
          enterprise.ledger.post(
            date: enterprise.currentDate,
            debit: debitAccount,
            credit: Account.a60,
            amount: exp.amountGross,
            description: '${exp.name}: затраты',
            tags: ['fixed_expense', exp.name],
          );
          enterprise.ledger.post(
            date: enterprise.currentDate,
            debit: Account.a60,
            credit: Account.a51,
            amount: exp.amountGross,
            description: 'Оплата: ${exp.name}',
            tags: ['fixed_expense', 'payment', exp.name],
          );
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
  }
}
