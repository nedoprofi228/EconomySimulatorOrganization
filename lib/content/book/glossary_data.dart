import '../../features/book/models/book_models.dart';

/// 39 канонических терминов экономического словаря (docs/BOOK.md §5).
const List<GlossaryTerm> kGlossaryTerms = [
  GlossaryTerm(
    id: 'term_assets',
    term: 'Активы',
    definition:
        'Ресурсы организации, от которых ожидается экономическая выгода: основные средства, запасы, деньги, дебиторская задолженность.',
    lessonId: 'L08_liquidity',
    category: 'Финансы',
  ),
  GlossaryTerm(
    id: 'term_depreciation',
    term: 'Амортизация',
    definition:
        'Постепенное перенесение стоимости основных средств на затраты в течение срока полезного использования. Денежным платежом не является.',
    lessonId: 'L04_fixed_assets',
    category: 'Ресурсы',
  ),
  GlossaryTerm(
    id: 'term_break_even',
    term: 'Безубыточности точка',
    definition:
        'Объём продаж, при котором выручка покрывает все затраты, а прибыль равна нулю.',
    lessonId: 'L02_break_even',
    category: 'Финансы',
  ),
  GlossaryTerm(
    id: 'term_gross_profit',
    term: 'Валовая прибыль',
    definition:
        'Выручка от реализации без НДС минус себестоимость реализованной продукции.',
    lessonId: 'L07_profit',
    category: 'Финансы',
  ),
  GlossaryTerm(
    id: 'term_output_rate',
    term: 'Выработка',
    definition:
        'Количество продукции, произведённой одним работником за единицу времени.',
    lessonId: 'L06_labor_payroll',
    category: 'Ресурсы',
  ),
  GlossaryTerm(
    id: 'term_revenue',
    term: 'Выручка от реализации',
    definition:
        'Стоимость проданной продукции по ценам продажи без НДС. Не равна поступлению денег.',
    lessonId: 'L07_profit',
    category: 'Финансы',
  ),
  GlossaryTerm(
    id: 'term_receivables',
    term: 'Дебиторская задолженность',
    definition: 'Суммы, которые организации должны покупатели и другие лица.',
    lessonId: 'L08_liquidity',
    category: 'Финансы',
  ),
  GlossaryTerm(
    id: 'term_safety_margin',
    term: 'Запас финансовой прочности',
    definition:
        'На сколько может снизиться выручка до точки безубыточности; в рублях или процентах.',
    lessonId: 'L02_break_even',
    category: 'Финансы',
  ),
  GlossaryTerm(
    id: 'term_wear',
    term: 'Износ',
    definition:
        'Потеря основными средствами потребительских свойств и стоимости: физический и моральный.',
    lessonId: 'L04_fixed_assets',
    category: 'Ресурсы',
  ),
  GlossaryTerm(
    id: 'term_cash_gap',
    term: 'Кассовый разрыв',
    definition:
        'Ситуация, когда на дату платежа денег меньше, чем нужно заплатить.',
    lessonId: 'L08_liquidity',
    category: 'Финансы',
  ),
  GlossaryTerm(
    id: 'term_contribution_ratio',
    term: 'Коэффициент маржинального дохода',
    definition: 'Доля маржинального дохода в выручке.',
    lessonId: 'L02_break_even',
    category: 'Финансы',
  ),
  GlossaryTerm(
    id: 'term_payables',
    term: 'Кредиторская задолженность',
    definition:
        'Суммы, которые организация должна поставщикам, работникам, бюджету и другим.',
    lessonId: 'L08_liquidity',
    category: 'Финансы',
  ),
  GlossaryTerm(
    id: 'term_liquidity',
    term: 'Ликвидность',
    definition:
        'Способность активов быстро превращаться в деньги без потери стоимости.',
    lessonId: 'L08_liquidity',
    category: 'Финансы',
  ),
  GlossaryTerm(
    id: 'term_contribution_margin',
    term: 'Маржинальный доход',
    definition:
        'Выручка минус переменные затраты; источник покрытия постоянных затрат и прибыли.',
    lessonId: 'L02_break_even',
    category: 'Финансы',
  ),
  GlossaryTerm(
    id: 'term_vat',
    term: 'НДС',
    definition:
        'Налог на добавленную стоимость; включается в цену продажи, к уплате — разница между НДС с продаж и НДС по покупкам.',
    lessonId: 'L07_profit',
    category: 'Финансы',
  ),
  GlossaryTerm(
    id: 'term_working_capital_norm',
    term: 'Норматив оборотных средств',
    definition:
        'Минимально необходимая сумма оборотных средств для бесперебойной работы.',
    lessonId: 'L05_working_capital',
    category: 'Ресурсы',
  ),
  GlossaryTerm(
    id: 'term_npv',
    term: 'NPV (чистый дисконтированный доход)',
    definition:
        'Сумма дисконтированных денежных потоков проекта за вычетом инвестиций.',
    lessonId: 'L09_investments',
    category: 'Инвестиции',
  ),
  GlossaryTerm(
    id: 'term_turnover',
    term: 'Оборачиваемость',
    definition:
        'Скорость, с которой оборотные средства проходят цикл «деньги → запасы → продукция → деньги».',
    lessonId: 'L05_working_capital',
    category: 'Ресурсы',
  ),
  GlossaryTerm(
    id: 'term_working_capital',
    term: 'Оборотные средства',
    definition:
        'Средства, которые полностью потребляются в одном производственном цикле: сырьё, запасы, деньги, расчёты.',
    lessonId: 'L05_working_capital',
    category: 'Ресурсы',
  ),
  GlossaryTerm(
    id: 'term_operating_leverage',
    term: 'Операционный рычаг',
    definition:
        'Во сколько раз процентное изменение прибыли больше процентного изменения выручки.',
    lessonId: 'L02_break_even',
    category: 'Финансы',
  ),
  GlossaryTerm(
    id: 'term_fixed_assets',
    term: 'Основные средства (фонды)',
    definition:
        'Средства труда, служащие долго (больше года) и переносящие стоимость на продукцию частями.',
    lessonId: 'L04_fixed_assets',
    category: 'Ресурсы',
  ),
  GlossaryTerm(
    id: 'term_residual_value',
    term: 'Остаточная стоимость',
    definition: 'Первоначальная стоимость минус накопленная амортизация.',
    lessonId: 'L04_fixed_assets',
    category: 'Ресурсы',
  ),
  GlossaryTerm(
    id: 'term_payback_period',
    term: 'Окупаемости срок',
    definition: 'Время, за которое поступления от проекта возмещают вложения.',
    lessonId: 'L09_investments',
    category: 'Инвестиции',
  ),
  GlossaryTerm(
    id: 'term_variable_costs',
    term: 'Переменные затраты',
    definition:
        'Затраты, общая сумма которых меняется пропорционально объёму выпуска: сырьё, упаковка, энергия на выпечку.',
    lessonId: 'L01_cost_price',
    category: 'Производство',
  ),
  GlossaryTerm(
    id: 'term_solvency',
    term: 'Платёжеспособность',
    definition:
        'Способность вовремя и полностью выполнять денежные обязательства.',
    lessonId: 'L08_liquidity',
    category: 'Финансы',
  ),
  GlossaryTerm(
    id: 'term_pit',
    term: 'Подоходный налог',
    definition:
        'Налог с доходов работника; наниматель удерживает его из зарплаты и перечисляет в бюджет.',
    lessonId: 'L06_labor_payroll',
    category: 'Ресурсы',
  ),
  GlossaryTerm(
    id: 'term_fixed_costs',
    term: 'Постоянные затраты',
    definition:
        'Затраты, общая сумма которых в пределах мощности не зависит от объёма: аренда, оклады, амортизация.',
    lessonId: 'L01_cost_price',
    category: 'Производство',
  ),
  GlossaryTerm(
    id: 'term_sales_profit',
    term: 'Прибыль от реализации',
    definition:
        'Выручка без НДС минус себестоимость, управленческие расходы и расходы на реализацию.',
    lessonId: 'L07_profit',
    category: 'Финансы',
  ),
  GlossaryTerm(
    id: 'term_labor_productivity',
    term: 'Производительность труда',
    definition: 'Эффективность труда: выработка или трудоёмкость.',
    lessonId: 'L06_labor_payroll',
    category: 'Ресурсы',
  ),
  GlossaryTerm(
    id: 'term_ros',
    term: 'Рентабельность продаж',
    definition: 'Прибыль от реализации в процентах от выручки.',
    lessonId: 'L07_profit',
    category: 'Финансы',
  ),
  GlossaryTerm(
    id: 'term_cost_price',
    term: 'Себестоимость',
    definition:
        'Затраты организации на производство и реализацию продукции в денежном выражении.',
    lessonId: 'L01_cost_price',
    category: 'Производство',
  ),
  GlossaryTerm(
    id: 'term_discount_rate',
    term: 'Ставка дисконтирования',
    definition:
        'Требуемая доходность, по которой будущие деньги приводятся к сегодняшним.',
    lessonId: 'L09_investments',
    category: 'Инвестиции',
  ),
  GlossaryTerm(
    id: 'term_labor_intensity',
    term: 'Трудоёмкость',
    definition: 'Затраты рабочего времени на единицу продукции.',
    lessonId: 'L06_labor_payroll',
    category: 'Ресурсы',
  ),
  GlossaryTerm(
    id: 'term_payroll_fund',
    term: 'ФОТ (фонд оплаты труда)',
    definition: 'Сумма начисленной заработной платы всех работников за период.',
    lessonId: 'L06_labor_payroll',
    category: 'Ресурсы',
  ),
  GlossaryTerm(
    id: 'term_capital_productivity',
    term: 'Фондоотдача',
    definition:
        'Выпуск (выручка) на 1 рубль средней стоимости основных средств.',
    lessonId: 'L04_fixed_assets',
    category: 'Ресурсы',
  ),
  GlossaryTerm(
    id: 'term_capital_intensity',
    term: 'Фондоёмкость',
    definition:
        'Стоимость основных средств на 1 рубль выпуска; обратна фондоотдаче.',
    lessonId: 'L04_fixed_assets',
    category: 'Ресурсы',
  ),
  GlossaryTerm(
    id: 'term_fszn',
    term: 'ФСЗН',
    definition:
        'Фонд социальной защиты населения: взносы 34% платит наниматель, 1% удерживается из зарплаты работника.',
    lessonId: 'L06_labor_payroll',
    category: 'Ресурсы',
  ),
  GlossaryTerm(
    id: 'term_net_profit',
    term: 'Чистая прибыль',
    definition: 'Прибыль после налога на прибыль.',
    lessonId: 'L07_profit',
    category: 'Финансы',
  ),
  GlossaryTerm(
    id: 'term_price_elasticity',
    term: 'Эластичность спроса по цене',
    definition: 'На сколько процентов меняется спрос при изменении цены на 1%.',
    lessonId: 'L03_price_elasticity',
    category: 'Производство',
  ),
];
