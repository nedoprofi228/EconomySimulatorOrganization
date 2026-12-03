# План расширения: Экономическая эффективность, виды рентабельности, отдача ресурсов и устойчивость РБ (`E01`–`E06`)

> **Цель:** превратить разрозненные формулы курса «Экономика организации» в полноценную сквозную систему экономического анализа пекарни:
> 1. Закрыть все недостающие формулы курса (виды рентабельности, модель Дюпона, ресурсоотдача/ёмкость, зарплатоотдача, коэффициент опережения `Iпт / Iзп`, чистый оборотный капитал `СОС`, частные циклы `DIO/DSO/DPO`, белорусские коэффициенты платёжеспособности `К1/К2/К3`, эффект финансового рычага `ЭФР`, покрытие процентов `ICR`, ассортиментная рентабельность).
> 2. Вывести **все ключевые коэффициенты эффективности по реальным данным симуляции** на новом экране «Экономическая эффективность» и точечно усилить существующие отчёты (`AnalyticsPage`, `PnlReportTab`, `BalanceReportTab`).
> 3. Дополнить учебную книгу: добавить урок `8.4` «Система показателей рентабельности и модель Дюпона», усилить уроки `2.2/2.3`, `3.2`, `4.2`, `9.2`, добавить 3 новые интерактивные мини-симуляции, 16 новых терминов в словарь (итого 91 термин) и контекстные ссылки `?`.
> 4. Добавить 3 учебных стресс-кейса в «Сценарный анализ» для наглядной демонстрации экономических законов на зачёте.
>
> **Главные принципы:**
> - **100% соответствие [`docs/ECONOMIC_MODEL.md`](ECONOMIC_MODEL.md)** (Республика Беларусь 2026, валюта `Br`, пресет «Пекарня „Успех“»).
> - **Защищённые файлы из `AGENTS.md §4` НЕ изменяются** (`AGENTS.md`, `docs/ECONOMIC_MODEL.md`, `docs/ARCHITECTURE.md`, `docs/SCREENS.md`, `docs/BOOK.md`, `docs/book/**`, `docs/EVENTS.md`, `docs/source/**`, `mockups/**`, `test/engine/reference/**`).
> - **100% обратная совместимость** со старыми JSON-сохранениями и всеми 637 существующими тестами (включая детерминизм `stateHash` и эталонные тесты).
> - **Чистота архитектуры (`AGENTS.md §5`):** вся математика строго в `lib/engine/formulas/` и `lib/engine/reports/`; в UI-виджетах расчётов экономики нет; все деньги в `Money` (целые копейки), деление на ноль и некорректные знаменатели → `FormulaResult.undefined('причина')`.

---

## 1. Контроль экономической корректности (обязательные правила)

Чтобы на зачёте у преподавателя не было замечаний по методике:

1. **Чёткое разделение числителей рентабельности:**
   - `ROS (операционная)` = `Прибыль от реализации / Выручка без НДС × 100%` (`F163`).
   - `Net ROS (чистая)` = `Чистая прибыль / Выручка без НДС × 100%`.
   - `GPM (валовая)` = `Валовая прибыль / Выручка без НДС × 100%`.
   - `Rпрод (продукции / затрат)` = `Прибыль от реализации / Полная себестоимость × 100%` (`ECONOMIC_MODEL.md §12`).
   - Всегда явно подписывать, какая прибыль стоит в числителе (`Преал` или `Пч`)!
2. **Сопоставимость потоков (ОПиУ) и запасов (Баланс):**
   - Для показателей, где в числителе поток за период (выручка, прибыль), а в знаменателе моментный остаток баланса (`Активы`, `СК`, `Фср`, `ОбСср`), использовать **среднее за период** `(Начало + Конец) / 2` (если нет остатка на начало — брать остаток на дату среза с пометкой).
   - Для месячных данных показывать **и фактическое значение за месяц, и годовой эквивалент (`× 12` или `× 365 / дней_периода`)** для `ROA`, `ROE`, `Rоф`, `Rобс`, `Rпф`, `Фо`, `Коб`, `ЭФР`, чтобы их можно было корректно сравнивать с годовой ставкой кредита (`14%`) и нормативами!
3. **Пирамида Дюпона (DuPont):**
   - `ROE = Net ROS × Оборачиваемость активов × Мультипликатор капитала = (Пч / В) × (В / Активыср) × (Активыср / СКср)`.
   - При `СКср ≤ 0` или `Активыср ≤ 0` возвращать `FormulaResult.undefined(...)`.
4. **Тождество фондоотдачи и труда (`F080`):**
   - `Фо = ПТ / Фв`, где `ПТ = В / Чср`, `Фв = Фср / Чср` — обязательно на **одной и той же численности** (`Чср` всего штата либо только производственных рабочих).
5. **Опережение производительности труда над зарплатой:**
   - `Коп = Iпт / Iзп`. Здоровое правило экономики организации: `Коп > 1,0` (выработка растёт быстрее средней зарплаты, что снижает себестоимость единицы).
6. **Белорусская методика оценки платёжеспособности (Постановление Совмина РБ № 1672 / Инструкция № 140/206):**
   - `К1` (текущая ликвидность) = `ОА / КО` (ориентир пищепрома РБ `≥ 1,50` ⚠).
   - `К2` (обеспеченность собственными оборотными средствами) = `(СК − ДА) / ОА` (ориентир пищепрома РБ `≥ 0,20` ⚠).
   - `К3` (обеспеченность обязательств активами) = `(ДО + КО) / Активы` (ориентир РБ `≤ 0,85` ⚠).
   - Учебная оговорка: ориентиры приведены по методике РБ для пищевой промышленности и носят учебно-справочный характер.
7. **Эффект финансового рычага (`ЭФР`):**
   - `ЭФР = (1 − t) × (ROA_EBIT − rкредита) × (ЗК / СК)`, где `ROA_EBIT` и `rкредита` строго в **годовых процентах**, `t` — ставка налога на прибыль (`0,20`).

---

## 2. Чеклист этапов реализации (`E01`–`E06`)

> **Порядок выполнения:** строго последовательно `E01 → E06`.
> **Формат:** 1 задача = 1 новая чистая сессия = 1 коммит (или выполнение целиком по мастер-промту из [`docs/EFFICIENCY_PROMPTS.md`](EFFICIENCY_PROMPTS.md)).

### [x] `E01` — Новые чистые формулы движка и полная сериализация `MonthlyReport`
- **Цель:** дополнить `lib/engine/formulas/` всеми недостающими функциями по рентабельности, отдаче ресурсов, труду, оборотному капиталу и устойчивости РБ; исправить потерю деталей баланса и операционных итогов в `MonthlyReport.toJson()/fromJson()`.
- **Файлы:**
  - `lib/engine/formulas/costs.dart`
  - `lib/engine/formulas/labor.dart`
  - `lib/engine/formulas/working_capital.dart`
  - `lib/engine/formulas/fixed_assets.dart`
  - `lib/engine/formulas/liquidity.dart`
  - `lib/engine/model/enterprise.dart` (месячные счётчики по продуктам `monthlySoldByProduct`, `monthlyRevenueNetByProduct`, `monthlyVariableCostByProduct`, `monthlyProducedByProduct` с обратной совместимостью JSON)
  - `lib/engine/systems/production_system.dart`, `sales_system.dart`, `day_start_system.dart` (накопление и сброс месячных счётчиков по продуктам 1-го числа, без влияния на бухгалтерию и `stateHash` существующих полей!)
  - `lib/engine/reports/monthly_report.dart` (полная сериализация `BalanceSheet` + операционных итогов месяца: `headcount`, `bakersCount`, `payrollGross`, `payrollTotalWithContributions`, `materialCosts`, `depreciation`, `productStats`, `beginningBalance` с fallback на 0 для старых сохранений)
  - Unit-тесты в `test/engine/formulas/` и `test/engine/monthly_report_serialization_test.dart`.

### [x] `E02` — Чистый движок отчёта эффективности (`efficiency_report.dart`)
- **Цель:** создать чистый Dart-модуль `lib/engine/reports/efficiency_report.dart`, вычисляющий единую структуру `EfficiencyReport` по реальным данным `Enterprise` (для любого закрытого месяца или текущего MTD + сравнение с предыдущим периодом).
- **6 групп показателей в `EfficiencyReport`:**
  1. `ProfitabilityMetrics`: `rosOperating`, `rosNet`, `grossMargin`, `productProfitability`, `roaPeriod`, `roaAnnualized`, `roePeriod`, `roeAnnualized`, `returnOnFixedAssetsAnnual`, `returnOnWorkingCapitalAnnual`, `returnOnProductiveFundsAnnual`, `roicAnnual`, `returnOnMaterialCosts`, `returnOnPayroll`, `returnOnDepreciation`, `dupont` (`DupontBreakdown`).
  2. `ResourceReturnMetrics`: `capitalProductivityAnnual` (`Фо`), `capitalIntensity` (`Фе`), `activeCapitalProductivityAnnual` (`Фо.акт`), `activeFixedAssetsShare`, `capitalLaborRatio` (`Фв`), `amortizationProductivity` (`Аотд`), `amortizationIntensity` (`Аёмк`), `wearRatio` (`Киз`), `fitnessRatio` (`Кгодн`), `materialProductivity` (`Мо`), `materialIntensity` (`Ме`), `spoilageShareOfOutput`, `costPerRuble` (`З1р`), `costProductivity`, `assetTurnoverAnnual` (ресурсоотдача), `ovenUtilization`, `bakerUtilization`, `integralEquipmentUtilization`.
  3. `WorkingCapitalMetrics`: `turnoverRatioAnnual` (`Коб`), `turnoverDurationDays` (`Тоб`), `capitalFixingRatio` (`Кз`), `relativeCapitalRelease` (`Эотн` к прошлому месяцу), `dioDays`, `dsoDays`, `dpoDays`, `operatingCycleDays`, `cashConversionCycleDays` (`CCC`), `netWorkingCapital` (`СОС`).
  4. `LaborMetrics`: `headcount`, `bakersCount`, `outputPerEmployeeUnits`, `outputPerBakerUnits`, `revenuePerEmployee`, `revenuePerBaker`, `actualLaborIntensityMinutes`, `wageProductivityGross` (`В / ФОТ`), `wageProductivityTotal` (`В / ФОТ_с_взносами`), `wageIntensityTotal`, `operatingProfitPerEmployee`, `netProfitPerEmployee`, `productivityIndexVsPrev`, `wageIndexVsPrev`, `advanceRatio` (`Iпт / Iзп`), `relativePayrollSaving` (`F125`).
  5. `SolvencyRbMetrics`: `k1CurrentLiquidity`, `quickLiquidity`, `absoluteLiquidity`, `k2OwnWorkingCapital`, `k3LiabilitiesToAssets`, `autonomyRatio`, `debtToEquity`, `equityManeuverability`, `financialLeverageEffect` (`ЭФР`), `interestCoverageRatio` (`ICR`), `ebitda`, `taxBurdenPercent`.
  6. `List<ProductEfficiencyItem>`: для каждого продукта (Батон, Булочка, Круассан) — `soldQty`, `revenueNet`, `variableCosts`, `contributionMargin`, `marginPercent`, `unitProfitabilityApprox`, `revenueSharePercent`, `marginPerBakerMinute`, `marginPerOvenUnit`.
- **Тесты:** `test/engine/efficiency_report_test.dart` (ручная сверка на 65-дневном прогоне пекарни без шума, проверка тождеств Дюпона и `Фо = ПТ / Фв`, проверка граничных случаев при нулевых продажах/обязательствах).

### [x] `E03` — Экран «Экономическая эффективность» и усиление существующих отчётов (`UI`)
- **Цель:** вывести живые показатели `EfficiencyReport` в интерфейс приложения в единой дизайн-системе (`AppColors`, `SectionCard`, `KpiCard`, `ValueRow`, `ChipTabs`, `PeriodSelectorCard`), без захардкоженных цветов и без расчётов экономики в виджетах.
- **Файлы:**
  - `lib/app/router.dart` (маршрут `AppRoutePaths.efficiency = '/analytics/efficiency'` + добавление в `allScreenPaths`)
  - `lib/features/reports/view/efficiency_page.dart` (экран с переключением периодов, вкладками/секциями по всем 6 блокам, стрелками динамики к прошлому месяцу, цветными бейджами нормативов, визуальной карточкой пирамиды Дюпона и кнопками `?` в соответствующие уроки книги)
  - `lib/features/reports/widgets/dupont_card.dart` (наглядная схема `ROE = Net ROS × Оборачиваемость активов × Рычаг`)
  - `lib/features/reports/widgets/product_efficiency_card.dart` (таблица эффективности 3 продуктов)
  - `lib/features/reports/view/analytics_page.dart` (плитка «Экономическая эффективность» в «Финансовые отчёты» + приведение KPI `ROS` к операционной рентабельности по `F163` с явной подписью)
  - `lib/features/reports/widgets/pnl_report_tab.dart` (дополнительная строка KPI: `ROS (опер.)`, `Rпрод`, `З1р`)
  - `lib/features/reports/widgets/balance_report_tab.dart` (дополнительные KPI: `Быстрая ликвидность`, `Абсолютная ликвидность`, `К2 (СОС)`, `D/E`)
  - Widget-тесты `test/features/reports/efficiency_page_test.dart`.

### [x] `E04` — Учебная книга (часть 1): урок `8.4`, мини-симуляция Дюпона и расширение уроков `2.2`, `3.2`, `4.2`, `9.2`
- **Спецификация контента:** [`docs/efficiency_content/E04_E05_book_content.md`](efficiency_content/E04_E05_book_content.md).
- **Цель:**
  - Создать новый урок `lib/content/book/lessons/l08_4_profitability_system.dart` (`id: '8.4'`, `sectionId: 'sec_08'`, `number: '8.4'`, «Система показателей рентабельности и модель Дюпона»), подключить в `book_sections.dart` и `lessons_catalog.dart` (итого 32 урока).
  - Добавить мини-симуляцию `ms_profitability_dupont` (вызывает только функции `lib/engine/formulas/`) и квиз `quiz_8_4` + 2 числовые задачи (`nt_8_4_dupont_roe`, `nt_8_4_productive_funds`).
  - Дополнить существующие уроки в `lib/content/book/lessons/` (`l04_fixed_assets.dart`, `l05_working_capital.dart`, `l06_labor_payroll.dart`, `l09_2_financial_stability.dart`) блоками теории/формул по `Фо = ПТ / Фв`, `Фо.акт`, `Аотд`, `Кз`, `Rобс`, `СОС`, зарплатоотдаче, `Iпт / Iзп`, `К1/К2/К3` РБ и `ЭФР` (НЕ трогая защищённые файлы в `docs/book/**`!).
  - Тесты `test/features/book/e04_profitability_lesson_test.dart`.

### [x] `E05` — Учебная книга (часть 2): 2 новые мини-симуляции, словарь (+16 терминов) и целостность книги
- **Спецификация контента:** [`docs/efficiency_content/E04_E05_book_content.md`](efficiency_content/E04_E05_book_content.md).
- **Цель:**
  - Добавить 2 новые интерактивные мини-симуляции в `lib/content/book/mini_sims_catalog.dart` (итого 20 мини-симуляций):
    - `ms_wc_turnover` (подключить в `l03_1_working_capital_composition.dart` — в `3.1` сейчас нет `MiniSimBlock`, идеально подключить туда!): `Коб`, `Тоб`, `Кз`, `Эотн`, `Rобс`, `CCC`.
    - `ms_resource_productivity` (подключить в `l04_1_staff_turnover.dart` — в `4.1` сейчас нет `MiniSimBlock`, идеально подключить туда!): `ПТ`, `Фв`, `Фо = ПТ / Фв`, зарплатоотдача, `Iпт / Iзп`, `Rперс`.
  - Расширить `lib/content/book/glossary_data.dart` с 75 до **91 термина** (+16 канонических терминов в строгом алфавитном порядке с валидными `lessonId`).
  - Добавить контекстные кнопки `?` на экране `EfficiencyPage` к соответствующим урокам (`8.4`, `L04`, `L05`, `3.1`, `L06`, `4.1`, `5.3`, `9.2`).
  - Обновить регрессионные счётчики в `test/features/book/stage2_book_integrity_test.dart` (32 урока, 91 термин, 20 мини-симуляций) и `test/features/book/book_scaffold_test.dart` (91 термин), проверить 0 битых ссылок.

### [x] `E06` — Учебные кейсы в «Сценарном анализе» и финальный аудит
- **Цель:** расширить `ScenarioModifiers` и экран «Сценарный анализ» наглядными учебными пресетами, демонстрирующими законы рентабельности, отдачи и финансового цикла.
- **Новые поля в `ScenarioModifiers` (дефолт 0.0 / null — 100% обратная совместимость):**
  - `payrollChange` (`double`, например `+0.15` — рост окладов персонала на +15% без изменения выработки)
  - `supplierDeferralMultiplier` (`double`, например `0.5` — сокращение отсрочки поставщиков в 2 раза)
  - `extraEquipmentLoanAmount` (`Money?`, например `28 000 Br` — дополнительный кредит 14% на 36 мес. + покупка 2-й печи при текущей загрузке)
- **Расширение `ForecastReport`:** добавить расчёт ключевых метрик эффективности на горизонте прогноза (`operatingRos`, `productProfitability`, `roaAnnualized`, `roeAnnualized`, `capitalProductivityAnnual`, `turnoverDurationDays`, `wageProductivityTotal`) через `lib/engine/formulas/`.
- **UI «Сценарного анализа»:** 3 быстрые кнопки-пресета в `CustomScenarioSheet` / на `ScenarioAnalysisPage`:
  1. «Зарплаты +15% без роста выработки» (демонстрирует падение `Iпт / Iзп`, зарплатоотдачи и `Rпрод`)
  2. «Отсрочка поставщиков ×0,5» (демонстрирует рост `CCC`, замедление оборачиваемости и просадку денег)
  3. «Кредит на 2-ю печь (28 000 Br)» (демонстрирует падение фондоотдачи `Фо` и снижение `ROA`)
- **Финальные проверки:** `dart format --set-exit-if-changed lib test`, `flutter analyze`, `flutter test` (все тесты зелёные), проверка релизной сборки (если доступно), обновление `docs/STATUS.md`.
