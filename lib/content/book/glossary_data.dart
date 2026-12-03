import '../../features/book/models/book_models.dart';

/// 91 канонический термин экономического словаря (Stage 2 B08 + E05).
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
    id: 'term_amortization_productivity',
    term: 'Амортоотдача',
    definition:
        'Выручка или выпуск продукции, приходящиеся на 1 рубль начисленных амортизационных отчислений (ВП / АО).',
    lessonId: 'L04_fixed_assets',
    category: 'Ресурсы',
  ),
  GlossaryTerm(
    id: 'term_annuity',
    term: 'Аннуитетный платёж',
    definition:
        'Равный по сумме ежемесячный платёж по кредиту, включающий начисленные проценты и часть основного долга.',
    lessonId: '10.2',
    category: 'Инвестиции',
  ),
  GlossaryTerm(
    id: 'term_anticrisis_measures',
    term: 'Антикризисные меры',
    definition:
        'Комплекс операционных и финансовых действий по восстановлению платёжеспособности и денежного потока предприятия.',
    lessonId: '11.2',
    category: 'Анализ',
  ),
  GlossaryTerm(
    id: 'term_assortment',
    term: 'Ассортимент продукции',
    definition:
        'Состав и соотношение видов изделий в производственной программе организации.',
    lessonId: '5.1',
    category: 'Производство',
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
    id: 'term_balance_sheet',
    term: 'Бухгалтерский баланс',
    definition:
        'Финансовый отчёт на дату, отражающий равенство активов сумме собственного капитала и обязательств.',
    lessonId: '9.2',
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
    id: 'term_margin_per_constraint',
    term: 'Вклад на единицу ограничения',
    definition:
        'Маржинальный доход изделия, делённый на расход узкого ресурса (минуту пекаря или единицу печи); критерий оптимального ассортимента.',
    lessonId: '5.2',
    category: 'Производство',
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
    id: 'term_double_entry',
    term: 'Двойная запись',
    definition:
        'Принцип бухгалтерского учёта, при котором каждая операция отражается одновременно по дебету одного и кредиту другого счёта в равной сумме.',
    lessonId: '9.2',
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
    id: 'term_direct_costing',
    term: 'Директ-костинг',
    definition:
        'Метод учёта затрат, при котором в себестоимость продукции включаются только прямые переменные расходы, а постоянные списываются на период.',
    lessonId: '6.1',
    category: 'Производство',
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
    id: 'term_wage_intensity',
    term: 'Зарплатоёмкость',
    definition:
        'Затраты на оплату труда, приходящиеся на 1 рубль выручки (ФОТ / В); обратна зарплатоотдаче.',
    lessonId: 'L06_labor_payroll',
    category: 'Ресурсы',
  ),
  GlossaryTerm(
    id: 'term_wage_productivity',
    term: 'Зарплатоотдача',
    definition:
        'Объём выручки или выпуска продукции на 1 рубль фонда оплаты труда (В / ФОТ).',
    lessonId: 'L06_labor_payroll',
    category: 'Ресурсы',
  ),
  GlossaryTerm(
    id: 'term_cost_per_ruble',
    term: 'Затраты на 1 рубль продукции',
    definition:
        'Отношение полной себестоимости к выручке без НДС; значение ниже 1 означает прибыльность.',
    lessonId: '6.3',
    category: 'Производство',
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
    id: 'term_costing',
    term: 'Калькуляция себестоимости',
    definition:
        'Расчёт затрат на производство и реализацию единицы конкретного вида продукции по статьям расходов.',
    lessonId: '6.3',
    category: 'Производство',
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
    id: 'term_indirect_costs',
    term: 'Косвенные (накладные) затраты',
    definition:
        'Общие затраты цеха или организации (аренда, амортизация, оклады управления), распределяемые между видами продукции по выбранной базе.',
    lessonId: '6.1',
    category: 'Производство',
  ),
  GlossaryTerm(
    id: 'term_autonomy_ratio',
    term: 'Коэффициент автономии',
    definition:
        'Доля собственного капитала в общей сумме активов баланса; ориентир финансовой независимости — не ниже 0,50.',
    lessonId: '9.2',
    category: 'Финансы',
  ),
  GlossaryTerm(
    id: 'term_capital_fixing_ratio',
    term: 'Коэффициент закрепления ОбС',
    definition:
        'Сумма оборотных средств на 1 рубль реализованной продукции (ОбСср / РП = 1 / Коб).',
    lessonId: 'L05_working_capital',
    category: 'Ресурсы',
  ),
  GlossaryTerm(
    id: 'term_capacity_util',
    term: 'Коэффициент использования мощности',
    definition:
        'Отношение фактического выпуска продукции к максимально возможной производственной мощности.',
    lessonId: '5.2',
    category: 'Производство',
  ),
  GlossaryTerm(
    id: 'term_contribution_ratio',
    term: 'Коэффициент маржинального дохода',
    definition: 'Доля маржинального дохода в выручке.',
    lessonId: 'L02_break_even',
    category: 'Финансы',
  ),
  GlossaryTerm(
    id: 'term_k3_liabilities_assets',
    term: 'Коэффициент обеспеченности обязательств активами (К3)',
    definition:
        'Официальный коэффициент платёжеспособности в РБ: отношение всех обязательств к совокупным активам (ДО + КО) / Активы.',
    lessonId: '9.2',
    category: 'Финансы',
  ),
  GlossaryTerm(
    id: 'term_k2_own_wc',
    term: 'Коэффициент обеспеченности СОС (К2)',
    definition:
        'Официальный коэффициент платёжеспособности в РБ: доля собственных оборотных средств в оборотных активах (СК − ДА) / ОА.',
    lessonId: '9.2',
    category: 'Финансы',
  ),
  GlossaryTerm(
    id: 'term_productivity_advance',
    term: 'Коэффициент опережения ПТ над ЗП',
    definition:
        'Отношение индекса производительности труда к индексу средней зарплаты (Iпт / Iзп); для снижения себестоимости должен быть выше 1.',
    lessonId: 'L06_labor_payroll',
    category: 'Ресурсы',
  ),
  GlossaryTerm(
    id: 'term_churn_rate',
    term: 'Коэффициент текучести кадров',
    definition:
        'Отношение числа уволенных по собственному желанию и за нарушения к среднесписочной численности персонала.',
    lessonId: '4.1',
    category: 'Ресурсы',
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
    id: 'term_leasing',
    term: 'Лизинг',
    definition:
        'Долгосрочная аренда оборудования с правом последующего выкупа по остаточной стоимости.',
    lessonId: '10.2',
    category: 'Инвестиции',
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
    id: 'term_material_intensity',
    term: 'Материалоёмкость',
    definition:
        'Сумма материальных затрат, приходящаяся на 1 рубль выручки (МЗ / В); обратный показатель к материалоотдаче.',
    lessonId: '5.3',
    category: 'Производство',
  ),
  GlossaryTerm(
    id: 'term_material_productivity',
    term: 'Материалоотдача',
    definition:
        'Выручка или выпуск продукции в рублях на 1 рубль израсходованных материальных ресурсов (В / МЗ).',
    lessonId: '5.3',
    category: 'Производство',
  ),
  GlossaryTerm(
    id: 'term_chain_substitution',
    term: 'Метод цепных подстановок',
    definition:
        'Способ факторного анализа путём поочерёдной замены базовых значений факторов на фактические.',
    lessonId: '12.2',
    category: 'Анализ',
  ),
  GlossaryTerm(
    id: 'term_dupont_model',
    term: 'Модель Дюпона (DuPont)',
    definition:
        'Факторное разложение рентабельности капитала: ROE = Чистая ROS × Оборачиваемость активов × Мультипликатор капитала.',
    lessonId: '8.4',
    category: 'Финансы',
  ),
  GlossaryTerm(
    id: 'term_cashflow_bridge',
    term: 'Мост «Прибыль → Деньги»',
    definition:
        'Увязка чистой прибыли с изменением остатка денег через амортизацию, оборотный капитал, инвестиции и погашение долга.',
    lessonId: '9.2',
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
    id: 'term_insolvency',
    term: 'Неплатёжеспособность',
    definition:
        'Неспособность организации своевременно удовлетворять требования кредиторов; регулируется в РБ Законом № 227-З.',
    lessonId: '11.2',
    category: 'Анализ',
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
    id: 'term_overdraft',
    term: 'Овердрафт',
    definition:
        'Краткосрочное автоматическое кредитование расчётного счёта банком при временной нехватке денег в пределах установленного лимита.',
    lessonId: '10.2',
    category: 'Инвестиции',
  ),
  GlossaryTerm(
    id: 'term_payback_period',
    term: 'Окупаемости срок',
    definition: 'Время, за которое поступления от проекта возмещают вложения.',
    lessonId: 'L09_investments',
    category: 'Инвестиции',
  ),
  GlossaryTerm(
    id: 'term_operating_leverage',
    term: 'Операционный рычаг (DOL)',
    definition:
        'Во сколько раз процентное изменение прибыли больше процентного изменения выручки.',
    lessonId: 'L02_break_even',
    category: 'Финансы',
  ),
  GlossaryTerm(
    id: 'term_eoq',
    term: 'Оптимальный размер заказа (EOQ)',
    definition:
        'Объём партии закупки по формуле Уилсона, минимизирующий сумму затрат на оформление заказа и хранение запаса.',
    lessonId: '3.3',
    category: 'Ресурсы',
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
    id: 'term_loss_carryforward',
    term: 'Перенос убытков',
    definition:
        'Налоговый механизм (в РБ до 10 лет), позволяющий уменьшить будущую налогооблагаемую прибыль на сумму прошлых убытков.',
    lessonId: '8.3',
    category: 'Финансы',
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
    id: 'term_business_risk',
    term: 'Предпринимательский риск',
    definition:
        'Вероятность недополучения прибыли, возникновения убытков или потери платёжеспособности из-за внутренних и внешних факторов.',
    lessonId: '11.1',
    category: 'Анализ',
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
    id: 'term_direct_costs',
    term: 'Прямые затраты',
    definition:
        'Расходы, которые можно напрямую и точно отнести на конкретное изделие по нормам (сырьё, упаковка, энергия выпечки).',
    lessonId: '6.1',
    category: 'Производство',
  ),
  GlossaryTerm(
    id: 'term_roa',
    term: 'Рентабельность активов (ROA)',
    definition:
        'Отношение чистой прибыли к средней стоимости всех активов организации (Пч / Аср × 100%).',
    lessonId: '8.4',
    category: 'Финансы',
  ),
  GlossaryTerm(
    id: 'term_return_on_working_capital',
    term: 'Рентабельность оборотных средств',
    definition:
        'Отношение прибыли к средней величине оборотных средств (П / ОбСср × 100%).',
    lessonId: '8.4',
    category: 'Финансы',
  ),
  GlossaryTerm(
    id: 'term_return_on_fixed_assets',
    term: 'Рентабельность основных фондов',
    definition:
        'Отношение прибыли к среднегодовой стоимости основных средств (П / Фср × 100%).',
    lessonId: '8.4',
    category: 'Финансы',
  ),
  GlossaryTerm(
    id: 'term_ros',
    term: 'Рентабельность продаж',
    definition: 'Прибыль от реализации в процентах от выручки.',
    lessonId: 'L07_profit',
    category: 'Финансы',
  ),
  GlossaryTerm(
    id: 'term_product_profitability',
    term: 'Рентабельность продукции',
    definition:
        'Отношение прибыли от реализации к полной себестоимости реализованной продукции (Преал / Сполн × 100%).',
    lessonId: '8.4',
    category: 'Финансы',
  ),
  GlossaryTerm(
    id: 'term_return_on_productive_funds',
    term: 'Рентабельность производственных фондов',
    definition:
        'Общая рентабельность производства: отношение прибыли к сумме средних основных и оборотных фондов П / (Фср + ОбСср) × 100%.',
    lessonId: '8.4',
    category: 'Финансы',
  ),
  GlossaryTerm(
    id: 'term_roe',
    term: 'Рентабельность собственного капитала (ROE)',
    definition:
        'Доходность вложений собственников: отношение чистой прибыли к среднему собственному капиталу (Пч / СКср × 100%).',
    lessonId: '8.4',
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
    id: 'term_net_working_capital',
    term: 'Собственные оборотные средства (СОС / NWC)',
    definition:
        'Часть оборотных активов, профинансированная за счёт собственных и долгосрочных источников (ОА − КО либо СК − ДА).',
    lessonId: 'L05_working_capital',
    category: 'Финансы',
  ),
  GlossaryTerm(
    id: 'term_lead_time',
    term: 'Срок поставки (Lead Time)',
    definition:
        'Количество дней от оформления заказа поставщику до фактического поступления сырья на склад.',
    lessonId: '3.3',
    category: 'Ресурсы',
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
    id: 'term_scenario_analysis',
    term: 'Сценарный анализ («Что если»)',
    definition:
        'Метод прогнозирования и стресс-тестирования при одновременном изменении группы параметров модели.',
    lessonId: '12.3',
    category: 'Анализ',
  ),
  GlossaryTerm(
    id: 'term_growth_rate',
    term: 'Темп роста',
    definition:
        'Отношение показателя текущего периода к базисному, выраженное в процентах (например, 110%).',
    lessonId: '12.1',
    category: 'Анализ',
  ),
  GlossaryTerm(
    id: 'term_increase_rate',
    term: 'Темп прироста',
    definition:
        'Процентное изменение показателя относительно базы: темп роста минус 100% (например, +10%).',
    lessonId: '12.1',
    category: 'Анализ',
  ),
  GlossaryTerm(
    id: 'term_rop',
    term: 'Точка заказа (ROP)',
    definition:
        'Уровень доступного запаса (на складе + в пути), при достижении которого нужно оформить новую закупку с учётом срока доставки и страхового запаса.',
    lessonId: '3.3',
    category: 'Ресурсы',
  ),
  GlossaryTerm(
    id: 'term_trade_credit',
    term: 'Торговый (коммерческий) кредит',
    definition:
        'Отсрочка платежа, предоставляемая поставщиком (например, 7 или 14 дней), снижающая потребность в собственных деньгах.',
    lessonId: '3.3',
    category: 'Ресурсы',
  ),
  GlossaryTerm(
    id: 'term_markup',
    term: 'Торговая наценка (Markup)',
    definition:
        'Процентная надбавка к себестоимости продукции: (Цена без НДС − Себестоимость) / Себестоимость × 100%.',
    lessonId: '7.1',
    category: 'Производство',
  ),
  GlossaryTerm(
    id: 'term_labor_intensity',
    term: 'Трудоёмкость',
    definition: 'Затраты рабочего времени на единицу продукции.',
    lessonId: 'L06_labor_payroll',
    category: 'Ресурсы',
  ),
  GlossaryTerm(
    id: 'term_bottleneck',
    term: 'Узкое место (bottleneck)',
    definition:
        'Ресурс (печь, персонал или сырьё), ограничивающий максимально возможный выпуск всего предприятия.',
    lessonId: '5.2',
    category: 'Производство',
  ),
  GlossaryTerm(
    id: 'term_charter_capital',
    term: 'Уставный капитал',
    definition:
        'Стартовый капитал, внесённый учредителями при создании организации (счёт 80 Плана счетов РБ).',
    lessonId: '1.2',
    category: 'Ресурсы',
  ),
  GlossaryTerm(
    id: 'term_factor_analysis',
    term: 'Факторный анализ',
    definition:
        'Методика оценки количественного влияния каждого фактора (объёма, цены, затрат) на изменение итогового результата.',
    lessonId: '12.2',
    category: 'Анализ',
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
    id: 'term_downtime_cost',
    term: 'Цена простоя',
    definition:
        'Полные экономические потери от остановки производства: упущенный маржинальный доход плюс аварийные затраты.',
    lessonId: '11.1',
    category: 'Анализ',
  ),
  GlossaryTerm(
    id: 'term_net_profit',
    term: 'Чистая прибыль',
    definition: 'Прибыль после налога на прибыль.',
    lessonId: 'L07_profit',
    category: 'Финансы',
  ),
  GlossaryTerm(
    id: 'term_economic_index',
    term: 'Экономический индекс',
    definition:
        'Относительный показатель, выражающий соотношение текущего и базисного уровней явления (во сколько раз изменился показатель).',
    lessonId: '12.1',
    category: 'Анализ',
  ),
  GlossaryTerm(
    id: 'term_price_elasticity',
    term: 'Эластичность спроса по цене',
    definition: 'На сколько процентов меняется спрос при изменении цены на 1%.',
    lessonId: 'L03_price_elasticity',
    category: 'Производство',
  ),
  GlossaryTerm(
    id: 'term_financial_leverage_effect',
    term: 'Эффект финансового рычага (ЭФР)',
    definition:
        'Прирост или снижение ROE за счёт привлечения заёмных средств: (1 − t) × (ROA_EBIT − r) × (ЗК / СК).',
    lessonId: '9.2',
    category: 'Финансы',
  ),
];
