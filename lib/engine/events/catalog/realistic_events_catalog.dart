import '../../money.dart';
import '../effect.dart';
import '../event_definition.dart';

/// Каталог 5 дополнительных реалистичных событий «Живого предприятия» (E13–E17) (§3.7).
///
/// Подключаются к симуляции только при `settings.realism.realisticWearAndEvents == true`.
class RealisticEventsCatalog {
  const RealisticEventsCatalog._();

  /// E13 · Санитарная проверка (§3.7).
  static final EventDefinition e13SanitaryInspection = EventDefinition(
    id: 'E13_sanitary_inspection',
    category: EventCategory.staff,
    title: 'Санитарная проверка',
    lessonId: 'L04',
    kind: EventKind.random,
    severity: EventSeverity.warning,
    minDay: 35,
    pBase: 0.002,
    cooldown: 120,
    modifiers: [
      EventProbabilityModifierDefinition(
        id: 'low_sanitation',
        deltaP: 0.015,
        condition: (e) => e.sanitationScore < 0.85,
      ),
      EventProbabilityModifierDefinition(
        id: 'worn_fridge',
        deltaP: 0.010,
        condition: (e) => (e.equipmentCondition['fridge'] ?? 1.0) < 0.70,
      ),
    ],
    condition: (e) => e.preset.industry == 'bakery',
    descriptionTemplate:
        'В пекарню пришла внеплановая проверка санитарно-эпидемиологической службы. Оценивается санитарное состояние цеха и работа холодильных витрин.',
    keyFigures: [
      KeyFigure(
        label: 'Индекс санитарии',
        computeValue: (e) => '${(e.sanitationScore * 100).round()}%',
      ),
      KeyFigure(
        label: 'Состояние витрин и холодильника',
        computeValue: (e) =>
            '${((e.equipmentCondition['fridge'] ?? 1.0) * 100).round()}%',
      ),
      KeyFigure(
        label: 'Наличие уборщика в штате',
        computeValue: (e) =>
            e.employees.any(
              (emp) =>
                  emp.position.toLowerCase().contains('уборщ') ||
                  emp.position.toLowerCase().contains('cleaner'),
            )
            ? 'Да'
            : 'Нет',
      ),
    ],
    defaultChoiceId: 'B',
    choices: [
      EventChoice(
        id: 'A',
        title: 'Подтвердить соблюдение норм (без замечаний)',
        description:
            'Доступно при индексе санитарии ≥ 85% и исправном холодильном оборудовании (≥ 70%)',
        costHint: '0 Br · +2% репутации',
        risk: const RiskInfo(level: RiskLevel.low, description: 'Без потерь'),
        explanation:
            'Регулярная уборка и обслуживание холодильников позволяют пройти проверку без штрафов и усилить доверие покупателей.',
        isAvailable: (e) =>
            e.sanitationScore >= 0.85 &&
            (e.equipmentCondition['fridge'] ?? 1.0) >= 0.70,
        effects: const [ReputationChange(delta: 0.02, days: 30)],
      ),
      const EventChoice(
        id: 'B',
        title: 'Оплатить срочную санобработку и штраф',
        description:
            'Устранить замечания за счёт подрядчика и уплатить административный штраф 1 200 Br',
        costHint: '−1 200 Br сразу',
        risk: RiskInfo(level: RiskLevel.medium, description: 'Удар по деньгам'),
        explanation:
            'Быстрое устранение нарушений позволяет не закрывать торговлю, но разовый расход снижает прибыль и ликвидность.',
        effects: [
          OneOffExpense(
            category: 'sanitary_fine',
            amount: Money(120000),
            vatRateBp: 0,
            prepay: true,
          ),
        ],
      ),
      const EventChoice(
        id: 'C',
        title: 'Закрыться на 2 санитарных дня и нанять уборщика',
        description:
            'Приостановить выпуск на 2 дня для генеральной уборки и нанять штатного уборщика (900 Br/мес)',
        costHint: '2 дня простоя + 300 Br найм',
        risk: RiskInfo(
          level: RiskLevel.high,
          description: 'Потеря выручки 2 дн.',
        ),
        explanation:
            'Остановка на 2 дня ударит по выручке, но штатный уборщик обеспечит стабильный санитарный индекс 100% в будущем.',
        effects: [
          CapacityLoss(equipmentId: 'oven', percent: -1.0, days: 2),
          HireEmployeeEffect(
            roleId: 'Уборщик',
            salary: Money(90000),
            delayDays: 1,
            recruitingCost: Money(30000),
          ),
        ],
      ),
    ],
  );

  /// E14 · Сбой платёжного терминала (§3.7).
  static final EventDefinition e14TerminalOutage = EventDefinition(
    id: 'E14_terminal_outage',
    category: EventCategory.finance,
    title: 'Сбой платёжного терминала',
    lessonId: 'L08',
    kind: EventKind.random,
    severity: EventSeverity.warning,
    minDay: 20,
    pBase: 0.003,
    cooldown: 90,
    condition: (_) => true,
    descriptionTemplate:
        'Банковский терминал эквайринга вышел из строя. На время ремонта (2 дня) оплата картами невозможна, а 75% покупателей платят безналом.',
    keyFigures: [
      KeyFigure(label: 'Длительность сбоя', computeValue: (_) => '2 дня'),
      KeyFigure(
        label: 'Доля карточных оплат в выручке',
        computeValue: (_) => '75%',
      ),
      KeyFigure(
        label: 'Аренда резервного терминала',
        computeValue: (_) => '180 Br',
      ),
    ],
    defaultChoiceId: 'B',
    choices: [
      const EventChoice(
        id: 'A',
        title: 'Работать только за наличные (2 дня)',
        description:
            'Отказаться от экстренной аренды и принимать только наличную оплату',
        costHint: 'Спрос −35% на 2 дн.',
        risk: RiskInfo(
          level: RiskLevel.high,
          description: 'Потеря выручки и порча',
        ),
        explanation:
            'Без терминала часть покупателей уходит без покупки, а нераспроданная выпечка списывается в порчу.',
        effects: [
          DemandShift(all: true, percent: -0.35, permanent: false, days: 2),
        ],
      ),
      const EventChoice(
        id: 'B',
        title: 'Срочно арендовать резервный терминал',
        description: 'Оплатить выезд мастера и временный терминал за 180 Br',
        costHint: '−180 Br сразу',
        risk: RiskInfo(level: RiskLevel.low, description: 'Небольшой расход'),
        explanation:
            'Аренда за 180 Br сохраняет 100% розничного потока и предотвращает списание порчи.',
        effects: [
          OneOffExpense(
            category: 'terminal_rent',
            amount: Money(18000),
            vatRateBp: 2000,
            prepay: true,
          ),
        ],
      ),
    ],
  );

  /// E15 · Индексация аренды помещения (§3.7).
  static final EventDefinition e15RentIndexation = EventDefinition(
    id: 'E15_rent_indexation',
    category: EventCategory.tariff,
    title: 'Индексация аренды помещения',
    lessonId: 'L02',
    kind: EventKind.trigger,
    severity: EventSeverity.warning,
    minDay: 180,
    cooldown: 365,
    condition: (e) => e.currentDate.month >= 7 && e.areFixedExpensesEnabled,
    descriptionTemplate:
        'Арендодатель уведомил о плановом пересмотре арендной платы на +10% со следующего платежа в связи с ростом эксплуатационных расходов.',
    keyFigures: [
      KeyFigure(
        label: 'Текущая аренда в месяц',
        computeValue: (e) {
          final rentMult = e.tariffMultipliers['rent'] ?? 1.0;
          final base = 3500.0 * rentMult;
          return '${base.round()} Br/мес';
        },
      ),
      KeyFigure(
        label: 'Прирост постоянных затрат',
        computeValue: (_) => '+350 Br/мес',
      ),
      KeyFigure(
        label: 'Деньги на счёте',
        computeValue: (e) => '${(e.availableCash.kopecks / 100).round()} Br',
      ),
    ],
    defaultChoiceId: 'A',
    choices: [
      const EventChoice(
        id: 'A',
        title: 'Принять индексацию +10%',
        description:
            'Согласиться на стандартный пересмотр ставки (+350 Br/мес)',
        costHint: 'Аренда +10%',
        risk: RiskInfo(
          level: RiskLevel.medium,
          description: 'Растёт точка безубыточности',
        ),
        explanation:
            'Рост постоянных расходов напрямую повышает точку безубыточности (B0) и снижает запас прочности.',
        effects: [TariffChange(tariff: 'rent', percent: 0.10)],
      ),
      const EventChoice(
        id: 'B',
        title: 'Торговаться за +5% при авансе за 2 месяца',
        description:
            'Предложить предоплату 7 000 Br в обмен на фиксацию роста +5% (шанс 65%)',
        costHint: '−7 000 Br сейчас, шанс 65%',
        risk: RiskInfo(
          level: RiskLevel.high,
          description: 'Сильный удар по ликвидности',
        ),
        explanation:
            'При успехе экономите 175 Br/мес в постоянных затратах, но заморозка 7 000 Br может спровоцировать кассовый разрыв.',
        probability: 0.65,
        effects: [
          TariffChange(tariff: 'rent', percent: 0.05),
          OneOffExpense(
            category: 'rent_prepay',
            amount: Money(700000),
            vatRateBp: 2000,
            prepay: true,
          ),
        ],
        fallbackEffects: [TariffChange(tariff: 'rent', percent: 0.10)],
      ),
    ],
  );

  /// E16 · Скачок цен на масло и яйца (§3.7).
  static final EventDefinition e16ButterEggSpike = EventDefinition(
    id: 'E16_butter_egg_spike',
    category: EventCategory.supply,
    title: 'Скачок цен на масло и яйца',
    lessonId: 'L01',
    kind: EventKind.random,
    severity: EventSeverity.warning,
    minDay: 40,
    pBase: 0.003,
    cooldown: 120,
    condition: (e) => e.preset.industry == 'bakery',
    descriptionTemplate:
        'Из-за сезонного дефицита поставщики повышают отпускные цены на сливочное масло и яйца на +25% на 45 дней. Это сильнее всего бьёт по себестоимости круассанов и булочек.',
    keyFigures: [
      KeyFigure(
        label: 'Удорожание масла и яиц',
        computeValue: (_) => '+25% на 45 дн.',
      ),
      KeyFigure(
        label: 'Наиболее уязвимый продукт',
        computeValue: (_) => 'Круассан 70 г',
      ),
    ],
    defaultChoiceId: 'A',
    choices: [
      const EventChoice(
        id: 'A',
        title: 'Оставить цены и план без изменений',
        description:
            'Принять временный рост себестоимости сдобы за счёт текущей маржи',
        costHint: 'Масло/яйца +25% на 45 дн.',
        risk: RiskInfo(
          level: RiskLevel.medium,
          description: 'Снижение маржи сдобы',
        ),
        explanation:
            'Сохраняете объём продаж и лояльность покупателей, но удельная маржа круассанов снижается.',
        effects: [
          MaterialPriceChange(
            materialId: 'butter',
            percent: 0.25,
            permanent: false,
            days: 45,
          ),
          MaterialPriceChange(
            materialId: 'eggs',
            percent: 0.25,
            permanent: false,
            days: 45,
          ),
        ],
      ),
      const EventChoice(
        id: 'B',
        title: 'Поднять цену на круассан на +10%',
        description: 'Переложить часть роста себестоимости в цену круассана',
        costHint: 'Цена круассана +10%',
        risk: RiskInfo(
          level: RiskLevel.medium,
          description: 'Высокая эластичность −1,6',
        ),
        explanation:
            'Круассан имеет высокую эластичность спроса (−1,6): рост цены на 10% заметно сократит спрос.',
        effects: [
          MaterialPriceChange(
            materialId: 'butter',
            percent: 0.25,
            permanent: false,
            days: 45,
          ),
          MaterialPriceChange(
            materialId: 'eggs',
            percent: 0.25,
            permanent: false,
            days: 45,
          ),
          PriceChange(productId: 'croissant', percent: 0.10),
        ],
      ),
      const EventChoice(
        id: 'C',
        title: 'Сократить выпуск круассанов на 30% (45 дн.)',
        description: 'Временно уменьшить закупки дорогого масла и яиц',
        costHint: 'План круассанов −30%',
        risk: RiskInfo(
          level: RiskLevel.low,
          description: 'Освобождает ресурсы печи',
        ),
        explanation:
            'Снижает потребность в оборотном капитале, пока цены на масло и яйца повышены.',
        effects: [
          MaterialPriceChange(
            materialId: 'butter',
            percent: 0.25,
            permanent: false,
            days: 45,
          ),
          MaterialPriceChange(
            materialId: 'eggs',
            percent: 0.25,
            permanent: false,
            days: 45,
          ),
          PlanChange(productId: 'croissant', percent: -0.30, days: 45),
        ],
      ),
    ],
  );

  /// E17 · Предложение торговой сети (B2B с отсрочкой 45 дней) (§3.7).
  static final EventDefinition e17RetailChainOffer = EventDefinition(
    id: 'E17_retail_chain_offer',
    category: EventCategory.demand,
    title: 'Предложение торговой сети',
    lessonId: 'L08',
    kind: EventKind.random,
    severity: EventSeverity.opportunity,
    minDay: 75,
    pBase: 0.002,
    cooldown: 180,
    condition: (e) =>
        e.preset.industry == 'bakery' &&
        e.activeContracts.every((c) => c.isPaid),
    descriptionTemplate:
        'Местный супермаркет готов ежедневно закупать 100 батонов нарезных в течение 45 дней по оптовой цене 1,65 Br без НДС, но с отсрочкой оплаты 45 дней после окончания поставок.',
    keyFigures: [
      KeyFigure(
        label: 'Объём B2B-поставок',
        computeValue: (_) => '100 батонов/день',
      ),
      KeyFigure(
        label: 'Срок и отсрочка',
        computeValue: (_) => '45 дн. + 45 дн. отсрочка',
      ),
      KeyFigure(
        label: 'Оптовая цена без НДС',
        computeValue: (_) => '1,65 Br/шт',
      ),
    ],
    defaultChoiceId: 'B',
    choices: [
      const EventChoice(
        id: 'A',
        title: 'Подписать контракт (100 батонов/день)',
        description:
            'Начать отгрузки в сеть: прибыль вырастет, но деньги поступят только через 90 дней',
        costHint: '+7 425 Br выручки, заморозка денег',
        risk: RiskInfo(
          level: RiskLevel.high,
          description: 'Риск «кризиса роста»',
        ),
        explanation:
            'Классический тест на оборотный капитал (L05, L08): муку и зарплату нужно оплачивать уже сейчас, а деньги от сети придут позже.',
        effects: [
          ContractStart(
            contractId: 'retail_chain_100',
            productId: 'baton',
            qtyPerDay: 100,
            priceNet: Money(165),
            vatRateBp: 1000,
            days: 45,
            paymentDelayDays: 45,
          ),
        ],
      ),
      const EventChoice(
        id: 'B',
        title: 'Отказаться от контракта',
        description:
            'Сосредоточиться на розничной выручке с быстрым приходом денег (нал и T+1)',
        costHint: 'Без отсрочки',
        risk: RiskInfo(
          level: RiskLevel.low,
          description: 'Без риска ликвидности',
        ),
        explanation:
            'При ограниченном резерве свободных денег безопаснее не отвлекать оборотный капитал в длинную дебиторку.',
        effects: [],
      ),
    ],
  );

  /// Полный список дополнительных реалистичных событий E13–E17.
  static List<EventDefinition> get all => [
    e13SanitaryInspection,
    e14TerminalOutage,
    e15RentIndexation,
    e16ButterEggSpike,
    e17RetailChainOffer,
  ];
}
