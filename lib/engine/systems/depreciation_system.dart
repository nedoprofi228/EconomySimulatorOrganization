import '../accounting/accounts.dart';
import '../calendar.dart';
import '../formulas/fixed_assets.dart';
import '../model/enterprise.dart';
import '../money.dart';
import 'base_system.dart';

/// Подсистема начисления амортизации основных средств (§6, §11.4, F04).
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

  /// Начисляет ежемесячную амортизацию в последний день месяца по динамическому списку ОС (§6, F04).
  void processDepreciation(Enterprise enterprise) {
    final date = enterprise.currentDate;
    if (!date.isLastDayOfMonth) {
      return;
    }

    for (final eq in enterprise.equipment) {
      // Амортизация начинается с 1-го числа месяца, следующего за месяцем ввода в эксплуатацию (commissionedDate) (§6, F04)
      final isCommissionedBeforeThisMonth =
          (date.year > eq.commissionedDate.year) ||
          (date.year == eq.commissionedDate.year &&
              date.month > eq.commissionedDate.month);
      if (!isCommissionedBeforeThisMonth) {
        continue;
      }

      // Суммируем ранее начисленную амортизацию по данному объекту
      var accumulated = Money.zero;
      for (final p in enterprise.ledger.postings) {
        if (p.credit == Account.a02 && p.tags.contains(eq.id)) {
          accumulated = accumulated + p.amount;
        }
      }

      if (accumulated >= eq.cost) {
        // Объект полностью самортизирован (§6)
        eq.residualValue = Money.zero;
        continue;
      }

      final remaining = eq.cost - accumulated;

      // Определение метода амортизации: метод объекта или метод по умолчанию из настроек
      final method = eq.method.isNotEmpty && eq.method != 'default'
          ? eq.method
          : enterprise.settings.depreciation.defaultMethod;

      Money deprAmount;
      switch (method) {
        case 'syd':
          // Метод суммы чисел лет (СЧЛ, кумулятивный, F072)
          final sydScheduleRes = sumOfYearsDigitsSchedule(
            initialCost: eq.cost,
            usefulLifeYears: eq.usefulLifeYears,
          );
          if (sydScheduleRes.isDefined) {
            final schedule = sydScheduleRes.valueOrThrow;
            final monthsSinceCommission =
                (date.year - eq.commissionedDate.year) * 12 +
                (date.month - eq.commissionedDate.month - 1);
            final yearIndex = (monthsSinceCommission ~/ 12).clamp(
              0,
              schedule.length - 1,
            );
            final annualDepr = schedule[yearIndex].depreciation;
            deprAmount = Money((annualDepr.kopecks / 12.0).round());
          } else {
            deprAmount = eq.monthlyDepreciation;
          }
        case 'declining_balance':
          // Метод уменьшаемого остатка (F075)
          final dbScheduleRes = decliningBalanceSchedule(
            initialCost: eq.cost,
            usefulLifeYears: eq.usefulLifeYears,
            accelerationFactor:
                enterprise.settings.depreciation.acceleratedCoefficient,
          );
          if (dbScheduleRes.isDefined) {
            final schedule = dbScheduleRes.valueOrThrow;
            final monthsSinceCommission =
                (date.year - eq.commissionedDate.year) * 12 +
                (date.month - eq.commissionedDate.month - 1);
            final yearIndex = (monthsSinceCommission ~/ 12).clamp(
              0,
              schedule.length - 1,
            );
            final annualDepr = schedule[yearIndex].depreciation;
            deprAmount = Money((annualDepr.kopecks / 12.0).round());
          } else {
            deprAmount = eq.monthlyDepreciation;
          }
        case 'productive':
          // Производительный метод (F078)
          final monthlyOutput = enterprise.monthlyProduced;
          final expectedTotalOutput = 1000 * eq.usefulLifeYears * 365;
          final prodRes = productiveDepreciation(
            initialCost: eq.cost,
            totalPlannedResource: expectedTotalOutput,
            actualProduction: monthlyOutput,
            accumulatedDepreciation: accumulated,
          );
          deprAmount = prodRes.isDefined
              ? prodRes.valueOrThrow
              : eq.monthlyDepreciation;
        case 'linear':
        default:
          deprAmount = eq.monthlyDepreciation > Money.zero
              ? eq.monthlyDepreciation
              : Money((eq.cost.kopecks / (eq.usefulLifeYears * 12.0)).round());
      }

      if (deprAmount > remaining) {
        deprAmount = remaining;
      }

      if (deprAmount <= Money.zero) continue;

      eq.residualValue = remaining - deprAmount;

      final debitAccount = eq.debitAccountCode == '44'
          ? Account.a44
          : Account.a26;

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
