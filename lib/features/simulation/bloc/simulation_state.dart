import 'package:equatable/equatable.dart';
import '../../../engine/accounting/accounts.dart';
import '../../../engine/accounting/statements.dart';
import '../../../engine/calendar.dart';
import '../../../engine/cases/case_definition.dart';
import '../../../engine/cases/case_evaluator.dart';
import '../../../engine/cases/cases_catalog.dart';
import '../../../engine/model/enterprise.dart';
import '../../../engine/model/game_event.dart';
import '../../../engine/model/obligation.dart';
import '../../../engine/money.dart';
import '../../../engine/reports/bakery_pipeline.dart';
import '../../../engine/reports/business_pulse.dart';
import '../../../engine/reports/cash_reserve.dart';
import '../../../engine/reports/month_summary.dart';
import '../../../engine/reports/operation_feed.dart';
import '../../../engine/simulation.dart';
import '../../../engine/systems/obligations_calendar.dart';

/// Статус симуляции в SimulationBloc (ARCHITECTURE.md §4).
enum SimulationStatus { idle, paused, running, awaitingDecision, collapsed }

/// Точка графика чистой прибыли по месяцам (в тыс. Br).
class MonthlyProfitPoint extends Equatable {
  final String label;
  final double profitThousands;
  final bool isCurrent;

  const MonthlyProfitPoint({
    required this.label,
    required this.profitThousands,
    this.isCurrent = false,
  });

  @override
  List<Object?> get props => [label, profitThousands, isCurrent];
}

/// Неизменяемая проекция состояния симуляции для отображения в интерфейсе.
class SimView extends Equatable {
  final SimDate date;
  final double dayProgress;
  final String timeOfDay;
  final Money cash;
  final Money cashRegister;
  final Money bankAccount;
  final Money cashInTransit;
  final Money dailyRevenue;
  final Money netProfitMonth;
  final Money monthRevenueNet;
  final double rosMonth;
  final int headcount;
  final Money loanPrincipal;
  final Money loanMonthlyAnnuity;
  final Money vatPayable;
  final Money incomeTaxPayable;
  final Money fsznPayable;
  final Money pitPayable;
  final Money upcomingPayments7Days;
  final List<Money> cashForecast16Days;
  final List<MonthlyProfitPoint> monthlyProfits;
  final Money estimatedUnaccruedMonthlyFixed;
  final MonthSummary? lastClosedMonthSummary;
  final CrisisLevel crisisLevel;
  final List<FeedItem> recentFeed;
  final GameEvent? activeEvent;
  final List<String> warnings;
  final int daysInSimulation;
  final Map<String, int> dailyProduction;
  final Map<String, int> dailySales;
  final Map<String, int> finishedGoodsStock;
  final Map<String, double> materialStock;
  final Map<String, double> equipmentCondition;
  final Money freeCash;
  final CashReserveBreakdown? cashReserve;
  final Money estimatedFullMonthProfit;
  final BakeryPipelineSnapshot? pipelineSnapshot;
  final List<PulseSignal> pulseSignals;
  final String weatherLabel;
  final CaseEvaluationResult? caseEvaluation;

  const SimView({
    required this.date,
    required this.dayProgress,
    required this.timeOfDay,
    required this.cash,
    this.cashRegister = Money.zero,
    this.bankAccount = Money.zero,
    this.cashInTransit = Money.zero,
    required this.dailyRevenue,
    required this.netProfitMonth,
    this.monthRevenueNet = Money.zero,
    this.rosMonth = 0.0,
    this.headcount = 8,
    this.loanPrincipal = Money.zero,
    this.loanMonthlyAnnuity = Money.zero,
    this.vatPayable = Money.zero,
    this.incomeTaxPayable = Money.zero,
    this.fsznPayable = Money.zero,
    this.pitPayable = Money.zero,
    this.upcomingPayments7Days = Money.zero,
    this.cashForecast16Days = const [],
    this.monthlyProfits = const [],
    this.estimatedUnaccruedMonthlyFixed = Money.zero,
    this.lastClosedMonthSummary,
    required this.crisisLevel,
    required this.recentFeed,
    this.activeEvent,
    this.warnings = const [],
    required this.daysInSimulation,
    this.dailyProduction = const {},
    this.dailySales = const {},
    this.finishedGoodsStock = const {},
    this.materialStock = const {},
    this.equipmentCondition = const {},
    this.freeCash = Money.zero,
    this.cashReserve,
    this.estimatedFullMonthProfit = Money.zero,
    this.pipelineSnapshot,
    this.pulseSignals = const [],
    this.weatherLabel = 'Обычная погода',
    this.caseEvaluation,
  });

  static String _shortMonthLabel(int month) => switch (month) {
    1 => 'Янв',
    2 => 'Фев',
    3 => 'Мар',
    4 => 'Апр',
    5 => 'Май',
    6 => 'Июн',
    7 => 'Июл',
    8 => 'Авг',
    9 => 'Сен',
    10 => 'Окт',
    11 => 'Ноя',
    12 => 'Дек',
    _ => '',
  };

  factory SimView.fromSimulation(Simulation sim, {double dayProgress = 0.0}) {
    final ent = sim.enterprise;
    final cash50 = ent.ledger.getBalance(Account.a50).netAmount;
    final cash51 = ent.ledger.getBalance(Account.a51).netAmount;
    final cash57 = ent.ledger.getBalance(Account.a57).netAmount;
    final cashReg = cash50 > Money.zero ? cash50 : Money.zero;
    final cashTrans = cash57 > Money.zero ? cash57 : Money.zero;
    final totalCash = cashReg + (cash51 > Money.zero ? cash51 : Money.zero);

    var dRev = Money.zero;
    for (final p in ent.preset.products) {
      final sold = ent.dailySales[p.id] ?? 0;
      final price = ent.retailPrices[p.id] ?? p.retailPriceWithVat;
      dRev = dRev + (price * sold);
    }

    final startOfMonth = SimDate(
      ent.currentDate.year,
      ent.currentDate.month,
      1,
    );
    final pnl = generateIncomeStatement(
      ent.ledger,
      from: startOfMonth,
      to: ent.currentDate,
    );
    final monthRevenueNet = pnl.revenueNet;
    final netProfitMonth = pnl.netProfit;
    final rosMonth = monthRevenueNet > Money.zero
        ? (netProfitMonth.kopecks / monthRevenueNet.kopecks * 100)
        : 0.0;

    // Реальная сумма предстоящих платежей на ближайшие 7 дней
    var payments7d = Money.zero;
    final trackedIds = <String>{};
    for (final ob in ent.obligations) {
      if (!ob.isFullyPaid) {
        payments7d = payments7d + ob.remainingAmount;
        trackedIds.add(ob.id);
      }
    }
    for (var d = 0; d < 7; d++) {
      final targetDate = ent.currentDate.addDays(d);
      final scheduled = ObligationsCalendar.getScheduledObligationsForDate(
        ent,
        targetDate,
        forCashForecast: true,
      );
      for (final ob in scheduled) {
        if (!trackedIds.contains(ob.id)) {
          payments7d = payments7d + ob.originalAmount;
          trackedIds.add(ob.id);
        }
      }
    }

    // Реальный прогноз денег на 16 дней вперёд (точка 0 — текущий остаток)
    final forecastSource =
        (ent.cashGapForecast != null &&
            ent.cashGapForecast!.dailyBalances.length >= 16)
        ? ent.cashGapForecast!
        : ObligationsCalendar.computeForecast(ent, horizonDays: 16);
    final cashForecast16 = <Money>[
      cash51 + cashReg,
      ...forecastSource.dailyBalances.take(16),
    ];

    // Реальные помесячные итоги прибыли (до 3 закрытых месяцев + текущий месяц)
    final recentClosed = ent.monthlyReports.length > 3
        ? ent.monthlyReports.sublist(ent.monthlyReports.length - 3)
        : ent.monthlyReports;
    final monthlyProfits = <MonthlyProfitPoint>[
      for (final rep in recentClosed)
        MonthlyProfitPoint(
          label: _shortMonthLabel(rep.month.month),
          profitThousands: rep.incomeStatement.netProfit.toByn() / 1000.0,
          isCurrent: false,
        ),
    ];
    final lastClosed = recentClosed.isNotEmpty ? recentClosed.last : null;
    final isCurrentAlreadyClosed =
        lastClosed != null &&
        lastClosed.month.year == ent.currentDate.year &&
        lastClosed.month.month == ent.currentDate.month;
    if (!isCurrentAlreadyClosed) {
      monthlyProfits.add(
        MonthlyProfitPoint(
          label: _shortMonthLabel(ent.currentDate.month),
          profitThousands: netProfitMonth.toByn() / 1000.0,
          isCurrent: true,
        ),
      );
    }

    // Оценка ещё не начисленных в этом месяце ФОТ+взносов и амортизации (начисляются в последний день месяца)
    final hasMonthPayrollAccrual = ent.ledger.postings.any(
      (p) =>
          p.date.compareTo(startOfMonth) >= 0 &&
          p.date.compareTo(ent.currentDate) <= 0 &&
          p.tags.contains('salary_accrual'),
    );
    var unaccruedFixed = Money.zero;
    if (!hasMonthPayrollAccrual) {
      final monthlyGross = ent.employees.fold<Money>(
        Money.zero,
        (s, e) => s + e.monthlySalary,
      );
      final contribBp =
          ent.settings.payroll.fsznEmployerPensionBp +
          ent.settings.payroll.fsznEmployerSocialBp +
          ent.settings.payroll.belgosstrakhBp;
      final monthlyDepr = ent.equipment.fold<Money>(
        Money.zero,
        (s, e) => s + e.monthlyDepreciation,
      );
      unaccruedFixed =
          monthlyGross + monthlyGross.percentBp(contribBp) + monthlyDepr;
    }

    // Остатки кредитов и налоговых счетов
    final loanAnnuity = ent.loans.fold<Money>(
      Money.zero,
      (s, l) => s + l.monthlyAnnuity,
    );
    final vatBal = ent.ledger.getBalance(Account.a68Vat).credit;
    final incomeTaxBal = ent.ledger.getBalance(Account.a68IncomeTax).credit;
    final fsznBal = ent.ledger.getBalance(Account.a69).credit;
    final pitBal = ent.ledger.getBalance(Account.a68Pit).credit;

    // Расчёт времени суток из dayProgress: день с 08:00 до 20:00 (12 рабочих часов)
    final totalMinutes =
        (8 * 60) + (dayProgress.clamp(0.0, 1.0) * 12 * 60).round();
    final hour = (totalMinutes ~/ 60).toString().padLeft(2, '0');
    final minute = (totalMinutes % 60).toString().padLeft(2, '0');
    final timeStr = '$hour:$minute';

    final feed = OperationFeed.fromLedger(ent.ledger);
    final recentFeed = feed.reversed.take(15).toList();

    final warnings = <String>[];
    if (ent.crisisLevel == CrisisLevel.warning) {
      warnings.add('Внимание: прогнозируется кассовый разрыв!');
    } else if (ent.crisisLevel == CrisisLevel.critical) {
      warnings.add(
        'Критическое состояние: просрочены обязательства, начисляется пеня!',
      );
    } else if (ent.crisisLevel == CrisisLevel.bankruptcy) {
      warnings.add('Банкротство предприятия!');
    }

    for (final eqId in ent.brokenEquipment) {
      final eqName =
          ent.equipment.where((e) => e.id == eqId).firstOrNull?.name ??
          ent.preset.equipment.where((e) => e.id == eqId).firstOrNull?.name ??
          eqId;
      warnings.add('Оборудование вышло из строя: $eqName');
    }

    final cashReserve = computeCashReserve(ent);
    final freeCash = cashReserve.freeCash;
    final estimatedFullMonthProfit = computeEstimatedFullMonthProfit(ent);
    final pipelineSnapshot = buildBakeryPipeline(ent);
    final pulseSignals = buildBusinessPulse(
      ent,
      reserve: cashReserve,
      pipeline: pipelineSnapshot,
    );

    final weatherLabel = switch (ent.weatherToday) {
      WeatherType.good => 'Солнечно (+10%)',
      WeatherType.bad => 'Непогода (−16%)',
      WeatherType.normal => 'Обычная погода',
    };

    final activeCaseDef = CasesCatalog.findById(ent.activeCaseId);
    final caseEvaluation = activeCaseDef != null
        ? evaluateCase(ent, activeCaseDef)
        : null;

    return SimView(
      date: ent.currentDate,
      dayProgress: dayProgress,
      timeOfDay: timeStr,
      cash: totalCash,
      cashRegister: cashReg,
      bankAccount: cash51,
      cashInTransit: cashTrans,
      dailyRevenue: dRev,
      netProfitMonth: netProfitMonth,
      monthRevenueNet: monthRevenueNet,
      rosMonth: rosMonth,
      headcount: ent.employees.length,
      loanPrincipal: ent.loanPrincipal,
      loanMonthlyAnnuity: loanAnnuity,
      vatPayable: vatBal,
      incomeTaxPayable: incomeTaxBal,
      fsznPayable: fsznBal,
      pitPayable: pitBal,
      upcomingPayments7Days: payments7d,
      cashForecast16Days: cashForecast16,
      monthlyProfits: monthlyProfits,
      estimatedUnaccruedMonthlyFixed: unaccruedFixed,
      lastClosedMonthSummary: buildLastMonthSummary(ent.monthlyReports),
      crisisLevel: ent.crisisLevel,
      recentFeed: recentFeed,
      activeEvent: sim.pendingEvent,
      warnings: warnings,
      daysInSimulation: ent.dayIndex,
      dailyProduction: Map.from(ent.lastDailyProduction),
      dailySales: Map.from(ent.dailySales),
      finishedGoodsStock: Map.from(ent.finishedGoodsStock),
      materialStock: Map.from(ent.materialStock),
      equipmentCondition: Map.from(ent.equipmentCondition),
      freeCash: freeCash,
      cashReserve: cashReserve,
      estimatedFullMonthProfit: estimatedFullMonthProfit,
      pipelineSnapshot: pipelineSnapshot,
      pulseSignals: pulseSignals,
      weatherLabel: weatherLabel,
      caseEvaluation: caseEvaluation,
    );
  }

  @override
  List<Object?> get props => [
    date,
    dayProgress,
    timeOfDay,
    cash,
    cashRegister,
    bankAccount,
    cashInTransit,
    dailyRevenue,
    netProfitMonth,
    monthRevenueNet,
    rosMonth,
    headcount,
    loanPrincipal,
    upcomingPayments7Days,
    monthlyProfits,
    lastClosedMonthSummary?.month,
    crisisLevel,
    recentFeed.length,
    activeEvent?.id,
    warnings,
    daysInSimulation,
    freeCash,
    estimatedFullMonthProfit,
    pulseSignals.length,
    weatherLabel,
    caseEvaluation?.caseDefinition.id,
    caseEvaluation?.achievedCount,
    caseEvaluation?.isTermCompleted,
  ];
}

/// Состояние [SimulationBloc] (ARCHITECTURE.md §4).
class SimulationState extends Equatable {
  final SimulationStatus status;
  final int speed;
  final int lastSpeed;
  final SimView? view;
  final int revision;
  final String? targetMode;
  final String? activeSlot;
  final bool isAutosaveEnabled;

  const SimulationState({
    this.status = SimulationStatus.idle,
    this.speed = 1,
    this.lastSpeed = 1,
    this.view,
    this.revision = 0,
    this.targetMode,
    this.activeSlot,
    this.isAutosaveEnabled = true,
  });

  SimulationState copyWith({
    SimulationStatus? status,
    int? speed,
    int? lastSpeed,
    SimView? view,
    int? revision,
    String? Function()? targetMode,
    String? activeSlot,
    bool? isAutosaveEnabled,
  }) {
    return SimulationState(
      status: status ?? this.status,
      speed: speed ?? this.speed,
      lastSpeed: lastSpeed ?? this.lastSpeed,
      view: view ?? this.view,
      revision: revision ?? this.revision,
      targetMode: targetMode != null ? targetMode() : this.targetMode,
      activeSlot: activeSlot ?? this.activeSlot,
      isAutosaveEnabled: isAutosaveEnabled ?? this.isAutosaveEnabled,
    );
  }

  @override
  List<Object?> get props => [
    status,
    speed,
    lastSpeed,
    view,
    revision,
    targetMode,
    activeSlot,
    isAutosaveEnabled,
  ];
}
