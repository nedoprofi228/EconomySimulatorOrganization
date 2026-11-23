import '../accounting/accounts.dart';
import '../model/enterprise.dart';
import '../model/obligation.dart';
import '../money.dart';
import 'base_system.dart';
import 'obligations_calendar.dart';

/// Подсистема 12: Кризис (F214: прогноз кассового разрыва на 30 дней, просрочки, пени, крах §9).
class CrisisSystem implements SimulationSubsystem {
  const CrisisSystem();

  @override
  String get name => 'Crisis';

  @override
  void step(Enterprise enterprise, int dayIndex, int seed) {
    // 1. Контроль просрочек и начисление пени по просроченным обязательствам
    _processOverdueAndPenalties(enterprise);

    // 2. Расчёт 30-дневного прогноза кассовых разрывов (F214)
    final forecast = ObligationsCalendar.computeForecast(enterprise);
    enterprise.cashGapForecast = forecast;

    // 3. Оценка уровня кризиса предприятия (§9)
    _evaluateCrisisLevel(enterprise, forecast.hasShortfall);
  }

  /// Начисляет пеню (1/360 ставки рефинансирования) за каждый день просрочки платежей (§9).
  void _processOverdueAndPenalties(Enterprise enterprise) {
    final penaltyFraction =
        enterprise.settings.crisis.penaltyDailyRateFraction; // 1 / 360
    final refinancingRate =
        enterprise.settings.finance.refinancingRate +
        (enterprise.refinancingRateModifier / 100.0);
    final dailyPenaltyRate = refinancingRate * penaltyFraction;

    for (final ob in enterprise.obligations) {
      if (ob.isFullyPaid) continue;

      // Если текущая дата позже даты платежа, обязательство считается просроченным
      if (enterprise.currentDate.compareTo(ob.dueDate) > 0) {
        ob.isOverdue = true;
        ob.daysOverdue = enterprise.currentDate.dayIndex - ob.dueDate.dayIndex;

        // Начисление суточной пени на остаток неоплаченного долга
        final dailyPenalty = ob.remainingAmount.multiplyRate(dailyPenaltyRate);
        if (dailyPenalty > Money.zero) {
          final isTaxObligation =
              ob.type == ObligationType.vatTax ||
              ob.type == ObligationType.profitTax ||
              ob.type == ObligationType.payrollIncomeTax;
          final debitAcc = isTaxObligation ? Account.a99 : Account.a91;
          final creditAcc = isTaxObligation ? Account.a68 : Account.a76;

          enterprise.ledger.post(
            date: enterprise.currentDate,
            debit: debitAcc,
            credit: creditAcc,
            amount: dailyPenalty,
            description:
                'Пеня за просрочку платежа (${ob.description}): день ${ob.daysOverdue}',
            tags: ['penalty', 'crisis', ob.id],
          );
          ob.accumulatedPenalty = ob.accumulatedPenalty + dailyPenalty;
        }
      }
    }
  }

  /// Оценивает текущий уровень кризиса предприятия по трём ступеням из ECONOMIC_MODEL.md §9.
  void _evaluateCrisisLevel(Enterprise enterprise, bool hasShortfall) {
    final totalOverdue = enterprise.totalOverdueAmount;
    final maxDays = enterprise.maxDaysOverdue;
    final daysThreshold = enterprise.settings.crisis.daysOverdueBeforeCrash;
    final amountThreshold = enterprise.settings.crisis.overdueThresholdAmount;

    // Уровень 3: Финансовый крах (§9)
    // просрочка >= 90 дней, сумма просрочки >= 10 000 Br и нет доступного финансирования
    if (maxDays >= daysThreshold &&
        totalOverdue >= amountThreshold &&
        !enterprise.hasAvailableFinancing) {
      enterprise.crisisLevel = CrisisLevel.bankruptcy;
    } else if (enterprise.hasOverdueMandatory) {
      // Уровень 2: Критично (§9)
      // есть хотя бы один просроченный обязательный платёж (зарплата, налоги, взносы, кредит, аренда)
      enterprise.crisisLevel = CrisisLevel.critical;
    } else if (hasShortfall) {
      // Уровень 1: Предупреждение (§9)
      // прогноз кассового разрыва на 30 дней > 0 (F214)
      enterprise.crisisLevel = CrisisLevel.warning;
    } else {
      // Норма
      enterprise.crisisLevel = CrisisLevel.none;
    }
  }
}
