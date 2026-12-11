import 'dart:convert';

import 'calendar.dart';
import 'decisions/decision.dart';
import 'decisions/decision_applier.dart';
import 'events/catalog/events_catalog.dart';
import 'events/catalog/industry_events_catalog.dart';
import 'events/catalog/realistic_events_catalog.dart';
import 'events/event_definition.dart';
import 'model/enterprise.dart';
import 'model/game_event.dart';
import 'money.dart';
import 'presets/bakery_preset.dart';
import 'settings/realism_settings.dart';
import 'settings/sim_settings.dart';
import 'systems/accruals_system.dart';
import 'systems/crisis_system.dart';
import 'systems/day_start_system.dart';
import 'systems/deliveries_system.dart';
import 'systems/demand_system.dart';
import 'systems/equipment_wear_system.dart';
import 'systems/events_system.dart';
import 'systems/month_close_system.dart';
import 'systems/payments_system.dart';
import 'systems/production_system.dart';
import 'systems/resources_system.dart';
import 'systems/sales_system.dart';
import 'systems/spoilage_system.dart';

/// Фасад симуляции предприятия (ARCHITECTURE.md §5).
///
/// Управляет дневным шагом [step], вызовом 13 подсистем в строгом порядке,
/// проверкой бухгалтерских и экономических инвариантов, сериализацией и детерминизмом.
class Simulation {
  Enterprise enterprise;
  final int seed;

  // 13 подсистем дневного шага симуляции (ARCHITECTURE.md §5)
  final DayStartSystem dayStartSystem;
  final DeliveriesSystem deliveriesSystem;
  final ResourcesSystem resourcesSystem;
  final ProductionSystem productionSystem;
  final DemandSystem demandSystem;
  final SalesSystem salesSystem;
  final SpoilageSystem spoilageSystem;
  final PaymentsSystem paymentsSystem;
  final AccrualsSystem accrualsSystem;
  final EquipmentWearSystem equipmentWearSystem;
  final EventsSystem eventsSystem;
  final CrisisSystem crisisSystem;
  final MonthCloseSystem monthCloseSystem;

  /// Снимки состояния предприятия на 1-е число каждого месяца (T29).
  final List<Map<String, dynamic>> monthlySnapshots;

  /// Журнал всех принятых управленческих решений (T33, T34).
  final List<Decision> decisions;

  /// Очередь решений, ожидающих вступления в силу со следующего дня.
  final List<Decision> pendingDecisions;

  Simulation({
    required this.enterprise,
    required this.seed,
    this.dayStartSystem = const DayStartSystem(),
    this.deliveriesSystem = const DeliveriesSystem(),
    this.resourcesSystem = const ResourcesSystem(),
    this.productionSystem = const ProductionSystem(),
    this.demandSystem = const DemandSystem(),
    this.salesSystem = const SalesSystem(),
    this.spoilageSystem = const SpoilageSystem(),
    this.paymentsSystem = const PaymentsSystem(),
    this.accrualsSystem = const AccrualsSystem(),
    this.equipmentWearSystem = const EquipmentWearSystem(),
    EventsSystem? eventsSystem,
    this.crisisSystem = const CrisisSystem(),
    this.monthCloseSystem = const MonthCloseSystem(),
    List<Map<String, dynamic>>? monthlySnapshots,
    List<Decision>? decisions,
    List<Decision>? pendingDecisions,
  }) : eventsSystem = eventsSystem ?? EventsSystem(),
       monthlySnapshots = monthlySnapshots ?? [],
       decisions = decisions ?? [],
       pendingDecisions = pendingDecisions ?? [];

  /// Ожидающее решение событие (если активно).
  GameEvent? get pendingEvent => eventsSystem.pendingEvent;
  set pendingEvent(GameEvent? event) => eventsSystem.pendingEvent = event;

  /// Создаёт новую симуляцию со стартовым пресетом пекарни (§11).
  factory Simulation.fromPreset({
    BakeryPreset? preset,
    SimSettings? settings,
    int seed = 42,
    bool registerEvents = false,
  }) {
    final effectiveSettings = settings ?? SimSettings.defaults();
    final basePreset = BakeryPreset.defaultPreset();
    final effectivePreset =
        preset ??
        switch (effectiveSettings.realism.difficulty) {
          SimDifficulty.textbook => basePreset,
          SimDifficulty.realistic => basePreset.withInitialCash(
            const Money(850000),
          ),
          SimDifficulty.hard => basePreset.withInitialCash(const Money(600000)),
        };

    final enterprise = Enterprise.fromPreset(
      preset: effectivePreset,
      settings: effectiveSettings,
    );

    final eventsSystem = EventsSystem(
      definitions: registerEvents
          ? [
              ...EventsCatalog.all,
              ...IndustryEventsCatalog.forIndustry(effectivePreset.industry),
              if (effectiveSettings.realism.realisticWearAndEvents)
                ...RealisticEventsCatalog.all,
            ]
          : null,
    );

    return Simulation(
      enterprise: enterprise,
      seed: seed,
      eventsSystem: eventsSystem,
    );
  }

  /// Текущая виртуальная календарная дата предприятия.
  SimDate get currentDate => enterprise.currentDate;

  /// Номер текущего дня симуляции от старта (0, 1, 2, ...).
  int get dayIndex => enterprise.dayIndex;

  /// Регистрирует управленческое решение (вступает в силу со следующего календарного дня).
  void submitDecision(Decision decision) {
    decisions.add(decision);
    pendingDecisions.add(decision);
  }

  /// Применяет управленческое решение немедленно (в текущий виртуальный день).
  void applyDecisionNow(Decision decision) {
    decisions.add(decision);
    const DecisionApplier().apply(enterprise, decision);
  }

  void _applyPendingDecisions() {
    const applier = DecisionApplier();
    final toRemove = <Decision>[];
    for (final decision in pendingDecisions) {
      if (enterprise.currentDate.compareTo(decision.date) > 0) {
        applier.apply(enterprise, decision);
        toRemove.add(decision);
      }
    }
    pendingDecisions.removeWhere(toRemove.contains);
  }

  /// Выполняет один полный виртуальный день по порядку ARCHITECTURE.md §5:
  ///
  /// 1. Начало дня: решения и отложенные эффекты
  /// 2. Поставки: прибывшее сырьё, НДС, кредиторка
  /// 3. Ресурсы: смены персонала, состояние оборудования, мощность
  /// 4. Производство: min(план, мощность, сырьё, труд) -> выпуск
  /// 5. Спрос: расчет спроса с воспроизводимым шумом
  /// 6. Продажи: реализация со склада, выручка, эквайринг
  /// 7. Списание: порча непроданной скоропортящейся продукции
  /// 8. Платежи по календарю: аренда, коммуналка, поставщики, ФОТ, налоги, кредит
  /// 9. Начисления: проценты по кредиту F207, конец месяца (зарплата, взносы, амортизация)
  /// 10. Износ оборудования: износ, ТО, поломки
  /// 11. События: вероятности, проверка кулдаунов, очередь
  /// 12. Кризис: прогноз кассового разрыва на 30 дней, просрочки, крах
  /// 13. Конец месяца: закрытие счетов 90/91 -> 99, налог на прибыль, отчёт
  /// 14. Проверка инвариантов: Активы == Пассивы, запасы >= 0
  void step({bool allowRandomBreakdowns = true}) {
    // Снимок состояния предприятия на 1-е число месяца (T29)
    if (enterprise.currentDate.day == 1) {
      monthlySnapshots.add(enterprise.toJson());
    }

    final day = enterprise.dayIndex;

    // 1. Начало дня: применение решений со следующего дня и автозаказ
    _applyPendingDecisions();
    dayStartSystem.step(enterprise, day, seed);

    // 2. Поставки
    deliveriesSystem.step(enterprise, day, seed);

    // 3. Ресурсы
    resourcesSystem.step(enterprise, day, seed);

    // 4. Производство
    productionSystem.step(enterprise, day, seed);

    // 5. Спрос
    demandSystem.step(enterprise, day, seed);

    // 6. Продажи
    salesSystem.step(enterprise, day, seed);

    // 7. Списание
    spoilageSystem.step(enterprise, day, seed);

    // 8. Платежи по календарю
    paymentsSystem.step(enterprise, day, seed);

    // 9. Начисления
    accrualsSystem.step(enterprise, day, seed);

    // 10. Износ оборудования
    final breakdownEventId = switch (enterprise.preset.industry) {
      'furniture' => 'F02_cnc_breakdown',
      'textile' => 'T02_cutting_breakdown',
      _ => 'E04_oven_breakdown',
    };
    final breakdownDef = eventsSystem.getDefinition(breakdownEventId);
    final breakdownLastFired = eventsSystem.lastFiredDay[breakdownEventId];
    final willTriggerBreakdownEvent =
        breakdownDef != null &&
        eventsSystem.pendingEvent == null &&
        (breakdownLastFired == null ||
            (day - breakdownLastFired) >= breakdownDef.cooldown);
    equipmentWearSystem.step(
      enterprise,
      day,
      seed,
      deferOvenRepair: willTriggerBreakdownEvent,
      allowRandomBreakdowns: allowRandomBreakdowns,
    );

    // 11. События
    eventsSystem.step(enterprise, day, seed);

    // 12. Кризис
    crisisSystem.step(enterprise, day, seed);

    // 13. Конец месяца
    monthCloseSystem.step(enterprise, day, seed);

    // 14. Проверка инвариантов
    enterprise.assertInvariants();

    // Переход к следующему дню
    enterprise.advanceDay();
  }

  /// Выполняет [days] дневных шагов симуляции подряд.
  void runDays(int days) {
    if (days < 0) {
      throw ArgumentError.value(
        days,
        'days',
        'Количество дней не может быть отрицательным',
      );
    }
    for (var i = 0; i < days; i++) {
      step();
    }
  }

  /// Восстанавливает состояние симуляции из ежемесячного снимка [snapshotIndex] (макет N22_replay_from_month).
  void restoreFromMonthlySnapshot(int snapshotIndex) {
    if (snapshotIndex < 0 || snapshotIndex >= monthlySnapshots.length) {
      throw RangeError.index(snapshotIndex, monthlySnapshots, 'snapshotIndex');
    }
    final snapshotJson = monthlySnapshots[snapshotIndex];
    enterprise = Enterprise.fromJson(snapshotJson, preset: enterprise.preset);
    monthlySnapshots.removeRange(snapshotIndex + 1, monthlySnapshots.length);
    decisions.removeWhere((d) => d.date.compareTo(enterprise.currentDate) >= 0);
    pendingDecisions.clear();
    pendingEvent = null;
    eventsSystem.scheduledEffects.removeWhere(
      (item) => item.targetDayIndex >= enterprise.dayIndex,
    );
  }

  /// Детерминированный 64-битный хеш состояния симуляции (FNV-1a).
  ///
  /// Гарантирует одинаковый хеш при идентичной истории шагов, независимо
  /// от того, выполнялся ли прогон одним вызовом, пачками или с сохранением/загрузкой.
  int stateHash() {
    final jsonStr = jsonEncode(toJson());
    var hash = 0xcbf29ce484222325;
    for (final unit in jsonStr.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x100000001b3) & 0x7FFFFFFFFFFFFFFF;
    }
    return hash;
  }

  Map<String, dynamic> toJson() {
    final eventsJson = eventsSystem.toJson();
    return {
      'seed': seed,
      'enterprise': enterprise.toJson(),
      'monthlySnapshots': monthlySnapshots,
      if (pendingEvent != null) 'pendingEvent': pendingEvent!.toJson(),
      if (eventsJson.isNotEmpty) 'eventsSystem': eventsJson,
      'decisions': decisions.map((d) => d.toJson()).toList(),
      'pendingDecisions': pendingDecisions.map((d) => d.toJson()).toList(),
    };
  }

  factory Simulation.fromJson(
    Map<String, dynamic> json, {
    BakeryPreset? preset,
    List<EventDefinition>? eventDefinitions,
  }) {
    final seed = json['seed'] as int? ?? 42;
    final enterprise = Enterprise.fromJson(
      json['enterprise'] as Map<String, dynamic>,
      preset: preset,
    );
    final snapshots = (json['monthlySnapshots'] as List<dynamic>? ?? const [])
        .map((s) => s as Map<String, dynamic>)
        .toList();
    final pending = json['pendingEvent'] != null
        ? GameEvent.fromJson(json['pendingEvent'] as Map<String, dynamic>)
        : null;
    final decisions = (json['decisions'] as List<dynamic>? ?? const [])
        .map((d) => Decision.fromJson(d as Map<String, dynamic>))
        .toList();
    final pendingDecisions =
        (json['pendingDecisions'] as List<dynamic>? ?? const [])
            .map((d) => Decision.fromJson(d as Map<String, dynamic>))
            .toList();

    final eventsSystem = json.containsKey('eventsSystem')
        ? EventsSystem.fromJson(
            json['eventsSystem'] as Map<String, dynamic>,
            definitions: eventDefinitions,
          )
        : EventsSystem(pendingEvent: pending, definitions: eventDefinitions);
    if (pending != null && eventsSystem.pendingEvent == null) {
      eventsSystem.pendingEvent = pending;
    }

    return Simulation(
      enterprise: enterprise,
      seed: seed,
      eventsSystem: eventsSystem,
      monthlySnapshots: snapshots,
      decisions: decisions,
      pendingDecisions: pendingDecisions,
    );
  }
}
