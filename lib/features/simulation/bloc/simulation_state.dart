import 'package:equatable/equatable.dart';
import '../../../engine/accounting/accounts.dart';
import '../../../engine/accounting/statements.dart';
import '../../../engine/calendar.dart';
import '../../../engine/model/game_event.dart';
import '../../../engine/model/obligation.dart';
import '../../../engine/money.dart';
import '../../../engine/reports/operation_feed.dart';
import '../../../engine/simulation.dart';

/// Статус симуляции в SimulationBloc (ARCHITECTURE.md §4).
enum SimulationStatus { idle, paused, running, awaitingDecision, collapsed }

/// Неизменяемая проекция состояния симуляции для отображения в интерфейсе.
class SimView extends Equatable {
  final SimDate date;
  final double dayProgress;
  final String timeOfDay;
  final Money cash;
  final Money dailyRevenue;
  final Money netProfitMonth;
  final Money monthRevenueNet;
  final double rosMonth;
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

  const SimView({
    required this.date,
    required this.dayProgress,
    required this.timeOfDay,
    required this.cash,
    required this.dailyRevenue,
    required this.netProfitMonth,
    this.monthRevenueNet = Money.zero,
    this.rosMonth = 0.0,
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
  });

  factory SimView.fromSimulation(Simulation sim, {double dayProgress = 0.0}) {
    final ent = sim.enterprise;
    final cash50 = ent.ledger.getBalance(Account.a50).netAmount;
    final cash51 = ent.ledger.getBalance(Account.a51).netAmount;
    final totalCash =
        (cash50 > Money.zero ? cash50 : Money.zero) +
        (cash51 > Money.zero ? cash51 : Money.zero);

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

    for (final eq in ent.brokenEquipment) {
      warnings.add('Оборудование вышло из строя: $eq');
    }

    return SimView(
      date: ent.currentDate,
      dayProgress: dayProgress,
      timeOfDay: timeStr,
      cash: totalCash,
      dailyRevenue: dRev,
      netProfitMonth: netProfitMonth,
      monthRevenueNet: monthRevenueNet,
      rosMonth: rosMonth,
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
    );
  }

  @override
  List<Object?> get props => [
    date,
    dayProgress,
    timeOfDay,
    cash,
    dailyRevenue,
    netProfitMonth,
    monthRevenueNet,
    rosMonth,
    crisisLevel,
    recentFeed.length,
    activeEvent?.id,
    warnings,
    daysInSimulation,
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
