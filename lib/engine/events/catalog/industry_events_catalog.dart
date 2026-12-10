import '../../money.dart';
import '../effect.dart';
import '../event_definition.dart';

/// Отраслевой каталог событий для Мебельной фабрики («F01»–«F05»)
/// и Швейного предприятия («T01»–«T05») (Этап 2).
class IndustryEventsCatalog {
  const IndustryEventsCatalog._();

  // ===========================================================================
  // МЕБЕЛЬНАЯ ФАБРИКА «ЛЕСНОЙ МАСТЕР» (F01–F05)
  // ===========================================================================

  static final EventDefinition f01LdspPriceSurge = EventDefinition(
    id: 'F01_ldsp_price_surge',
    category: EventCategory.supply,
    title: 'Подорожание ЛДСП на 20%',
    lessonId: 'L03',
    kind: EventKind.random,
    severity: EventSeverity.warning,
    minDay: 25,
    pBase: 0.004,
    cooldown: 90,
    condition: (e) => e.preset.industry == 'furniture',
    descriptionTemplate:
        'Плитный комбинат уведомил о повышении отпускных цен на ЛДСП 18 мм на 20% из-за роста стоимости смол и древесного сырья.',
    keyFigures: [
      KeyFigure(
        label: 'Доля ЛДСП в сырье',
        computeValue: (_) => 'крупнейшая статья',
      ),
      KeyFigure(label: 'Рост цены ЛДСП', computeValue: (_) => '+20%'),
    ],
    defaultChoiceId: 'A',
    choices: const [
      EventChoice(
        id: 'A',
        title: 'Принять новую цену поставщика',
        description:
            'Сохранить отсрочку 14 дней и текущее качество плиты, приняв рост себестоимости.',
        costHint: 'ЛДСП +20%, отсрочка 14 дн.',
        risk: RiskInfo(level: RiskLevel.low, description: 'Низкий'),
        explanation:
            'Маржинальность снижается, но оборотные средства не замораживаются.',
        effects: [MaterialPriceChange(materialId: 'ldsp', percent: 0.20)],
      ),
      EventChoice(
        id: 'B',
        title: 'Поднять розничные цены на 8%',
        description:
            'Переложить удорожание плиты в цену мебели, пожертвовав частью спроса.',
        costHint: 'ЛДСП +20%, цены +8%',
        risk: RiskInfo(level: RiskLevel.medium, description: 'Средний'),
        explanation:
            'Эластичность мебели выше −1, поэтому важно проверить маржинальный доход.',
        effects: [
          MaterialPriceChange(materialId: 'ldsp', percent: 0.20),
          PriceChange(all: true, percent: 0.08),
        ],
      ),
      EventChoice(
        id: 'C',
        title: 'Сменить поставщика (дешевле, но предоплата)',
        description:
            'Перейти к региональному поставщику (+8% вместо +20%), но с предоплатой и отсрочкой 0 дн.',
        costHint: 'ЛДСП +8%, предоплата',
        risk: RiskInfo(
          level: RiskLevel.medium,
          description: 'Нагрузка на деньги',
        ),
        explanation:
            'Экономия на цене требует больше оборотных средств для предоплаты.',
        effects: [
          MaterialPriceChange(materialId: 'ldsp', percent: 0.08),
          SupplierSwitch(
            materialId: 'ldsp',
            supplierId: 'regional_wood',
            priceChangePercent: 0.0,
            deferralDays: 0,
            leadTimeDays: 4,
          ),
        ],
      ),
    ],
  );

  static final EventDefinition f02CncSawBreakdown = EventDefinition(
    id: 'F02_cnc_breakdown',
    category: EventCategory.equipment,
    title: 'Поломка форматно-раскроечного станка ЧПУ',
    lessonId: 'L04',
    kind: EventKind.trigger,
    severity: EventSeverity.critical,
    cooldown: 45,
    condition: (e) =>
        e.preset.industry == 'furniture' && e.isEquipmentBroken('cnc_saw'),
    descriptionTemplate:
        'Вышел из строя шпиндельный узел форматно-раскроечного станка ЧПУ. Без раскроя цех простаивает.',
    keyFigures: [
      KeyFigure(
        label: 'Состояние станка',
        computeValue: (e) =>
            '${((e.equipmentCondition['cnc_saw'] ?? 0.6) * 100).round()}%',
      ),
      KeyFigure(label: 'Выпуск при простое', computeValue: (_) => '0 шт./день'),
    ],
    defaultChoiceId: 'B',
    choices: const [
      EventChoice(
        id: 'A',
        title: 'Срочный выездной ремонт (1 день)',
        description:
            'Вызвать сертифицированного инженера сегодня за 3 200 Br. Простой — 1 день.',
        costHint: '−3 200 Br, простой 1 дн.',
        risk: RiskInfo(level: RiskLevel.low, description: 'Низкий'),
        explanation:
            'Быстрый возврат станка в строй минимизирует упущенную выручку.',
        effects: [
          OneOffExpense(category: 'repair', amount: Money(320000)),
          CapacityLoss(equipmentId: 'cnc_saw', percent: -1.0, days: 1),
          RepairOrder(
            equipmentId: 'cnc_saw',
            cost: Money.zero,
            daysToFix: 1,
            conditionAfter: 0.90,
          ),
        ],
      ),
      EventChoice(
        id: 'B',
        title: 'Плановый ремонт сервисом (3 дня)',
        description: 'Поставка запчастей со склада за 1 400 Br, простой 3 дня.',
        costHint: '−1 400 Br, простой 3 дн.',
        risk: RiskInfo(level: RiskLevel.medium, description: 'Средний'),
        explanation: 'Дешевле по прямым расходам, но цех теряет 3 дня выпуска.',
        effects: [
          OneOffExpense(category: 'repair', amount: Money(140000)),
          CapacityLoss(equipmentId: 'cnc_saw', percent: -1.0, days: 3),
          RepairOrder(
            equipmentId: 'cnc_saw',
            cost: Money.zero,
            daysToFix: 3,
            conditionAfter: 0.95,
          ),
        ],
      ),
    ],
  );

  static final EventDefinition f03OfficeContract = EventDefinition(
    id: 'F03_office_contract',
    category: EventCategory.demand,
    title: 'Корпоративный заказ на офисные столы',
    lessonId: 'L07',
    kind: EventKind.random,
    severity: EventSeverity.opportunity,
    minDay: 20,
    pBase: 0.004,
    cooldown: 75,
    condition: (e) => e.preset.industry == 'furniture',
    descriptionTemplate:
        'Бизнес-центр запрашивает поставку 2 обеденных/переговорных столов в день на 20 дней со скидкой 10% и отсрочкой оплаты 14 дней.',
    keyFigures: [
      KeyFigure(label: 'Объём заказа', computeValue: (_) => '40 столов'),
      KeyFigure(label: 'Скидка B2B', computeValue: (_) => '−10%'),
    ],
    defaultChoiceId: 'B',
    choices: const [
      EventChoice(
        id: 'A',
        title: 'Принять контракт со скидкой 10%',
        description:
            'Загрузить станки гарантированным сбытом с отсрочкой оплаты 14 дней.',
        costHint: '+40 столов, скидка 10%',
        risk: RiskInfo(level: RiskLevel.low, description: 'Низкий'),
        explanation:
            'Заказ покрывает часть постоянных затрат, если хватает запаса ЛДСП и мощности.',
        effects: [
          ContractStart(
            contractId: 'furniture_office_tables',
            productId: 'table_oak',
            qtyPerDay: 2,
            priceNet: Money(31500), // 315.00 Br без НДС (скидка 10% от 350 Br)
            vatRateBp: 2000,
            days: 20,
            paymentDelayDays: 14,
          ),
        ],
      ),
      EventChoice(
        id: 'B',
        title: 'Отказаться от контракта',
        description: 'Работать только на розничный и текущий поток заказов.',
        costHint: 'Без изменений',
        risk: RiskInfo(level: RiskLevel.low, description: 'Низкий'),
        explanation:
            'Не замораживает оборотный капитал в дебиторской задолженности.',
        effects: [],
      ),
    ],
  );

  static final EventDefinition f04HardwareDelay = EventDefinition(
    id: 'F04_hardware_delay',
    category: EventCategory.supply,
    title: 'Задержка поставки импортной фурнитуры',
    lessonId: 'L05',
    kind: EventKind.random,
    severity: EventSeverity.warning,
    minDay: 15,
    pBase: 0.003,
    cooldown: 60,
    condition: (e) => e.preset.industry == 'furniture',
    descriptionTemplate:
        'На границе задержана партия мебельной фурнитуры. Срок доставки временно увеличится на 3 дня.',
    keyFigures: [
      KeyFigure(label: 'Задержка', computeValue: (_) => '+3 дня'),
      KeyFigure(
        label: 'Остаток фурнитуры',
        computeValue: (e) =>
            '${(e.materialStock['hardware'] ?? 0).toStringAsFixed(0)} компл.',
      ),
    ],
    defaultChoiceId: 'A',
    choices: const [
      EventChoice(
        id: 'A',
        title: 'Подождать поставку по графику',
        description:
            'Использовать страховой запас фурнитуры без дополнительных расходов.',
        costHint: 'Задержка +3 дн.',
        risk: RiskInfo(level: RiskLevel.medium, description: 'Риск простоя'),
        explanation:
            'Показывает цену достаточного страхового запаса (урок L05).',
        effects: [DeliveryDelay(materialId: 'hardware', days: 3)],
      ),
      EventChoice(
        id: 'B',
        title: 'Срочно докупить у местного дилера',
        description:
            'Перекрыть задержку локальной закупкой с наценкой за 900 Br.',
        costHint: '−900 Br, без задержки',
        risk: RiskInfo(level: RiskLevel.low, description: 'Низкий'),
        explanation: 'Защищает цех от остановки сборки ценой разовых издержек.',
        effects: [OneOffExpense(category: 'supply', amount: Money(90000))],
      ),
    ],
  );

  // ===========================================================================
  // ШВЕЙНОЕ ПРЕДПРИЯТИЕ «БЕЛСТИЛЬ» (T01–T05)
  // ===========================================================================

  static final EventDefinition t01FabricPriceRise = EventDefinition(
    id: 'T01_fabric_price_rise',
    category: EventCategory.supply,
    title: 'Рост цен на ткани на 18%',
    lessonId: 'L03',
    kind: EventKind.random,
    severity: EventSeverity.warning,
    minDay: 25,
    pBase: 0.004,
    cooldown: 90,
    condition: (e) => e.preset.industry == 'textile',
    descriptionTemplate:
        'Текстильный комбинат и импортёр костюмных тканей подняли прайс на 18% из-за курса и логистики.',
    keyFigures: [
      KeyFigure(label: 'Рост цены тканей', computeValue: (_) => '+18%'),
      KeyFigure(
        label: 'Затронутые позиции',
        computeValue: (_) => 'Вся линейка',
      ),
    ],
    defaultChoiceId: 'A',
    choices: const [
      EventChoice(
        id: 'A',
        title: 'Принять новые цены на ткани',
        description:
            'Сохранить проверенное качество тканей и текущие розничные цены.',
        costHint: 'Ткани +18%',
        risk: RiskInfo(level: RiskLevel.low, description: 'Снижение маржи'),
        explanation:
            'Сохраняет объём продаж и лояльность покупателей за счёт маржи.',
        effects: [
          MaterialPriceChange(materialId: 'linen_fabric', percent: 0.18),
          MaterialPriceChange(materialId: 'wool_fabric', percent: 0.18),
        ],
      ),
      EventChoice(
        id: 'B',
        title: 'Поднять цены коллекции на 7%',
        description:
            'Частично переложить рост стоимости тканей на покупателей.',
        costHint: 'Ткани +18%, цены +7%',
        risk: RiskInfo(level: RiskLevel.medium, description: 'Средний'),
        explanation:
            'Важно сопоставить потерю объёма продаж с ростом удельной маржи.',
        effects: [
          MaterialPriceChange(materialId: 'linen_fabric', percent: 0.18),
          MaterialPriceChange(materialId: 'wool_fabric', percent: 0.18),
          PriceChange(all: true, percent: 0.07),
        ],
      ),
    ],
  );

  static final EventDefinition t02CuttingBreakdown = EventDefinition(
    id: 'T02_cutting_breakdown',
    category: EventCategory.equipment,
    title: 'Поломка раскройного комплекса',
    lessonId: 'L04',
    kind: EventKind.trigger,
    severity: EventSeverity.critical,
    cooldown: 45,
    condition: (e) =>
        e.preset.industry == 'textile' && e.isEquipmentBroken('cutting_table'),
    descriptionTemplate:
        'Остановился автоматический раскройный комплекс. Без раскроя швеи не получают крой в цех.',
    keyFigures: [
      KeyFigure(
        label: 'Состояние комплекса',
        computeValue: (e) =>
            '${((e.equipmentCondition['cutting_table'] ?? 0.6) * 100).round()}%',
      ),
      KeyFigure(label: 'Выпуск при простое', computeValue: (_) => '0 шт./день'),
    ],
    defaultChoiceId: 'B',
    choices: const [
      EventChoice(
        id: 'A',
        title: 'Экстренный ремонт сегодня (1 день)',
        description:
            'Вызвать сервисную бригаду за 2 400 Br, цех заработает завтра.',
        costHint: '−2 400 Br, простой 1 дн.',
        risk: RiskInfo(level: RiskLevel.low, description: 'Низкий'),
        explanation:
            'При высоком постоянном ФОТ (14 чел.) каждый день простоя стоит дорого.',
        effects: [
          OneOffExpense(category: 'repair', amount: Money(240000)),
          CapacityLoss(equipmentId: 'cutting_table', percent: -1.0, days: 1),
          RepairOrder(
            equipmentId: 'cutting_table',
            cost: Money.zero,
            daysToFix: 1,
            conditionAfter: 0.92,
          ),
        ],
      ),
      EventChoice(
        id: 'B',
        title: 'Обычный ремонт (3 дня)',
        description: 'Ремонт за 1 000 Br с ожиданием комплектующих 3 дня.',
        costHint: '−1 000 Br, простой 3 дн.',
        risk: RiskInfo(level: RiskLevel.high, description: 'Потеря выпуска'),
        explanation: 'Экономия на ремонте оборачивается простоем 10 швей.',
        effects: [
          OneOffExpense(category: 'repair', amount: Money(100000)),
          CapacityLoss(equipmentId: 'cutting_table', percent: -1.0, days: 3),
          RepairOrder(
            equipmentId: 'cutting_table',
            cost: Money.zero,
            daysToFix: 3,
            conditionAfter: 0.95,
          ),
        ],
      ),
    ],
  );

  static final EventDefinition t03UniformTender = EventDefinition(
    id: 'T03_uniform_tender',
    category: EventCategory.demand,
    title: 'Тендер на пошив корпоративных рубашек',
    lessonId: 'L07',
    kind: EventKind.random,
    severity: EventSeverity.opportunity,
    minDay: 20,
    pBase: 0.004,
    cooldown: 75,
    condition: (e) => e.preset.industry == 'textile',
    descriptionTemplate:
        'Торговая сеть предлагает контракт на пошив 10 льняных рубашек в день в течение 25 дней со скидкой 12% и отсрочкой 14 дней.',
    keyFigures: [
      KeyFigure(label: 'Объём контракта', computeValue: (_) => '250 рубашек'),
      KeyFigure(label: 'Скидка B2B', computeValue: (_) => '−12%'),
    ],
    defaultChoiceId: 'B',
    choices: const [
      EventChoice(
        id: 'A',
        title: 'Подписать контракт на пошив',
        description:
            'Обеспечить стабильную загрузку швейного цеха с отсрочкой 14 дней.',
        costHint: '+250 рубашек, скидка 12%',
        risk: RiskInfo(level: RiskLevel.low, description: 'Низкий'),
        explanation:
            'Дополнительный объём улучшает загрузку швей и окупает постоянный ФОТ.',
        effects: [
          ContractStart(
            contractId: 'textile_uniform_shirts',
            productId: 'shirt_linen',
            qtyPerDay: 10,
            priceNet: Money(6967), // ~69.67 Br без НДС (скидка 12% от 79.17 Br)
            vatRateBp: 2000,
            days: 25,
            paymentDelayDays: 14,
          ),
        ],
      ),
      EventChoice(
        id: 'B',
        title: 'Отказаться от тендера',
        description: 'Сфокусироваться на основной розничной коллекции.',
        costHint: 'Без изменений',
        risk: RiskInfo(level: RiskLevel.low, description: 'Низкий'),
        explanation: 'Оставляет резерв мощности под сезонный рост спроса.',
        effects: [],
      ),
    ],
  );

  static final EventDefinition t04MarketplaceDumping = EventDefinition(
    id: 'T04_marketplace_dumping',
    category: EventCategory.demand,
    title: 'Ценовой демпинг конкурентов на маркетплейсах',
    lessonId: 'L08',
    kind: EventKind.random,
    severity: EventSeverity.warning,
    minDay: 35,
    pBase: 0.003,
    cooldown: 90,
    condition: (e) => e.preset.industry == 'textile',
    descriptionTemplate:
        'Крупные импортёры запустили агрессивную распродажу одежды на маркетплейсах. Спрос на вашу коллекцию грозит снизиться на 14% на 45 дней.',
    keyFigures: [
      KeyFigure(label: 'Угроза спросу', computeValue: (_) => '−14% на 45 дн.'),
      KeyFigure(label: 'Локальная акция', computeValue: (_) => '1 800 Br'),
    ],
    defaultChoiceId: 'A',
    choices: const [
      EventChoice(
        id: 'A',
        title: 'Переждать демпинг без скидок',
        description: 'Сохранить маржу, временно потеряв 14% спроса на 45 дней.',
        costHint: 'Спрос −14% (45 дн.)',
        risk: RiskInfo(level: RiskLevel.medium, description: 'Затоваривание'),
        explanation:
            'Если не скорректировать план пошива, лишняя одежда осядет на складе ГП.',
        effects: [DemandShift(all: true, percent: -0.14, days: 45)],
      ),
      EventChoice(
        id: 'B',
        title: 'Запустить рекламную кампанию бренда',
        description:
            'Вложить 1 800 Br в продвижение качества и белорусского льна — удержать спрос.',
        costHint: '−1 800 Br, спрос −4%',
        risk: RiskInfo(level: RiskLevel.low, description: 'Низкий'),
        explanation: 'Маркетинговые расходы защищают загрузку цеха и выручку.',
        effects: [
          OneOffExpense(category: 'marketing', amount: Money(180000)),
          DemandShift(all: true, percent: -0.04, days: 45),
        ],
      ),
    ],
  );

  static List<EventDefinition> forIndustry(String industry) {
    return switch (industry) {
      'furniture' => [
        f01LdspPriceSurge,
        f02CncSawBreakdown,
        f03OfficeContract,
        f04HardwareDelay,
      ],
      'textile' => [
        t01FabricPriceRise,
        t02CuttingBreakdown,
        t03UniformTender,
        t04MarketplaceDumping,
      ],
      _ => const [],
    };
  }

  static List<EventDefinition> get all => [
    ...forIndustry('furniture'),
    ...forIndustry('textile'),
  ];
}
