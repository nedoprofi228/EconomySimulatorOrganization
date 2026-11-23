import '../accounting/accounts.dart';
import '../formulas/liquidity.dart';
import '../model/enterprise.dart';
import '../money.dart';
import 'base_system.dart';
import 'depreciation_system.dart';
import 'payroll_system.dart';

/// Подсистема 9: Начисления (проценты по кредиту F207, зарплата, взносы, амортизация в конце месяца).
class AccrualsSystem implements SimulationSubsystem {
  final PayrollSystem payrollSystem;
  final DepreciationSystem depreciationSystem;

  const AccrualsSystem({
    this.payrollSystem = const PayrollSystem(),
    this.depreciationSystem = const DepreciationSystem(),
  });

  @override
  String get name => 'Accruals';

  @override
  void step(Enterprise enterprise, int dayIndex, int seed) {
    // 1. Начисление заработной платы, взносов и удержание налогов (§5, T24)
    payrollSystem.processAccruals(enterprise, dayIndex, seed);

    // 2. Начисление амортизации основных средств (§6, §11.4, T26)
    depreciationSystem.processDepreciation(enterprise);

    // 3. Расчёт суточных процентов по кредитам (F207, база 365, §11.7, T27, F04)
    var totalDailyInterest = Money.zero;
    for (final loan in enterprise.loans) {
      if (loan.remainingPrincipal > Money.zero && loan.remainingMonths > 0) {
        totalDailyInterest += interestForPeriod(
          remainingPrincipal: loan.remainingPrincipal,
          annualInterestRate: loan.annualRate,
          daysInPeriod: 1,
          baseDays: 365,
        );
      }
    }
    enterprise.dailyLoanInterest = totalDailyInterest;

    // 4. Начисление процентов по овердрафту при отрицательном остатке денег (§9, §10, T27)
    final cashBalance = enterprise.ledger.getBalance(Account.a51).netAmount;
    if (cashBalance < Money.zero) {
      final overdraftDebt = -cashBalance;
      final overdraftInterest = interestForPeriod(
        remainingPrincipal: overdraftDebt,
        annualInterestRate:
            enterprise.settings.finance.overdraftRate +
            (enterprise.overdraftRateModifier / 100.0),
        daysInPeriod: 1,
        baseDays: 365,
      );
      if (overdraftInterest > Money.zero) {
        enterprise.ledger.post(
          date: enterprise.currentDate,
          debit: Account.a91Interest,
          credit: Account.a66,
          amount: overdraftInterest,
          description: 'Проценты по овердрафту',
          tags: ['overdraft', 'interest'],
        );
      }
    }
  }
}
