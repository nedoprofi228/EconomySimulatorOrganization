import '../accounting/accounts.dart';
import '../model/enterprise.dart';
import '../money.dart';
import '../reports/monthly_report.dart';
import 'base_system.dart';
import 'tax_system.dart';

/// Подсистема 13: Конец месяца (закрытие 20/26/44 -> 90, 90/91 -> 99, налог на прибыль, MonthlyReport, снимок).
class MonthCloseSystem implements SimulationSubsystem {
  const MonthCloseSystem();

  @override
  String get name => 'MonthClose';

  @override
  void step(Enterprise enterprise, int dayIndex, int seed) {
    final curDate = enterprise.currentDate;
    if (!curDate.isLastDayOfMonth) return;

    // 1. Зачёт входного НДС и начисление налога на прибыль за квартал (§3, §4, T25)
    const TaxSystem().processQuarterAccruals(enterprise, dayIndex, seed);

    // 2. Закрытие счетов затрат 20, 26, 44 -> 90 (директ-костинг, T29)
    _closeCostAccounts(enterprise);

    // 3. Закрытие счетов финансовых результатов 90 и 91 -> 99 (Прибыли и убытки, T29)
    _closeResultAccounts(enterprise);

    // 4. Формирование месячного отчёта (MonthlyReport, T29)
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
}
