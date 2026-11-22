# Промты исправлений для Gemini 3.8 Flash (Antigravity)

> **Как работать с этим файлом:**
> 1. **1 задача (`F01`…`F10`) = 1 новая чистая сессия** в Antigravity. Не смешивайте две задачи в одном чате.
> 2. Выполняйте **строго по порядку `F01 → F10`** (задачи зависят друг от друга).
> 3. Копируйте блок промта целиком. Если агент задаст уточняющие вопросы по экономике — сверьтесь с `docs/ECONOMIC_MODEL.md` и ответьте.
> 4. После каждого коммита `Fxx: ...` запустите **Промт-ревью** (в конце файла) в новой сессии, чтобы убедиться, что Flash не ослабил тесты и не пропустил детали.
> 5. Подробный чеклист правок — в [`docs/FIX_PLAN.md`](FIX_PLAN.md).

---

## F01 — Бухгалтерия, налоги и закрытие периода

```text
Ты работаешь над проектом «Экономическая лаборатория».
Твоя задача — исправление F01 из docs/FIX_PLAN.md (бухгалтерия, налоги, закрытие периода).

ОБЯЗАТЕЛЬНО перед работой прочитай:
1. AGENTS.md (особенно разделы 3 «Честность», 4 «Защищённые файлы», 5 «Правила кода»).
2. docs/ECONOMIC_MODEL.md (§1, §2, §3, §4, §11.6, §11.8).
3. docs/FIX_PLAN.md (раздел F01).

Разрешено менять ТОЛЬКО файлы, относящиеся к F01:
- lib/engine/systems/month_close_system.dart
- lib/engine/systems/tax_system.dart
- lib/engine/systems/sales_system.dart
- lib/engine/systems/payments_system.dart
- lib/engine/systems/production_system.dart
- lib/engine/systems/crisis_system.dart
- lib/engine/model/enterprise.dart
- lib/engine/presets/bakery_preset.dart
- соответствующие unit-тесты в test/engine/ (НЕ трогай test/engine/reference/**)
- docs/FIX_PLAN.md (только статус F01) и docs/STATUS.md.

Что конкретно нужно исправить (строго по порядку):

1. Порядок закрытия месяца в MonthCloseSystem.step():
   - Сейчас TaxSystem().processQuarterAccruals() вызывается ДО _closeCostAccounts(). Из-за этого сч. 20 (ФОТ и взносы пекарей) не попадает в generateIncomeStatement() при расчёте налога на прибыль.
   - Поменяй порядок:
     (1) сначала _closeCostAccounts(enterprise) (закрытие 20, 26, 44 -> 90),
     (2) затем TaxSystem().processQuarterAccruals(enterprise, dayIndex, seed),
     (3) затем _closeResultAccounts(enterprise) (закрытие 90 и 91 -> 99),
     (4) если curDate.month == 12 && curDate.day == 31 — годовое закрытие: перенос сальдо сч. 99 на сч. 84 (прибыль: Дт 99 Кт 84; убыток: Дт 84 Кт 99) + если за год получен налоговый убыток, увеличить enterprise.accumulatedLossCarryforward на величину убытка,
     (5) затем MonthlyReport.generate(...) и сохранение отчёта.
   - В TaxSystem.processQuarterAccruals(): при зачёте accumulatedLossCarryforward (когда lossOffset > Money.zero) ОБЯЗАТЕЛЬНО уменьшать enterprise.accumulatedLossCarryforward на lossOffset (в конце года — фиксировать списание, чтобы убыток не зачитывался повторно в следующем году).

2. Уплата НДС и налога на прибыль в TaxSystem.processPayments():
   - Сейчас НДС списывается 22-го числа КАЖДОГО месяца по текущему кредитовому сальдо сч. 68.НДС (включая продажи 1..22 числа текущего месяца, до зачёта входного НДС со сч. 18!).
   - Исправь строго по ECONOMIC_MODEL.md §3–4:
     - Храни в Enterprise (с сериализацией toJson/fromJson!) два поля:
       `Money vatPayableForClosedPeriod` и `Money incomeTaxPayableForClosedPeriod` (по умолчанию Money.zero).
     - В TaxSystem.processQuarterAccruals() в последний день налогового периода (квартала при vatPeriodQuarter==true, месяца при vatPeriodQuarter==false):
       - после зачёта входного НДС (Дт 68.НДС Кт 18) зафиксируй сумму к уплате за закрытый период: `vatPayableForClosedPeriod = ledger.getBalance(Account.a68Vat).credit` (за вычетом уже просроченных обязательств, если есть).
       - для налога на прибыль (в конце квартала): после проводки Дт 99 Кт 68.Прибыль прибавь `taxDue` к `incomeTaxPayableForClosedPeriod`.
     - В TaxSystem.processPayments() 22-го числа:
       - плати НДС ТОЛЬКО если `vatPayableForClosedPeriod > Money.zero` (и при vatPeriodQuarter==true это будут только месяцы 1, 4, 7, 10!) ровно в сумме `vatPayableForClosedPeriod`, после чего обнуляй `vatPayableForClosedPeriod = Money.zero` (при нехватке денег — создавай Obligation на эту сумму и обнуляй поле, чтобы не дублировать).
       - аналогично для налога на прибыль: плати `incomeTaxPayableForClosedPeriod` и обнуляй.

3. Переменная электроэнергия на сч. 76 и пеня по налогам:
   - В ProductionSystem при начислении электроэнергии (Дт 43 Кт 76): если `enterprise.settings.tax.isVatEnabled`, также начисляй входной НДС 20% (`Дт 18 Кт 76`).
   - В PaymentsSystem добавь оплату накопленной переменной электроэнергии 15-го числа каждого месяца (вместе с коммуналкой): бери сумму начислений по тегу `'electricity'` за прошлый месяц (или храни в Enterprise `Money accruedVariableElectricity` + `Money payableVariableElectricity`, переносимое в последний день месяца) и проводи `Дт 76 Кт 51` (при нехватке денег — создавай Obligation). Счёт 76 НЕ должен расти бесконечно!
   - В CrisisSystem._processOverdueAndPenalties(): для налоговых обязательств (`vatTax`, `profitTax`, `payrollIncomeTax`) проводи пеню `Дт 99 Кт 68` (по ECONOMIC_MODEL.md §2), для остальных — `Дт 91 Кт 76`.

4. Флаг `settings.tax.isVatEnabled` и ставка НДС:
   - В SalesSystem: если `!enterprise.settings.tax.isVatEnabled`, НДС = Money.zero; иначе используй `enterprise.settings.tax.vatRateReducedBp` (а не константу 1000).
   - В Enterprise.orderMaterial(): если `!settings.tax.isVatEnabled`, `vat = Money.zero`.
   - В PaymentsSystem._processFixedExpenses(): если `!enterprise.settings.tax.isVatEnabled`, не выделяй НДС (вся сумма без НДС на счёт затрат).

5. НДС на маркетинг и ТО в BakeryPreset.defaultPreset() (§11.6 и §11.8):
   - В §11.6 и §11.8: маркетинг = 300 Br без НДС (НДС 20% → 360 Br с НДС), плановое ТО = 200 Br без НДС (НДС 20% → 240 Br с НДС). Поправь `FixedExpenseConfig` для маркетинга и ТО на `amountGross: Money(36000), vatRateBp: 2000` и `amountGross: Money(24000), vatRateBp: 2000`.

Сначала выведи краткий план (какие файлы и тесты изменишь). Дождись моего «ок» (или если я уже сказал «делай сразу», приступай).
Напиши/обнови тесты, проверяющие:
- Q1 налог на прибыль считает ПОСЛЕ закрытия сч. 20 (проверь вручную на цифрах);
- при квартальном НДС на 22 января, 22 февраля, 22 марта НДС НЕ списывается, а списывается 22 апреля ровно в сумме (исходящий Q1 − входящий Q1);
- 31 декабря сальдо сч. 99 переносится на сч. 84, сч. 99 становится 0;
- при `isVatEnabled == false` обороты по сч. 18 и 68.НДС равны 0;
- сч. 76 по переменной электроэнергии оплачивается 15-го числа и не копится бесконечно;
- баланс сходится каждый день за 13 месяцев (январь 2026 — январь 2027).

НЕ ослабляй и НЕ удаляй существующие тесты! Если какой-то старый тест проверял старое багованное поведение (например, оплату НДС 22 января или маркетинг без НДС), явно укажи это в отчёте и обнови ожидаемое число с ручным расчётом.

В конце ОБЯЗАТЕЛЬНО выполни:
dart format --set-exit-if-changed lib test
flutter analyze
flutter test
Сделай коммит «F01: исправление налогов, закрытия месяца/года, сч. 76 и isVatEnabled» и выдай отчёт по шаблону AGENTS.md §8.
```

---

## F02 — Маржинальный отчёт (CVP), ДДС и `forecast.dart`

```text
Ты работаешь над проектом «Экономическая лаборатория».
Твоя задача — исправление F02 из docs/FIX_PLAN.md (маржинальный отчёт CVP, ДДС при овердрафте/CapEx, двойной счёт прибыли в forecast.dart).

ОБЯЗАТЕЛЬНО перед работой прочитай:
1. AGENTS.md.
2. docs/ECONOMIC_MODEL.md (§1, §2, §11.8).
3. docs/FIX_PLAN.md (раздел F02).
4. Файлы: lib/engine/accounting/statements.dart, lib/engine/forecast.dart.

Разрешено менять ТОЛЬКО:
- lib/engine/accounting/statements.dart
- lib/engine/forecast.dart
- тесты в test/engine/accounting/statements_test.dart, test/engine/forecast_test.dart, test/engine/month_close_test.dart
- docs/FIX_PLAN.md (только статус F02) и docs/STATUS.md.

Что конкретно исправить:

1. generateMarginalStatement() в lib/engine/accounting/statements.dart:
   - Проблема: сейчас `variableCosts = stmt.costOfGoodsSold + stmt.sellingExpenses`, а `fixedCosts = stmt.administrativeExpenses`. Из-за этого оклады пекарей (закрытые с 20 на 90.Себестоимость), оклады продавцов (44), маркетинг (44) и амортизация витрины (44) попадают в ПЕРЕМЕННЫЕ затраты вместо ПОСТОЯННЫХ.
   - Как исправить:
     Считай переменные затраты за период [from..to] напрямую по проводкам журнала:
     - списание себестоимости реализованной продукции: `p.debit == Account.a90Cost && p.credit == Account.a43` (переменная себестоимость директ-костинга: сырьё, упаковка, энергия на выпечку);
     - списание порчи продукции: `p.debit == Account.a90Spoilage && p.credit == Account.a43`;
     - комиссия эквайринга: `p.debit == Account.a44 && p.credit == Account.a57`.
     Все остальные расходы по текущей деятельности (`stmt.costOfGoodsSold + stmt.administrativeExpenses + stmt.sellingExpenses - variableCosts`) — это `fixedCosts` (ФОТ и взносы 20/26/44, аренда, коммунальные, маркетинг, бухгалтерия, связь, ТО, амортизация).
   - Проверь математическое тождество:
     `contributionMargin = stmt.revenueNet - variableCosts`,
     `operatingProfit = contributionMargin - fixedCosts == stmt.operatingProfit` (СТРОГО до копейки!).
   - На пресете пекарни (§11.8) Кмд должен быть ≈ 0,68–0,72 (около 70%), а не 0,37!

2. generateCashFlowStatement() в lib/engine/accounting/statements.dart:
   - Проблема 1: `beg51` и `end51` берут `.debit`, игнорируя кредитовое сальдо (овердрафт). Замени на `.netAmount` для счетов 50 и 51 (так `beginningCash + netCashFlow == endingCash` выполняется и при отрицательном балансе сч. 51).
   - Проблема 2: оплата покупки ОС (`Дт 60 Кт 51` с тегом `'capex'`) и поступление от продажи ОС (`Дт 51 Кт 62` с тегом `'disposal_cash'`) сейчас попадают в операционный поток. Классифицируй их в инвестиционный поток (`invOut` / `invIn`), проверяя `p.hasTag('capex')` и `p.hasTag('disposal_cash')`.

3. _getProfit() и расчёт прибыли в lib/engine/forecast.dart:
   - Проблема: `_getProfit(sim)` складывает сальдо `a99` и ВСЕ обороты за всё время по 90/26/44/91 без фильтра `from:`. После закрытия месяца прибыль удваивается!
   - Как исправить:
     Для `runForecast`:
     - вычисляй итоговую прибыль периода через `generateIncomeStatement(cloned.enterprise.ledger, from: startDate, to: lastStepDate).netProfit` (обрати внимание: `cloned.step()` в конце сдвигает `currentDate` на +1 день, поэтому `lastStepDate = cloned.currentDate.addDays(-1)` при `days > 0`, иначе `startDate`);
     - для каждой точки `trajectory[i]` (`ForecastDayPoint.netProfit`) считай накопленную прибыль с начала прогноза `generateIncomeStatement(cloned.enterprise.ledger, from: startDate, to: stepDate).netProfit` (либо инкрементально по проводкам шага, чтобы сохранить скорость < 15 мс/шаг!).
     - Убедись, что на переходе 31.01 → 01.02 в `trajectory` нет искусственного скачка/удвоения прибыли!

Напиши unit-тесты:
- Маржинальный отчёт за январь пекарни: Кмд в диапазоне [0.65, 0.75], `marginal.operatingProfit == pnl.operatingProfit`, `fixedCosts` содержит ФОТ+взносы (15 344 Br), аренду, коммуналку, амортизацию (950 Br).
- ДДС при уходе счёта 51 в овердрафт: `beginningCash + netCashFlow == endingCash`.
- ДДС при покупке ОС через 08/60/51: сумма попадает в `investingOutflows`, а не в `operatingOutflows`.
- `runForecast` на 45 дней с 15 января (переход через 31 января): `totalNetProfit` совпадает с `generateIncomeStatement` за те же 45 дней до копейки (нет удвоения на 31.01).

Проверки:
dart format --set-exit-if-changed lib test
flutter analyze
flutter test
Коммит: «F02: маржинальный отчёт (CVP), ДДС при овердрафте/CapEx и фикс прибыли в forecast». Отчёт по AGENTS.md §8.
```

---

## F03 — Ресурсы, производство, спрос, инфляция и автозаказ

```text
Ты работаешь над проектом «Экономическая лаборатория».
Твоя задача — исправление F03 из docs/FIX_PLAN.md (ресурсы, динамическое производство, эластичность, инфляция, автозаказ).

ОБЯЗАТЕЛЬНО перед работой прочитай:
1. AGENTS.md.
2. docs/ECONOMIC_MODEL.md (§1, §7, §8, §11.1–§11.5).
3. docs/ARCHITECTURE.md (§5 шаги 1, 3, 4, 5).
4. docs/FIX_PLAN.md (раздел F03).

Разрешено менять ТОЛЬКО:
- lib/engine/model/enterprise.dart
- lib/engine/systems/resources_system.dart
- lib/engine/systems/production_system.dart
- lib/engine/systems/demand_system.dart
- lib/engine/systems/day_start_system.dart
- lib/engine/systems/payments_system.dart (только применение инфляции и tariffMultipliers к коммунальным/аренде)
- unit-тесты в test/engine/
- docs/FIX_PLAN.md (только статус F03) и docs/STATUS.md.

Что конкретно исправить:

1. Реализуй ResourcesSystem (Шаг 3, lib/engine/systems/resources_system.dart):
   - Добавь в Enterprise поля (с сериализацией toJson/fromJson):
     `double dailyOvenCapacity` (дефолт 660.0),
     `double dailyLaborLimitMinutes` (дефолт 1320.0),
     `double inflationMultiplier` (дефолт 1.0).
   - В `ResourcesSystem.step()`:
     - Если сломан или отсутствует `mixer` или `oven` -> `dailyOvenCapacity = 0.0`.
     - Иначе `dailyOvenCapacity = 660.0 * (equipmentCapacityMultipliers['oven'] ?? 1.0)`.
     - Если сломан `proofer` или у него `equipmentCapacityMultipliers['proofer'] != null` (или отсутствует в оборудовании) — умножай `dailyOvenCapacity` на `0.5` (или `equipmentCapacityMultipliers['proofer']`, что меньше).
     - Посчитай число активных пекарей: `bakersCount = enterprise.employees.where((e) => e.position.toLowerCase().contains('пекарь') || e.departmentAccountCode == '20').length`.
     - Бонус труда: `bonus = enterprise.laborCapacityBonuses['Пекарь'] ?? enterprise.laborCapacityBonuses['baker'] ?? 1.0`.
     - `dailyLaborLimitMinutes = bakersCount * 330.0 * bonus` (при 4 пекарях 2/2 по 2 на смене × 11ч = 1 320 мин; при 3 пекарях = 990 мин).

2. Обнови ProductionSystem (Шаг 4, lib/engine/systems/production_system.dart):
   - Убери хардкод `660.0` и `const laborLimitAvailable = 1320.0` — используй `enterprise.dailyOvenCapacity` и `enterprise.dailyLaborLimitMinutes`.
   - При расчёте переменной электроэнергии (кВт·ч и цена):
     - на каждый продукт умножай норму кВт·ч на `(enterprise.energyIntensityMultipliers['all'] ?? 1.0) * (enterprise.energyIntensityMultipliers[p.id] ?? 1.0)`.
     - цену кВт·ч умножай на `(enterprise.tariffMultipliers['energy'] ?? 1.0) * enterprise.inflationMultiplier`.
   - При распределении себестоимости партии на сч. 43: считай вес каждого продукта по его фактической удельной переменной стоимости из текущих средних цен сырья (`bookVal / stock`) и актуальной стоимости электроэнергии (если stock == 0, fallback на цену пресета), вместо захардкоженной карты `{'baton': 591, 'bun': 412, 'croissant': 664}`.

3. Обнови DemandSystem (Шаг 5, lib/engine/systems/demand_system.dart):
   - Умножай `product.priceElasticity` на `elMult = (enterprise.elasticityMultipliers['all'] ?? 1.0) * (enterprise.elasticityMultipliers[product.id] ?? 1.0)` перед передачей в `LinearDemandCurve.fromReferencePoint(...)`.

4. Обнови DayStartSystem (Шаг 1, lib/engine/systems/day_start_system.dart) и инфляцию:
   - В `_checkAutoOrders`: вместо `product.dailyProductionPlan` используй `enterprise.productionPlan[product.id] ?? product.dailyProductionPlan`.
   - Помесячная инфляция закупочных цен и коммунальных (`ECONOMIC_MODEL.md §1`):
     Если `currentDate.day == 1 && dayIndex > 0` и `settings.simulation.purchaseInflationYearly > 0`:
     вычисли `monthsElapsed` от `preset.startDate` и обнови `enterprise.inflationMultiplier = math.pow(1.0 + settings.simulation.purchaseInflationYearly, monthsElapsed / 12.0).toDouble()`.
   - В `Enterprise.orderMaterial()`: умножай `unitNet` на `inflationMultiplier` (помимо `materialPriceMultipliers`).
   - В `PaymentsSystem._processFixedExpenses()`: для коммунальных умножай сумму на `(tariffMultipliers['utilities'] ?? 1.0) * inflationMultiplier`; для аренды — на `(tariffMultipliers['rent'] ?? 1.0)`.
   - ВАЖНО: в январе 2026 (`monthsElapsed == 0`) `inflationMultiplier == 1.0`, поэтому все тесты за 1-й месяц остаются точными. Если какие-то тесты на 12 месяцев проверяют неизменные цены без инфляции — проверь их в `test/engine/` и при необходимости укажи `purchaseInflationYearly: 0.0` только если тест специально тестирует нулевую инфляцию, иначе проверь корректность.

Напиши unit-тесты:
- Увольнение 1 пекаря снижает `dailyLaborLimitMinutes` с 1320 до 990 и ограничивает выпуск (план 1044 мин > 990 мин).
- Наём 5-го пекаря увеличивает лимит труда до 1650 мин; `LaborCapacityBonus(+10%)` на 3 пекарях даёт 1089 мин.
- `CapacityLoss('oven', -50%)` режет мощность печи до 330 ед./день.
- `ElasticityShift(all: true, factor: 1.2)` усиливает падение спроса при росте цены.
- `TariffChange('energy', +0.12)` и `EnergyIntensityChange(all: true, percent: -0.20)` реально меняют проводку электроэнергии.
- Снижение `productionPlan` вдвое снижает ROP и объём автозаказа.
- Через 12 месяцев при `purchaseInflationYearly = 0.06` коэффициент инфляции ≈ 1.06 и закупочная цена муки выросла на ~6%.

Проверки:
dart format --set-exit-if-changed lib test
flutter analyze
flutter test
Коммит: «F03: ResourcesSystem, динамическое производство, эластичность, инфляция и автозаказ». Отчёт по AGENTS.md §8.
```

---

## F04 — Кредиты, поставщики, персонал, ОС и `ObligationsCalendar`

```text
Ты работаешь над проектом «Экономическая лаборатория».
Твоя задача — исправление F04 из docs/FIX_PLAN.md (кредиты, просрочки поставщиков, наём/увольнение, динамический список ОС и амортизация, ObligationsCalendar без хардкода).

ОБЯЗАТЕЛЬНО перед работой прочитай:
1. AGENTS.md.
2. docs/ECONOMIC_MODEL.md (§5.4, §6, §9, §11.4–§11.7).
3. docs/FIX_PLAN.md (раздел F04).
4. Файлы: lib/engine/decisions/decision_applier.dart, lib/engine/systems/payments_system.dart, lib/engine/systems/depreciation_system.dart, lib/engine/systems/equipment_wear_system.dart, lib/engine/systems/obligations_calendar.dart.

Разрешено менять ТОЛЬКО:
- lib/engine/model/enterprise.dart (плюс при необходимости новые чистые модели lib/engine/model/loan.dart, lib/engine/model/equipment.dart, lib/engine/model/pending_hire.dart)
- lib/engine/decisions/decision_applier.dart
- lib/engine/systems/day_start_system.dart (активация отложенного найма через 7 дней)
- lib/engine/systems/payments_system.dart
- lib/engine/systems/accruals_system.dart
- lib/engine/systems/depreciation_system.dart
- lib/engine/systems/equipment_wear_system.dart
- lib/engine/systems/obligations_calendar.dart
- unit-тесты в test/engine/
- docs/FIX_PLAN.md (только статус F04) и docs/STATUS.md.

Что конкретно исправить:

1. Кредиты и досрочное погашение:
   - Введи модель `LoanState` (id, originalPrincipal, remainingPrincipal, annualRate, totalTermMonths, remainingMonths, monthlyAnnuity, paymentDay=5, accountCode='67'|'66') и список `enterprise.loans` (инициализируется стартовым кредитом 30 000 Br / 14% / 36 мес / аннуитет 1 025.33 Br). Синхронизируй `enterprise.loanPrincipal` как сумму `remainingPrincipal` активных кредитов.
   - `DecisionApplier._applyTakeLoan`: помимо проводки `Дт 51 Кт 66/67`, добавляй новый `LoanState` в `enterprise.loans` с расчётом аннуитета через `annuityPayment()` из `formulas/investments.dart`.
   - `DecisionApplier._applyRepayLoan`: помимо проводки `Дт 66/67 Кт 51`, уменьшай `remainingPrincipal` кредита(ов) и пересчитывай `monthlyAnnuity` на оставшиеся `remainingMonths` через `annuityPayment()` (срок прежний, платёж меньше). Если долг = 0, `remainingMonths = 0`, `monthlyAnnuity = Money.zero`.
   - `PaymentsSystem._processLoanPayment`: обрабатывай ВСЕ активные кредиты из `enterprise.loans` 5-го числа (проценты за месяц = `remainingPrincipal * annualRate / 12` с округлением half-up, тело = `min(remainingPrincipal, monthlyAnnuity - interest)` — убедись, что для стартового кредита на 15.04 остаток долга остаётся ровно 27 251.04 Br, как проверяет существующий тест!).
   - В `PaymentsSystem._processOverdueObligations`: при погашении просроченного `ObligationType.loanAnnuity` проводи проценты на `Account.a91Interest` и тело на `Account.a67`/`a66` из `ob.metadata`, обновляй остаток кредита.

2. Двойная оплата поставщика и предоплата:
   - В `PaymentsSystem._processOverdueObligations`: когда `ob.type == ObligationType.supplierOrder && ob.isFullyPaid`, найди заказ `order` в `enterprise.orders` (по `'order_${order.id}' == ob.id`) и поставь `order.isPaid = true`!
   - В `Enterprise.orderMaterial()`: если `material.isPrepayment` и `availableCash < gross`, НЕ проводи в минус без овердрафта — создай `Obligation(type: ObligationType.supplierOrder, ...)` и оставь `order.isPaid = false` (или при наличии денег проводи `Дт 60 Кт 51` и `order.isPaid = true`).

3. Наём и увольнение (`ECONOMIC_MODEL.md §5.4`):
   - Добавь `List<PendingHire> pendingHires` и `int _nextEmployeeId` в `Enterprise` (с `toJson/fromJson`).
   - `DecisionApplier._applyHire`: списывай затраты на подбор 300 Br (`Дт 26 Кт 51`, если есть деньги, иначе `Дт 26 Кт 76` + `Obligation`) и добавляй запись в `pendingHires` с `startDate = currentDate.addDays(7)`.
   - В `DayStartSystem.step()`: всех `PendingHire`, у которых `startDate <= currentDate`, переводи в `enterprise.employees` с уникальным `id` (`'emp_${_nextEmployeeId++}'`).
   - `DecisionApplier._applyFire`: находи увольняемого сотрудника, начисляй выходное пособие = 1 месячный оклад (`Дт <счёт подразделения> Кт 70`) и выплачивай (`Дт 70 Кт 51`, при нехватке денег — `Obligation`), затем удаляй сотрудника.

4. Динамический список оборудования и амортизация (`ECONOMIC_MODEL.md §6`):
   - Добавь в `Enterprise` список `List<EquipmentState> equipment` (id, name, cost, usefulLifeYears, commissionedDate, method, monthlyDepreciation, residualValue, debitAccountCode) с `toJson/fromJson`, инициализируемый из `preset.equipment` (`commissionedDate = SimDate(2025, 12, 1)`).
   - `DepreciationSystem` должна итерироваться по `enterprise.equipment` (а не `preset.equipment`!):
     - проверять, что амортизация начинается с 1-го числа месяца, следующего за `commissionedDate`;
     - поддерживать линейный метод и нелинейные методы из `formulas/fixed_assets.dart` (СЧЛ, уменьшаемого остатка, производительный), если заданы на объекте или в `settings.depreciation`.
   - `EquipmentWearSystem`: итерируйся по `enterprise.equipment`. Если для объекта `brokenEquipment` добавлена поломка и зарегистрировано событие E04 (`eventsSystem`), не списывай ремонт автоматически вслепую (или если события не зарегистрированы — проверяй `availableCash`, при нехватке — `Obligation`). *Важно: не сломай существующие тесты T26 `depreciation_test.dart`!* Проверь, что именно тестирует `depreciation_test.dart`, прежде чем менять поведение при поломке без зарегистрированных событий.

5. `ObligationsCalendar` без хардкода:
   - В `getScheduledObligationsForDate()` считай все суммы динамически:
     - постоянные расходы из `enterprise.preset.fixedExpenses` (с учётом `tariffMultipliers`, `inflationMultiplier`, `equipmentMaintenanceEnabled['all']` для ТО) + `extraRecurringExpenses`;
     - аннуитеты всех активных кредитов из `enterprise.loans`;
     - аванс (20-го): `advanceShare` × сумма окладов текущих `enterprise.employees`;
     - расчёт 5-го: реальные кредитовые сальдо сч. `70`, `68.Подоходный`, `69`, `76.Белгосстрах` (или оценка по текущим `enterprise.employees`, если дата в будущем месяце);
     - налоги 22-го: `vatPayableForClosedPeriod` и `incomeTaxPayableForClosedPeriod`.
   - В `computeForecast()` убери дублирующийся тернарник `const Money(124083)` — оценивай `dailyInflow` из средней фактической дневной выручки (или из текущих цен и опорного спроса с учётом `demandMultipliers` и `reputationCoeff` и эквайринга 1.6%).

Напиши unit-тесты на каждый из 5 пунктов (досрочное погашение меняет аннуитет; новый кредит начисляет проценты и платится 5-го; просроченный заказ поставщика не платится дважды; найм выходит через 7 дней и стоит 300 Br; увольнение платит выходное пособие; проданное ОС не амортизируется, купленное — амортизируется со следующего месяца; `ObligationsCalendar` реагирует на найм/увольнение и погашение кредита).

Проверки:
dart format --set-exit-if-changed lib test
flutter analyze
flutter test
Коммит: «F04: кредиты, просрочки поставщиков, наём/увольнение, динамические ОС и ObligationsCalendar». Отчёт по AGENTS.md §8.
```

---

## F05 — Движок событий и каталог E01–E12

```text
Ты работаешь над проектом «Экономическая лаборатория».
Твоя задача — исправление F05 из docs/FIX_PLAN.md (критические баги в движке событий и каталоге E01–E12).

ОБЯЗАТЕЛЬНО перед работой прочитай:
1. AGENTS.md.
2. docs/EVENTS.md (ПОЛНОСТЬЮ §1, §2, §3, §4).
3. docs/FIX_PLAN.md (раздел F05).
4. Файлы: lib/engine/events/effect_applier.dart, lib/engine/systems/events_system.dart, lib/engine/events/event_definition.dart, lib/engine/events/catalog/events_catalog.dart.

Разрешено менять ТОЛЬКО:
- lib/engine/events/**
- lib/engine/systems/events_system.dart
- lib/engine/systems/payments_system.dart (только обработка extraRecurringExpenses и флага ТО)
- lib/engine/systems/production_system.dart (только учёт активных B2B-договоров в выпуске/списании себестоимости, если нужно)
- lib/engine/systems/crisis_system.dart (учёт refinancingRateModifier)
- lib/engine/systems/accruals_system.dart (учёт overdraftRateModifier)
- lib/engine/model/enterprise.dart
- тесты в test/engine/events/
- docs/FIX_PLAN.md (только статус F05) и docs/STATUS.md.

Что конкретно исправить (проверь КАЖДЫЙ пункт!):

1. КРИТИЧНО — E05 (`MaintenanceToggle`):
   - В `EffectApplier`: УДАЛИ строку `enterprise.areFixedExpensesEnabled = effect.enabled;`! Отключение ТО НЕ должно отключать аренду (3 500 Br), коммуналку (1 320 Br) и бухгалтерию!
   - В `PaymentsSystem._processFixedExpenses()`: если `exp.name.toLowerCase().contains('то')` и `!(enterprise.equipmentMaintenanceEnabled['all'] ?? true)`, пропускай ТО (экономия ровно 200 Br без НДС / 240 Br с НДС).

2. КРИТИЧНО — E04 (`Поломка печи`):
   - В `events_catalog.dart` замени `'oven_deck'` на `'oven'` везде в E04 (condition, keyFigures, effects).
   - В варианте C (покупка новой печи): добавь `EnergyIntensityChange(all: true, percent: -0.15)` и замени старую печь на новую в `enterprise.equipment` (сохраняя `id: 'oven'` для производства и `cost: 3200000 - vat`, `commissionedDate: currentDate`).

3. КРИТИЧНО — E08 (`Задержка оплаты заказчиком`):
   - В `EventsSystem.step()`: проверяй триггеры (включая E08) ДО автоматической оплаты контракта в `_processContracts()`, либо вынеси оплату контрактов в конец `step()` (только если `pendingEvent?.id != 'E08_payment_delay'`).
   - В E08 добавь вероятностный триггер 15% в день срока оплаты через `Rng.forDay(seed, dayIndex, 'events:E08').chance(0.15)` по `EVENTS.md §3` (и проверь в тесте, что при подходящем seed E08 реально срабатывает!).

4. КРИТИЧНО — E07 (B2B-договор с кафе):
   - В condition E07 проверь: нет *незавершённого* контракта (`!e.activeContracts.any((c) => !c.isPaid)`), свободный лимит труда ≥ 180 чел.-мин/день и свободная мощность печи ≥ 48 ед./день (`EVENTS.md §3`).
   - В `EffectApplier` для `ContractStart`: ставка НДС предоплаты — `1000` bp (10% для булочек, итог 4 752 Br с НДС), а не `2000`.
   - В `_processContracts` (или в `ProductionSystem`/`SalesSystem`): при ежедневной отгрузке 120 булочек списывай сырьё/готовую продукцию и начисляй реальную себестоимость `Дт 90.Себестоимость Кт 43` (или `Дт 90.Себестоимость Кт 10` по нормам расхода), чтобы контракт не генерировал «выручку из воздуха» с нулевой себестоимостью.

5. КРИТИЧНО — E06-A (`HireEmployeeEffect` с `delayDays > 0`):
   - В `EffectApplier`: если `effect.delayDays > 0`, добавляй `PendingHire(startDate: currentDate.addDays(effect.delayDays), ...)` в `enterprise.pendingHires` (из F04), чтобы через 7 дней пекарь реально вышел на работу!

6. Подстановки `{...}` в описаниях событий:
   - В `EventDefinition` добавь опциональный `String Function(Enterprise)? descriptionBuilder` (или передавай map подстановок для каждого события).
   - Убедись, что для ВСЕХ 12 событий E01–E12 вызов `def.buildDescription(enterprise)` НЕ содержит ни одной `{` или `}`! Проверь это отдельным тестом.

7. Объёмы в E01-D и E02-B:
   - Посчитай фактический суточный расход муки по `productionPlan * consumptionNorms` (~95,4 кг/день для дефолтного пресета).
   - В `E01-D`: объём `SpotPurchase` = 30 дней × суточный расход (≈ 2 861 кг, ~3 620 Br с НДС — сверь с ориентиром `EVENTS.md` E01!).
   - В `E02-B`: объём `SpotPurchase` = 3 дня × суточный расход (≈ 286 кг).
   - Исправь `keyFigures` в E01 и E02 (считать `daysOfStock` по реальному суточному расходу, а не делением на `20.0`!).

8. Прочие эффекты (`EffectApplier` и `EventsSystem`):
   - Временный `PlanChange`: сохраняй предыдущий план в `TemporaryEffectItem` (или отдельный `RevertPlanChange`), чтобы по истечении `days` план точно возвращался к исходному значению (а не умножался на 1.0!).
   - `EquipmentDisposal`: сделай полные проводки по `EVENTS.md §2` (`Дт 02 Кт 01` на накопленную амортизацию, `Дт 91 Кт 01` на остаточную стоимость, `Дт 62 Кт 91`, `Дт 91 Кт 68.НДС`, `Дт 51 Кт 62`) и удали объект из `enterprise.equipment`.
   - `RecurringExpense`: добавляй в `enterprise.extraRecurringExpenses` (с `toJson/fromJson`) и проводи ежемесячно в `PaymentsSystem._processFixedExpenses` (`Дт 44/26 Кт 60`, НДС на `18`, оплата `60→51`).
   - `SupplierSwitch` и `SupplierTermsChange`: учитывай в `Enterprise.orderMaterial()` (для `agro_kombinat`: доставка 3 дня, отсрочка 7 дней; + `extraSupplierDeferralDays[materialId или supplierId]`).
   - `RateChange`: применяй все 3 цели (`refinancing`, `overdraft`, `newLoans`), учитывай модификаторы в `CrisisSystem` и `AccrualsSystem`.
   - `E09`: размер роста тарифа `Rng.forDay(seed, dayIndex, 'events:E09').uniform(0.08, 0.15)` округлённый до 1% (`EVENTS.md §3`).
   - `E12`: вариант B доступен только при `availableCash > 10 000 Br`.

Напиши сквозные тесты на каждый исправленный пункт (включая отсутствие `{` в `buildDescription` всех 12 событий, реальный возврат плана после временного `PlanChange`, реальный выход пекаря через 7 дней после E06-A, списание `01/02` в `EquipmentDisposal`, сохранение аренды после E05-A).

Проверки:
dart format --set-exit-if-changed lib test
flutter analyze
flutter test
Коммит: «F05: исправление движка событий и каталога E01–E12». Отчёт по AGENTS.md §8.
```

---

## F06 — Антикризисные меры в движке и `SimulationBloc`

```text
Ты работаешь над проектом «Экономическая лаборатория».
Твоя задача — исправление F06 из docs/FIX_PLAN.md (вынос антикризисных мер в lib/engine/ и исправление SimulationBloc).

ОБЯЗАТЕЛЬНО перед работой прочитай:
1. AGENTS.md (особенно §5: «Никакой экономики в виджетах и блоках»).
2. docs/ARCHITECTURE.md (§4 SimulationBloc).
3. docs/ECONOMIC_MODEL.md (§9, §10).
4. docs/FIX_PLAN.md (раздел F06).

Разрешено менять ТОЛЬКО:
- новый файл lib/engine/crisis/anticrisis_applier.dart (чистый Dart, без flutter!)
- lib/engine/decisions/decision.dart и decision_applier.dart (если добавляешь Decision для антикризисных мер)
- lib/features/crisis/models/anticrisis_measure.dart (только UI-метаданные и вызов движка, БЕЗ проводок в Ledger!)
- lib/features/crisis/view/anticrisis_measures_page.dart
- lib/features/simulation/bloc/simulation_bloc.dart
- lib/app/app.dart (WidgetsBindingObserver для автосохранения при AppLifecycleState.paused)
- тесты в test/features/simulation/simulation_bloc_test.dart, test/features/crisis/crisis_screens_test.dart, test/engine/
- docs/FIX_PLAN.md (только статус F06) и docs/STATUS.md.

Что конкретно исправить:

1. Вынос экономики из `lib/features/crisis/models/anticrisis_measure.dart` в `lib/engine/crisis/anticrisis_applier.dart`:
   - В `lib/features/` НЕ должно остаться ни одного вызова `enterprise.ledger.post(...)`!
   - Создай в `lib/engine/crisis/anticrisis_applier.dart` чистые функции:
     - вычисление доступных мер и их реального 30-дневного эффекта для текущего `Enterprise` (в т. ч. `cut_cleaner` недоступна, если уборщика уже нет; `sell_equipment` недоступна, если расстойка уже продана; `overdraft` недоступна, если уже подключён);
     - применение мер через механизмы движка:
       - `overdraft` → `OverdraftOpen`
       - `supplier_deferral` → `SupplierTermsChange` (реально работает после F05!)
       - `reduce_plan` → `SetProductionPlan` / `PlanChange`
       - `sell_equipment` → `EquipmentDisposal('proofer', Money(500000), 2000)` (с корректным списанием `01` и `02`!)
       - `cut_cleaner` → проверка наличия уборщика + `FireEmployee` (выходное пособие + удаление)
       - `clearance_sale` → если на сч. 43 есть остаток, распродаём со скидкой 30%; если 0 (конец дня после порчи), реализуем избыток запасов/сырья сверх 2-дневного минимума со скидкой 30% через `Дт 51 Кт 91` / `Дт 91 Кт 10`, либо честно показываем в доступности 0 Br.
     - каждое применение антикризисной меры записывай в `simulation.decisions`!

2. Исправления в `SimulationBloc` (`lib/features/simulation/bloc/simulation_bloc.dart`):
   - В `_onTicked()`:
     - отслеживай предыдущий `crisisLevel`;
     - если `crisisLevel == CrisisLevel.critical` и `settings.time.pauseOnOverdue` (и ранее не был `critical`) → ставь паузу (`SimulationStatus.paused`), автосохраняй и выходи из цикла;
     - если `crisisLevel == CrisisLevel.warning` и `settings.time.pauseOnCashGap` (и ранее был `none`) → ставь паузу (`SimulationStatus.paused`), автосохраняй и выходи из цикла;
     - при `_onEventChoiceSelected()`: проверяй `settings.time.restoreSpeedAfterDecision` — если `true`, восстанавливай `status: SimulationStatus.running` и `speed: state.lastSpeed > 0 ? state.lastSpeed : 1` (иначе `paused`).
   - В `_onGameLoaded()`: если `_simulation!.pendingEvent != null`, выставляй `status: SimulationStatus.awaitingDecision`, а не `paused` (`EVENTS.md §1.1 п.7`).
   - В `_onAutosaveToggled()`: НЕ перезаписывай `app_settings.json` словарём `{'isAutosaveEnabled': event.enabled}`! Сначала читай существующий JSON настроек из `saveStorage.loadSettings()`, обновляй в нём ключ `'isAutosaveEnabled'` и сохраняй обратно, чтобы не стирать `SimSettings`.
   - Добавь `AppLifecycleAutosave` (через `WidgetsBindingObserver` в `EconomicLabApp` в `lib/app/app.dart`): при `AppLifecycleState.paused` вызывай автосохранение в `SimulationBloc` (добавь событие `AppLifecyclePaused`).

Напиши/обнови тесты:
- `test/engine/purity_test.dart` зелёный, в `lib/features/` нет вызовов `.ledger.post(`.
- `bloc_test`: загрузка сохранения с `pendingEvent` → `SimulationStatus.awaitingDecision`.
- `bloc_test`: автопауза при переходе в `CrisisLevel.critical` (при `pauseOnOverdue: true`).
- `bloc_test`: `AutosaveToggled` не затирает сохранённые `SimSettings` в `SaveStorage`.
- `AnticrisisApplier`: продажа расстойки списывает сч. `01` и `02`, баланс сходится; повторное сокращение уборщика не проходит.

Проверки:
dart format --set-exit-if-changed lib test
flutter analyze
flutter test
Коммит: «F06: перенос антикризисных мер в движок и исправление SimulationBloc». Отчёт по AGENTS.md §8.
```

---

## F07 — Книга: маршрутизация, L02, все 9 мини-симуляций и сохранение прогресса

```text
Ты работаешь над проектом «Экономическая лаборатория».
Твоя задача — исправление F07 из docs/FIX_PLAN.md (маршрутизация книги, доступность L02 и всех 9 мини-симуляций, LessonBreakdownPage, fromEnterprise, сохранение BookProgressCubit).

ОБЯЗАТЕЛЬНО перед работой прочитай:
1. AGENTS.md.
2. docs/BOOK.md (ПОЛНОСТЬЮ).
3. docs/FIX_PLAN.md (раздел F07).
4. Файлы: lib/app/router.dart, lib/features/book/view/book_page.dart, lesson_theory_page.dart, lesson_simulation_page.dart, lesson_breakdown_page.dart, economic_dictionary_page.dart, lib/features/book/widgets/mini_sim_widget.dart, lib/features/book/cubit/book_progress_cubit.dart.

Разрешено менять ТОЛЬКО:
- lib/app/router.dart (только ветка /book)
- lib/app/app.dart (передача SaveStorage в BookProgressCubit)
- lib/features/book/**
- lib/content/book/mini_sims_catalog.dart (только привязка fromEnterprise, формулы и числа не менять!)
- тесты в test/features/book/ и test/app/router_test.dart
- docs/FIX_PLAN.md (только статус F07) и docs/STATUS.md.

Что конкретно исправить:

1. Маршруты книги в `lib/app/router.dart`:
   - В `/book/lesson/simulation`: извлекай `id = state.uri.queryParameters['id'] ?? state.uri.queryParameters['miniSimId'] ?? (state.extra as String?)` и `fromEnterprise = state.uri.queryParameters['fromEnterprise'] == 'true'`, передавай в `LessonSimulationPage(miniSimId: id, useEnterpriseData: fromEnterprise)`.
   - В `/book/lesson/breakdown`: извлекай `id = state.uri.queryParameters['id'] ?? state.uri.queryParameters['lessonId'] ?? (state.extra as String?)`, передавай в `LessonBreakdownPage(lessonId: id)`.

2. Доступность всех 9 уроков MVP (включая L02!) в `BookPage`:
   - В Разделе 8 («Финансовые результаты») есть два MVP-урока: `L07_profit` и `L02_break_even`. Сейчас клик по разделу открывает только `firstWhere` (`L07_profit`), из-за чего `L02` вообще невозможно открыть!
   - Покажи внутри каждой MVP-карточки раздела кликабельные чипы/строки для каждого MVP-урока этого раздела (или при наличии >1 MVP-урока открывай список уроков раздела / раскрывай карточку), чтобы и `L07`, и `L02` открывались в 1–2 тапа.

3. `LessonTheoryPage`:
   - Убери неработающий `_selectedTabIndex` — сделай так, чтобы чипы `Теория` (показать все блоки или текстовые/определения), `Формула` (фильтровать/прокручивать к `FormulaBlock`), `Пример` (фильтровать/прокручивать к `ExampleBlock` и `WhyBlock`) РЕАЛЬНО меняли отображаемый контент!
   - Убери захардкоженный `LinearProgressIndicator(value: 0.35)` — вычисляй прогресс по `BookProgressCubit` (например, `1.0` если урок прочитан, или доля просмотренных вкладок).
   - Кнопка «Применить к моему предприятию»: открывай мини-симуляцию этого урока с `?id=${simBlock.miniSimId}&fromEnterprise=true`, чтобы подставились живые данные предприятия из `SimulationBloc` (только чтение, `BOOK.md §1.6`), а внизу `LessonSimulationPage` добавь кнопку «Открыть в управлении» → `lesson.applyRoute`.

4. `LessonSimulationPage` и `MiniSimWidget`:
   - Если `useEnterpriseData == true` и в `SimulationBloc` есть активная `Simulation`, подставляй начальные значения слайдеров из реального `enterprise` (цены, план выпуска, остатки, ФОТ, ОС, ликвидность) в пределах `[min, max]` слайдера и показывай бейдж «Данные вашего предприятия».
   - В навигационных чипах `LessonSimulationPage` («Теория урока», «Разбор по шагам», «Тест») передавай `?id=${_definition.lessonId}` / `?id=qz_${shortLessonId}`, а не голые пути без `id`.

5. `LessonBreakdownPage`:
   - Убери захардкоженные цифры-заглушки (`V = 0,53`, `F = 296`, `Q = 650`).
   - Бери урок через `getLessonById(lessonId) ?? kLessonL01` и рендери его реальные `FormulaBlock` и пошаговые `ExampleBlock` из каталога уроков!

6. `EconomicDictionaryPage`:
   - При нажатии на бейдж «Урок ${term.lessonId}» переходи на `/book/lesson?id=${term.lessonId}` (сейчас идёт на `/book/lesson` без `id`).

7. Сохранение `BookProgressCubit`:
   - Принимай опциональный `SaveStorage` (в `app.dart` передавай общий `SaveStorage`).
   - При инициализации загружай прогресс из `saveStorage.loadBookProgress()`; при `markLessonRead`, `toggleBookmark`, `addRecent`, `recordQuizScore`, `recordMistake` сохраняй через `saveStorage.saveBookProgress(state.toJson())`.
   - Добавь `Set<String> mistakeTopics` / `recordMistake(String lessonId)` в `BookProgress` (с `toJson/fromJson`) для «типичных ошибок пользователя» (`BOOK.md §2`) и вызывай при неверном ответе в тестах.

Напиши widget- и unit-тесты:
- Из `BookPage` можно открыть `L02_break_even` (проверь, что рендерится заголовок «Безубыточность»).
- Маршрут `/book/lesson/simulation?id=ms_break_even` открывает мини-симуляцию безубыточности, а не себестоимости.
- Маршрут `/book/lesson/breakdown?id=L02` показывает формулу и пример из L02, а не захардкоженный F148.
- Тап по термину в словаре с `lessonId: 'L04'` ведёт на `/book/lesson?id=L04`.
- `BookProgressCubit` сохраняет и восстанавливает прогресс через in-memory `SaveStorage`.

Проверки:
dart format --set-exit-if-changed lib test
flutter analyze
flutter test
Коммит: «F07: маршрутизация книги, L02, все 9 мини-симуляций и сохранение BookProgressCubit». Отчёт по AGENTS.md §8.
```

---

## F08 — Полировка UI, удаление debug-артефактов и закрытие 4 `StubScreen`

```text
Ты работаешь над проектом «Экономическая лаборатория».
Твоя задача — исправление F08 из docs/FIX_PLAN.md (чистка debug-бейджей, запрещённые цвета, DecisionHistoryPage, ReportsPage, замена 4 StubScreen).

ОБЯЗАТЕЛЬНО перед работой прочитай:
1. AGENTS.md (§5 «Правила кода — UI»).
2. docs/SCREENS.md.
3. docs/FIX_PLAN.md (раздел F08).

Разрешено менять ТОЛЬКО:
- lib/app/theme/app_colors.dart
- lib/app/router.dart
- lib/features/book/view/*.dart (только удаление видимых debug-бейджей `07_...`, `08_...`, `N23_...` и новый экран итогов урока)
- lib/features/settings/view/more_page.dart (и новый экран lib/features/settings/view/about_page.dart)
- lib/features/events/view/economic_event_page.dart (только цвета из AppColors)
- lib/features/reports/view/reports_page.dart
- lib/features/reports/view/decision_history_page.dart (и детальный экран решения)
- соответствующие widget-тесты в test/
- docs/FIX_PLAN.md (только статус F08) и docs/STATUS.md.

Что конкретно исправить:

1. Убрать видимые имена макетов из AppBar:
   - На 7 экранах книги (`book_page`, `economic_dictionary_page`, `knowledge_quiz_page`, `lesson_breakdown_page`, `lesson_simulation_page`, `lesson_theory_page`, `quiz_numeric_page`) убери зелёные плашки `07_economic_library`, `08_lesson_theory`, `09_lesson_simulation`, `11_knowledge_quiz`, `12_economic_dictionary`, `N23_lesson_breakdown`, `N24_quiz_numeric` из видимого UI (если существующие smoke-тесты ищут их через `find.text(...)` — проверь тесты; лучше замени в UI на невидимый `Key` или проверь, какие тесты на это завязаны, и аккуратно обнови только проверку экранного маркера на проверку реального русского заголовка!).
   - В `MorePage`: убери бейджи `N11`/`N12` и скрывай карточку «Инструменты разработчика» (со счётчиком состояния), если `!kDebugMode` (или перенеси на `/debug/widgets`, проверив `test/app/router_test.dart`, который мог проверять счётчик состояния вкладки Ещё!).

2. Захардкоженные цвета в `EconomicEventPage`:
   - Вынеси все `Color(0xFF...)` из `lib/features/events/view/economic_event_page.dart` (строки ~362–376) в именованные константы в `lib/app/theme/app_colors.dart` и используй их.
   - Убедись, что во всей папке `lib/features/` нет ни одного `Color(0x`.

3. `DecisionHistoryPage` (`lib/features/reports/view/decision_history_page.dart`):
   - Замени `d.runtimeType.toString()` и `d.toString()` на нормальный русский `switch (d)` по всем 10 подклассам `Decision` (например: `SetPrice` → «Изменение цены», «Батон нарезной: 2,50 Br»; `SetProductionPlan` → «План производства»; `OrderMaterial` → «Заказ сырья»; `HireEmployee` → «Наём сотрудника»; `FireEmployee` → «Увольнение»; `RepairEquipment` → «Ремонт / ТО»; `TakeLoan` → «Получение кредита»; `RepayLoanEarly` → «Досрочное погашение»; `ChangeSetting` → «Изменение настройки»).
   - Добавь в ту же ленту решения по событиям из `sim.eventsSystem.history` (дата, название события, выбранный вариант, исход вероятностного выбора, пояснение `explanation`).

4. `ReportsPage` (`lib/features/reports/view/reports_page.dart`):
   - Меняй заголовок AppBar динамически в зависимости от `_selectedTab`:
     0 → «Прибыли и убытки», 1 → «Маржинальный отчёт», 2 → «Движение денег», 3 → «Бухгалтерский баланс».

5. Заменить 4 оставшихся `StubScreen` в `lib/app/router.dart`:
   - `/more/about` → `AboutPage`: название «Экономическая лаборатория», дисциплина «Экономика организации», юрисдикция РБ (валюта Br), учебный дисклеймер из `ECONOMIC_MODEL.md`, версия приложения.
   - `/analytics/history/detail` → `DecisionDetailPage`: детальный просмотр выбранного решения/события (дата, категория, параметры, экономическое пояснение, кнопка перехода к уроку, если есть).
   - `/book/lesson/summary` → `LessonSummaryPage`: итоговые выводы (`AdviceBlock`), типичные ошибки (`MistakesBlock`), кнопка «Отметить прочитанным и перейти к тесту».
   - `/simulator/crisis-dashboard` → отображает `const SimulationPage()` (т. к. `SimulationPage` сама рендерит кризисное состояние `N14`).

Проверки:
dart format --set-exit-if-changed lib test
flutter analyze
flutter test
Дополнительно проверь, что `Color(0x` не встречается в `lib/features/` и `StubScreen` остался только для `404_not_found`.
Коммит: «F08: полировка UI, чистка debug-бейджей, DecisionHistory и замена заглушек». Отчёт по AGENTS.md §8.
```

---

## F09 — Настройки, символ валюты и переходы `?` в уроки

```text
Ты работаешь над проектом «Экономическая лаборатория».
Твоя задача — исправление F09 из docs/FIX_PLAN.md (редактирование настроек, загрузка настроек в новую игру, символ валюты Br/BYN/руб., переходы в конкретные уроки и предупреждение МЗП).

ОБЯЗАТЕЛЬНО перед работой прочитай:
1. AGENTS.md.
2. docs/ECONOMIC_MODEL.md (§5.1, §10).
3. docs/BOOK.md (§4 «Связь с симулятором»).
4. docs/FIX_PLAN.md (раздел F09).

Разрешено менять ТОЛЬКО:
- lib/core/format/money_format.dart и lib/core/widgets/money_text.dart
- lib/features/settings/view/settings_page.dart
- lib/features/new_game/view/game_setup_page.dart
- lib/features/events/view/economic_event_page.dart и decision_result_page.dart
- lib/features/reports/widgets/pnl_report_tab.dart, margin_report_tab.dart, balance_report_tab.dart
- lib/features/reports/view/payment_calendar_page.dart, payroll_taxes_page.dart
- lib/features/management/widgets/equipment_tab.dart, purchases_tab.dart, staff_tab.dart, hire_sheet.dart
- lib/features/simulation/bloc/simulation_bloc.dart (только синхронизация defaultCurrencySymbol при смене/загрузке)
- соответствующие тесты в test/features/
- docs/FIX_PLAN.md (только статус F09) и docs/STATUS.md.

Что конкретно исправить:

1. Символ валюты (`Br` / `BYN` / `руб.`):
   - Добавь в `lib/core/format/money_format.dart` настраиваемый дефолтный символ (например, `String defaultCurrencySymbol = 'Br';` и `formatMoney(amount, {..., String? symbol})` где при `symbol == null` используется `defaultCurrencySymbol`).
   - В `SimulationBloc` обновляй `defaultCurrencySymbol = enterprise.settings.currency.symbol` при старте игры, загрузке, применении `ChangeSetting('currency.symbol', ...)` и в `SettingsPage` при смене в режиме простоя.
   - Убедись, что существующие тесты `money_format_test.dart` проходят без изменений (по умолчанию остаётся `'Br'`).

2. Редактирование параметров в `SettingsPage`:
   - Сделай редактируемыми (через аккуратный диалог ввода числа / слайдер / dropdown с вызовом `_onSettingChanged(path, value)`) ключевые параметры из `ECONOMIC_MODEL.md §10`:
     - Время: длительность дня при ×1 (1..30 с);
     - Симуляция: шум спроса (0..20%), частота событий (0..3×), инфляция (0..25%);
     - Налоги: ставка налога на прибыль (%), день уплаты (1..28), перенос убытков (Switch);
     - Зарплата: день аванса, доля аванса (%), день расчёта, МЗП (Br);
     - Амортизация: метод по умолчанию (Линейный / СЧЛ / Уменьшаемого остатка), Куск (1.0..3.0);
     - Финансы: ставка рефинансирования (%), лимит овердрафта (Br), ставка овердрафта (%);
     - Кризис: дней просрочки до краха, порог суммы (Br).

3. Передача сохранённых настроек в новую игру (`GameSetupPage`):
   - В `GameSetupPage` перед отправкой `GameStarted(...)` загрузи сохранённые настройки из `context.read<SimulationBloc>().saveStorage.loadSettings()` (если есть — передай `SimSettings.fromJson(json)` в `GameStarted(preset: preset, settings: savedSettings, seed: state.seed)`).

4. Переходы в конкретный урок из событий и отчётов (`BOOK.md §4`):
   - В `EconomicEventPage` («Перейти в книгу») и `DecisionResultPage` («Открыть тему в книге») переходи на `/book/lesson?id=${event.lessonId ?? 'L01'}` через `context.push(...)`, чтобы кнопка «Назад» возвращала на экран события/результата.
   - Добавь компактную иконку `?` (IconButton / InkWell с `Icons.help_outline_rounded`, tooltip «Открыть урок») рядом с заголовками ключевых секций:
     - `PnlReportTab` → `L07`
     - `MarginReportTab` → `L02`
     - `BalanceReportTab` и `PaymentCalendarPage` → `L08`
     - `EquipmentTab` → `L04`
     - `PurchasesTab` → `L05`
     - `PayrollTaxesPage` → `L06`

5. Предупреждение о МЗП (`ECONOMIC_MODEL.md §5.1`):
   - В `StaffTab` и `HireSheet`: если оклад на полную ставку меньше `enterprise.settings.payroll.minSalary` (858 Br), показывай `StatusBanner(type: StatusBannerType.warning, ...)` с предупреждением о МЗП в РБ.

Напиши тесты:
- Смена `currency.symbol` на `'BYN'` меняет вывод `formatMoney`.
- В `SettingsPage` можно отредактировать шум спроса / ставку налога на прибыль и отправляется `ChangeSetting`.
- В `HireSheet` ввод оклада < 858 Br показывает предупреждение о МЗП.
- В `EconomicEventPage` переход к теме ведёт на `/book/lesson?id=<lessonId>`.

Проверки:
dart format --set-exit-if-changed lib test
flutter analyze
flutter test
Коммит: «F09: редактируемые настройки, символ валюты, ссылки ? в уроки и контроль МЗП». Отчёт по AGENTS.md §8.
```

---

## F10 — Эталонный аудит месяца, ориентиры событий и финальная сборка

```text
Ты работаешь над проектом «Экономическая лаборатория».
Твоя задача — финальная проверка и тесты F10 из docs/FIX_PLAN.md.

ОБЯЗАТЕЛЬНО перед работой прочитай:
1. AGENTS.md (особенно §4 «Защищённые файлы» — папку test/engine/reference/** НЕ трогать!).
2. docs/ECONOMIC_MODEL.md (§11.8).
3. docs/EVENTS.md (§3 ориентиры и §4 п. 7).
4. docs/FIX_PLAN.md (раздел F10).

Разрешено менять ТОЛЬКО:
- новый файл test/engine/month_audit_test.dart
- test/scenario_e_test.dart (фикс sim.stateHash()!)
- test/engine/events/events_catalog_test.dart (ориентиры ±10% и сквозные тесты E04/E08)
- docs/FIX_PLAN.md (статус F10) и docs/STATUS.md.
Если какой-то из новых аудиторских тестов обнаружит расхождение в движке — СТОП, не подгоняй тест! Запиши точное расхождение и причину в отчёт.

Что конкретно сделать:

1. Исправь баг в `test/scenario_e_test.dart`:
   - На строках 135 и 181 замени tear-off `sim.stateHash` на реальный вызов `sim.stateHash()`.

2. Создай `test/engine/month_audit_test.dart` (эталонная проверка экономики по ECONOMIC_MODEL.md §11.8):
   - Настрой `SimSettings.defaults()` с `demandNoise: 0.0`, `purchaseInflationYearly: 0.0`, `registerEvents: false`.
   - Прогони январь 2026 (31 день) и первый квартал (90 дней) + до 30 апреля (120 дней).
   - Проверь и сверь с ручным расчётом из `§11.8`:
     - баланс сходится каждый день (`isBalanced == true`), остатки склада >= 0;
     - на 31.01:
       - ФОТ = 11 400,00 Br;
       - ФСЗН нанимателя 34% = 3 876,00 Br, работника 1% = 114,00 Br;
       - Белгосстрах 0,6% = 68,40 Br;
       - Подоходный налог 13% = 1 482,00 Br;
       - Амортизация = 950,00 Br;
       - Маржинальный отчёт: Кмд в [0.66, 0.74], постоянные затраты ≈ 21 911 Br (в пределах ±100 Br с учётом 31 дня);
       - `marginal.operatingProfit == pnl.operatingProfit` до копейки;
       - НДС в январе/феврале/марте НЕ платился 22-го числа;
     - 31.03 (конец Q1):
       - произошёл зачёт входного НДС (Дт 68.НДС Кт 18);
       - налог на прибыль начислен ровно 20% от `profitBeforeTax` за Q1 ПОСЛЕ закрытия сч. 20;
     - 22.04:
       - уплачен НДС за Q1 и налог на прибыль за Q1;
     - на 15.04:
       - остаток основного долга по кредиту = 27 251,04 Br;
       - сч. 76 по переменной электроэнергии оплачен 15-го числа (нет бесконтрольного накопления).

3. Дополни `test/engine/events/events_catalog_test.dart`:
   - Проверь пункт 7 из `EVENTS.md §4`: при шуме 0 прогнозы на 30 дней для E01 (A vs B vs C vs D), E03 (A vs B vs C), E04 (A vs B) и E07 (A vs C) экономически корректны и согласованы с ориентирами `EVENTS.md §3` (в пределах ±15% с поправкой на календарь; в отчёте приведи таблицу «Ориентир из EVENTS.md — Факт движка — Отклонение»).
   - Добавь сквозной тест: поломка печи в `EquipmentWearSystem` реально триггерит `E04_oven_breakdown`.
   - Добавь сквозной тест: активный контракт `E07` по истечении 60 дней может затриггерить `E08_payment_delay` до автооплаты.

4. Запусти полный комплект проверок:
   dart format --set-exit-if-changed lib test
   flutter analyze
   flutter test
   flutter build apk --release

Обнови `docs/FIX_PLAN.md` и `docs/STATUS.md`.
Коммит: «F10: эталонный аудит экономики, ориентиры событий и фикс scenario_e_test».
Отчёт строго по шаблону AGENTS.md §8 с таблицей сверки чисел месяца и реальным выводом всех команд.
```

---

## Универсальный промт-ревью (запускать в НОВОЙ сессии после каждого `Fxx`)

```text
Ты — строгий независимый ревьюер. Проверь исправление Fxx из docs/FIX_PLAN.md.
Код НЕ исправляй, только проверяй!

1. Прочитай AGENTS.md, docs/FIX_PLAN.md (раздел Fxx) и docs/ECONOMIC_MODEL.md (если фикс касается экономики).
2. Посмотри последний коммит: `git show --stat HEAD` и `git diff HEAD~1`.
3. Сам запусти команды и приведи последние строки вывода:
   - dart format --set-exit-if-changed lib test
   - flutter analyze
   - flutter test
4. Проверь по чеклисту (ответь «да / нет» с файлом и строкой):
   - все пункты Fxx из docs/FIX_PLAN.md выполнены полностью, без заглушек и скрытых TODO;
   - ни один существующий тест не удалён, не пропущен (`skip`) и не ослаблен ради зелёного прогона;
   - новые тесты проверяют реальные экономические числа и сквозное поведение, а не только «не падает»;
   - в `lib/engine/` нет `package:flutter`, `dart:io`, `DateTime.now`, `Random()`, `double` для денег;
   - в `lib/features/` нет прямых проводок `ledger.post`, расчётов экономики и `Color(0x`;
   - защищённые файлы из AGENTS.md §4 не изменены;
   - 2–3 числа из новых тестов пересчитай вручную и покажи расчёт.

Итог: «ПРИНЯТО» (тогда поставь статус `проверено` в docs/FIX_PLAN.md) или «НА ДОРАБОТКУ» с точным списком замечаний (файл:строка, что не так, как исправить).
```

---

## Промт доработки после ревью (если ревью вернуло «НА ДОРАБОТКУ»)

```text
Исправление Fxx вернулось с ревью. Замечания:

<вставить список замечаний>

Прочитай AGENTS.md. Исправь ТОЛЬКО перечисленные замечания.
Для каждого замечания укажи в отчёте: что было, что изменил, какой тест это проверяет.
Не удаляй и не ослабляй тесты.
Запусти:
dart format --set-exit-if-changed lib test
flutter analyze
flutter test
Сделай коммит «Fxx: доработка после ревью» и выдай отчёт по AGENTS.md §8.
```
