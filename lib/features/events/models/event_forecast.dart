import 'package:flutter/foundation.dart';

import '../../../engine/accounting/accounts.dart';
import '../../../engine/accounting/statements.dart';
import '../../../engine/decisions/decision.dart';
import '../../../engine/events/catalog/events_catalog.dart';
import '../../../engine/events/catalog/industry_events_catalog.dart';
import '../../../engine/events/catalog/realistic_events_catalog.dart';
import '../../../engine/events/event_definition.dart';
import '../../../engine/forecast.dart';
import '../../../engine/model/enterprise.dart';
import '../../../engine/model/game_event.dart';
import '../../../engine/model/obligation.dart';
import '../../../engine/money.dart';
import '../../../engine/simulation.dart';
import '../../../engine/systems/events_system.dart';

/// 30-дневный прогноз финансово-хозяйственных показателей для конкретного варианта выбора.
@immutable
class EventChoiceForecast {
  /// Идентификатор варианта выбора (A, B, C, D).
  final String choiceId;

  /// Выручка без НДС за 30 дней (сч. 90.Выручка − сч. 90.НДС).
  final Money revenueNet;

  /// Затраты на сырьё (себестоимость списанного в производство и реализованного сырья сч. 90.Себестоимость).
  final Money rawMaterialsCost;

  /// Прочие хозяйственные расходы (управленческие сч. 26, коммерческие сч. 44, проценты сч. 91).
  final Money otherExpenses;

  /// Прочие доходы за 30 дней (сч. 91 кредит — например, продажа оборудования).
  final Money otherIncome;

  /// Налог на прибыль за 30 дней (сч. 68.Прибыль).
  final Money incomeTax;

  /// Чистая прибыль за 30 дней (сч. 99).
  final Money netProfit;

  /// Прогнозный остаток денежных средств на конец 30 дней (сч. 50 + сч. 51).
  final Money endCash;

  /// Минимальный остаток денежных средств за весь 30-дневный период прогноза.
  final Money minCash;

  /// Наступило ли банкротство в течение 30-дневного прогнозного периода.
  final bool bankruptcyOccurred;

  /// Вероятность успеха для вероятностного варианта (например 0.40 для E07-B), иначе `null`.
  final double? successProbability;

  /// Фактический исход вероятностного варианта (`true` — успех, `false` — отказ),
  /// либо `null` для детерминированных вариантов и условного предпросмотра.
  final bool? probabilisticSuccess;

  const EventChoiceForecast({
    required this.choiceId,
    required this.revenueNet,
    required this.rawMaterialsCost,
    required this.otherExpenses,
    this.otherIncome = Money.zero,
    required this.incomeTax,
    required this.netProfit,
    required this.endCash,
    this.minCash = Money.zero,
    required this.bankruptcyOccurred,
    this.successProbability,
    this.probabilisticSuccess,
  });
}

/// Сравнительный результат анализа решения: До события vs Без решения vs Ваше решение.
@immutable
class EventComparisonResult {
  /// Само игровое событие.
  final GameEvent event;

  /// Идентификатор выбранного пользователем варианта.
  final String selectedChoiceId;

  /// Прогноз по базовому сценарию «До события» (без сработавшего события).
  final EventChoiceForecast beforeEvent;

  /// Прогноз по сценарию «Без решения» (вариант по умолчанию defaultChoiceId).
  final EventChoiceForecast withoutDecision;

  /// Прогноз по сценарию «Ваше решение» (выбранный вариант).
  final EventChoiceForecast withDecision;

  const EventComparisonResult({
    required this.event,
    required this.selectedChoiceId,
    required this.beforeEvent,
    required this.withoutDecision,
    required this.withDecision,
  });

  /// Разница чистой прибыли по сравнению со сценарием «До события».
  Money get deltaVsBeforeNetProfit =>
      withDecision.netProfit - beforeEvent.netProfit;

  /// Разница чистой прибыли по сравнению со сценарием «Без решения» (бездействие).
  Money get deltaVsDefaultNetProfit =>
      withDecision.netProfit - withoutDecision.netProfit;

  /// Разница денег на счёте по сравнению с бездействием.
  Money get deltaVsDefaultCash =>
      withDecision.endCash - withoutDecision.endCash;

  /// Улучшает ли решение результат по сравнению с бездействием.
  bool get isPositiveImpact => deltaVsDefaultNetProfit >= Money.zero;
}

/// Помощник для расчёта 30-дневных прогнозов вариантов игровых событий (mockups 04, 05).
abstract final class EventForecastHelper {
  /// Полный каталог определений событий (базовые, отраслевые F01–F04/T01–T04 и реалистичные E13–E17).
  static List<EventDefinition> get _allEventDefinitions => [
    ...EventsCatalog.all,
    ...IndustryEventsCatalog.all,
    ...RealisticEventsCatalog.all,
  ];

  /// Облегчённое клонирование симуляции для прогноза (без тяжёлых `monthlySnapshots` и журнала `decisions`).
  static Simulation _cloneForForecast(
    Simulation simulation, {
    required List<EventDefinition> eventDefinitions,
  }) {
    final enterprise = Enterprise.fromJson(
      simulation.enterprise.toJson(),
      preset: simulation.enterprise.preset,
    );
    final eventsSystem = EventsSystem.fromJson(
      simulation.eventsSystem.toJson(),
      definitions: eventDefinitions,
    );
    final pendingDecisions = simulation.pendingDecisions
        .map((d) => Decision.fromJson(d.toJson()))
        .toList();
    return Simulation(
      enterprise: enterprise,
      seed: simulation.seed,
      eventsSystem: eventsSystem,
      pendingDecisions: pendingDecisions,
    );
  }

  /// Рассчитывает изолированный 30-дневный прогноз для одного варианта решения [choiceId].
  ///
  /// При [previewMode] == `true` для вероятностных вариантов (E07-B, E08-C, E10-B)
  /// рассчитывается ветка успеха без спойлера скрытого броска ГПСЧ.
  /// Исходный объект [simulation] остаётся полностью неизменным.
  static EventChoiceForecast forecastChoice({
    required Simulation simulation,
    required String eventId,
    required String choiceId,
    int days = 30,
    bool previewMode = false,
  }) {
    final cloned = _cloneForForecast(
      simulation,
      eventDefinitions: _allEventDefinitions,
    );

    final def = cloned.eventsSystem.getDefinition(eventId);
    final choiceDef = def?.choices.where((c) => c.id == choiceId).firstOrNull;
    final prob = choiceDef?.probability;

    // Применяем вариант выбора в изолированной симуляции
    cloned.eventsSystem.selectChoice(
      enterprise: cloned.enterprise,
      eventId: eventId,
      choiceId: choiceId,
      seed: cloned.seed,
      dayIndex: cloned.enterprise.dayIndex,
      forceProbabilisticOutcome: (previewMode && prob != null) ? true : null,
    );

    final actualOutcome = (!previewMode && prob != null)
        ? cloned.eventsSystem.history.lastOrNull?.probabilisticSuccess
        : null;

    // Очищаем каталог событий после применения выбора, чтобы случайные посторонние
    // события не искажали 30-дневный прогноз (симметрично с forecastBeforeEvent).
    cloned.eventsSystem.clearDefinitions();

    return _runIsolatedTrajectory(
      cloned,
      choiceId,
      days,
      successProbability: prob,
      probabilisticSuccess: actualOutcome,
    );
  }

  /// Рассчитывает базовый 30-дневный прогноз «До события» (без эффектов события).
  static EventChoiceForecast forecastBeforeEvent({
    required Simulation simulation,
    int days = 30,
  }) {
    final cloned = _cloneForForecast(simulation, eventDefinitions: const []);
    cloned.eventsSystem.pendingEvent = null;

    return _runIsolatedTrajectory(cloned, 'before', days);
  }

  /// Формирует полный сравнительный анализ для экрана 05_decision_result.
  static EventComparisonResult computeComparison({
    required Simulation simulation,
    required GameEvent event,
    required String selectedChoiceId,
    int days = 30,
    Map<String, EventChoiceForecast>? precomputedForecasts,
    EventChoiceForecast? precomputedBeforeEvent,
  }) {
    final before =
        precomputedBeforeEvent ??
        forecastBeforeEvent(simulation: simulation, days: days);

    final defaultId =
        event.defaultChoiceId ??
        (event.choices.isNotEmpty ? event.choices.first.id : 'A');

    final selectedDef = _allEventDefinitions
        .where((e) => e.id == event.id)
        .firstOrNull
        ?.choices
        .where((c) => c.id == selectedChoiceId)
        .firstOrNull;
    final isSelectedProbabilistic = selectedDef?.probability != null;

    final withoutDec =
        precomputedForecasts?[defaultId] ??
        forecastChoice(
          simulation: simulation,
          eventId: event.id,
          choiceId: defaultId,
          days: days,
        );

    final cachedSelected = isSelectedProbabilistic
        ? null
        : precomputedForecasts?[selectedChoiceId];
    final withDec = (selectedChoiceId == defaultId && !isSelectedProbabilistic)
        ? withoutDec
        : (cachedSelected ??
              forecastChoice(
                simulation: simulation,
                eventId: event.id,
                choiceId: selectedChoiceId,
                days: days,
                previewMode: false,
              ));

    return EventComparisonResult(
      event: event,
      selectedChoiceId: selectedChoiceId,
      beforeEvent: before,
      withoutDecision: withoutDec,
      withDecision: withDec,
    );
  }

  /// Рассчитывает прогнозы для всех вариантов выбора события для экрана 04_economic_event.
  static Map<String, EventChoiceForecast> forecastAllChoices({
    required Simulation simulation,
    required GameEvent event,
    int days = 30,
  }) {
    final result = <String, EventChoiceForecast>{};
    for (final choice in event.choices) {
      if (!choice.isEnabled) continue;
      try {
        result[choice.id] = forecastChoice(
          simulation: simulation,
          eventId: event.id,
          choiceId: choice.id,
          days: days,
        );
      } catch (_) {
        // Пропускаем ошибочный изолированный прогноз одного варианта
      }
    }
    return result;
  }

  static EventChoiceForecast _runIsolatedTrajectory(
    Simulation cloned,
    String choiceId,
    int days, {
    double? successProbability,
    bool? probabilisticSuccess,
  }) {
    final startDate = cloned.currentDate;
    final simDays = days == 30 ? calendarMonthForecastDays(startDate) : days;
    final initialLossCarryforward =
        cloned.enterprise.accumulatedLossCarryforward;
    var bankruptcyOccurred = false;
    var minCash = cloned.enterprise.totalCash;

    for (var i = 0; i < simDays; i++) {
      // Отключаем случайные будущие поломки оборудования в изолированном прогнозе,
      // чтобы случайная авария не искажала экономический эффект самого решения.
      cloned.step(allowRandomBreakdowns: false);
      cloned.monthlySnapshots.clear();
      var unpaidDue = Money.zero;
      for (final ob in cloned.enterprise.obligations) {
        if (!ob.isFullyPaid && ob.dueDate.compareTo(cloned.currentDate) <= 0) {
          unpaidDue += ob.remainingAmount;
        }
      }
      final dayCash = cloned.enterprise.totalCash - unpaidDue;
      if (dayCash < minCash) {
        minCash = dayCash;
      }
      if (cloned.enterprise.crisisLevel == CrisisLevel.bankruptcy) {
        bankruptcyOccurred = true;
      }
    }

    final lastStepDate = simDays > 0
        ? cloned.currentDate.addDays(-1)
        : startDate;
    final isReport = generateIncomeStatement(
      cloned.enterprise.ledger,
      from: startDate,
      to: lastStepDate,
    );

    // Отделяем прямые затраты на сырьё и порчу (Дт 90.Себестоимость/Списания Кт 43)
    // от ФОТ пекарей (Дт 90.Себестоимость Кт 20), который относится к прочим расходам.
    var directMaterialsAndSpoilage = Money.zero;
    for (final p in cloned.enterprise.ledger.postings) {
      if (p.date.compareTo(startDate) < 0 ||
          p.date.compareTo(lastStepDate) > 0) {
        continue;
      }
      if ((p.debit == Account.a90Cost || p.debit == Account.a90Spoilage) &&
          p.credit == Account.a43) {
        directMaterialsAndSpoilage += p.amount;
      }
    }
    final bakerPayrollInCogs =
        isReport.costOfGoodsSold - directMaterialsAndSpoilage;

    final rawCost = directMaterialsAndSpoilage;
    final otherExp =
        bakerPayrollInCogs +
        isReport.administrativeExpenses +
        isReport.sellingExpenses +
        isReport.interestExpense +
        isReport.otherExpenses;

    // Расчёт налога на прибыль / УСН строго за окно прогноза (без захвата квартального
    // начисления за прошлые 2 месяца в конце квартала 31.03 / 30.06 / 30.09 / 31.12).
    final profitBeforeTax =
        isReport.revenueNet - rawCost - otherExp + isReport.otherIncome;
    final periodIncomeTax = computePeriodIncomeTax(
      revenueNet: isReport.revenueNet,
      profitBeforeTax: profitBeforeTax,
      taxSettings: cloned.enterprise.settings.tax,
      lossCarryforward: initialLossCarryforward,
    );
    final periodNetProfit = profitBeforeTax - periodIncomeTax;

    return EventChoiceForecast(
      choiceId: choiceId,
      revenueNet: isReport.revenueNet,
      rawMaterialsCost: rawCost,
      otherExpenses: otherExp,
      otherIncome: isReport.otherIncome,
      incomeTax: periodIncomeTax,
      netProfit: periodNetProfit,
      endCash: cloned.enterprise.totalCash,
      minCash: minCash,
      bankruptcyOccurred: bankruptcyOccurred,
      successProbability: successProbability,
      probabilisticSuccess: probabilisticSuccess,
    );
  }
}
