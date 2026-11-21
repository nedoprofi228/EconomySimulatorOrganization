import '../accounting/accounts.dart';
import '../calendar.dart';
import '../model/enterprise.dart';
import '../money.dart';
import 'base_system.dart';

/// Подсистема начисления амортизации основных средств (§6, §11.4).
///
/// Начисление производится в последний день месяца ([SimDate.isLastDayOfMonth]).
/// Проводки:
/// - Дт 26 Кт 02: производственное и общехозяйственное оборудование пекарни (печь, тестомес, расстойка, мебель).
/// - Дт 44 Кт 02: торговое оборудование и витрина (холодильное оборудование и витрина).
///
/// Денежного платежа нет (расход периода, накапливающийся на счёте 02 и уменьшающий чистую стоимость ОС на балансе).
class DepreciationSystem implements SimulationSubsystem {
  const DepreciationSystem();

  @override
  String get name => 'Depreciation';

  @override
  void step(Enterprise enterprise, int dayIndex, int seed) {
    processDepreciation(enterprise);
  }

  /// Начисляет ежемесячную амортизацию в последний день месяца.
  void processDepreciation(Enterprise enterprise) {
    final date = enterprise.currentDate;
    if (!date.isLastDayOfMonth) {
      return;
    }

    for (final eq in enterprise.preset.equipment) {
      // Суммируем ранее начисленную амортизацию по данному объекту
      var accumulated = Money.zero;
      for (final p in enterprise.ledger.postings) {
        if (p.credit == Account.a02 && p.tags.contains(eq.id)) {
          accumulated = accumulated + p.amount;
        }
      }

      if (accumulated >= eq.cost) {
        // Объект полностью самортизирован (§6)
        continue;
      }

      final remaining = eq.cost - accumulated;
      final deprAmount = eq.monthlyDepreciation > remaining
          ? remaining
          : eq.monthlyDepreciation;

      if (deprAmount <= Money.zero) continue;

      // Холодильное оборудование и витрина (магазин) относятся к расходам на реализацию (44),
      // остальное оборудование пекарни — к общехозяйственным / производственным затратам (26)
      final debitAccount = (eq.id == 'fridge') ? Account.a44 : Account.a26;

      enterprise.ledger.post(
        date: date,
        debit: debitAccount,
        credit: Account.a02,
        amount: deprAmount,
        description: 'Амортизация ОС: ${eq.name}',
        tags: ['depreciation', eq.id],
      );
    }
  }
}
