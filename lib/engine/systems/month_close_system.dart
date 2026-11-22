import '../accounting/accounts.dart';
import '../accounting/statements.dart';
import '../calendar.dart';
import '../model/enterprise.dart';
import '../money.dart';
import '../reports/monthly_report.dart';
import 'base_system.dart';
import 'tax_system.dart';

/// Подсистема 13: Конец месяца (закрытие 20/26/44 -> 90, 90/91 -> 99, налог на прибыль, годовое 99 -> 84, MonthlyReport).
class MonthCloseSystem implements SimulationSubsystem {
  const MonthCloseSystem();

  @override
  String get name => 'MonthClose';

  @override
  void step(Enterprise enterprise, int dayIndex, int seed) {
    final curDate = enterprise.currentDate;
    if (!curDate.isLastDayOfMonth) return;

    // 1. Закрытие счетов затрат 20, 26, 44 -> 90 (директ-костинг, T29, F01)
    // ОБЯЗАТЕЛЬНО ДО начисления налога на прибыль, чтобы счёт 20 попал в себестоимость продаж!
    _closeCostAccounts(enterprise);

    // 2. Зачёт входного НДС и начисление налога на прибыль за квартал (§3, §4, T25, F01)
    const TaxSystem().processQuarterAccruals(enterprise, dayIndex, seed);

    // 3. Закрытие счетов финансовых результатов 90 и 91 -> 99 (Прибыли и убытки, T29)
    _closeResultAccounts(enterprise);

    // 4. Годовое закрытие 31 декабря: перенос сальдо сч. 99 на сч. 84 (§2, F01)
    if (curDate.month == 12 && curDate.day == 31) {
      _closeYearResult(enterprise);
    }

    // 5. Перенос начисленной переменной электроэнергии к оплате на 15-е число следующего месяца (F01)
    enterprise.payableVariableElectricity =
        enterprise.payableVariableElectricity +
        enterprise.accruedVariableElectricity;
    enterprise.accruedVariableElectricity = Money.zero;

    // 6. Формирование месячного отчёта (MonthlyReport, T29)
    final report = MonthlyReport.generate(enterprise, month: curDate);
    enterprise.monthlyReports.add(report);
  }

  /// Закрывает счета затрат 20, 26, 44 на счёт 90 (§5 шаг 13, T29).
  void _closeCostAccounts(Enterprise enterprise) {
    final curDate = enterprise.currentDate;

    // Списание общехозяйственных расходов: Дт 90.Управленческие Кт 26
    final bal26 = enterprise.ledger.getBalance(Account.a26).netAmount;
    if (bal26 > Money.zero) {
      enterprise.ledger.post(
        date: curDate,
        debit: Account.a90Admin,
        credit: Account.a26,
        amount: bal26,
        description:
            'Списание общехозяйственных затрат за месяц (директ-костинг)',
        tags: ['month_close', 'close_26'],
      );
    }

    // Списание коммерческих расходов: Дт 90.Коммерческие Кт 44
    final bal44 = enterprise.ledger.getBalance(Account.a44).netAmount;
    if (bal44 > Money.zero) {
      enterprise.ledger.post(
        date: curDate,
        debit: Account.a90Selling,
        credit: Account.a44,
        amount: bal44,
        description: 'Списание коммерческих расходов за месяц',
        tags: ['month_close', 'close_44'],
      );
    }

    // Списание затрат основного производства (труд пекарей): Дт 90.Себестоимость Кт 20
    final bal20 = enterprise.ledger.getBalance(Account.a20).netAmount;
    if (bal20 > Money.zero) {
      enterprise.ledger.post(
        date: curDate,
        debit: Account.a90Cost,
        credit: Account.a20,
        amount: bal20,
        description: 'Списание затрат производства на себестоимость продаж',
        tags: ['month_close', 'close_20'],
      );
    }
  }

  /// Закрывает финансовые результаты со счетов 90 и 91 на счёт 99 (§5 шаг 13, T29).
  void _closeResultAccounts(Enterprise enterprise) {
    final curDate = enterprise.currentDate;

    // 1. Реформация счёта 90 (Текущая деятельность):
    // Кредит (выручка) минус Дебет (себестоимость, НДС, управленческие, коммерческие, списания)
    var net90 = Money.zero;
    for (final acc in Account.values.where((a) => a.syntheticCode == '90')) {
      final bal = enterprise.ledger.getBalance(acc);
      net90 = net90 + (bal.credit - bal.debit);
    }

    if (net90 > Money.zero) {
      // Прибыль от реализации: Дт 90 Кт 99
      enterprise.ledger.post(
        date: curDate,
        debit: Account.a90,
        credit: Account.a99,
        amount: net90,
        description: 'Закрытие месяца: прибыль от реализации',
        tags: ['month_close', 'close_90'],
      );
    } else if (net90 < Money.zero) {
      // Убыток от реализации: Дт 99 Кт 90
      enterprise.ledger.post(
        date: curDate,
        debit: Account.a99,
        credit: Account.a90,
        amount: -net90,
        description: 'Закрытие месяца: убыток от реализации',
        tags: ['month_close', 'close_90'],
      );
    }

    // 2. Реформация счёта 91 (Прочие доходы и расходы):
    // Кредит (прочие доходы) минус Дебет (проценты, пени, прочие расходы)
    var net91 = Money.zero;
    for (final acc in Account.values.where((a) => a.syntheticCode == '91')) {
      final bal = enterprise.ledger.getBalance(acc);
      net91 = net91 + (bal.credit - bal.debit);
    }

    if (net91 > Money.zero) {
      // Прибыль по прочим доходам: Дт 91 Кт 99
      enterprise.ledger.post(
        date: curDate,
        debit: Account.a91,
        credit: Account.a99,
        amount: net91,
        description: 'Закрытие месяца: сальдо прочих доходов',
        tags: ['month_close', 'close_91'],
      );
    } else if (net91 < Money.zero) {
      // Убыток/проценты по прочим расходам: Дт 99 Кт 91
      enterprise.ledger.post(
        date: curDate,
        debit: Account.a99,
        credit: Account.a91,
        amount: -net91,
        description: 'Закрытие месяца: сальдо прочих расходов и процентов',
        tags: ['month_close', 'close_91'],
      );
    }
  }

  /// Годовое закрытие счетов 31 декабря (§2, F01):
  /// - Сальдо счёта 99 переносится на счёт 84 (чистая прибыль / непокрытый убыток).
  /// - При налоговом убытке за год увеличивается accumulatedLossCarryforward (§4).
  void _closeYearResult(Enterprise enterprise) {
    final curDate = enterprise.currentDate;
    final bal99 = enterprise.ledger.getBalance(Account.a99);
    final netProfit99 = bal99.credit - bal99.debit;

    if (netProfit99 > Money.zero) {
      enterprise.ledger.post(
        date: curDate,
        debit: Account.a99,
        credit: Account.a84,
        amount: netProfit99,
        description:
            'Годовое закрытие: списание чистой прибыли года на нераспределённую прибыль',
        tags: ['year_close', 'close_99', 'retained_earnings'],
      );
    } else if (netProfit99 < Money.zero) {
      enterprise.ledger.post(
        date: curDate,
        debit: Account.a84,
        credit: Account.a99,
        amount: -netProfit99,
        description:
            'Годовое закрытие: списание чистого убытка года на непокрытый убыток',
        tags: ['year_close', 'close_99', 'uncovered_loss'],
      );
    }

    // Если за год получен налоговый убыток, увеличиваем перенос убытков прошлых лет (§4)
    if (enterprise.settings.tax.lossCarryforward) {
      final stmt = generateIncomeStatement(
        enterprise.ledger,
        from: SimDate(curDate.year, 1, 1),
        to: curDate,
      );
      if (stmt.profitBeforeTax < Money.zero) {
        final yearlyLoss = -stmt.profitBeforeTax;
        enterprise.accumulatedLossCarryforward =
            enterprise.accumulatedLossCarryforward + yearlyLoss;
      }
    }
  }
}
