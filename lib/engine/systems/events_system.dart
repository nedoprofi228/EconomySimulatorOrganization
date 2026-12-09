import '../accounting/accounts.dart';
import '../calendar.dart';
import '../events/effect.dart';
import '../events/effect_applier.dart';
import '../events/event_definition.dart';
import '../events/scheduled_effect_item.dart';
import '../events/temporary_effect_item.dart';
import '../model/enterprise.dart';
import '../model/game_event.dart';
import '../money.dart';
import '../rng.dart';
import 'base_system.dart';

/// Подсистема 11: Движок игровых событий (EVENTS.md §1–2, ARCHITECTURE.md §5).
///
/// Управляет:
/// - Реестром определений событий [EventDefinition].
/// - Проверкой условий, кулдаунов и расчётом вероятностей (F216).
/// - Очередью приоритетов: critical > warning > opportunity > info (при равенстве — по id).
/// - Глобальным кулдауном в 10 дней для случайных событий с решениями.
/// - Очередью отложенных эффектов [ScheduledEffectItem].
/// - Очередью отката временных эффектов [TemporaryEffectItem].
/// - Воспроизводимыми вероятностными исходами через поток Rng 'outcome:eventId:choiceId'.
/// - Журналом истории принятых решений [EventHistoryEntry].
class EventsSystem implements SimulationSubsystem {
  final Map<String, EventDefinition> _definitions = {};

  GameEvent? pendingEvent;
  final Map<String, int> lastFiredDay;
  int lastRandomEventDay;
  final List<ScheduledEffectItem> scheduledEffects;
  final List<TemporaryEffectItem> temporaryEffects;
  final List<EventHistoryEntry> history;
  final Map<String, int> forcedEventDays;

  EventsSystem({
    this.pendingEvent,
    Map<String, int>? lastFiredDay,
    this.lastRandomEventDay = -999,
    List<ScheduledEffectItem>? scheduledEffects,
    List<TemporaryEffectItem>? temporaryEffects,
    List<EventHistoryEntry>? history,
    Map<String, int>? forcedEventDays,
    List<EventDefinition>? definitions,
  }) : lastFiredDay = lastFiredDay ?? {},
       scheduledEffects = scheduledEffects ?? [],
       temporaryEffects = temporaryEffects ?? [],
       history = history ?? [],
       forcedEventDays = forcedEventDays ?? {} {
    if (definitions != null) {
      for (final def in definitions) {
        _definitions[def.id] = def;
      }
    }
  }

  @override
  String get name => 'Events';

  /// Регистрирует определение события.
  void register(EventDefinition definition) {
    _definitions[definition.id] = definition;
  }

  /// Регистрирует коллекцию определений событий.
  void registerAll(Iterable<EventDefinition> defs) {
    for (final def in defs) {
      _definitions[def.id] = def;
    }
  }

  /// Получает определение события по идентификатору.
  EventDefinition? getDefinition(String id) => _definitions[id];

  /// Список всех зарегистрированных определений.
  List<EventDefinition> get definitions => _definitions.values.toList();

  /// Очищает каталог определений событий (используется в изолированных прогнозах).
  void clearDefinitions() => _definitions.clear();

  @override
  void step(Enterprise enterprise, int dayIndex, int seed) {
    final curDate = enterprise.currentDate;

    // 1. Откат истекших временных эффектов
    _processTemporaryEffects(enterprise, dayIndex, curDate);

    // 2. Выполнение наступивших отложенных эффектов (scheduled)
    _processScheduledEffects(enterprise, dayIndex, seed, curDate);

    // 4. Если уже есть активное событие, ожидающее решения игрока — пауза, не генерируем новое
    if (pendingEvent != null) {
      if (pendingEvent?.id != 'E08_payment_delay') {
        _processContractPayments(enterprise, curDate);
      }
      return;
    }

    // 5. Проход по зарегистрированным определениям в фиксированном порядке по id (§1.1)
    final sortedDefs = _definitions.values.toList()
      ..sort((a, b) => a.id.compareTo(b.id));

    final candidates = <EventDefinition>[];

    for (final def in sortedDefs) {
      // Гарантированный триггер события в учебном кейсе (D05)
      final forcedDay = forcedEventDays[def.id];
      if (forcedDay != null &&
          dayIndex >= forcedDay &&
          !lastFiredDay.containsKey(def.id) &&
          def.condition(enterprise)) {
        candidates.add(def);
        continue;
      }

      // 5.1. Проверка minDay
      if (dayIndex < def.minDay) continue;

      // 5.2. Проверка предусловия condition(state) (§1.1 п. 2, 8)
      if (!def.condition(enterprise)) continue;

      // 5.3. Проверка индивидуального кулдауна
      final lastFired = lastFiredDay[def.id];
      if (lastFired != null && (dayIndex - lastFired) < def.cooldown) {
        continue;
      }

      // 5.4. Проверка условий срабатывания
      if (def.kind == EventKind.random) {
        // Глобальный кулдаун 10 дней для случайных событий с решением (§1.1 п. 4)
        if (def.pauseRequired && (dayIndex - lastRandomEventDay) < 10) {
          continue;
        }

        // Расчёт вероятности p = clamp(pBase * Kчастоты + модификаторы, 0, 1) (F216)
        var p = def.pBase * enterprise.settings.simulation.eventFrequency;
        for (final mod in def.modifiers) {
          if (mod.condition(enterprise)) {
            p += mod.deltaP;
          }
        }
        if (enterprise.eventProbabilityModifiers.containsKey(def.id)) {
          p += enterprise.eventProbabilityModifiers[def.id]!;
        }
        p = p.clamp(0.0, 1.0);

        // Бросок Rng.forDay(seed, day, 'events:<id>').chance(p) (§1.1 п. 2)
        final roll = Rng.forDay(seed, dayIndex, 'events:${def.id}').chance(p);
        if (!roll) continue;

        candidates.add(def);
      } else if (def.kind == EventKind.trigger) {
        // Триггерные critical игнорируют глобальный кулдаун (§1.1 п. 4)
        if (def.severity != EventSeverity.critical &&
            def.pauseRequired &&
            (dayIndex - lastRandomEventDay) < 10) {
          continue;
        }

        // Проверка вероятностного триггера (E08 15% и др., F05)
        if (def.triggerCheck != null &&
            !def.triggerCheck!(enterprise, dayIndex, seed)) {
          continue;
        }

        candidates.add(def);
      }
    }

    if (candidates.isEmpty) {
      _processContractPayments(enterprise, curDate);
      return;
    }

    // 6. Очередь с приоритетом: critical > warning > opportunity > info; при равенстве — по id (§1.1 п. 3)
    candidates.sort((a, b) {
      final rankA = a.severity.priorityRank;
      final rankB = b.severity.priorityRank;
      if (rankA != rankB) {
        return rankA.compareTo(rankB);
      }
      return a.id.compareTo(b.id);
    });

    final winner = candidates.first;

    // 7. Срабатывание выбранного события
    if (winner.id == 'E11_holiday_demand' &&
        enterprise.settings.realism.autoHolidayPlan) {
      selectChoice(
        enterprise: enterprise,
        eventId: winner.id,
        choiceId: 'A',
        seed: seed,
        dayIndex: dayIndex,
      );
      lastFiredDay[winner.id] = dayIndex;
      pendingEvent = null;
    } else if (winner.pauseRequired) {
      // Событие с решением ставит симуляцию на паузу (§1.1 п. 5)
      pendingEvent = GameEvent(
        id: winner.id,
        title: winner.title,
        description: winner.buildDescription(
          enterprise,
          customSubstitutions: winner.id == 'E09_electricity_tariff'
              ? {
                  'rate':
                      ((Rng.forDay(
                                    seed,
                                    dayIndex,
                                    'events:E09',
                                  ).uniform(0.08, 0.15) *
                                  100)
                              .round())
                          .toString(),
                }
              : null,
        ),
        category: winner.category.name,
        lessonId: winner.lessonId,
        severity: winner.severity.name,
        keyFigures: {
          for (final kf in winner.keyFigures)
            kf.label: kf.computeValue(enterprise),
        },
        choices: winner.choices.map((c) {
          var costHint = c.costHint;
          if (winner.id == 'E09_electricity_tariff') {
            final pct =
                (Rng.forDay(seed, dayIndex, 'events:E09').uniform(0.08, 0.15) *
                        100)
                    .round();
            if (c.id == 'A') costHint = '+$pct% к тарифам';
          }
          return GameEventChoice(
            id: c.id,
            text: c.title,
            description: c.description,
            costHint: costHint,
            risk: c.risk.description,
            explanation: c.explanation,
            isEnabled: c.isAvailable == null || c.isAvailable!(enterprise),
          );
        }).toList(),
        defaultChoiceId: winner.defaultChoiceId,
        pauseRequired: true,
      );

      lastFiredDay[winner.id] = dayIndex;
      if (winner.kind == EventKind.random) {
        lastRandomEventDay = dayIndex;
      }
    } else {
      // Информационные (info) только применяют эффект по умолчанию и не требуют паузы (§1.1 п. 5)
      final defaultChoice = winner.choices
          .where((c) => c.id == winner.defaultChoiceId)
          .firstOrNull;
      if (defaultChoice != null) {
        for (final effect in defaultChoice.effects) {
          _registerTemporaryEffectIfNeeded(effect, dayIndex, enterprise);
          EffectApplier.apply(
            enterprise: enterprise,
            effect: effect,
            currentDate: curDate,
          );
        }
      }
      lastFiredDay[winner.id] = dayIndex;
      history.add(
        EventHistoryEntry(
          dayIndex: dayIndex,
          dateString: curDate.toString(),
          eventId: winner.id,
          choiceId: winner.defaultChoiceId,
          title: winner.title,
          explanation: defaultChoice?.explanation ?? '',
        ),
      );
    }

    if (pendingEvent?.id != 'E08_payment_delay') {
      _processContractPayments(enterprise, curDate);
    }
  }

  /// Применение выбранного пользователем варианта решения [choiceId] для события [eventId] (§1.1 п. 6).
  ///
  /// Параметр [forceProbabilisticOutcome] используется только в предпросмотре,
  /// чтобы показать результат «при успехе» без спойлера скрытого броска ГПСЧ.
  void selectChoice({
    required Enterprise enterprise,
    required String eventId,
    required String choiceId,
    required int seed,
    required int dayIndex,
    bool? forceProbabilisticOutcome,
  }) {
    final def = _definitions[eventId];
    if (def == null) {
      pendingEvent = null;
      return;
    }

    final choice = def.choices.where((c) => c.id == choiceId).firstOrNull;
    if (choice == null) {
      pendingEvent = null;
      return;
    }

    if (choice.isAvailable != null && !choice.isAvailable!(enterprise)) {
      pendingEvent = null;
      return;
    }

    final curDate = enterprise.currentDate;

    // Вероятностный исход варианта решения через Rng outcome:<eventId>:<choiceId> (§1.1 п. 6)
    var isSuccess = true;
    if (choice.probability != null) {
      if (forceProbabilisticOutcome != null) {
        isSuccess = forceProbabilisticOutcome;
      } else {
        final rng = Rng.forDay(seed, dayIndex, 'outcome:$eventId:$choiceId');
        isSuccess = rng.chance(choice.probability!);
      }
    }

    if (isSuccess) {
      // Для E02: если в пути только масло (без муки), применяем эффекты именно к маслу
      final e02TargetMaterial = eventId == 'E02_delivery_delay'
          ? (enterprise.orders.any(
                  (o) => !o.isDelivered && o.materialId == 'flour',
                )
                ? 'flour'
                : (enterprise.orders.any(
                        (o) => !o.isDelivered && o.materialId == 'butter',
                      )
                      ? 'butter'
                      : 'flour'))
          : null;

      // Применяем немедленные эффекты
      for (final effect in choice.effects) {
        if (eventId == 'E11_holiday_demand' && effect is PlanChange) {
          // Сдвигаем PlanChange точно на ближайший предпраздничный день (isPreHoliday),
          // чтобы +20% выпуска приходились на день всплеска спроса, а не на обычный будний день.
          int? daysUntilPreHoliday;
          for (var d = 0; d <= 3; d++) {
            if (curDate.addDays(d).isPreHoliday) {
              daysUntilPreHoliday = d;
              break;
            }
          }
          if (daysUntilPreHoliday != null && daysUntilPreHoliday > 0) {
            scheduledEffects.add(
              ScheduledEffectItem(
                sourceEventId: eventId,
                sourceChoiceId: choiceId,
                targetDayIndex: dayIndex + daysUntilPreHoliday - 1,
                effect: effect,
              ),
            );
            continue;
          }
          if (daysUntilPreHoliday == 0 && effect.days != null) {
            // Сегодня сам предпраздничный день: применяем сразу, откат в конце сегодняшнего шага
            temporaryEffects.add(
              TemporaryEffectItem(
                expiryDayIndex: dayIndex,
                revertEffect: RevertPlanChange(
                  previousPlan: Map<String, int>.from(
                    enterprise.productionPlan,
                  ),
                ),
              ),
            );
            EffectApplier.apply(
              enterprise: enterprise,
              effect: effect,
              currentDate: curDate,
            );
            continue;
          }
        }

        var effectiveEffect = effect;
        if (e02TargetMaterial == 'butter') {
          if (effect is DeliveryDelay && effect.materialId == 'flour') {
            effectiveEffect = DeliveryDelay(
              materialId: 'butter',
              days: effect.days,
            );
          } else if (effect is SpotPurchase && effect.materialId == 'flour') {
            var dailyButter = 0.0;
            for (final p in enterprise.preset.products) {
              final plan =
                  enterprise.productionPlan[p.id] ?? p.dailyProductionPlan;
              dailyButter +=
                  plan *
                  (enterprise.preset.consumptionNorms[p.id]?['butter'] ?? 0.0);
            }
            final qty3Days = (dailyButter > 0 ? dailyButter * 3 : 30.0)
                .ceilToDouble();
            final butterCfg = enterprise.preset.materials
                .where((m) => m.id == 'butter')
                .firstOrNull;
            final basePrice = butterCfg?.priceNet ?? const Money(1500);
            final spotPriceGross = basePrice
                .multiplyRate(1.40)
                .multiplyRate(1.10);
            effectiveEffect = SpotPurchase(
              materialId: 'butter',
              qty: qty3Days,
              pricePerUnit: spotPriceGross,
              vatRateBp: butterCfg?.vatRateBp ?? 1000,
              prepay: effect.prepay,
            );
          }
        }
        if (eventId == 'E09_electricity_tariff' && effect is TariffChange) {
          final pctRaw = Rng.forDay(
            seed,
            dayIndex,
            'events:E09',
          ).uniform(0.08, 0.15);
          final pct = (pctRaw * 100).round() / 100.0;
          effectiveEffect = TariffChange(tariff: effect.tariff, percent: pct);
        }
        _registerTemporaryEffectIfNeeded(effectiveEffect, dayIndex, enterprise);
        EffectApplier.apply(
          enterprise: enterprise,
          effect: effectiveEffect,
          currentDate: curDate,
        );
      }

      // Планируем отложенные эффекты
      for (final scheduled in choice.scheduled) {
        scheduledEffects.add(
          ScheduledEffectItem(
            sourceEventId: eventId,
            sourceChoiceId: choiceId,
            targetDayIndex: dayIndex + scheduled.delayDays,
            effect: scheduled.effect,
            probability: scheduled.probability,
            noteOnFailure: scheduled.noteOnFailure,
          ),
        );
      }
    } else {
      // Применяем альтернативные эффекты при неудачном вероятностном исходе
      if (choice.fallbackEffects != null) {
        for (final effect in choice.fallbackEffects!) {
          _registerTemporaryEffectIfNeeded(effect, dayIndex, enterprise);
          EffectApplier.apply(
            enterprise: enterprise,
            effect: effect,
            currentDate: curDate,
          );
        }
      }
    }

    // Запись в историю решений (§1.3)
    history.add(
      EventHistoryEntry(
        dayIndex: dayIndex,
        dateString: curDate.toString(),
        eventId: eventId,
        choiceId: choiceId,
        probabilisticSuccess: choice.probability != null ? isSuccess : null,
        title: choice.title,
        explanation: choice.explanation,
      ),
    );

    pendingEvent = null;
  }

  /// Обслуживание оплат по завершённым B2B контрактам (F05).
  void _processContractPayments(Enterprise enterprise, SimDate curDate) {
    for (final contract in enterprise.activeContracts) {
      if (contract.daysRemaining == 0 && !contract.isPaid) {
        if (contract.discountPaymentDaysRemaining != null &&
            contract.discountPaymentDaysRemaining! > 0) {
          contract.discountPaymentDaysRemaining =
              contract.discountPaymentDaysRemaining! - 1;
        }

        if (contract.paymentDueDate != null &&
            curDate >= contract.paymentDueDate!) {
          // Оплата покупателем
          var amountToPay = contract.accumulatedReceivableGross;
          var discountAmount = Money.zero;
          if (contract.discountPercent > 0.0 &&
              (contract.discountPaymentDaysRemaining == null ||
                  contract.discountPaymentDaysRemaining! >= 0)) {
            discountAmount = amountToPay.multiplyRate(contract.discountPercent);
            amountToPay = amountToPay - discountAmount;
          }

          if (discountAmount > Money.zero) {
            // Списание скидки за досрочную оплату: Дт 91 Кт 62 (закрываем дебиторку полностью)
            enterprise.ledger.post(
              date: curDate,
              debit: Account.a91,
              credit: Account.a62,
              amount: discountAmount,
              description:
                  'Скидка за досрочную оплату по B2B-договору (${contract.contractId})',
              tags: ['b2b_discount', contract.contractId],
            );
          }

          if (amountToPay > Money.zero) {
            enterprise.ledger.post(
              date: curDate,
              debit: Account.a51,
              credit: Account.a62,
              amount: amountToPay,
              description: 'Оплата по B2B-договору (${contract.contractId})',
              tags: ['b2b_payment', contract.contractId],
            );
          }
          contract.isPaid = true;
        }
      }
    }
  }

  /// Откат истекших временных эффектов.
  void _processTemporaryEffects(
    Enterprise enterprise,
    int dayIndex,
    SimDate curDate,
  ) {
    final toRemove = <TemporaryEffectItem>[];
    for (final item in temporaryEffects) {
      if (item.expiryDayIndex <= dayIndex) {
        EffectApplier.apply(
          enterprise: enterprise,
          effect: item.revertEffect,
          currentDate: curDate,
        );
        toRemove.add(item);
      }
    }
    temporaryEffects.removeWhere(toRemove.contains);
  }

  /// Выполнение наступивших отложенных эффектов.
  void _processScheduledEffects(
    Enterprise enterprise,
    int dayIndex,
    int seed,
    SimDate curDate,
  ) {
    final toRemove = <ScheduledEffectItem>[];
    for (final item in scheduledEffects) {
      if (item.targetDayIndex <= dayIndex) {
        var trigger = true;
        if (item.probability != null) {
          final rng = Rng.forDay(
            seed,
            dayIndex,
            'outcome:${item.sourceEventId}:${item.sourceChoiceId}',
          );
          trigger = rng.chance(item.probability!);
        }

        if (trigger) {
          _registerTemporaryEffectIfNeeded(item.effect, dayIndex, enterprise);
          EffectApplier.apply(
            enterprise: enterprise,
            effect: item.effect,
            currentDate: curDate,
          );
        }
        toRemove.add(item);
      }
    }
    scheduledEffects.removeWhere(toRemove.contains);
  }

  /// Автоматическая регистрация отката временного эффекта, если у него задана длительность в днях.
  void _registerTemporaryEffectIfNeeded(
    Effect effect,
    int dayIndex,
    Enterprise enterprise,
  ) {
    switch (effect) {
      case MaterialPriceChange():
        if (!effect.permanent && effect.days != null) {
          temporaryEffects.add(
            TemporaryEffectItem(
              expiryDayIndex: dayIndex + effect.days!,
              revertEffect: MaterialPriceChange(
                materialId: effect.materialId,
                percent: 0.0,
              ),
            ),
          );
        }

      case DemandShift():
        if (effect.days != null && (1.0 + effect.percent).abs() > 1e-9) {
          final inversePercent = (1.0 / (1.0 + effect.percent)) - 1.0;
          temporaryEffects.add(
            TemporaryEffectItem(
              expiryDayIndex: dayIndex + effect.days!,
              revertEffect: DemandShift(
                productId: effect.productId,
                all: effect.all,
                percent: inversePercent,
              ),
            ),
          );
        }

      case ElasticityShift():
        if (effect.days != null && effect.factor.abs() > 1e-9) {
          temporaryEffects.add(
            TemporaryEffectItem(
              expiryDayIndex: dayIndex + effect.days!,
              revertEffect: ElasticityShift(
                productId: effect.productId,
                all: effect.all,
                factor: 1.0 / effect.factor,
              ),
            ),
          );
        }

      case CapacityLoss():
        if (effect.days != null) {
          temporaryEffects.add(
            TemporaryEffectItem(
              expiryDayIndex: dayIndex + effect.days!,
              revertEffect: CapacityLoss(
                equipmentId: effect.equipmentId,
                percent: 0.0,
              ),
            ),
          );
        }

      case PlanChange():
        if (effect.days != null) {
          temporaryEffects.add(
            TemporaryEffectItem(
              expiryDayIndex: dayIndex + effect.days!,
              revertEffect: RevertPlanChange(
                previousPlan: Map<String, int>.from(enterprise.productionPlan),
              ),
            ),
          );
        }

      case ReputationChange():
        temporaryEffects.add(
          TemporaryEffectItem(
            expiryDayIndex: dayIndex + effect.days,
            revertEffect: ReputationChange(delta: -effect.delta, days: 0),
          ),
        );

      case MaintenanceToggle():
        if (effect.days != null) {
          temporaryEffects.add(
            TemporaryEffectItem(
              expiryDayIndex: dayIndex + effect.days!,
              revertEffect: MaintenanceToggle(
                equipmentId: effect.equipmentId,
                all: effect.all,
                enabled: !effect.enabled,
              ),
            ),
          );
        }

      case LaborCapacityBonus():
        if (!effect.permanent && effect.days != null) {
          temporaryEffects.add(
            TemporaryEffectItem(
              expiryDayIndex: dayIndex + effect.days!,
              revertEffect: LaborCapacityBonus(
                roleId: effect.roleId,
                percent: 0.0,
              ),
            ),
          );
        }

      default:
        break;
    }
  }

  Map<String, dynamic> toJson() => {
    if (pendingEvent != null) 'pendingEvent': pendingEvent!.toJson(),
    if (lastFiredDay.isNotEmpty) 'lastFiredDay': lastFiredDay,
    if (lastRandomEventDay != -999) 'lastRandomEventDay': lastRandomEventDay,
    if (scheduledEffects.isNotEmpty)
      'scheduledEffects': scheduledEffects.map((s) => s.toJson()).toList(),
    if (temporaryEffects.isNotEmpty)
      'temporaryEffects': temporaryEffects.map((t) => t.toJson()).toList(),
    if (history.isNotEmpty) 'history': history.map((h) => h.toJson()).toList(),
    if (forcedEventDays.isNotEmpty) 'forcedEventDays': forcedEventDays,
  };

  factory EventsSystem.fromJson(
    Map<String, dynamic> json, {
    List<EventDefinition>? definitions,
  }) {
    final pending = json['pendingEvent'] != null
        ? GameEvent.fromJson(json['pendingEvent'] as Map<String, dynamic>)
        : null;

    final fired = <String, int>{};
    if (json.containsKey('lastFiredDay')) {
      for (final e in (json['lastFiredDay'] as Map<String, dynamic>).entries) {
        fired[e.key] = e.value as int;
      }
    }

    final sched = (json['scheduledEffects'] as List<dynamic>? ?? const [])
        .map((s) => ScheduledEffectItem.fromJson(s as Map<String, dynamic>))
        .toList();

    final temp = (json['temporaryEffects'] as List<dynamic>? ?? const [])
        .map((t) => TemporaryEffectItem.fromJson(t as Map<String, dynamic>))
        .toList();

    final hist = (json['history'] as List<dynamic>? ?? const [])
        .map((h) => EventHistoryEntry.fromJson(h as Map<String, dynamic>))
        .toList();

    final forced = <String, int>{};
    if (json.containsKey('forcedEventDays')) {
      for (final e
          in (json['forcedEventDays'] as Map<String, dynamic>).entries) {
        forced[e.key] = e.value as int;
      }
    }

    return EventsSystem(
      pendingEvent: pending,
      lastFiredDay: fired,
      lastRandomEventDay: json['lastRandomEventDay'] as int? ?? -999,
      scheduledEffects: sched,
      temporaryEffects: temp,
      history: hist,
      forcedEventDays: forced,
      definitions: definitions,
    );
  }
}
