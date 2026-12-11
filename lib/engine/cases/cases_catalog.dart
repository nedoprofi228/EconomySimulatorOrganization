import '../accounting/accounts.dart';
import '../calendar.dart';
import '../events/catalog/events_catalog.dart';
import '../events/catalog/industry_events_catalog.dart';
import '../events/catalog/realistic_events_catalog.dart';
import '../model/enterprise.dart';
import '../model/obligation.dart';
import '../money.dart';
import '../presets/bakery_preset.dart';
import '../settings/realism_settings.dart';
import '../settings/sim_settings.dart';
import '../simulation.dart';
import '../systems/events_system.dart';
import 'case_definition.dart';

/// Каталог 4 учебных кейсов симулятора (§4).
class CasesCatalog {
  const CasesCatalog._();

  static const CaseDefinition case01Start = CaseDefinition(
    id: 'case_01_start',
    title: 'Кейс 1 · Уверенный старт',
    shortTitle: 'Кейс 1',
    difficultyBadge: 'Базовый · 6 мес.',
    defaultDifficulty: SimDifficulty.realistic,
    durationMonths: 6,
    description:
        'Освойте кассовый сдвиг, ФСЗН 34,6% и выведите пекарню на стабильную рентабельность без просрочек и высокой порчи.',
    summaryHint: 'Деньги 12 000 Br · Без холодного старта · Все налоги РБ',
    goals: [
      CaseGoalDefinition(
        id: 'c1_no_overdue',
        title: 'Без просрочек платежей',
        targetText: '0 просрочек',
      ),
      CaseGoalDefinition(
        id: 'c1_ros_12',
        title: 'Средний ROS ≥ 12% (посл. 2 мес.)',
        targetText: '≥ 12%',
      ),
      CaseGoalDefinition(
        id: 'c1_spoilage_4',
        title: 'Порча в последнем месяце ≤ 4%',
        targetText: '≤ 4%',
      ),
    ],
  );

  static const CaseDefinition case02Shock = CaseDefinition(
    id: 'case_02_shock',
    title: 'Кейс 2 · Ценовой шок и конкурент',
    shortTitle: 'Кейс 2',
    difficultyBadge: 'Реалистичный · 9 мес.',
    defaultDifficulty: SimDifficulty.realistic,
    durationMonths: 9,
    description:
        'Сырьё дорожает (+9% инфляции), рядом открывается сетевой конкурент, резерв ограничен (8 500 Br). Удержите прибыль и ликвидность.',
    summaryHint: 'Деньги 8 500 Br · Инфляция 9% · Триггеры E01 и E03',
    goals: [
      CaseGoalDefinition(
        id: 'c2_k1_liquidity',
        title: 'Текущая ликвидность К1 ≥ 1,50',
        targetText: '≥ 1,50',
      ),
      CaseGoalDefinition(
        id: 'c2_cum_profit',
        title: 'Накопительная чистая прибыль > 0',
        targetText: '> 0 Br',
      ),
      CaseGoalDefinition(
        id: 'c2_no_overdraft',
        title: 'Без задолженности по овердрафту',
        targetText: '0 Br',
      ),
    ],
  );

  static const CaseDefinition case03Capex = CaseDefinition(
    id: 'case_03_capex',
    title: 'Кейс 3 · Модернизация и рычаг',
    shortTitle: 'Кейс 3',
    difficultyBadge: 'Продвинутый · 12 мес.',
    defaultDifficulty: SimDifficulty.realistic,
    durationMonths: 12,
    description:
        'Износ печи 55% грозит поломками и перерасходом энергии (+10%). Оцените обновление ОС, добейтесь ROE ≥ 35% и положительного ЭФР.',
    summaryHint: 'Печь 55% · Деньги 10 000 Br · Горизонт 12 мес.',
    goals: [
      CaseGoalDefinition(
        id: 'c3_oven_upgraded',
        title: 'Модернизация / обновление печи (≥ 80%)',
        targetText: '≥ 80%',
      ),
      CaseGoalDefinition(
        id: 'c3_roe_35',
        title: 'Рентабельность капитала ROE ≥ 35%',
        targetText: '≥ 35%',
      ),
      CaseGoalDefinition(
        id: 'c3_efr_positive',
        title: 'Положительный рычаг (ЭФР > 0)',
        targetText: '> 0 п.п.',
      ),
    ],
  );

  static const CaseDefinition case04Crisis = CaseDefinition(
    id: 'case_04_crisis',
    title: 'Кейс 4 · Выход из кассового разрыва',
    shortTitle: 'Кейс 4',
    difficultyBadge: 'Сложный · 6 мес.',
    defaultDifficulty: SimDifficulty.hard,
    durationMonths: 6,
    description:
        'Старт в кризисе: на счёте 2 800 Br, просрочка поставщику 3 400 Br и спад спроса −18%. Спасите предприятие и восстановите резерв.',
    summaryHint: 'Деньги 2 800 Br · Просрочка 3 400 Br · Спрос −18%',
    goals: [
      CaseGoalDefinition(
        id: 'c4_overdue_zero',
        title: 'Погашены все просрочки',
        targetText: '0 Br',
      ),
      CaseGoalDefinition(
        id: 'c4_two_months_profit',
        title: '2 последних мес. опер. прибыль > 0',
        targetText: '2 мес. > 0',
      ),
      CaseGoalDefinition(
        id: 'c4_free_cash_5000',
        title: 'Свободный остаток денег ≥ 5 000 Br',
        targetText: '≥ 5 000 Br',
      ),
    ],
  );

  static const List<CaseDefinition> all = [
    case01Start,
    case02Shock,
    case03Capex,
    case04Crisis,
  ];

  static CaseDefinition? findById(String? id) {
    if (id == null) return null;
    for (final c in all) {
      if (c.id == id) return c;
    }
    return null;
  }
}

/// Создаёт готовую симуляцию для выбранного учебного кейса [caseDef] (§4).
Simulation createSimulationForCase(
  CaseDefinition caseDef, {
  SimDifficulty? difficulty,
  int seed = 42,
  SimSettings? baseSettings,
}) {
  final effDifficulty = difficulty ?? caseDef.defaultDifficulty;
  final basePreset = BakeryPreset.defaultPreset();

  SimSettings buildSettingsForDifficulty(SimDifficulty diff) {
    if (baseSettings != null) return baseSettings;
    return switch (diff) {
      SimDifficulty.textbook => SimSettings.defaults(),
      SimDifficulty.realistic => SimSettings.realistic(),
      SimDifficulty.hard => SimSettings.hard(),
    };
  }

  var settings = buildSettingsForDifficulty(effDifficulty);
  late BakeryPreset preset;
  final forcedEventDays = <String, int>{};

  switch (caseDef.id) {
    case 'case_01_start':
      // Базовый: 12 000 Br, без холодного старта (если не textbook)
      preset = basePreset.withInitialCash(const Money(1200000));
      if (effDifficulty != SimDifficulty.textbook) {
        settings = settings.copyWith(
          realism: settings.realism.copyWith(coldStartRampUp: false),
        );
      }
      break;

    case 'case_02_shock':
      // Реалистичный: 8 500 Br, инфляция 9%, гарантированные E01 (~день 40) и E03 (~день 110)
      preset = basePreset.withInitialCash(const Money(850000));
      settings = settings.copyWith(
        simulation: settings.simulation.copyWith(purchaseInflationYearly: 0.09),
      );
      forcedEventDays['E01_flour_price'] = 40;
      forcedEventDays['E03_new_competitor'] = 110;
      break;

    case 'case_03_capex':
      // Продвинутый: 10 000 Br, стартовое состояние печи 55%
      preset = basePreset.withInitialCash(const Money(1000000));
      break;

    case 'case_04_crisis':
      // Сложный: 2 800 Br, просроченное обязательство 3 400 Br, спад спроса -18%
      final balanced2800 = basePreset.withInitialCash(const Money(280000));
      // Уменьшаем уставный капитал на сумму входящей кредиторки 3 400 Br,
      // чтобы сбалансировать стартовую проводку Дт 00 Кт 60 (3 400 Br).
      preset = balanced2800.copyWith(
        initialCharterCapital:
            balanced2800.initialCharterCapital - const Money(340000),
      );
      break;

    default:
      preset = basePreset;
  }

  final enterprise = Enterprise.fromPreset(preset: preset, settings: settings);
  enterprise.activeCaseId = caseDef.id;

  if (caseDef.id == 'case_03_capex') {
    enterprise.equipmentCondition['oven'] = 0.55;
  } else if (caseDef.id == 'case_04_crisis') {
    enterprise.ledger.post(
      date: preset.startDate,
      debit: Account.a00,
      credit: Account.a60,
      amount: const Money(340000),
      description: 'Входящая просроченная задолженность поставщику (Кейс 4)',
      tags: ['opening', 'case_04_crisis'],
    );
    enterprise.obligations.add(
      Obligation(
        id: 'case04_overdue_supplier',
        description: 'Просроченная задолженность поставщику муки',
        type: ObligationType.supplierOrder,
        dueDate: const SimDate(2025, 12, 25),
        originalAmount: const Money(340000),
        isOverdue: true,
        daysOverdue: 7,
        metadata: const {'materialId': 'flour'},
      ),
    );
    enterprise.demandMultipliers['all'] = 0.82;
  }

  final eventsSystem = EventsSystem(
    definitions: [
      ...EventsCatalog.all,
      ...IndustryEventsCatalog.forIndustry(preset.industry),
      if (settings.realism.realisticWearAndEvents)
        ...RealisticEventsCatalog.all,
    ],
    forcedEventDays: forcedEventDays,
  );

  return Simulation(
    enterprise: enterprise,
    seed: seed,
    eventsSystem: eventsSystem,
  );
}
