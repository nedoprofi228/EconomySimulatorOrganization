# План исправлений после независимого аудита (F01–F10)

> Создан по результатам независимого аудита реализации против `ECONOMIC_MODEL.md`, `ARCHITECTURE.md`, `EVENTS.md`, `BOOK.md`, `SCREENS.md`, `AGENTS.md`.
> Формат работы: **1 задача (`Fxx`) = 1 новая сессия Gemini 3.8 Flash (Antigravity) = 1 коммит `Fxx: ...`**.
> Готовые промты для каждой задачи лежат в [`docs/FIX_PROMPTS.md`](FIX_PROMPTS.md).
> **Порядок выполнения строгий** (от фундаментальной бухгалтерии и экономики к событиям, блокам и UI).

## Сводная таблица задач

| ID | Приоритет | Область | Суть исправлений | Статус |
|---|---|---|---|---|
| **F01** | Блокер | Бухгалтерия и налоги | Порядок закрытия месяца (`20→90` до налога на прибыль), квартальная уплата НДС, годовое закрытие `99→84` + перенос убытков, оплата сч. 76 (переменная электроэнергия и пени), флаг `isVatEnabled`, НДС 20% на маркетинг/ТО в пресете | готов / проверено |
| **F02** | Блокер | Отчёты и прогнозы | Корректное разделение постоянных/переменных в `generateMarginalStatement`, фикс ДДС при овердрафте и CapEx, фикс двойного счёта прибыли в `forecast.dart` | готов / проверено |
| **F03** | Блокер | Производство, спрос, инфляция | Реализация `ResourcesSystem`, расчёт лимита труда/мощности печи из реального штата и оборудования в `ProductionSystem`, тарифы/энергоёмкость, `elasticityMultipliers` в `DemandSystem`, актуальный план в автозаказе, помесячная инфляция 6%/год | готов / проверено |
| **F04** | Блокер | Кредиты, персонал, ОС, календарь | Полноценный учёт новых кредитов и досрочного погашения, фикс двойной оплаты просроченного заказа поставщика, задержка 7 дн + 300 Br при найме и выходное пособие при увольнении, амортизация/износ по динамическому списку ОС и выбранному методу, отказ от хардкода в `ObligationsCalendar` | готов / проверено |
| **F05** | Блокер | События E01–E12 | Фикс `E05` (не отключает аренду!), `E04` (`'oven'` вместо `'oven_deck'`), `E08` (до оплаты контракта), `E07` (реальная себестоимость и НДС 10%), `E06-A` (отложенный наём), `E01-D` (реальный расход муки ~95 кг/дн), подстановки `{...}`, откат `PlanChange`, списание `01/02` в `EquipmentDisposal`, `RecurringExpense`, отсрочка и смена поставщика в `orderMaterial` | готов / проверено |
| **F06** | Высокий | Антикризис и `SimulationBloc` | Перенос логики `AnticrisisMeasure` в `lib/engine/` (чистый Dart, без проводок в UI), фикс `clearance_sale`/`sell_equipment`/`cut_cleaner`, автопаузы `pauseOnCashGap`/`pauseOnOverdue`, `restoreSpeedAfterDecision`, `pendingEvent` при загрузке, автосохранение по `AppLifecycleState.paused`, разделение `app_settings.json` | готов / проверено |
| **F07** | Высокий | Книга (маршруты и прогресс) | Передача `?id=` в `/book/lesson/simulation`, доступность урока `L02` из Раздела 8, динамический `LessonBreakdownPage`, рабочие чипы и прогресс в `LessonTheoryPage`, подстановка данных игры в мини-симуляцию (`fromEnterprise`), ссылки в словаре/событиях с `?id=`, сохранение `BookProgressCubit` в `SaveStorage` | готов / проверено |
| **F08** | Средний | Полировка UI и заглушки | Удаление debug-бейджей (`08_lesson_theory`, `N11`, «Инструменты разработчика»), перенос цветов `EconomicEventPage` в `AppColors`, русские названия и события в `DecisionHistoryPage`, динамический заголовок `ReportsPage`, замена оставшихся 4 `StubScreen` | готов / проверено |
| **F09** | Средний | Настройки, валюта, ссылки `?` | Редактирование параметров в `SettingsPage`, загрузка сохранённых настроек при старте новой игры в `GameSetupPage`, реальный символ валюты (`Br`/`BYN`/`руб.`) в `formatMoney`, иконки `?` из отчётов/управления в уроки | готов / проверено |
| **F10** | Блокер | Аудит и регрессионные тесты | Интеграционный эталонный тест месяца `test/engine/month_audit_test.dart` (сверка с `ECONOMIC_MODEL.md §11.8`), фикс `sim.stateHash()` в `test/scenario_e_test.dart`, проверка ориентиров ±10% из `EVENTS.md §4 п.7`, проверка сборки Release APK | готов / проверено |

---

## Детальная спецификация правок

### F01 — Бухгалтерия, налоги и закрытие периода
**Проблемы:**
1. `lib/engine/systems/month_close_system.dart`: `TaxSystem().processQuarterAccruals()` вызывается **до** `_closeCostAccounts()` — счёт `20` (зарплата и взносы пекарей) не попадает в `generateIncomeStatement`, завышая налог на прибыль.
2. `lib/engine/systems/month_close_system.dart`: нет годового закрытия `99 → 84` 31 декабря (`ECONOMIC_MODEL.md §2`).
3. `lib/engine/systems/tax_system.dart`:
   - `processPayments()` списывает весь кредитовый остаток `68.НДС` **22-го числа каждого месяца** (включая текущие продажи 1–22 числа и до квартального зачёта сч. `18`), вместо уплаты по окончании отчётного периода (квартал: 22 апр / 22 июл / 22 окт / 22 янв; месяц: 22-го следующего месяца) только в размере начисленного за закрытый период.
   - `accumulatedLossCarryforward` никогда не пополняется при годовом убытке и не уменьшается при зачёте.
   - `incomeTax` за квартал также должен уплачиваться только в месяце после закрытия квартала (апрель, июль, октябрь, январь).
4. `lib/engine/systems/production_system.dart` + `payments_system.dart` + `crisis_system.dart`:
   - Переменная электроэнергия начисляется `Дт 43 Кт 76`, но `PaymentsSystem` никогда не оплачивает накопленный долг по электроэнергии (счёт `76` растёт бесконечно). Оплату переменной электроэнергии (15-го числа следующего месяца вместе с коммуналкой или в конце месяца) нужно проводить `Дт 76 Кт 51` (и при нехватке денег — в `obligations`), а также начислять входной НДС 20% `Дт 18 Кт 76` при `isVatEnabled`.
   - Пеня по налоговым обязательствам должна проводиться `Дт 99 Кт 68` (по `ECONOMIC_MODEL.md §2`), по прочим — `Дт 91 Кт 76`, и погашаться вместе с просроченным обязательством.
5. `lib/engine/presets/bakery_preset.dart`: маркетинг (300 Br) и плановое ТО (200 Br) должны иметь `vatRateBp: 2000` (по `§11.6`, 300 и 200 Br без НДС → `amountGross` 360 и 240 Br с НДС 20%, либо сумма с НДС — строго сверить с `§11.6` и `§11.8`, где в ОПиУ без НДС стоит маркетинг 300, ТО 200, связь 400, коммунальные 1 100, аренда 2 917!).
6. `lib/engine/systems/sales_system.dart`, `payments_system.dart`, `model/enterprise.dart`: при `settings.tax.isVatEnabled == false` НДС не выделяется и не начисляется (ставка 0); при `true` в `SalesSystem` используется `settings.tax.vatRateReducedBp` (1000 bp по умолчанию), а не константа `1000`.

### F02 — Маржинальный отчёт (CVP), ДДС и `forecast.dart`
**Проблемы:**
1. `lib/engine/accounting/statements.dart` → `generateMarginalStatement`:
   - Сейчас `variableCosts = costOfGoodsSold + sellingExpenses`, `fixedCosts = administrativeExpenses`. Это ошибочно отправляет в переменные затраты оклады пекарей (`20 → 90.Себестоимость`), оклады продавцов (`44`), маркетинг (`44`) и амортизацию витрины (`44`).
   - Нужно определять переменные затраты по тегам/корреспонденции проводок: списание себестоимости продаж (`tags` содержит `'cogs'` / проводки `Дт 90.Себестоимость Кт 43`), списание порчи (`Дт 90.Списания Кт 43`), комиссия эквайринга (`tags` содержит `'acquiring'` / `Дт 44 Кт 57`). Все остальные операционные затраты (ФОТ и взносы всех подразделений `20/26/44`, аренда, коммунальные, маркетинг, бухгалтерия, связь, ТО, амортизация `02`) — **постоянные (`fixedCosts`)**.
   - Проверка на пресете пекарни (§11.8): `Кмд ≈ 0,70`, `fixedCosts ≈ 21 911 Br`, точка безубыточности ≈ `31 270 Br`, `operatingProfit` совпадает с `IncomeStatement.operatingProfit` до копейки.
2. `lib/engine/accounting/statements.dart` → `generateCashFlowStatement`:
   - `beginningCash` и `endingCash` должны считаться через `.netAmount` (с учётом отрицательного сальдо счёта `51` при овердрафте!), чтобы `beginningCash + netCashFlow == endingCash` выполнялось всегда.
   - Оплаты `Дт 60 Кт 51` с тегом `'capex'` и поступления `Дт 51 Кт 62` с тегом `'disposal_cash'` классифицировать как **инвестиционную деятельность**.
3. `lib/engine/forecast.dart` → `_getProfit`:
   - Заменить сложение `profit99 + allTimeTurnovers` на точный расчёт через `generateIncomeStatement(sim.enterprise.ledger, from: startDate, to: endDate).netProfit` (либо строго за незакрытый период `from: firstDayOfCurrentMonth` + `profit99`), чтобы прибыль не удваивалась при переходе через конец месяца.

### F03 — Ресурсы, производство, спрос, инфляция и автозаказ
**Проблемы:**
1. `lib/engine/systems/resources_system.dart`: реализовать расчёт дневных ресурсов и сохранять их в полях `Enterprise` (например, `dailyOvenCapacity`, `dailyLaborLimitMinutes`):
   - Мощность печи: базовая 660 × `equipmentCapacityMultipliers['oven']`, если печь есть и не сломана (иначе 0); × 0,5 если сломан или отсутствует `proofer`; × `equipmentCapacityMultipliers['proofer']`; 0 если сломан или отсутствует `mixer`.
   - Лимит труда пекарей: `кол-во пекарей × 0.5 × 11 ч × 60 мин = bakersCount * 330.0` × `(laborCapacityBonuses['Пекарь'] ?? laborCapacityBonuses['baker'] ?? 1.0)`.
2. `lib/engine/systems/production_system.dart`:
   - Использовать рассчитанные `dailyOvenCapacity` и `dailyLaborLimitMinutes` вместо захардкоженных `660.0` и `1320.0`.
   - При расчёте электроэнергии учитывать `tariffMultipliers['energy']`, `energyIntensityMultipliers['all' / productId]` и индекс инфляции.
   - При распределении себестоимости партии на сч. `43` вычислять веса по фактической текущей стоимости сырья (с учётом `materialBookValue / materialStock`), а не по константам `591/412/664`.
3. `lib/engine/systems/demand_system.dart`:
   - Умножать `product.priceElasticity` на `(elasticityMultipliers['all'] ?? 1.0) * (elasticityMultipliers[product.id] ?? 1.0)`.
4. `lib/engine/systems/day_start_system.dart`:
   - В `_checkAutoOrders` брать `enterprise.productionPlan[product.id] ?? product.dailyProductionPlan`.
   - В первый день каждого месяца (начиная с 2-го месяца игры) применять помесячный коэффициент инфляции `pow(1 + purchaseInflationYearly, monthsElapsed / 12.0)` к закупочным ценам и коммунальным (`ECONOMIC_MODEL.md §1`).

### F04 — Кредиты, поставщики, персонал, ОС и `ObligationsCalendar`
**Проблемы:**
1. **Кредиты (`model/loan.dart` или список активных кредитов в `Enterprise`, `DecisionApplier`, `PaymentsSystem`, `AccrualsSystem`):**
   - Поддержать список активных кредитов `List<LoanState>` (стартовый 30 000 Br + новые через `TakeLoan`), каждый со своим остатком, ставкой, оставшимся сроком и аннуитетом.
   - При `RepayLoanEarly` / `LoanEarlyRepayment` уменьшать `remainingPrincipal` и пересчитывать аннуитет на оставшийся срок (срок прежний, платёж меньше — `EVENTS.md §2`).
   - При погашении просроченного `loanAnnuity` в `_processOverdueObligations` разделять проценты (`91.Проценты`) и тело (`67`) по `metadata` и обновлять остаток кредита.
2. **Просрочка поставщика (`PaymentsSystem._processOverdueObligations`):**
   - При полной оплате обязательства `ObligationType.supplierOrder` находить соответствующий заказ по `metadata['orderId']` (или `ob.id == 'order_${order.id}'`) и ставить `order.isPaid = true`, исключая двойную оплату.
   - В `Enterprise.orderMaterial` для предоплатных материалов проверять `availableCash >= gross`: если денег не хватает — либо создавать просроченное обязательство / не списывать в минус без овердрафта.
3. **Наём и увольнение (`DecisionApplier` + отложенный наём в `Enterprise`):**
   - `HireEmployee`: списывать 300 Br (`Дт 26 Кт 51`, настраиваемо), планировать выход сотрудника через 7 дней (`ECONOMIC_MODEL.md §5.4`), генерировать уникальный `id` (счётчик `_nextEmployeeId`).
   - `FireEmployee`: начислять и выплачивать выходное пособие = 1 оклад (`Дт 26/20/44 Кт 70`, `Дт 70 Кт 51`, при нехватке денег — в `obligations`).
4. **Оборудование и амортизация (`Enterprise.equipmentList`, `DepreciationSystem`, `EquipmentWearSystem`):**
   - Хранить актуальный список оборудования в `Enterprise` (инициализируется из `preset.equipment`, обновляется при `EquipmentPurchase` и `EquipmentDisposal`).
   - В `DepreciationSystem` учитывать дату ввода (амортизация с 1-го числа следующего месяца) и метод амортизации объекта (линейный / СЧЛ / уменьшаемого остатка / производительный из `formulas/fixed_assets.dart`).
   - В `EquipmentWearSystem` при поломке не списывать деньги молча без проверки `availableCash`; для печи (и другого оборудования) поломка должна передавать управление в событие `E04`, а не чиниться сама автоматически в тот же тик (если события включены).
5. **`ObligationsCalendar` (`lib/engine/systems/obligations_calendar.dart`):**
   - Убрать все захардкоженные суммы пресета. Считать плановые платежи динамически из текущих `enterprise.employees`, `enterprise.loans`, `enterprise.preset.fixedExpenses` (с учётом `tariffMultipliers`, инфляции, `equipmentMaintenanceEnabled`, `extraRecurringExpenses`), ожидаемых налогов `68.НДС` и `68.Прибыль` 22-го числа.
   - Исправить расчёт `dailyInflow`: считать по текущей средней дневной выручке (или текущим ценам и спросу), убрать дублирующийся тернарник `const Money(124083)`.

### F05 — Движок событий и каталог E01–E12
**Проблемы:**
1. **`E05` (`EffectApplier.MaintenanceToggle`):** убрать строчку `enterprise.areFixedExpensesEnabled = effect.enabled;`! В `PaymentsSystem._processFixedExpenses` пропускать ТО (и только ТО!), когда `equipmentMaintenanceEnabled['all'] == false`.
2. **`E04` (`events_catalog.dart`):** заменить `'oven_deck'` на `'oven'` (совпадает с `BakeryPreset`), добавить поддержку поломок других объектов (`mixer`, `proofer`, `fridge`), а при выборе C (покупка новой печи) — применять `EnergyIntensityChange(all: true, percent: -0.15)` и заменять/добавлять объект печи.
3. **`E08` (`events_system.dart` + `events_catalog.dart`):** проверять триггер `E08` (с вероятностью 15% через `Rng.forDay(seed, dayIndex, 'events:E08')` по `EVENTS.md §3`) **до** автоматической оплаты контракта в `_processContracts`.
4. **`E07` (`events_system.dart` + `effect_applier.dart` + `events_catalog.dart`):**
   - Проверять свободные мощности (`≥ 180` чел.-мин/день и `≥ 48` печ. ед./день) и наличие только *незавершённых* активных контрактов (`!c.isPaid`).
   - Отгрузку по B2B-договору учитывать в производстве/себестоимости (списывать сырьё и начислять `Дт 90.Себестоимость Кт 43`), а не после `SpoilageSystem`.
   - Исправить ставку НДС предоплаты с `2000` (20%) на `1000` (10%, как для булочек и в `4 752 Br`).
5. **`E06-A` (`EffectApplier.HireEmployeeEffect`):** если `delayDays > 0`, добавлять сотрудника в очередь отложенного найма (выход через `delayDays` дней), а не терять его.
6. **`E01-D` и `E02-B` (`events_catalog.dart`):** вычислять суточный расход муки динамически по `productionPlan * consumptionNorms` (~95,4 кг/день → 30 дней ≈ 2 861 кг, 3 дня ≈ 286 кг), а не хардкодить `600` и `60`.
7. **Подстановки `{...}` в описаниях (`event_definition.dart` + `events_catalog.dart`):** реализовать подстановку `{old}`, `{new}`, `{daysOfStock}`, `{supplier}`, `{material}`, `{condition}`, `{amount}`, `{X}`, `{gap}`, `{payments}`, `{rate}` через функцию `descriptionBuilder(Enterprise)` — в тексте события не должно оставаться ни одной нераскрытой `{...}`.
8. **Временные эффекты и эффекты поставщиков/ОС/тарифов:**
   - При откате временного `PlanChange` возвращать исходный план (сохранять дельту или прежнее значение, а не умножать на `1.0`).
   - `EquipmentDisposal`: делать полные проводки `Дт 02 Кт 01` (списание накопленной амортизации), `Дт 91 Кт 01` (списание остаточной стоимости), `Дт 62 Кт 91`, `Дт 91 Кт 68.НДС`, `Дт 51 Кт 62` и удалять объект из `enterprise.equipmentList`.
   - `RecurringExpense`: сохранять в `enterprise.extraRecurringExpenses` и проводить ежемесячно в `PaymentsSystem._processFixedExpenses` как реальный расход (`Дт 44/26 Кт 60`, НДС на `18`, оплата `60→51`).
   - `SupplierSwitch` и `SupplierTermsChange`: учитывать `switchedSuppliers` (новый срок поставки и отсрочка) и `extraSupplierDeferralDays` в `Enterprise.orderMaterial`.
   - `RateChange`: обрабатывать все 3 цели (`refinancing`, `overdraft`, `newLoans`) и учитывать модификаторы в `CrisisSystem` и `AccrualsSystem`.
   - `E09`: брать размер роста тарифа из `Rng.forDay(seed, dayIndex, 'events:E09').uniform(0.08, 0.15)` с округлением до 1%, а не константу 12%.
   - `E12-B`: проверять условие доступности варианта B (`деньги > 10 000 Br`).

### F06 — Антикризисные меры в движке и `SimulationBloc`
**Проблемы:**
1. Перенести расчёт и применение антикризисных мер из `lib/features/crisis/models/anticrisis_measure.dart` в чистый Dart-модуль `lib/engine/crisis/anticrisis_applier.dart` (или в `Decision` / `EffectApplier`), чтобы в `lib/features/` не было ни одной проводки в `Ledger` (`AGENTS.md §5`).
2. Исправить баги антикризисных мер:
   - `sell_equipment`: использовать корректный `EquipmentDisposal` (списание `01/02` и удаление `proofer` из списка оборудования).
   - `cut_cleaner`: проверять наличие уборщика перед списанием пособия и записывать в журнал решений.
   - `clearance_sale`: если склад готовой продукции пуст (конец дня), продавать со скидкой 30% часть дневного выпуска / избыток сырья или показывать реальный доступный остаток, не обещая фиктивные +180 Br при 0 на складе.
   - Записывать применение антикризисных мер в журнал `simulation.decisions`.
3. Исправить `lib/features/simulation/bloc/simulation_bloc.dart`:
   - Реализовать автопаузу при `CrisisLevel.critical` (`pauseOnOverdue`) и при появлении кассового разрыва (`pauseOnCashGap`).
   - При `_onEventChoiceSelected` учитывать `settings.time.restoreSpeedAfterDecision` (возвращать прежнюю скорость или оставлять паузу в соответствии с настройкой).
   - При `_onGameLoaded`: если у загруженного сохранения `pendingEvent != null`, выставлять `status: SimulationStatus.awaitingDecision`.
   - Добавить `WidgetsBindingObserver` (в `EconomicLabApp` или отдельном корневом виджете) для автосохранения при `AppLifecycleState.paused`.
   - Исправить `_onAutosaveToggled`: не затирать `app_settings.json` словарём `{'isAutosaveEnabled': ...}` (хранить в отдельном ключе/файле или мержить с `SimSettings`).

### F07 — Книга: маршрутизация, L02, все 9 мини-симуляций, сохранение прогресса
**Проблемы:**
1. `lib/app/router.dart`: передать `miniSimId` из query-параметра `id` (и `fromEnterprise` флаг) в `LessonSimulationPage`, а `lessonId` — в `LessonBreakdownPage`.
2. `lib/features/book/view/book_page.dart`: для разделов с несколькими уроками (в частности Раздел 8: `L07_profit` и `L02_break_even`) показывать список уроков внутри карточки раздела (или bottom sheet / раскрывающийся список), чтобы **все 9 уроков MVP**, включая `L02`, открывались из оглавления.
3. `lib/features/book/view/lesson_theory_page.dart`:
   - Подключить фильтрацию/прокрутку по чипам `Теория / Формула / Пример` (чтобы `_selectedTabIndex` реально работал).
   - Считать реальный прогресс чтения (или прогресс по блокам/урокам) вместо константы `0.35`.
   - Кнопка «Применить к моему предприятию» должна открывать мини-симуляцию урока с подстановкой реальных цифр из `SimulationBloc` (только чтение, `BOOK.md §1.6 & §4`), а внутри экрана мини-симуляции — кнопку «Открыть в управлении» на нужную вкладку.
4. `lib/features/book/view/lesson_breakdown_page.dart`: убрать статичную заглушку F148 (`0,53 Br` / `296 Br`) и рендерить реальные `FormulaBlock` + `ExampleBlock` выбранного урока `lessonId`.
5. `lib/features/book/view/economic_dictionary_page.dart`, `lesson_simulation_page.dart`, `lesson_breakdown_page.dart`: передавать `?id=...` во всех переходах на `/book/lesson`, `/book/lesson/simulation`, `/book/quiz`.
6. `lib/features/book/cubit/book_progress_cubit.dart`: подключить `SaveStorage` (`loadBookProgress` при старте, `saveBookProgress` при каждом изменении) и добавить трекинг «типичных ошибок пользователя» (`BOOK.md §2`).

### F08 — Полировка UI, удаление debug-артефактов и закрытие 4 `StubScreen`
**Проблемы:**
1. Убрать видимые debug-бейджи с именами макетов (`07_economic_library`, `08_lesson_theory`, `09_lesson_simulation`, `11_knowledge_quiz`, `12_economic_dictionary`, `N23_lesson_breakdown`, `N24_quiz_numeric`) с экранов книги (если нужны для smoke-тестов — использовать `Semantics` / `Key`, а не видимый `Text` в `AppBar`).
2. `lib/features/settings/view/more_page.dart`: убрать бейджи `N11`/`N12` и скрыть/убрать блок «Инструменты разработчика» со счётчиком состояния в релизном UI (или оставить только под `kDebugMode`).
3. `lib/features/events/view/economic_event_page.dart`: вынести захардкоженные `Color(0xFF...)` (строки 362–376) в `lib/app/theme/app_colors.dart`.
4. `lib/features/reports/view/decision_history_page.dart`:
   - Добавить человекочитаемые русские заголовки и описания для каждого подкласса `Decision` (вместо `d.runtimeType.toString()` и `d.toString()`).
   - Объединить в ленте управленческие решения (`sim.decisions`) и решения по событиям (`sim.eventsSystem.history` с отображением вероятностного исхода и эффекта).
5. `lib/features/reports/view/reports_page.dart`: сделать заголовок AppBar динамическим по выбранной вкладке (`Отчёты: Прибыли и убытки / Маржинальный / Движение денег / Баланс`).
6. Закрыть оставшиеся 4 `StubScreen` в `lib/app/router.dart`:
   - `/more/about` → полноценный экран «О проекте» (название, дисциплина, учебный дисклеймер РБ, версия, ссылка на книгу).
   - `/analytics/history/detail` → детальный экран решения (в духе `05_decision_result`).
   - `/book/lesson/summary` → экран итогов и выводов урока (`AdviceBlock` + `MistakesBlock` + переход к тесту).
   - `/simulator/crisis-dashboard` → редирект или отображение `SimulationPage`.

### F09 — Настройки, символ валюты и переходы `?` в уроки
**Проблемы:**
1. `lib/features/settings/view/settings_page.dart`: сделать редактируемыми ключевые параметры (длительность дня, шум спроса, частота событий, инфляция, ставки НДС, день уплаты, налог на прибыль, перенос убытков, аванс/расчёт, ФСЗН/Белгосстрах, МЗП, метод амортизации, ставка рефинансирования, лимит/ставка овердрафта, пороги кризиса) через диалоги/степперы с отправкой `ChangeSetting`.
2. `lib/features/new_game/view/game_setup_page.dart`: загружать сохранённые настройки пользователя из `SaveStorage` и передавать `settings` в `GameStarted(...)`.
3. Валюта (`currency.symbol`): прокинуть выбранный символ валюты (`Br` / `BYN` / `руб.`) в форматирование денег (например, через `MoneyText` / контекстный helper или глобальный/наследуемый форматтер), чтобы переключение валюты в настройках реально меняло отображение во всём приложении.
4. Связь экранов и событий с уроками (`BOOK.md §4`):
   - В `EconomicEventPage` («Разобраться в теме») и `DecisionResultPage` («Открыть тему в книге») переходить сразу в `/book/lesson?id=${event.lessonId}` через `push` (чтобы кнопка «Назад» возвращала на экран события без потери контекста).
   - Добавить иконки `?` рядом с ключевыми показателями в отчётах (`PnlReportTab` → L07, `MarginReportTab` → L02, `BalanceReportTab`/`PaymentCalendarPage` → L08, `EquipmentTab` → L04, `PurchasesTab` → L05, `PayrollTaxesPage` → L06).
   - Добавить предупреждение в `StaffTab`/`HireSheet`, если оклад на полную ставку ниже МЗП (`settings.payroll.minSalary`, 858 Br — `ECONOMIC_MODEL.md §5.1`).

### F10 — Эталонная проверка экономики и фикс регрессионных тестов
**Проблемы:**
1. Создать `test/engine/month_audit_test.dart` (не трогая защищённую папку `test/engine/reference/` из `AGENTS.md §4`):
   - Прогнать пресет пекарни за январь 2026 при шуме 0 и проверить все ключевые показатели против `ECONOMIC_MODEL.md §11.8` (выручка без НДС, переменные затраты, маржинальный доход ≈ 70%, постоянные затраты ≈ 21 911 Br, ФОТ 11 400, ФСЗН 34% + 1%, Белгосстрах 0,6%, подоходный 1 482, амортизация 950, прибыль от реализации, проценты, НДС к уплате после зачёта сч. 18, налог на прибыль за Q1, остаток денег, баланс `isBalanced == true`).
2. Исправить баг в `test/scenario_e_test.dart`: заменить `sim.stateHash` (tear-off метода!) на `sim.stateHash()`.
3. Добавить в `test/engine/events/events_catalog_test.dart` проверку пункта 7 из `EVENTS.md §4` (ориентиры `E01`, `E03`, `E04`, `E07` при шуме 0 в пределах ±10% через `EventForecastHelper` / `runForecast`), а также сквозной тест срабатывания `E04` от `EquipmentWearSystem` и `E08` от `ActiveContract`.
4. Прогнать полный цикл: `dart format --set-exit-if-changed lib test`, `flutter analyze`, `flutter test`, `flutter build apk --release`.
