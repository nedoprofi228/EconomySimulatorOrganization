import '../../accounting/accounts.dart';
import '../../model/enterprise.dart';
import '../../money.dart';
import '../../rng.dart';
import '../../systems/obligations_calendar.dart';
import '../effect.dart';
import '../event_definition.dart';

/// Каталог стандартных экономических событий симулятора пекарни (EVENTS.md §3).
///
/// Содержит 12 событий учебного цикла: E01–E12.
class EventsCatalog {
  const EventsCatalog._();

  /// Фактический суточный расход муки по плану производства (~95,4 кг/день).
  static double dailyFlourConsumption(Enterprise e) {
    var total = 0.0;
    for (final p in e.preset.products) {
      final plan = e.productionPlan[p.id] ?? p.dailyProductionPlan;
      final norm = e.preset.consumptionNorms[p.id]?['flour'] ?? 0.0;
      total += plan * norm;
    }
    return total > 0 ? total : 95.4;
  }

  /// E01 · Подорожание муки (EVENTS.md E01).
  static final EventDefinition e01FlourPrice = EventDefinition(
    id: 'E01_flour_price',
    category: EventCategory.supply,
    title: 'Подорожание муки',
    lessonId: 'L01',
    kind: EventKind.random,
    severity: EventSeverity.warning,
    minDay: 30,
    pBase: 0.004,
    cooldown: 120,
    modifiers: [
      EventProbabilityModifierDefinition(
        id: 'recent_supplier_switch',
        deltaP: 0.002,
        condition: (e) => e.switchedSuppliers.containsKey('flour'),
      ),
    ],
    condition: (e) => e.preset.consumptionNorms.values.any(
      (norms) => norms.containsKey('flour'),
    ),
    descriptionTemplate:
        'Мелькомбинат сообщил о повышении цены муки высшего сорта на 30% с завтрашнего дня: с {old} до {new} Br/кг без НДС. Текущего запаса хватит на {daysOfStock} дн.',
    keyFigures: [
      KeyFigure(
        label: 'Цена муки старая / новая',
        computeValue: (e) {
          final mult = e.materialPriceMultipliers['flour'] ?? 1.0;
          return '${(1.15 * mult).toStringAsFixed(2)} / ${(1.15 * mult * 1.30).toStringAsFixed(2)} Br/кг';
        },
      ),
      KeyFigure(
        label: 'Прямые затраты на батон было / станет',
        computeValue: (e) => '0,59 / 0,68 Br',
      ),
      KeyFigure(
        label: 'Запас муки на складе',
        computeValue: (e) {
          final stock = e.materialStock['flour'] ?? 0.0;
          final days = stock / dailyFlourConsumption(e);
          return '${days.toStringAsFixed(0)} дн.';
        },
      ),
      KeyFigure(
        label: 'Рост затрат на муку в месяц',
        computeValue: (e) {
          final mult = e.materialPriceMultipliers['flour'] ?? 1.0;
          final monthlyDelta =
              dailyFlourConsumption(e) * 30.0 * 1.15 * mult * 0.30;
          return '≈ +${monthlyDelta.round()} Br/мес';
        },
      ),
    ],
    defaultChoiceId: 'A',
    choices: [
      const EventChoice(
        id: 'A',
        title: 'Ничего не менять',
        description: 'Оставить цены прежними и принять новые цены поставщика',
        costHint: 'Затраты +30%',
        risk: RiskInfo(level: RiskLevel.medium, description: 'Маржа падает'),
        explanation:
            'Затраты на муку растут на 30%, цены прежние — маржинальный доход уменьшается на весь рост затрат.',
        effects: [MaterialPriceChange(materialId: 'flour', percent: 0.30)],
      ),
      const EventChoice(
        id: 'B',
        title: 'Поднять цены на 8% на все продукты',
        description:
            'Компенсировать рост себестоимости повышением розничных цен',
        costHint: 'Цены +8%',
        risk: RiskInfo(
          level: RiskLevel.medium,
          description: 'Спрос падает по эластичности',
        ),
        explanation:
            'Маржа на единицу растёт, но покупателей становится меньше. Итог зависит от эластичности каждого продукта.',
        effects: [
          MaterialPriceChange(materialId: 'flour', percent: 0.30),
          PriceChange(all: true, percent: 0.08),
        ],
      ),
      const EventChoice(
        id: 'C',
        title: 'Перейти к другому поставщику',
        description:
            'Заключить договор с Агрокомбинатом: цена +10% к старой, поставка 3 дня, отсрочка 7 дней',
        costHint: 'Цена +10%, риск качества',
        risk: RiskInfo(
          level: RiskLevel.medium,
          description: 'Качество и сроки',
        ),
        explanation:
            'Рост цены меньше, но новый поставщик — риск по качеству и более длинная поставка.',
        effects: [
          SupplierSwitch(
            materialId: 'flour',
            supplierId: 'agro_kombinat',
            priceChangePercent: 0.10,
          ),
          SupplierTermsChange(
            supplierId: 'agro_kombinat',
            extraDeferralDays: -7,
          ),
        ],
        scheduled: [
          ScheduledEffect(
            delayDays: 30,
            probability: 0.25,
            effect: ReputationChange(delta: -0.05, days: 60),
            noteOnFailure:
                'Мука нового поставщика оказалась стабильного качества',
          ),
        ],
      ),
      const EventChoice(
        id: 'D',
        title: 'Срочно закупить муку на 30 дней по старой цене',
        description:
            'Выкупить 30-дневный объём муки по текущей цене с немедленной оплатой',
        costHint: 'Оплата ≈ 3 620 Br с НДС сразу',
        risk: RiskInfo(level: RiskLevel.high, description: 'Высокий для денег'),
        explanation:
            'Экономия на цене, но деньги сразу уходят в запас: растёт риск кассового разрыва (L05, L08).',
        effects: [
          SpotPurchase(
            materialId: 'flour',
            qty: 2861,
            pricePerUnit: Money(115),
            vatRateBp: 1000,
            prepay: true,
          ),
          MaterialPriceChange(materialId: 'flour', percent: 0.30),
        ],
      ),
    ],
  );

  /// E02 · Срыв поставки (EVENTS.md E02).
  static final EventDefinition e02DeliveryDelay = EventDefinition(
    id: 'E02_delivery_delay',
    category: EventCategory.supply,
    title: 'Срыв поставки',
    lessonId: 'L05',
    kind: EventKind.random,
    severity: EventSeverity.warning,
    minDay: 20,
    pBase: 0.003,
    cooldown: 60,
    condition: (e) => e.orders.any(
      (o) =>
          !o.isDelivered &&
          (o.materialId == 'flour' || o.materialId == 'butter'),
    ),
    descriptionTemplate:
        'Поставщик {supplier} сообщил: поставка {material} задерживается на 3 дня. Запаса хватит на {daysOfStock} дн.',
    descriptionBuilder: (e) {
      final hasFlour = e.orders.any(
        (o) => !o.isDelivered && o.materialId == 'flour',
      );
      final isButterOnly =
          !hasFlour &&
          e.orders.any((o) => !o.isDelivered && o.materialId == 'butter');
      if (isButterOnly) {
        var dailyButter = 0.0;
        for (final p in e.preset.products) {
          final plan = e.productionPlan[p.id] ?? p.dailyProductionPlan;
          dailyButter +=
              plan * (e.preset.consumptionNorms[p.id]?['butter'] ?? 0.0);
        }
        final stock = e.materialStock['butter'] ?? 0.0;
        final days = dailyButter > 0 ? stock / dailyButter : 0.0;
        return 'Поставщик «Молочный комбинат» сообщил: поставка сливочного масла задерживается на 3 дня. '
            'Запаса хватит на ${days.toStringAsFixed(1)} дн.';
      }
      final stock = e.materialStock['flour'] ?? 0.0;
      final days = stock / dailyFlourConsumption(e);
      return 'Поставщик Мелькомбинат сообщил: поставка муки высшего сорта задерживается на 3 дня. '
          'Запаса хватит на ${days.toStringAsFixed(1)} дн.';
    },
    keyFigures: [
      KeyFigure(
        label: 'Запас сырья на складе',
        computeValue: (e) {
          final hasFlour = e.orders.any(
            (o) => !o.isDelivered && o.materialId == 'flour',
          );
          final isButterOnly =
              !hasFlour &&
              e.orders.any((o) => !o.isDelivered && o.materialId == 'butter');
          if (isButterOnly) {
            var dailyButter = 0.0;
            for (final p in e.preset.products) {
              final plan = e.productionPlan[p.id] ?? p.dailyProductionPlan;
              dailyButter +=
                  plan * (e.preset.consumptionNorms[p.id]?['butter'] ?? 0.0);
            }
            final stock = e.materialStock['butter'] ?? 0.0;
            final days = dailyButter > 0 ? stock / dailyButter : 0.0;
            return '${days.toStringAsFixed(1)} дн. (масло)';
          }
          final stock = e.materialStock['flour'] ?? 0.0;
          return '${(stock / dailyFlourConsumption(e)).toStringAsFixed(1)} дн.';
        },
      ),
      KeyFigure(label: 'Задержка поставки', computeValue: (_) => '3 дня'),
    ],
    defaultChoiceId: 'A',
    choices: [
      const EventChoice(
        id: 'A',
        title: 'Ждать поставку',
        description: 'Работать на текущих складских запасах',
        costHint: '0 Br сразу',
        risk: RiskInfo(
          level: RiskLevel.medium,
          description: 'Зависит от запаса',
        ),
        explanation:
            'Если страхового запаса хватает — потерь нет. Это и есть смысл страхового запаса.',
        effects: [DeliveryDelay(materialId: 'flour', days: 3)],
      ),
      const EventChoice(
        id: 'B',
        title: 'Срочно купить в оптовом магазине',
        description: 'Приобрести 3-дневный запас сырья с наценкой 40%',
        costHint: 'Оплата ≈ 506 Br с НДС',
        risk: RiskInfo(level: RiskLevel.low, description: 'Низкий'),
        explanation: 'Дороже на 40%, но выпуск не останавливается.',
        effects: [
          DeliveryDelay(materialId: 'flour', days: 3),
          SpotPurchase(
            materialId: 'flour',
            qty: 286,
            pricePerUnit: Money(161),
            vatRateBp: 1000,
            prepay: true,
          ),
        ],
      ),
      const EventChoice(
        id: 'C',
        title: 'Сократить выпуск продуктов с этим сырьём',
        description: 'Снизить план выпуска на 50% на 3 дня для экономии сырья',
        costHint: 'Выпуск −50%',
        risk: RiskInfo(level: RiskLevel.medium, description: 'Средний'),
        explanation:
            'Растягиваем запас, теряя часть продаж, но без лишних затрат.',
        effects: [
          DeliveryDelay(materialId: 'flour', days: 3),
          PlanChange(all: true, percent: -0.50, days: 3),
        ],
      ),
    ],
  );

  /// E03 · Новый конкурент рядом (EVENTS.md E03).
  static final EventDefinition e03NewCompetitor = EventDefinition(
    id: 'E03_new_competitor',
    category: EventCategory.demand,
    title: 'Новый конкурент рядом',
    lessonId: 'L03',
    kind: EventKind.random,
    severity: EventSeverity.warning,
    minDay: 60,
    pBase: 0.002,
    cooldown: 365,
    condition: (e) => e.preset.industry == 'bakery',
    descriptionTemplate:
        'В соседнем доме открылась пекарня сети «Хлебный дом». Её цены на 5–10% ниже ваших. Ожидаемое падение спроса — 12%.',
    keyFigures: [
      KeyFigure(label: 'Ожидаемое падение спроса', computeValue: (_) => '−12%'),
      KeyFigure(
        label: 'Рост чувствительности к цене',
        computeValue: (_) => '+20%',
      ),
    ],
    defaultChoiceId: 'A',
    choices: [
      const EventChoice(
        id: 'A',
        title: 'Ничего не делать',
        description: 'Работать по прежним ценам и условиям',
        costHint: 'Спрос −12%',
        risk: RiskInfo(
          level: RiskLevel.high,
          description: 'Запас финансовой прочности падает',
        ),
        explanation:
            'Часть покупателей уходит, оставшиеся чувствительнее к цене.',
        effects: [
          DemandShift(all: true, percent: -0.12, permanent: true),
          ElasticityShift(all: true, factor: 1.2, permanent: true),
        ],
      ),
      const EventChoice(
        id: 'B',
        title: 'Снизить цены на 5%',
        description: 'Ответить снижением цен на все виды продукции',
        costHint: 'Цены −5%',
        risk: RiskInfo(level: RiskLevel.high, description: 'Высокий'),
        explanation:
            'Спрос вырастает меньше, чем падает маржа: ценовая война бьёт по прибыли сильнее, чем сам конкурент.',
        effects: [
          DemandShift(all: true, percent: -0.12, permanent: true),
          ElasticityShift(all: true, factor: 1.2, permanent: true),
          PriceChange(all: true, percent: -0.05),
        ],
      ),
      const EventChoice(
        id: 'C',
        title: 'Маркетинг и программа лояльности',
        description:
            'Запустить рекламу в районе и программу лояльности (разово 600 Br, далее 300 Br/мес)',
        costHint: '−600 Br сразу, +300 Br/мес',
        risk: RiskInfo(level: RiskLevel.medium, description: 'Средний'),
        explanation:
            'Удерживаем покупателей за счёт постоянных затрат — это поднимает точку безубыточности.',
        effects: [
          DemandShift(all: true, percent: -0.05, permanent: true),
          ElasticityShift(all: true, factor: 1.1, permanent: true),
          OneOffExpense(
            category: 'marketing',
            amount: Money(60000),
            vatRateBp: 2000,
          ),
          RecurringExpense(
            category: 'marketing',
            amountPerMonth: Money(30000),
            vatRateBp: 2000,
            dayOfMonth: 1,
            permanent: true,
          ),
        ],
      ),
    ],
  );

  /// E04 · Поломка печи (EVENTS.md E04).
  static final EventDefinition e04OvenBreakdown = EventDefinition(
    id: 'E04_oven_breakdown',
    category: EventCategory.equipment,
    title: 'Поломка печи',
    lessonId: 'L04',
    kind: EventKind.trigger,
    severity: EventSeverity.critical,
    cooldown: 7,
    condition: (e) => e.isEquipmentBroken('oven'),
    descriptionTemplate:
        'Печь остановилась: сгорел нагревательный элемент. Без ремонта выпуск невозможен. Состояние печи было {condition}%.',
    keyFigures: [
      KeyFigure(
        label: 'Упущенный маржинальный доход в день',
        computeValue: (_) => '≈ 870,00 Br',
      ),
      KeyFigure(
        label: 'Состояние оборудования',
        computeValue: (e) =>
            '${(((e.equipmentCondition['oven'] ?? e.equipmentCondition['oven_deck'] ?? 0.0)) * 100).toStringAsFixed(0)}%',
      ),
    ],
    defaultChoiceId: 'B',
    choices: [
      const EventChoice(
        id: 'A',
        title: 'Срочный ремонт (сегодня)',
        description: 'Вызвать мастера по аварийному тарифу, простой 1 день',
        costHint: '1 500 Br с НДС',
        risk: RiskInfo(level: RiskLevel.low, description: 'Низкий'),
        explanation: 'Дороже, но простой — 1 день.',
        effects: [
          CapacityLoss(equipmentId: 'oven', percent: -1.0, days: 1),
          RepairOrder(
            equipmentId: 'oven',
            cost: Money(150000),
            vatRateBp: 2000,
            daysToFix: 1,
            conditionAfter: 0.95,
          ),
        ],
      ),
      const EventChoice(
        id: 'B',
        title: 'Обычный ремонт',
        description: 'Плановый вызов сервисной службы, ремонт займёт 3 дня',
        costHint: '1 200 Br с НДС',
        risk: RiskInfo(level: RiskLevel.medium, description: 'Средний'),
        explanation: 'Ремонт дешевле на 300 Br, но 3 дня без выпуска.',
        effects: [
          CapacityLoss(equipmentId: 'oven', percent: -1.0, days: 3),
          RepairOrder(
            equipmentId: 'oven',
            cost: Money(120000),
            vatRateBp: 2000,
            daysToFix: 3,
            conditionAfter: 0.95,
          ),
        ],
      ),
      const EventChoice(
        id: 'C',
        title: 'Купить новую печь',
        description:
            'Приобрести современную энергоэффективную печь за 32 000 Br, сдав старую за 3 000 Br',
        costHint: '−32 000 Br покупка, +3 000 Br за старую',
        risk: RiskInfo(level: RiskLevel.high, description: 'Высокий для денег'),
        explanation:
            'Новая печь надёжнее и экономичнее на 15% по энергии, но 32 000 Br — больше, чем деньги на счёте; без кредита это кассовый разрыв (L09, L08).',
        effects: [
          EnergyIntensityChange(all: true, percent: -0.15),
          EquipmentDisposal(
            equipmentId: 'oven',
            salePriceGross: Money(300000),
            vatRateBp: 2000,
          ),
          EquipmentPurchase(
            spec: 'oven',
            price: Money(3200000),
            vatRateBp: 2000,
            prepay: true,
          ),
          CapacityLoss(equipmentId: 'oven', percent: -1.0, days: 5),
        ],
      ),
    ],
  );

  /// E05 · Предложение сэкономить на ТО (EVENTS.md E05).
  static final EventDefinition e05MaintenanceSkip = EventDefinition(
    id: 'E05_maintenance_skip',
    category: EventCategory.equipment,
    title: 'Предложение сэкономить на ТО',
    lessonId: 'L04',
    kind: EventKind.trigger,
    severity: EventSeverity.info,
    minDay: 45,
    cooldown: 180,
    condition: (e) =>
        e.ledger.getBalance(Account.a51).netAmount < const Money(500000) &&
        (e.equipmentMaintenanceEnabled['all'] ?? true),
    descriptionTemplate:
        'Бухгалтер предлагает временно отказаться от планового ТО оборудования: это сэкономит 200 Br в месяц.',
    keyFigures: [
      KeyFigure(label: 'Экономия на ТО', computeValue: (_) => '200,00 Br/мес'),
      KeyFigure(
        label: 'Остаток денег на счёте',
        computeValue: (e) =>
            '${(e.ledger.getBalance(Account.a51).netAmount.kopecks / 100).toStringAsFixed(2)} Br',
      ),
    ],
    defaultChoiceId: 'B',
    choices: [
      const EventChoice(
        id: 'A',
        title: 'Отказаться от ТО на 3 месяца',
        description: 'Приостановить ежемесячное обслуживание на 90 дней',
        costHint: '+200 Br/мес экономии',
        risk: RiskInfo(level: RiskLevel.high, description: 'Высокий в будущем'),
        explanation:
            'Сейчас экономия 200 Br/мес. Но без ТО состояние падает быстрее, а вероятность поломки растёт по F216 — последствия придут позже.',
        effects: [MaintenanceToggle(all: true, enabled: false, days: 90)],
      ),
      const EventChoice(
        id: 'B',
        title: 'Продолжать ТО',
        description: 'Сохранить регулярное ежемесячное обслуживание',
        costHint: '−200 Br/мес',
        risk: RiskInfo(level: RiskLevel.low, description: 'Низкий'),
        explanation:
            'Регулярное ТО поддерживает состояние и снижает вероятность поломок.',
        effects: [],
      ),
    ],
  );

  /// E06 · Уход опытного пекаря (EVENTS.md E06).
  static final EventDefinition e06BakerLeaves = EventDefinition(
    id: 'E06_baker_leaves',
    category: EventCategory.staff,
    title: 'Уход опытного пекаря',
    lessonId: 'L06',
    kind: EventKind.random,
    severity: EventSeverity.warning,
    minDay: 60,
    pBase: 0.0015,
    cooldown: 180,
    modifiers: [
      EventProbabilityModifierDefinition(
        id: 'high_baker_load',
        deltaP: 0.002,
        condition: (e) {
          var needed = 0.0;
          for (final p in e.preset.products) {
            final plan = e.productionPlan[p.id] ?? p.baseDemandDaily;
            needed += plan * p.bakerTimeMinutes;
          }
          final bakers = e.employees
              .where((emp) => emp.position.toLowerCase().contains('пекарь'))
              .length;
          final limit = bakers * 330.0;
          return limit > 0 && (needed / limit) > 0.90;
        },
      ),
      EventProbabilityModifierDefinition(
        id: 'wage_inflation_lag',
        deltaP: 0.003,
        condition: (e) {
          if (!e.settings.realism.activeStaffRoles) return false;
          if (e.inflationMultiplier <= 1.10) return false;
          final baseSalary = e.preset.employees
              .where((emp) => emp.position.toLowerCase().contains('пекарь'))
              .firstOrNull
              ?.monthlySalary;
          if (baseSalary == null) return false;
          return e.employees
              .where((emp) => emp.position.toLowerCase().contains('пекарь'))
              .any((emp) => emp.monthlySalary <= baseSalary);
        },
      ),
    ],
    condition: (e) =>
        e.employees
            .where((emp) => emp.position.toLowerCase().contains('пекарь'))
            .length >=
        2,
    descriptionTemplate:
        'Пекарь увольняется по собственному желанию — уходит в сетевую пекарню на зарплату выше. Последний рабочий день — сегодня.',
    keyFigures: [
      KeyFigure(
        label: 'Число пекарей',
        computeValue: (e) =>
            '${e.employees.where((emp) => emp.position.toLowerCase().contains('пекарь')).length} чел.',
      ),
      KeyFigure(
        label: 'Потеря дневного лимита труда',
        computeValue: (_) => '−330 чел.-мин/день',
      ),
    ],
    defaultChoiceId: 'A',
    choices: [
      const EventChoice(
        id: 'A',
        title: 'Нанять нового пекаря',
        description:
            'Оформить увольнение и подать объявление о поиске пекаря (выход через 7 дней)',
        costHint: '−300 Br рекрутинг, выход через 7 дн',
        risk: RiskInfo(level: RiskLevel.medium, description: '7 дней нехватки'),
        explanation:
            'Неделю выпуск ограничен трудом, потом всё восстанавливается.',
        effects: [
          EmployeeLeaves(roleId: 'Пекарь', count: 1),
          HireEmployeeEffect(
            roleId: 'Пекарь',
            salary: Money(150000),
            delayDays: 7,
            recruitingCost: Money(30000),
          ),
        ],
      ),
      const EventChoice(
        id: 'B',
        title: 'Доплата оставшимся за увеличенный объём',
        description:
            'Повысить оклады оставшимся пекарям на 20% с увеличением нормы выработки на 10%',
        costHint: 'Оклады +20%, труд +10%',
        risk: RiskInfo(level: RiskLevel.medium, description: 'Усталость'),
        explanation:
            '3 пекаря с доплатой 20% стоят дешевле 4, а лимит 990 × 1,1 = 1 089 мин закрывает план 1 044 мин. Но загрузка 96% — нет резерва.',
        effects: [
          EmployeeLeaves(roleId: 'Пекарь', count: 1),
          SalaryChange(roleId: 'Пекарь', percent: 0.20),
          LaborCapacityBonus(roleId: 'Пекарь', percent: 0.10, days: 365),
        ],
      ),
      const EventChoice(
        id: 'C',
        title: 'Сократить выпуск круассанов',
        description: 'Снизить план выпуска трудоёмких круассанов на 40%',
        costHint: 'Круассаны −40%',
        risk: RiskInfo(level: RiskLevel.medium, description: 'Потеря маржи'),
        explanation:
            'Круассан самый трудоёмкий (3 мин/шт), сокращение освобождает время пекарей, но теряется его маржа.',
        effects: [
          EmployeeLeaves(roleId: 'Пекарь', count: 1),
          PlanChange(productId: 'croissant', percent: -0.40, days: 365),
        ],
      ),
    ],
  );

  /// E07 · Крупный заказ от кафе (EVENTS.md E07).
  static final EventDefinition e07CafeOrder = EventDefinition(
    id: 'E07_cafe_order',
    category: EventCategory.demand,
    title: 'Крупный заказ от кафе',
    lessonId: 'L08',
    kind: EventKind.random,
    severity: EventSeverity.opportunity,
    minDay: 30,
    pBase: 0.002,
    cooldown: 120,
    condition: (e) {
      if (e.preset.industry != 'bakery') return false;
      if (e.activeContracts.any((c) => !c.isPaid)) return false;
      var usedLabor = 0.0;
      var usedOven = 0.0;
      for (final p in e.preset.products) {
        final plan = e.productionPlan[p.id] ?? p.dailyProductionPlan;
        usedLabor += plan * p.bakerTimeMinutes;
        usedOven += plan * p.ovenLoadingUnits;
      }
      final freeLabor = e.dailyLaborLimitMinutes - usedLabor;
      final freeOven = e.dailyOvenCapacity - usedOven;
      return freeLabor >= 180.0 && freeOven >= 48.0;
    },
    descriptionTemplate:
        'Кафе «Утро» предлагает договор: 120 булочек с маком в день в течение 30 дней по 1,20 Br без НДС (оптовая цена). Оплата — через 30 дней после окончания поставок.',
    keyFigures: [
      KeyFigure(
        label: 'Объём поставки',
        computeValue: (_) => '120 шт/день (30 дн)',
      ),
      KeyFigure(
        label: 'Цена за единицу (без НДС)',
        computeValue: (_) => '1,20 Br',
      ),
      KeyFigure(
        label: 'Ожидаемая выручка по договору',
        computeValue: (_) => '4 752,00 Br с НДС',
      ),
    ],
    defaultChoiceId: 'C',
    choices: [
      const EventChoice(
        id: 'A',
        title: 'Принять на условиях кафе',
        description: 'Отгружать 120 шт/день с отсрочкой оплаты 30 дней',
        costHint: 'Оплата через 60 дней',
        risk: RiskInfo(
          level: RiskLevel.medium,
          description: 'Деньги придут через 60 дней',
        ),
        explanation:
            'Прибыль растёт сразу (выручка по начислению), а деньги за сырьё уходят сейчас — нагрузка на ликвидность.',
        effects: [
          ContractStart(
            contractId: 'contract_cafe_utro',
            productId: 'bun',
            qtyPerDay: 120,
            priceNet: Money(120),
            days: 30,
            paymentDelayDays: 30,
            prepayPercent: 0.0,
          ),
        ],
      ),
      const EventChoice(
        id: 'B',
        title: 'Принять с предоплатой 50%',
        description:
            'Предложить поставку при условии аванса 50% от суммы договора',
        costHint: 'Предоплата 50% (40% шанс)',
        risk: RiskInfo(level: RiskLevel.low, description: 'Низкий'),
        explanation:
            'Меньше риск неплатежа и разрыва, но кафе может отказаться.',
        probability: 0.40,
        effects: [
          ContractStart(
            contractId: 'contract_cafe_utro',
            productId: 'bun',
            qtyPerDay: 120,
            priceNet: Money(120),
            days: 30,
            paymentDelayDays: 30,
            prepayPercent: 0.50,
          ),
        ],
        fallbackEffects: [
          Note('Кафе отказалось от договора на условиях предоплаты 50%'),
        ],
      ),
      const EventChoice(
        id: 'C',
        title: 'Отказаться',
        description: 'Отклонить предложение кафе и работать только на розницу',
        costHint: 'Без изменений',
        risk: RiskInfo(level: RiskLevel.low, description: 'Без риска'),
        explanation: 'Сохраняем резерв мощности и денег.',
        effects: [],
      ),
    ],
  );

  /// E08 · Задержка оплаты заказчиком (EVENTS.md E08).
  static final EventDefinition e08PaymentDelay = EventDefinition(
    id: 'E08_payment_delay',
    category: EventCategory.finance,
    title: 'Задержка оплаты заказчиком',
    lessonId: 'L08',
    kind: EventKind.trigger,
    severity: EventSeverity.warning,
    triggerCheck: (e, dayIndex, seed) =>
        Rng.forDay(seed, dayIndex, 'events:E08').chance(0.15),
    condition: (e) => e.activeContracts.any(
      (c) =>
          !c.isPaid &&
          c.daysRemaining == 0 &&
          c.paymentDueDate != null &&
          e.currentDate.compareTo(c.paymentDueDate!) >= 0,
    ),
    descriptionTemplate:
        'Кафе «Утро» не перечислило оплату по договору в срок и просит отсрочку ещё на 30 дней.',
    keyFigures: [
      KeyFigure(
        label: 'Дебиторская задолженность',
        computeValue: (e) {
          final c = e.activeContracts.where((con) => !con.isPaid).firstOrNull;
          final kopecks = c?.accumulatedReceivableGross.kopecks ?? 0;
          return '${(kopecks / 100).toStringAsFixed(2)} Br';
        },
      ),
      KeyFigure(
        label: 'Срок дополнительной отсрочки',
        computeValue: (_) => '30 дней',
      ),
    ],
    defaultChoiceId: 'A',
    choices: [
      const EventChoice(
        id: 'A',
        title: 'Согласиться ждать',
        description: 'Продлить срок оплаты на 30 дней без штрафных санкций',
        costHint: 'Отсрочка +30 дн',
        risk: RiskInfo(
          level: RiskLevel.high,
          description: 'Высокий для ликвидности',
        ),
        explanation:
            'Прибыль уже признана, а денег нет — классический пример «прибыль ≠ деньги».',
        effects: [
          ContractPaymentDelay(contractId: 'contract_cafe_utro', days: 30),
        ],
      ),
      const EventChoice(
        id: 'B',
        title: 'Подключить овердрафт',
        description:
            'Согласиться на отсрочку и открыть кредитный овердрафт на 10 000 Br под 16%',
        costHint: 'Лимит 10 000 Br (16%)',
        risk: RiskInfo(level: RiskLevel.medium, description: 'Проценты'),
        explanation:
            'Разрыв закрывается заёмными деньгами, за это платим проценты.',
        effects: [
          ContractPaymentDelay(contractId: 'contract_cafe_utro', days: 30),
          OverdraftOpen(limit: Money(1000000), ratePercent: 0.16),
        ],
      ),
      const EventChoice(
        id: 'C',
        title: 'Предложить скидку 3% за оплату в течение 5 дней',
        description: 'Предоставить скидку 3% при срочном погашении за 5 дней',
        costHint: 'Скидка 3% (70% шанс)',
        risk: RiskInfo(level: RiskLevel.low, description: 'Низкий'),
        explanation: 'Теряем 3% выручки, но получаем деньги быстро.',
        probability: 0.70,
        effects: [
          ContractDiscountForEarlyPay(
            contractId: 'contract_cafe_utro',
            discountPercent: 0.03,
            payInDays: 5,
          ),
        ],
        fallbackEffects: [
          ContractPaymentDelay(contractId: 'contract_cafe_utro', days: 30),
        ],
      ),
    ],
  );

  /// E09 · Рост тарифа на электроэнергию (EVENTS.md E09).
  static final EventDefinition e09ElectricityTariff = EventDefinition(
    id: 'E09_electricity_tariff',
    category: EventCategory.tariff,
    title: 'Рост тарифа на электроэнергию',
    lessonId: 'L01',
    kind: EventKind.trigger,
    severity: EventSeverity.info,
    minDay: 365,
    condition: (e) =>
        e.currentDate.month == 1 &&
        e.currentDate.day == 1 &&
        e.currentDate.year >= 2027,
    descriptionTemplate:
        'С 1 января тариф на электроэнергию для юридических лиц вырос на {rate}%.',
    keyFigures: [
      KeyFigure(
        label: 'Рост тарифа на электроэнергию',
        computeValue: (_) => '+12%',
      ),
      KeyFigure(
        label: 'Рост затрат на выпечку',
        computeValue: (_) => '≈ +110,00 Br/мес',
      ),
      KeyFigure(
        label: 'Рост коммунальных платежей',
        computeValue: (_) => '≈ +130,00 Br/мес',
      ),
    ],
    defaultChoiceId: 'A',
    choices: [
      const EventChoice(
        id: 'A',
        title: 'Принять',
        description: 'Принять новые тарифы без изменения оборудования и цен',
        costHint: '+12% к тарифам',
        risk: RiskInfo(level: RiskLevel.low, description: 'Низкий'),
        explanation:
            'Переменные затраты на единицу растут, маржа падает немного.',
        effects: [
          TariffChange(tariff: 'energy', percent: 0.12),
          TariffChange(tariff: 'utilities', percent: 0.12),
        ],
      ),
      const EventChoice(
        id: 'B',
        title: 'Модернизировать печь (энергосбережение)',
        description:
            'Установить энергосберегающие термоизоляционные блоки за 6 000 Br, снизив расход энергии на 20%',
        costHint: '−6 000 Br, расход энергии −20%',
        risk: RiskInfo(
          level: RiskLevel.medium,
          description: 'Средний для денег',
        ),
        explanation:
            'Вложение окупается экономией энергии — посчитайте NPV в уроке L09.',
        effects: [
          TariffChange(tariff: 'energy', percent: 0.12),
          TariffChange(tariff: 'utilities', percent: 0.12),
          EquipmentPurchase(
            spec: 'oven_upgrade',
            price: Money(600000),
            vatRateBp: 2000,
            prepay: true,
          ),
          EnergyIntensityChange(all: true, percent: -0.20),
        ],
      ),
      const EventChoice(
        id: 'C',
        title: 'Поднять цены на 3%',
        description:
            'Скомпенсировать удорожание тарифов повышением розничных цен на 3%',
        costHint: 'Цены +3%',
        risk: RiskInfo(level: RiskLevel.medium, description: 'Средний'),
        explanation:
            'Перекладываем рост затрат на покупателя, теряя часть спроса.',
        effects: [
          TariffChange(tariff: 'energy', percent: 0.12),
          TariffChange(tariff: 'utilities', percent: 0.12),
          PriceChange(all: true, percent: 0.03),
        ],
      ),
    ],
  );

  /// E10 · Угроза кассового разрыва (EVENTS.md E10).
  static final EventDefinition e10CashGap = EventDefinition(
    id: 'E10_cash_gap',
    category: EventCategory.finance,
    title: 'Угроза кассового разрыва',
    lessonId: 'L08',
    kind: EventKind.trigger,
    severity: EventSeverity.critical,
    cooldown: 14,
    condition: (e) {
      final forecast = ObligationsCalendar.computeForecast(
        e,
        horizonDays: 7,
        forCashForecast: true,
      );
      return forecast.hasShortfall;
    },
    descriptionTemplate:
        'В ближайшие дни денег не хватит на обязательные платежи: прогнозируется дефицит ликвидности.',
    keyFigures: [
      KeyFigure(
        label: 'Остаток денег сейчас',
        computeValue: (e) {
          final cash = e.ledger.getBalance(Account.a51).netAmount;
          return '${(cash.kopecks / 100).toStringAsFixed(2)} Br';
        },
      ),
      KeyFigure(label: 'Горизонт разрыва', computeValue: (_) => '7 дней'),
    ],
    defaultChoiceId: 'D',
    choices: [
      const EventChoice(
        id: 'A',
        title: 'Подключить овердрафт',
        description: 'Открыть кредитную линию овердрафта до 10 000 Br под 16%',
        costHint: 'Лимит 10 000 Br (16%)',
        risk: RiskInfo(level: RiskLevel.low, description: 'Низкий, проценты'),
        explanation: 'Быстро закрывает разрыв на короткий срок.',
        effects: [OverdraftOpen(limit: Money(1000000), ratePercent: 0.16)],
      ),
      const EventChoice(
        id: 'B',
        title: 'Попросить отсрочку у поставщика муки',
        description:
            'Запросить 14 дополнительных дней отсрочки по платежам за муку',
        costHint: 'Отсрочка +14 дн (60% шанс)',
        risk: RiskInfo(level: RiskLevel.medium, description: 'Средний'),
        explanation: 'Бесплатно, если поставщик согласится.',
        probability: 0.60,
        effects: [
          SupplierTermsChange(
            supplierId: 'flour_supplier',
            extraDeferralDays: 14,
            days: 30,
          ),
        ],
        fallbackEffects: [
          Note('Поставщик муки отказал в предоставлении отсрочки'),
        ],
      ),
      const EventChoice(
        id: 'C',
        title: 'Сократить план на 10% на 14 дней',
        description:
            'Временно снизить объём производства для экономии на закупках сырья',
        costHint: 'План −10% на 14 дн',
        risk: RiskInfo(
          level: RiskLevel.medium,
          description: 'Упущенные продажи',
        ),
        explanation:
            'Меньше закупок — меньше оттока денег, но и продаж меньше.',
        effects: [PlanChange(all: true, percent: -0.10, days: 14)],
      ),
      const EventChoice(
        id: 'D',
        title: 'Ничего не делать',
        description: 'Оставить платежи без изменений, рассчитывая на выручку',
        costHint: 'Без мер',
        risk: RiskInfo(level: RiskLevel.high, description: 'Высокий'),
        explanation:
            'Если платёж не пройдёт — просрочка, пени, кризисный режим (ECONOMIC_MODEL §9).',
        effects: [],
      ),
    ],
  );

  /// E11 · Предпраздничный спрос (EVENTS.md E11).
  static final EventDefinition e11HolidayDemand = EventDefinition(
    id: 'E11_holiday_demand',
    category: EventCategory.calendar,
    title: 'Предпраздничный спрос',
    lessonId: 'L02',
    kind: EventKind.trigger,
    severity: EventSeverity.opportunity,
    cooldown: 7,
    condition: (e) =>
        e.preset.industry == 'bakery' &&
        [3, 2, 1].any((d) => e.currentDate.addDays(d).isPreHoliday),
    descriptionTemplate:
        'В ближайшие дни ожидается канун праздника. Спрос в предпраздничный день обычно выше на 20%.',
    keyFigures: [
      KeyFigure(
        label: 'Канун праздника',
        computeValue: (e) {
          for (var d = 0; d <= 3; d++) {
            final dt = e.currentDate.addDays(d);
            if (dt.isPreHoliday) {
              const monthsGen = [
                '',
                'января',
                'февраля',
                'марта',
                'апреля',
                'мая',
                'июня',
                'июля',
                'августа',
                'сентября',
                'октября',
                'ноября',
                'декабря',
              ];
              const dows = ['', 'Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб', 'Вс'];
              return '${dt.day} ${monthsGen[dt.month]} (${dows[dt.dayOfWeek]})';
            }
          }
          return 'в ближайшие 3 дня';
        },
      ),
      KeyFigure(label: 'Ожидаемый всплеск спроса', computeValue: (_) => '+20%'),
      KeyFigure(
        label: 'Текущий план выпуска',
        computeValue: (e) =>
            '${e.productionPlan.values.fold<int>(0, (sum, v) => sum + v)} шт/день',
      ),
    ],
    defaultChoiceId: 'B',
    choices: [
      const EventChoice(
        id: 'A',
        title: 'Увеличить план на 20% в этот день',
        description:
            'Временно поднять выпуск продукции на 20% для покрытия всплеска спроса',
        costHint: 'План +20%',
        risk: RiskInfo(level: RiskLevel.low, description: 'Низкий'),
        explanation:
            'Дополнительные продажи при свободной мощности; проверьте сырьё.',
        effects: [PlanChange(all: true, percent: 0.20, days: 1)],
      ),
      const EventChoice(
        id: 'B',
        title: 'Оставить план',
        description: 'Не менять производственный график',
        costHint: 'Без изменений',
        risk: RiskInfo(level: RiskLevel.low, description: 'Без риска'),
        explanation: 'Часть спроса останется неудовлетворённой.',
        effects: [],
      ),
    ],
  );

  /// E12 · Повышение ставки рефинансирования (EVENTS.md E12).
  static final EventDefinition e12RefinancingRate = EventDefinition(
    id: 'E12_refinancing_rate',
    category: EventCategory.finance,
    title: 'Повышение ставки рефинансирования',
    lessonId: 'L09',
    kind: EventKind.random,
    severity: EventSeverity.info,
    minDay: 90,
    pBase: 0.001,
    cooldown: 180,
    condition: (_) => true,
    descriptionTemplate:
        'Национальный банк повысил ставку рефинансирования на 1 п.п. Банки поднимают ставки по новым кредитам и овердрафтам на 2 п.п. Ставка по вашему действующему кредиту фиксированная и не меняется.',
    keyFigures: [
      KeyFigure(
        label: 'Рост ставки рефинансирования',
        computeValue: (_) => '+1,0 п.п.',
      ),
      KeyFigure(
        label: 'Рост ставки по овердрафту и новым кредитам',
        computeValue: (_) => '+2,0 п.п.',
      ),
    ],
    defaultChoiceId: 'A',
    choices: [
      const EventChoice(
        id: 'A',
        title: 'Ничего не делать',
        description: 'Продолжать обслуживать действующий фиксированный кредит',
        costHint: 'Ставки +2 п.п. на новые займы',
        risk: RiskInfo(level: RiskLevel.low, description: 'Низкий'),
        explanation:
            'Действующий кредит дешевле новых — досрочно гасить его невыгодно, если нет лишних денег.',
        effects: [
          RateChange(target: 'refinancing', deltaPp: 0.01),
          RateChange(target: 'overdraft', deltaPp: 0.02),
          RateChange(target: 'newLoans', deltaPp: 0.02),
        ],
      ),
      EventChoice(
        id: 'B',
        title: 'Досрочно погасить 5 000 Br кредита',
        description:
            'Направить 5 000 Br свободной ликвидности на частичное досрочное погашение',
        costHint: '−5 000 Br сразу',
        risk: const RiskInfo(
          level: RiskLevel.medium,
          description: 'Меньше резерв',
        ),
        explanation: 'Проценты снизятся, но резерв денег сократится.',
        isAvailable: (e) => e.availableCash > const Money(1000000),
        effects: const [
          RateChange(target: 'refinancing', deltaPp: 0.01),
          RateChange(target: 'overdraft', deltaPp: 0.02),
          RateChange(target: 'newLoans', deltaPp: 0.02),
          LoanEarlyRepayment(amount: Money(500000)),
        ],
      ),
    ],
  );

  /// Полный список всех 12 определений экономических событий (E01–E12).
  static List<EventDefinition> get all => [
    e01FlourPrice,
    e02DeliveryDelay,
    e03NewCompetitor,
    e04OvenBreakdown,
    e05MaintenanceSkip,
    e06BakerLeaves,
    e07CafeOrder,
    e08PaymentDelay,
    e09ElectricityTariff,
    e10CashGap,
    e11HolidayDemand,
    e12RefinancingRate,
  ];
}
