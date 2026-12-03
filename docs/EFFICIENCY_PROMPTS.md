# Промты реализации: Экономическая эффективность, виды рентабельности, отдача ресурсов и устойчивость РБ (`E01`–`E06`)

> **Как работать с этим файлом:**
> - **Режим 1 (рекомендуемый, пошаговый):** `1 задача (E01…E06) = 1 новая чистая сессия` в Antigravity, строго по порядку `E01 → E06`. После каждой задачи при желании запускайте **Промт-ревью** в отдельной сессии.
> - **Режим 2 (всё сразу в одной сессии):** используйте **Единый мастер-промт (`E01`–`E06`)** в самом конце файла (подходит для длинной сессии или команды `/goal` / `/teamwork`).
> - Общий план и экономические правила — в [`docs/EFFICIENCY_PLAN.md`](EFFICIENCY_PLAN.md).
> - Выверенные тексты, формулы, примеры, мини-симуляции и термины для книги — в [`docs/efficiency_content/E04_E05_book_content.md`](efficiency_content/E04_E05_book_content.md).

---

## Чеклист задач

- [x] `E01` — Новые чистые формулы движка (`costs`, `labor`, `working_capital`, `fixed_assets`, `liquidity`) + полная JSON-сериализация `MonthlyReport` и месячные счётчики по продуктам
- [x] `E02` — Чистый движок сводного отчёта эффективности (`lib/engine/reports/efficiency_report.dart`) + unit-тесты на реальном прогоне пекарни
- [x] `E03` — Новый экран «Экономическая эффективность» (`EfficiencyPage` + `DupontCard` + `ProductEfficiencyCard`) и точечное усиление `AnalyticsPage`, `PnlReportTab`, `BalanceReportTab`
- [x] `E04` — Учебная книга (часть 1): урок `8.4`, мини-симуляция `ms_profitability_dupont`, квиз/задачи + дополнение уроков `L04`, `L05`, `L06`, `9.2`
- [ ] `E05` — Учебная книга (часть 2): мини-симуляции `ms_wc_turnover` и `ms_resource_productivity`, словарь (+16 терминов → 91), контекстные ссылки `?` и регрессия целостности
- [ ] `E06` — Учебные кейсы в «Сценарном анализе» (3 стресс-пресета + метрики эффективности в `ForecastReport`) и финальный аудит

---

## E01 — Новые чистые формулы движка и полная сериализация `MonthlyReport`

```text
Ты работаешь над проектом «Экономическая лаборатория».
Твоя задача — E01 из docs/EFFICIENCY_PLAN.md (новые чистые формулы движка по рентабельности, ресурсоотдаче, труду, оборотному капиталу и устойчивости РБ + полная JSON-сериализация MonthlyReport с 100% обратной совместимостью).

ОБЯЗАТЕЛЬНО перед работой прочитай:
1. AGENTS.md (особенно §3 «Честность», §4 «Защищённые файлы», §5 «Правила кода» — в lib/engine/ чистый Dart без package:flutter, dart:io, DateTime.now(), Random(); деньги только Money; деление на 0 -> FormulaResult.undefined).
2. docs/ECONOMIC_MODEL.md (§1, §2, §11, §12).
3. docs/EFFICIENCY_PLAN.md (§1 и раздел E01).
4. Файлы кода:
   - lib/engine/formulas/costs.dart
   - lib/engine/formulas/labor.dart
   - lib/engine/formulas/working_capital.dart
   - lib/engine/formulas/fixed_assets.dart
   - lib/engine/formulas/liquidity.dart
   - lib/engine/reports/monthly_report.dart
   - lib/engine/model/enterprise.dart (месячные счётчики, toJson/fromJson)
   - lib/engine/systems/production_system.dart, sales_system.dart, day_start_system.dart, month_close_system.dart
   - lib/engine/simulation.dart (проверь, что влияет на stateHash — НЕ ломай существующие тесты детерминизма!)

Разрешено создавать/менять ТОЛЬКО:
- lib/engine/formulas/costs.dart
- lib/engine/formulas/labor.dart
- lib/engine/formulas/working_capital.dart
- lib/engine/formulas/fixed_assets.dart
- lib/engine/formulas/liquidity.dart
- lib/engine/model/enterprise.dart
- lib/engine/systems/production_system.dart
- lib/engine/systems/sales_system.dart
- lib/engine/systems/day_start_system.dart
- lib/engine/reports/monthly_report.dart
- unit-тесты в test/engine/formulas/ и новый test/engine/monthly_report_serialization_test.dart
- docs/EFFICIENCY_PLAN.md (только статус E01), docs/EFFICIENCY_PROMPTS.md (только чеклист E01) и docs/STATUS.md.

НЕ трогай защищённые файлы из AGENTS.md §4 (docs/ECONOMIC_MODEL.md, test/engine/reference/** и др.)!
НЕ меняй бухгалтерские проводки, ставки, формулы существующих функций и порядок подсистем Simulation.step()!

Что конкретно нужно сделать:

1. Добавь новые чистые функции в `lib/engine/formulas/` (каждая с doc-комментарием с номером каталога или указанием «Курс ЭО / методика РБ», возвращающая `FormulaResult<T>` с проверкой знаменателя `<= 0`):
   a) В `lib/engine/formulas/costs.dart`:
      - `grossMarginPercent({required Money grossProfit, required Money revenue})` — Валовая рентабельность `Пвал / В * 100%`.
      - `netReturnOnSales({required Money netProfit, required Money revenue})` — Чистая рентабельность продаж `Пч / В * 100%`.
      - `returnOnInvestedCapital({required Money operatingProfit, required double incomeTaxRate, required Money investedCapital})` — `ROIC = EBIT * (1 - t) / InvestedCapital * 100%`.
      - `assetTurnover({required Money revenue, required Money averageAssets})` — Ресурсоотдача (оборачиваемость активов) `В / Аср`.
      - `costProductivity({required Money revenue, required Money totalCost})` — Затратоотдача `В / Сполн`.
      - `productUnitProfitability({required Money unitPriceNet, required Money unitCost})` — Рентабельность единицы изделия `(Pбез_НДС - Сед) / Сед * 100%`.
      - Класс `DupontBreakdown { double netRosPercent; double assetTurnover; double equityMultiplier; double roePercent; }` и функция `dupontRoe({required Money netProfit, required Money revenue, required Money averageAssets, required Money averageEquity})`: проверяет `revenue > 0`, `averageAssets > 0`, `averageEquity > 0`; вычисляет 3 множителя и итоговый `roePercent = netRosPercent * assetTurnover * equityMultiplier`.
   b) В `lib/engine/formulas/labor.dart`:
      - `wageProductivity({required Money revenue, required Money payrollCosts})` — Зарплатоотдача `В / ФОТ` (или `В / ФОТ_с_взносами`).
      - `wageIntensity({required Money payrollCosts, required Money revenue})` — Зарплатоёмкость `ФОТ / В`.
      - `profitPerEmployee({required Money profit, required int averageHeadcount})` — Прибыль на 1 работника `П / Чср` (`FormulaResult<Money>`).
      - `returnOnPayroll({required Money profit, required Money payrollCosts})` — Рентабельность затрат на оплату труда `П / ФОТ * 100%`.
      - `productivityWageAdvanceRatio({required double productivityIndex, required double wageIndex})` — Коэффициент опережения `Iпт / Iзп` (оба индекса > 0).
      - `relativePayrollSaving({required Money plannedPayroll, required double wageIndex, required double productivityIndex})` — F125: `ЭФЗП = ФЗПплан * (1 - Iзп / Iпт)`.
   c) В `lib/engine/formulas/working_capital.dart`:
      - `netWorkingCapital({required Money currentAssets, required Money shortTermLiabilities})` — Чистый оборотный капитал (СОС / NWC) = `ОА - КО` (возвращает `Money`).
      - `inventoryTurnoverDays({required Money averageInventory, required Money costOfGoodsSold, int daysInPeriod = 30})` — `DIO = Запасы_ср * D / Себестоимость`.
      - `receivablesTurnoverDays({required Money averageReceivables, required Money revenue, int daysInPeriod = 30})` — `DSO = ДЗ_ср * D / Выручка`.
      - `payablesTurnoverDays({required Money averagePayables, required Money costOfGoodsSold, int daysInPeriod = 30})` — `DPO = КЗ_ср * D / Себестоимость`.
      - `operatingCycleDays({required double dioDays, required double dsoDays})` — Операционный цикл `DIO + DSO`.
   d) В `lib/engine/formulas/fixed_assets.dart`:
      - `activeFixedAssetsProductivity({required Money outputOrRevenue, required Money averageActiveFixedAssets})` — Фондоотдача активной части ОС `ВП / Фср.акт`.
   e) В `lib/engine/formulas/liquidity.dart`:
      - `ownWorkingCapitalRatio({required Money equity, required Money nonCurrentAssets, required Money currentAssets})` — Коэффициент К2 РБ (обеспеченность СОС): `(СК - ДА) / ОА`.
      - `liabilitiesToAssetsRatio({required Money longTermLiabilities, required Money currentLiabilities, required Money totalAssets})` — Коэффициент К3 РБ (обеспеченность обязательств активами): `(ДО + КО) / Активы`.
      - `equityManeuverabilityRatio({required Money equity, required Money nonCurrentAssets})` — Коэффициент манёвренности собственного капитала: `(СК - ДА) / СК`.
      - `financialLeverageEffect({required double economicReturnOnAssetsAnnualPercent, required double averageDebtInterestRateAnnualPercent, required double incomeTaxRate, required Money totalDebt, required Money equity})` — ЭФР = `(1 - t) * (ROA_EBIT - r) * (ЗК / СК)` (в п.п.; при `equity <= 0` → `FormulaResult.undefined`).
      - `interestCoverageRatio({required Money operatingProfit, required Money interestExpense})` — Покрытие процентов `ICR = EBIT / Проценты`.

2. В `lib/engine/model/enterprise.dart` и системах (`day_start_system.dart`, `production_system.dart`, `sales_system.dart`):
   - Добавь к `Enterprise` (с безопасной JSON-сериализацией `toJson`/`fromJson`, дефолт `{}` при отсутствии в старом сохранении):
     - `final Map<String, int> monthlyProducedByProduct;`
     - `final Map<String, int> monthlySoldByProduct;`
     - `final Map<String, Money> monthlyRevenueNetByProduct;`
     - `final Map<String, Money> monthlyVariableCostByProduct;`
   - Сбрасывай их 1-го числа месяца там же, где сбрасываются `monthlyProduced`, `monthlySold`, `monthlySpoiled` (в `DayStartSystem`).
   - В `ProductionSystem` аккумулируй `monthlyProducedByProduct[productId]`.
   - В `SalesSystem` при продаже аккумулируй `monthlySoldByProduct`, `monthlyRevenueNetByProduct` и `monthlyVariableCostByProduct` (именно реальные суммы проданной продукции без НДС и списанной переменной себестоимости, включая B2B!).
   - Убедись, что существующий тест `test/engine/determinism_test.dart` и все эталонные тесты проходят без изменений!

3. В `lib/engine/reports/monthly_report.dart`:
   - Сохраняй и восстанавливай ПОЛНЫЙ `BalanceSheet` (все поля сч. 01, 02, 10, 18, 43, 50, 51, 57, 60, 62, 66, 67, 68, 69, 70, 76, 80, 84, 99), а не обнуляй их в `fromJson()`! При загрузке старого JSON (где нет новых ключей) безопасно используй fallback-значения для 100% обратной совместимости.
   - Добавь в `MonthlyReport` опциональные поля операционной сводки месяца (с дефолтами в конструкторе и `fromJson`, чтобы не сломать ни один старый вызов конструктора):
     - `final int headcount;` (число сотрудников на конец месяца)
     - `final int bakersCount;` (число пекарей)
     - `final Money payrollGross;` (ФОТ за месяц из проводок по сч. 70 Кт)
     - `final Money payrollEmployerContributions;` (взносы 34,6% за месяц из проводок Кт 69 / Кт 76.Белгосстрах)
     - `final Money materialCosts;` (материальные затраты месяца Дт 43 Кт 10)
     - `final Money depreciationExpense;` (амортизация месяца Кт 02)
     - `final Money activeFixedAssetsGross;` (первоначальная стоимость активной части ОС, т.е. всё кроме `furniture`)
     - `final Map<String, int> producedByProduct;`
     - `final Map<String, int> soldByProduct;`
     - `final Map<String, Money> revenueNetByProduct;`
     - `final Map<String, Money> variableCostByProduct;`
   - Вычисляй эти поля в `MonthlyReport.generate(enterprise, month: curDate)` из `enterprise.ledger`, `enterprise.employees`, `enterprise.equipment` и месячных карт `enterprise`.

4. Напиши подробные unit-тесты:
   - Для всех новых формул в `test/engine/formulas/` (нормальные кейсы на цифрах пекарни §11 + граничные случаи `FormulaResult.undefined`, включая тождество Дюпона `58,25%`, `ЭФР = +16,60 п.п.`, `К2/К3`, `Зо = 3,20`, `Iпт / Iзп`).
   - Новый файл `test/engine/monthly_report_serialization_test.dart`: прогон 35 дней, проверка заполненности всех полей `MonthlyReport` и точного round-trip `toJson()` → `fromJson()` (ни одно поле `BalanceSheet` не обнуляется!), плюс тест загрузки старого минимального JSON без новых полей.

Сначала выведи краткий план. Затем реализуй и ОБЯЗАТЕЛЬНО выполни:
dart format --set-exit-if-changed lib test
flutter analyze
flutter test

Сделай коммит: «E01: формулы эффективности, рентабельности и устойчивости РБ, полная сериализация MonthlyReport» и выдай отчёт по шаблону AGENTS.md §8.
```

---

## E02 — Чистый движок отчёта эффективности (`efficiency_report.dart`)

```text
Ты работаешь над проектом «Экономическая лаборатория».
Твоя задача — E02 из docs/EFFICIENCY_PLAN.md (создание чистого Dart-модуля lib/engine/reports/efficiency_report.dart для расчёта всех 6 блоков показателей эффективности по реальным данным предприятия).

ОБЯЗАТЕЛЬНО перед работой прочитай:
1. AGENTS.md (§3, §4, §5 — lib/engine/ строго чистый Dart без flutter/dart:io, вся экономика через lib/engine/formulas/, деньги только Money).
2. docs/EFFICIENCY_PLAN.md (§1 и раздел E02).
3. Файлы кода:
   - lib/engine/formulas/costs.dart, fixed_assets.dart, working_capital.dart, labor.dart, production.dart, liquidity.dart
   - lib/engine/reports/monthly_report.dart (обновлённый в E01)
   - lib/engine/accounting/statements.dart
   - lib/engine/model/enterprise.dart

Разрешено создавать/менять ТОЛЬКО:
- создать lib/engine/reports/efficiency_report.dart
- создать test/engine/efficiency_report_test.dart
- обновить docs/EFFICIENCY_PLAN.md (только статус E02), docs/EFFICIENCY_PROMPTS.md (только чеклист E02) и docs/STATUS.md.

НЕ трогай защищённые файлы из AGENTS.md §4!

Что конкретно нужно сделать:

1. Создай чистый Dart-модуль `lib/engine/reports/efficiency_report.dart`:
   - Определи иммутабельные классы-модели:
     - `EfficiencyReport`:
       - `SimDate from`, `SimDate to`, `int periodDays`, `bool isClosedMonth`, `bool hasPreviousPeriod`
       - `double annualizationFactor` (`12.0` для закрытого месяца; `365.0 / periodDays` для неполного текущего месяца, при `periodDays <= 0` — `0.0`)
       - `ProfitabilityMetrics profitability`
       - `ResourceReturnMetrics resources`
       - `WorkingCapitalMetrics workingCapital`
       - `LaborMetrics labor`
       - `SolvencyRbMetrics solvency`
       - `List<ProductEfficiencyItem> products`
       - `EfficiencyDelta? deltaVsPrevious` (разницы ключевых коэффициентов к предыдущему месяцу, если он есть: `rosOperatingDeltaPp`, `productProfitabilityDeltaPp`, `roaAnnualDeltaPp`, `roeAnnualDeltaPp`, `capitalProductivityDelta`, `turnoverDaysDelta`, `wageProductivityDelta`, `k1Delta`, `k2Delta`).
     - `ProfitabilityMetrics` (все значения `FormulaResult<double>`, кроме `dupont` — `FormulaResult<DupontBreakdown>`):
       - `rosOperating`, `rosNet`, `grossMargin`, `productProfitability`
       - `roaPeriod`, `roaAnnualized`, `roePeriod`, `roeAnnualized`
       - `returnOnFixedAssetsAnnual`, `returnOnWorkingCapitalAnnual`, `returnOnProductiveFundsAnnual`, `roicAnnual`
       - `returnOnMaterialCosts`, `returnOnPayroll`, `returnOnDepreciation`
       - `dupont` (на годовых потоках и средних остатках баланса)
     - `ResourceReturnMetrics`:
       - `capitalProductivityAnnual` (`Фо`), `capitalIntensity` (`Фе`, по годовой выручке и средним ОС), `activeCapitalProductivityAnnual` (`Фо.акт`), `activeFixedAssetsSharePct`, `capitalLaborRatio` (`Фв`, `FormulaResult<Money>`)
       - `amortizationProductivity` (`Аотд`), `amortizationIntensity` (`Аёмк`), `wearRatioPct` (`Киз`), `fitnessRatioPct` (`Кгодн`)
       - `materialProductivity` (`Мо`), `materialIntensity` (`Ме`), `spoilageShareOfOutputPct`
       - `costPerRuble` (`З1р`), `costProductivity`, `assetTurnoverAnnual`
       - `ovenUtilizationPct`, `bakerUtilizationPct`
     - `WorkingCapitalMetrics`:
       - `turnoverRatioAnnual` (`Коб`), `turnoverDurationDays` (`Тоб`), `capitalFixingRatio` (`Кз`, по годовой выручке)
       - `relativeCapitalRelease` (`Эотн` к предыдущему месяцу, `FormulaResult<Money>`)
       - `dioDays`, `dsoDays`, `dpoDays`, `operatingCycleDays`, `cashConversionCycleDays` (`CCC`)
       - `netWorkingCapital` (`СОС`, `Money`)
     - `LaborMetrics`:
       - `headcount`, `bakersCount`
       - `outputPerEmployeeUnits` (`FormulaResult<double>`), `outputPerBakerUnits` (`FormulaResult<double>`)
       - `revenuePerEmployee` (`FormulaResult<Money>`), `revenuePerBaker` (`FormulaResult<Money>`)
       - `wageProductivityGross`, `wageProductivityTotal`, `wageIntensityTotal`
       - `operatingProfitPerEmployee` (`FormulaResult<Money>`), `netProfitPerEmployee` (`FormulaResult<Money>`)
       - `productivityIndexVsPrev`, `wageIndexVsPrev`, `advanceRatio` (`Iпт / Iзп`), `relativePayrollSaving` (`F125`, `FormulaResult<Money>`)
     - `SolvencyRbMetrics`:
       - `k1CurrentLiquidity`, `quickLiquidity`, `absoluteLiquidity`
       - `k2OwnWorkingCapital`, `k3LiabilitiesToAssets`
       - `autonomyRatio`, `debtToEquity`, `equityManeuverability`
       - `financialLeverageEffect` (`ЭФР`, годовой), `interestCoverageRatio` (`ICR`)
       - `ebitda` (`Money`), `taxBurdenPercent` (`FormulaResult<double>`)
     - `ProductEfficiencyItem`:
       - `String productId`, `String productName`
       - `int producedQty`, `int soldQty`
       - `Money revenueNet`, `Money variableCosts`, `Money contributionMargin`
       - `FormulaResult<double> marginPercent` (`МД / В * 100%`)
       - `FormulaResult<double> directMarkupPercent` (`МД / ПеремЗатраты * 100%`)
       - `FormulaResult<double> revenueSharePercent`
       - `FormulaResult<Money> marginPerBakerMinute` (через `marginPerBottleneckUnit`)
       - `FormulaResult<Money> marginPerOvenUnit` (через `marginPerBottleneckUnit`)

2. Реализуй главную функцию:
   `EfficiencyReport buildEfficiencyReport({required Enterprise enterprise, int? monthlyReportIndex})`
   - Если `monthlyReportIndex != null` и валиден — берёт закрытый `enterprise.monthlyReports[monthlyReportIndex]` (а предыдущий период — `monthlyReportIndex - 1`, если `> 0`; баланс на начало первого закрытого месяца берётся из `generateBalanceSheet(enterprise.ledger, asOf: SimDate(2026, 1, 1))` или начального баланса пресета!).
   - Если `monthlyReportIndex == null` — считает для текущего незакрытого месяца MTD (`1-е число..enterprise.currentDate`), используя `generateIncomeStatement`, `generateMarginalStatement`, `generateBalanceSheet` и данные `enterprise`; предыдущий период — `enterprise.monthlyReports.lastOrNull`.
   - **Средние балансовые остатки:** `avg(begin, end) = Money((begin.kopecks + end.kopecks) ~/ 2)`.
   - **Полная себестоимость периода:** `fullCost = pnl.costOfGoodsSold + pnl.administrativeExpenses + pnl.sellingExpenses`.
   - **Все формулы вызывать СТРОГО из `lib/engine/formulas/`**, никакой дублирующей математики в `efficiency_report.dart`!
   - **Налоговая нагрузка (`taxBurdenPercent`):** `(начисленный исходящий НДС за вычетом входного, если > 0 + налог на прибыль + ФСЗН 34% + Белгосстрах 0,6%) / Выручка_без_НДС × 100%` (аккуратно брать из проводок за период `[from..to]`, чтобы не искажать цифру в месяцы без уплаты квартальных налогов!).
   - **Средневзвешенная ставка долга для `ЭФР`:** если у `enterprise.loans` есть активные кредиты, бери средневзвешенную `annualRate` по `remainingPrincipal`; если кредитов нет — `0.0` (и `totalDebt = longTermLoans + shortTermLoans`).

3. Напиши комплексный unit-тест `test/engine/efficiency_report_test.dart`:
   - Запусти `Simulation.fromPreset(seed: 42, registerEvents: false)` с нулевым шумом спроса на 65 дней (закроются Январь и Февраль + 5 дней Марта).
   - Проверь `buildEfficiencyReport(enterprise: sim.enterprise, monthlyReportIndex: 0)` (Январь):
     - `rosOperating` около `9%..12%`, `productProfitability > rosOperating`;
     - пирамида Дюпона: `dupont.roePercent` совпадает с `roeAnnualized` в пределах `0.15 п.п.`;
     - тождество `F080`: `capitalProductivityAnnual` совпадает с `(revenuePerEmployee * 12) / capitalLaborRatio` в пределах `0.05`;
     - `capitalProductivityAnnual * capitalIntensity ≈ 1.0`, `materialProductivity * materialIntensity ≈ 1.0`;
     - `products.length == 3`, сумма `revenueSharePercent ≈ 100%`;
     - `k3LiabilitiesToAssets < 0.85`, `autonomyRatio > 0.5`.
   - Проверь `monthlyReportIndex: 1` (Февраль): `hasPreviousPeriod == true`, `deltaVsPrevious != null`, `advanceRatio` и `relativeCapitalRelease` вычислены.
   - Проверь граничный случай: на День 0 (до первых продаж, `revenue == 0`) — нет исключений, показатели с нулевой выручкой в знаменателе честно возвращают `FormulaResult.undefined`.

Сначала выведи краткий план. Затем реализуй и ОБЯЗАТЕЛЬНО выполни:
dart format --set-exit-if-changed lib test
flutter analyze
flutter test

Сделай коммит: «E02: чистый движок отчёта эффективности efficiency_report.dart и unit-тесты» и выдай отчёт по шаблону AGENTS.md §8.
```

---

## E03 — Экран «Экономическая эффективность» и усиление отчётов (`UI`)

```text
Ты работаешь над проектом «Экономическая лаборатория».
Твоя задача — E03 из docs/EFFICIENCY_PLAN.md (новый экран EfficiencyPage «Экономическая эффективность» + виджеты DupontCard и ProductEfficiencyCard + точечные улучшения AnalyticsPage, PnlReportTab и BalanceReportTab).

ОБЯЗАТЕЛЬНО перед работой прочитай:
1. AGENTS.md (§3, §4, §5 — никакой экономики в виджетах, только вызов buildEfficiencyReport и lib/engine/formulas/; цвета ТОЛЬКО из AppColors, 0 вызовов Color(0xFF...); деньги через formatMoney; даты через formatSimDate/formatSimMonthYear; запятая вместо точки в русских числах).
2. docs/EFFICIENCY_PLAN.md (§1 и раздел E03).
3. Файлы кода:
   - lib/engine/reports/efficiency_report.dart (созданный в E02)
   - lib/app/router.dart (AppRoutePaths, allScreenPaths, analytics branch)
   - lib/features/reports/view/analytics_page.dart
   - lib/features/reports/view/reports_page.dart
   - lib/features/reports/widgets/pnl_report_tab.dart
   - lib/features/reports/widgets/balance_report_tab.dart
   - lib/features/reports/widgets/period_selector_card.dart
   - lib/core/widgets/widgets.dart (SectionCard, KpiCard, ValueRow, ChipTabs, StatusBanner)
   - test/features/reports/reports_screens_test.dart и test/app/router_test.dart (чтобы не сломать ни один существующий тест!)

Разрешено создавать/менять ТОЛЬКО:
- создать lib/features/reports/view/efficiency_page.dart
- создать lib/features/reports/widgets/dupont_card.dart
- создать lib/features/reports/widgets/product_efficiency_card.dart
- изменить lib/app/router.dart (добавить AppRoutePaths.efficiency = '/analytics/efficiency' в класс, в allScreenPaths и в ветку analytics)
- изменить lib/features/reports/view/analytics_page.dart
- изменить lib/features/reports/widgets/pnl_report_tab.dart
- изменить lib/features/reports/widgets/balance_report_tab.dart
- создать test/features/reports/efficiency_page_test.dart
- при необходимости обновить test/app/router_test.dart, если он проверяет точное число маршрутов (проверь перед правкой!)
- обновить docs/EFFICIENCY_PLAN.md (статус E03), docs/EFFICIENCY_PROMPTS.md (чеклист E03) и docs/STATUS.md.

НЕ трогай защищённые файлы из AGENTS.md §4!

Что конкретно нужно сделать:

1. В `lib/app/router.dart`:
   - Добавь `static const String efficiency = '/analytics/efficiency';` в `AppRoutePaths` (раздел Analytics branch) и в `allScreenPaths`.
   - Зарегистрируй `GoRoute(path: AppRoutePaths.efficiency, builder: (context, state) => const EfficiencyPage())` в ветке Analytics.

2. Создай виджет `DupontCard` (`lib/features/reports/widgets/dupont_card.dart`):
   - Принимает `FormulaResult<DupontBreakdown> dupont`.
   - Если `undefined` — показывает аккуратную информативную строку с причиной (`dupont.reason`).
   - Если значение есть — рисует наглядную схему-пирамиду из 3 плиток с символом `×` между ними:
     - `Чистая ROS` (`X,X%`) × `Оборачиваемость активов` (`Y,YY`) × `Мультипликатор (А/СК)` (`Z,ZZ`) `=` **`ROE` (`W,W% годовых`)**.
   - Короткая подпись: «Модель Дюпона связывает прибыль (ОПиУ), эффективность активов и структуру капитала (Баланс)».

3. Создай виджет `ProductEfficiencyCard` (`lib/features/reports/widgets/product_efficiency_card.dart`):
   - Принимает `List<ProductEfficiencyItem> products`.
   - Для каждого из 3 изделий (Батон, Булочка с маком, Круассан) показывает:
     - Название, долю в выручке (`%`), продано (`шт.`), выручку без НДС, маржинальный доход и маржинальность (`%`), наценку к переменным затратам (`%`), вклад на 1 мин пекаря (`Br/мин`) и на 1 ед. печи (`Br/ед.`).

4. Создай экран `EfficiencyPage` (`lib/features/reports/view/efficiency_page.dart`):
   - Читает `SimulationBloc`, получает `enterprise`.
   - Селектор периода `PeriodSelectorCard` (переключение между закрытыми месяцами `monthlyReports` и текущим месяцем MTD — точно как в `ReportsPage`!).
   - Переключатель категорий `ChipTabs` (горизонтальный скролл):
     `['Рентабельность', 'Отдача ресурсов', 'Оборотные', 'Труд', 'Устойчивость РБ', 'Продукты']` (или «Все» + фильтр по категориям, выбирай компактный вариант с `ChipTabs`, чтобы экран не перегружался и быстро тестировался!).
   - В заголовке каждой `SectionCard` — кнопка-иконка `?` (`IconButton`) для перехода в соответствующий урок книги (пока к существующим: `L07`, `L04`, `L05`, `L06`, `5.3`, `9.2`; в `E05` обновим ссылку рентабельности на новый урок `8.4`).
   - Выводит все показатели из `buildEfficiencyReport(enterprise: enterprise, monthlyReportIndex: ...)`:
     - Для `FormulaResult.undefined(reason)` выводи `—` и короткую подсказку-причину серым (НЕ `0%` и НЕ крэш!).
     - Для годовых эквивалентов явно подписывай `(год. экв.)` или `за месяц · год. экв.`, чтобы не было методической путаницы.
     - Если `deltaVsPrevious != null`, показывай компактную дельту к прошлому месяцу (`+1,2 п.п.` / `−0,4 дн.`) цветом `AppColors.primary` или `AppColors.danger`.
     - В секции «Устойчивость РБ» выводи ориентиры нормативов (`К1 ≥ 1,50`, `К2 ≥ 0,20`, `К3 ≤ 0,85`, `Автономия ≥ 0,50`) с цветными бейджами (норма / внимание / риск) и учебной сноской «Ориентиры по методике РБ для пищевой промышленности (учебная модель)».
     - Все дробные числа форматируй с русской запятой (`,`), все суммы — через `formatMoney(...)`.

5. Точечно обнови 3 существующих экрана (сохранив ВСЕ старые тексты и ключи, проверяемые в `reports_screens_test.dart`!):
   - `lib/features/reports/view/analytics_page.dart`:
     - В секцию «Финансовые отчёты» добавь плитку **«Экономическая эффективность»** (`subtitle: 'Рентабельность (ROA, ROE, Rпрод), фондоотдача, труд и К1–К3 РБ'`, `onTap: () => context.push(AppRoutePaths.efficiency)`).
     - В KPI-карточке `ROS`: считай операционную рентабельность через `returnOnSales(operatingProfit: opProfit, revenue: revenue)` из `lib/engine/formulas/costs.dart` (и подпиши `subtitle: 'По прибыли от реализации'`), чтобы карточка строго соответствовала уроку `L07` и формуле `F163`!
   - `lib/features/reports/widgets/pnl_report_tab.dart`:
     - Под существующей парой KPI («Точка безубыточности» / «Запас прочности») добавь аккуратную карточку «Коэффициенты отчёта (ОПиУ)» с `ValueRow`:
       - `Рентабельность продаж (ROS, опер.)` — через `returnOnSales`
       - `Рентабельность продукции (Rпрод)` — через `productProfitability`
       - `Затраты на 1 рубль выручки (З₁р)` — через `costPerRubleOfOutput`
   - `lib/features/reports/widgets/balance_report_tab.dart`:
     - Под существующей парой KPI («Текущая ликвидность» / «Автономия») добавь карточку «Дополнительные показатели устойчивости» с `ValueRow`:
       - `Быстрая ликвидность` (`quickLiquidityRatio`)
       - `Абсолютная ликвидность` (`absoluteLiquidityRatio`)
       - `Обеспеченность СОС (К2 РБ)` (`ownWorkingCapitalRatio`)
       - `Долговая нагрузка (D/E)` (`debtToEquityRatio`)

6. Напиши widget-тесты в `test/features/reports/efficiency_page_test.dart`:
   - `AnalyticsPage` отображает плитку «Экономическая эффективность» и корректный `ROS` по прибыли от реализации.
   - `EfficiencyPage` рендерится без overflow на мобильном экране (`1080×2340`, `dpr = 3.0`), переключает все 6 вкладок (`Рентабельность`, `Отдача ресурсов`, `Оборотные`, `Труд`, `Устойчивость РБ`, `Продукты`), отображает `DupontCard` и `ProductEfficiencyCard`, переключает периоды.
   - `EfficiencyPage` на Дне 0 (без продаж) не падает и показывает `—` вместо NaN/ошибок.
   - `PnlReportTab` показывает `Rпрод` и `З₁р`; `BalanceReportTab` показывает быструю/абсолютную ликвидность и `К2`.

Сначала выведи краткий план. Затем реализуй и ОБЯЗАТЕЛЬНО выполни:
dart format --set-exit-if-changed lib test
flutter analyze
flutter test

Сделай коммит: «E03: экран Экономическая эффективность, пирамида Дюпона, анализ продуктов и расширение отчётов» и выдай отчёт по шаблону AGENTS.md §8.
```

---

## E04 — Учебная книга (часть 1): урок `8.4`, мини-симуляция Дюпона и дополнение уроков `2.2`, `3.2`, `4.2`, `9.2`

```text
Ты работаешь над проектом «Экономическая лаборатория».
Твоя задача — E04 из docs/EFFICIENCY_PLAN.md (новый урок 8.4 «Система показателей рентабельности и модель Дюпона» + мини-симуляция ms_profitability_dupont + квиз quiz_8_4 и 2 числовые задачи + дополнение уроков L04, L05, L06, 9.2).

ОБЯЗАТЕЛЬНО перед работой прочитай:
1. AGENTS.md (§3, §4 — ЗАПРЕЩЕНО трогать docs/BOOK.md и docs/book/**!, §5).
2. docs/EFFICIENCY_PLAN.md (раздел E04).
3. docs/efficiency_content/E04_E05_book_content.md — ГЛАВНЫЙ ИСТОЧНИК ТЕКСТОВ, ФОРМУЛ И КОНТРОЛЬНЫХ ЦИФР.
4. Образцы кода:
   - lib/content/book/book_sections.dart
   - lib/content/book/lessons/lessons_catalog.dart
   - lib/content/book/lessons/l07_profit.dart, l04_fixed_assets.dart, l05_working_capital.dart, l06_labor_payroll.dart, l09_2_financial_stability.dart
   - lib/content/book/mini_sims_catalog.dart
   - lib/content/book/quizzes_catalog.dart
   - test/features/book/stage2_book_integrity_test.dart (проверь ВСЕ инварианты целостности!)

Разрешено создавать/менять ТОЛЬКО:
- создать lib/content/book/lessons/l08_4_profitability_system.dart
- изменить lib/content/book/book_sections.dart (добавить '8.4' в lessonIds раздела sec_08)
- изменить lib/content/book/lessons/lessons_catalog.dart (подключить kLesson84)
- изменить lib/content/book/lessons/l04_fixed_assets.dart, l05_working_capital.dart, l06_labor_payroll.dart, l09_2_financial_stability.dart (добавить новые блоки теории/формул по §3 спецификации, НЕ удаляя существующие блоки и тексты, проверяемые тестами!)
- изменить lib/content/book/mini_sims_catalog.dart (добавить ms_profitability_dupont)
- изменить lib/content/book/quizzes_catalog.dart (добавить quiz_8_4 с 5 вопросами и 2 числовыми задачами nt_8_4_dupont_roe и nt_8_4_productive_funds)
- создать test/features/book/e04_profitability_lesson_test.dart
- обновить счётчики в test/features/book/stage2_book_integrity_test.dart (32 урока, 18 мини-симуляций — временно до E05; если у нового урока 8.4 glossaryTermIds ссылаются на новые термины из E05, то либо добавь пока существующие termIds в 8.4 и подключи новые в E05, либо НЕ оставляй битых glossaryTermIds! Обязательно проверь, чтобы stage2_book_integrity_test.dart был на 100% зелёным!)
- обновить docs/EFFICIENCY_PLAN.md (статус E04), docs/EFFICIENCY_PROMPTS.md (чеклист E04) и docs/STATUS.md.

НЕ трогай защищённые файлы из AGENTS.md §4 (docs/BOOK.md, docs/book/**, docs/ECONOMIC_MODEL.md и др.)!

Что конкретно нужно сделать:

1. Создай `lib/content/book/lessons/l08_4_profitability_system.dart` (`kLesson84`, `id: '8.4'`, `sectionId: 'sec_08'`, `number: '8.4'`, `isMvp: false`) строго по `docs/efficiency_content/E04_E05_book_content.md §2`:
   - Все обязательные блоки: `TextBlock`, `DefinitionBlock`, `FormulaBlock` (`F164` и `F165` с валидным LaTeX для `flutter_math_fork` — без неэкранированных спецсимволов!), `ExampleBlock` (точные цифры пекарни из §1), `MiniSimBlock(miniSimId: 'ms_profitability_dupont')`, `WhyBlock`, `MistakesBlock`, `AdviceBlock`, `QuizBlock(quizId: 'quiz_8_4')`.
   - `applyRoute: '/analytics/efficiency'` (уже валидный путь из `AppRoutePaths.allScreenPaths` после `E03`).
   - В `glossaryTermIds` на шаге `E04` укажи только уже существующие в `kGlossaryTerms` ID (например `'term_ros'`, `'term_sales_profit'`, `'term_net_profit'`, `'term_assets'`), а новые 16 терминов привяжем в `E05` — так 0 битых ссылок на каждом коммите!

2. Подключи `kLesson84` в `lib/content/book/book_sections.dart` (`sec_08.lessonIds: ['L07_profit', 'L02_break_even', '8.3', '8.4']`) и в `lib/content/book/lessons/lessons_catalog.dart` (`kStage2Lessons`).

3. Добавь в `lib/content/book/mini_sims_catalog.dart` мини-симуляцию `ms_profitability_dupont` строго по `docs/efficiency_content/E04_E05_book_content.md §4.1`:
   - Все вычисления СТРОГО через `returnOnSales`, `productProfitability`, `returnOnProductionFunds`, `returnOnAssets`, `dupontRoe`, `financialLeverageEffect` из `lib/engine/formulas/`.
   - Корректно обработай `edgeCases`: `debt >= fixed_assets + working_capital` и `full_cost >= revenue`.
   - В `conclusions` добавь осмысленные объяснения механизма (положительный/отрицательный `ЭФР`, убыточность, высокая оборачиваемость).

4. Добавь в `lib/content/book/quizzes_catalog.dart` квиз `quiz_8_4` (`lessonId: '8.4'`):
   - 5 вопросов с выбором ответа и подробными `explanation`.
   - 2 детерминированные числовые задачи (`nt_8_4_dupont_roe`, `answerFormulaId: 'F165'`; `nt_8_4_productive_funds`, `answerFormulaId: 'F166'`) с использованием `Rng`, функций из `lib/engine/formulas/costs.dart` и пошагового `solutionSteps`.

5. Аккуратно дополни уроки `l04_fixed_assets.dart`, `l05_working_capital.dart`, `l06_labor_payroll.dart`, `l09_2_financial_stability.dart` строго по `docs/efficiency_content/E04_E05_book_content.md §3`:
   - Сохраняй ВСЕ прежние тексты, примеры, ID блоков и квизов — только добавляй новые `TextBlock` / `FormulaBlock` / `ExampleBlock` (проверь, что `lessons_test.dart`, `f07_book_test.dart`, `b05_finance_taxes_test.dart`, `b06_basics_assets_staff_test.dart` полностью зелёные!).

6. Напиши тесты в `test/features/book/e04_profitability_lesson_test.dart`:
   - `getLessonById('8.4')` возвращает `kLesson84`, рендер `LessonTheoryPage(lesson: kLesson84)` без ошибок.
   - `ms_profitability_dupont` на дефолтных входах пекарни даёт: `ros_op ≈ 10.1%`, `r_prod ≈ 11.2%`, `r_pf ≈ 52.1%`, `roa ≈ 37.7%`, `roe ≈ 58.3%`, `efr ≈ +16.6 п.п.`.
   - `ms_profitability_dupont` при `debt >= assets` возвращает `FormulaResult.undefined` для `roe` и `efr`.
   - Числовые задачи `nt_8_4_dupont_roe` и `nt_8_4_productive_funds` детерминированно инстанциируются на 20 сидах.
   - Обнови счётчики в `test/features/book/stage2_book_integrity_test.dart` (32 урока, 18 мини-симуляций) с явным пояснением в отчёте.

Сначала выведи краткий план. Затем реализуй и ОБЯЗАТЕЛЬНО выполни:
dart format --set-exit-if-changed lib test
flutter analyze
flutter test

Сделай коммит: «E04: урок 8.4 (виды рентабельности и модель Дюпона), мини-симуляция и дополнение уроков» и выдай отчёт по шаблону AGENTS.md §8.
```

---

## E05 — Учебная книга (часть 2): 2 новые мини-симуляции, словарь (+16 терминов → 91) и ссылки `?`

```text
Ты работаешь над проектом «Экономическая лаборатория».
Твоя задача — E05 из docs/EFFICIENCY_PLAN.md (2 новые мини-симуляции ms_wc_turnover и ms_resource_productivity + расширение словаря до 91 термина + контекстные ссылки '?' в EfficiencyPage + полная проверка целостности книги).

ОБЯЗАТЕЛЬНО перед работой прочитай:
1. AGENTS.md (§3, §4 — НЕ трогай docs/BOOK.md и docs/book/**!, §5).
2. docs/EFFICIENCY_PLAN.md (раздел E05).
3. docs/efficiency_content/E04_E05_book_content.md (§4.2, §4.3, §5).
4. Файлы кода:
   - lib/content/book/mini_sims_catalog.dart
   - lib/content/book/glossary_data.dart
   - lib/content/book/lessons/l03_1_working_capital_composition.dart
   - lib/content/book/lessons/l04_1_staff_turnover.dart
   - lib/content/book/lessons/l08_4_profitability_system.dart, l04_fixed_assets.dart, l05_working_capital.dart, l06_labor_payroll.dart, l09_2_financial_stability.dart
   - lib/features/reports/view/efficiency_page.dart
   - test/features/book/stage2_book_integrity_test.dart
   - test/features/book/book_scaffold_test.dart

Разрешено создавать/менять ТОЛЬКО:
- lib/content/book/mini_sims_catalog.dart
- lib/content/book/glossary_data.dart
- lib/content/book/lessons/l03_1_working_capital_composition.dart
- lib/content/book/lessons/l04_1_staff_turnover.dart
- lib/content/book/lessons/l08_4_profitability_system.dart
- lib/content/book/lessons/l04_fixed_assets.dart
- lib/content/book/lessons/l05_working_capital.dart
- lib/content/book/lessons/l06_labor_payroll.dart
- lib/content/book/lessons/l09_2_financial_stability.dart
- lib/features/reports/view/efficiency_page.dart (обновить контекстные ссылки '?' к новым/дополненным урокам, в частности к '8.4')
- test/features/book/stage2_book_integrity_test.dart (32 урока, 91 термин, 20 мини-симуляций)
- test/features/book/book_scaffold_test.dart (91 термин)
- создать test/features/book/e05_sims_glossary_test.dart
- обновить docs/EFFICIENCY_PLAN.md (статус E05), docs/EFFICIENCY_PROMPTS.md (чеклист E05) и docs/STATUS.md.

НЕ трогай защищённые файлы из AGENTS.md §4!

Что конкретно нужно сделать:

1. Добавь в `lib/content/book/mini_sims_catalog.dart` 2 мини-симуляции строго по `docs/efficiency_content/E04_E05_book_content.md §4.2–§4.3`:
   - `ms_wc_turnover` (`lessonId: '3.1'`): вызывает `turnoverRatio`, `turnoverDurationDays`, `capitalFixingRatio`, `relativeCapitalRelease`, `returnOnWorkingCapital`, `cashConversionCycleDays` из `lib/engine/formulas/working_capital.dart` (база `D = 360`).
   - `ms_resource_productivity` (`lessonId: '4.1'`): вызывает `laborProductivityMoney`, `capitalLaborRatio`, `capitalProductivityFromLabor`, `wageProductivity`, `productivityWageAdvanceRatio`, `relativePayrollSaving` из `lib/engine/formulas/labor.dart` и `fixed_assets.dart`.
   - Подключи `MiniSimBlock(miniSimId: 'ms_wc_turnover', ...)` в `l03_1_working_capital_composition.dart` и `MiniSimBlock(miniSimId: 'ms_resource_productivity', ...)` в `l04_1_staff_turnover.dart`.

2. Расширь `lib/content/book/glossary_data.dart` с 75 до ровно **91 термина**, вставив все 16 новых терминов из `docs/efficiency_content/E04_E05_book_content.md §5` в **строгом русском алфавитном порядке** (проверь, чтобы не было дубликатов `id` и все `lessonId` открывались через `getLessonById`).

3. Привяжи новые `glossaryTermIds` к урокам:
   - `l08_4_profitability_system.dart`: `term_product_profitability`, `term_roa`, `term_roe`, `term_return_on_working_capital`, `term_return_on_fixed_assets`, `term_return_on_productive_funds`, `term_dupont_model`
   - `l04_fixed_assets.dart`: `term_amortization_productivity`, `term_return_on_fixed_assets`
   - `l05_working_capital.dart`: `term_capital_fixing_ratio`, `term_return_on_working_capital`, `term_net_working_capital`
   - `l06_labor_payroll.dart`: `term_wage_productivity`, `term_wage_intensity`, `term_productivity_advance`
   - `l09_2_financial_stability.dart`: `term_k2_own_wc`, `term_k3_liabilities_assets`, `term_financial_leverage_effect`

4. В `lib/features/reports/view/efficiency_page.dart`:
   - Убедись, что кнопка `?` в секции «Рентабельность» и на карточке Дюпона ведёт на `/book/lesson?id=8.4`, «Отдача ресурсов» — на `L04` / `5.3`, «Оборотные» — на `L05` / `3.1`, «Труд» — на `L06` / `4.1`, «Устойчивость РБ» — на `9.2`, «Продукты» — на `5.2`.

5. Обнови счётчики в `test/features/book/stage2_book_integrity_test.dart` (32 урока, 91 термин, 20 мини-симуляций) и `test/features/book/book_scaffold_test.dart` (91 термин), и создай `test/features/book/e05_sims_glossary_test.dart`:
   - Проверка дефолтных расчётов `ms_wc_turnover` (высвобождение `Эотн > 0` при `wc_plan < wc_base`, `CCC = -4 дн.`) и `ms_resource_productivity` (`Фо = ПТ / Фв ≈ 6.74`, `Iпт / Iзп > 1.0`, экономия ФОТ `> 0`).
   - Проверка алфавитной сортировки `kGlossaryTerms` и присутствия всех 16 новых терминов.

Сначала выведи краткий план. Затем реализуй и ОБЯЗАТЕЛЬНО выполни:
dart format --set-exit-if-changed lib test
flutter analyze
flutter test

Сделай коммит: «E05: мини-симуляции оборачиваемости и производительности, словарь 91 термин и ссылки ?» и выдай отчёт по шаблону AGENTS.md §8.
```

---

## E06 — Учебные кейсы в «Сценарном анализе» и финальный аудит

```text
Ты работаешь над проектом «Экономическая лаборатория».
Твоя задача — E06 из docs/EFFICIENCY_PLAN.md (3 учебных стресс-кейса в Сценарном анализе + метрики эффективности в ForecastReport + финальный сквозной аудит всего комплекса E01–E06).

ОБЯЗАТЕЛЬНО перед работой прочитай:
1. AGENTS.md (§3, §4, §5, §6).
2. docs/EFFICIENCY_PLAN.md (раздел E06).
3. Файлы кода:
   - lib/engine/forecast.dart (ScenarioModifiers, ForecastReport, runForecast)
   - lib/engine/reports/efficiency_report.dart
   - lib/features/scenarios/models/scenario_definition.dart
   - lib/features/scenarios/cubit/scenario_cubit.dart
   - lib/features/scenarios/view/scenario_analysis_page.dart
   - lib/features/scenarios/widgets/custom_scenario_sheet.dart
   - lib/features/scenarios/widgets/scenario_comparison_table.dart
   - lib/features/scenarios/widgets/scenario_insight_card.dart
   - test/features/scenarios/scenario_analysis_test.dart и test/engine/forecast_test.dart

Разрешено создавать/менять ТОЛЬКО:
- lib/engine/forecast.dart
- lib/features/scenarios/models/scenario_definition.dart
- lib/features/scenarios/cubit/scenario_cubit.dart
- lib/features/scenarios/view/scenario_analysis_page.dart
- lib/features/scenarios/widgets/custom_scenario_sheet.dart
- lib/features/scenarios/widgets/scenario_comparison_table.dart
- lib/features/scenarios/widgets/scenario_insight_card.dart
- создать test/features/scenarios/e06_efficiency_scenarios_test.dart
- обновить docs/EFFICIENCY_PLAN.md (статус E06), docs/EFFICIENCY_PROMPTS.md (чеклист E06) и docs/STATUS.md.

НЕ трогай защищённые файлы из AGENTS.md §4!

Что конкретно нужно сделать:

1. В `lib/engine/forecast.dart` (чистый Dart, 100% обратная совместимость!):
   - Расширь `ScenarioModifiers` тремя опциональными полями (с дефолтами, чтобы все старые вызовы работали без правок):
     - `final double payrollChange;` (дефолт `0.0`, например `+0.15` → оклады всех сотрудников в клонированном `Enterprise` умножаются на `1 + payrollChange`)
     - `final double supplierDeferralMultiplier;` (дефолт `1.0`, например `0.5` → `paymentDeferralDays` поставщиков в клонированном пресете умножаются на `0.5` с округлением `round()`)
     - `final Money extraEquipmentLoanAmount;` (дефолт `Money.zero`, например `Money.fromByn(28000)` → в клонированном `Enterprise` на день старта прогноза добавляется оборудование «Дополнительная печь» стоимостью `extraEquipmentLoanAmount`, срок 7 лет, и кредит на ту же сумму под `14%` годовых на 36 мес. с проводками `Дт 01 Кт 67`, без изменения исходной `simulation`!)
   - Обнови `isDefault` с учётом новых полей.
   - В `ForecastReport` добавь опциональные поля эффективности (с безопасным дефолтом `null` в конструкторе и `fromJson`, чтобы старые тесты `forecast_test.dart` не сломались):
     - `final double? operatingRosPct;`
     - `final double? productProfitabilityPct;`
     - `final double? roaAnnualizedPct;`
     - `final double? roeAnnualizedPct;`
     - `final double? capitalProductivityAnnual;`
     - `final double? wageProductivityTotal;`
   - Вычисляй их в `runForecast(...)` в конце цикла через `lib/engine/formulas/` (`returnOnSales`, `productProfitability`, `returnOnAssets`, `returnOnEquity`, `capitalProductivity`, `wageProductivity`) на базе фактического ОПиУ и средних остатков баланса клона за горизонт `days`.
   - ГАРАНТИРУЙ детерминизм: `simulation.stateHash` до и после `runForecast(...)` обязан совпадать до бита!

2. В `lib/features/scenarios/`:
   - Добавь 3 готовых учебных пресета (`ScenarioModifiers`) в `ScenarioDefinition` (как статические фабрики/константы):
     1. **«Зарплаты +15% без роста выработки»** (`payrollChange: 0.15`) — показывает нарушение правила `Iпт > Iзп`, падение зарплатоотдачи и `Rпрод`.
     2. **«Отсрочка поставщиков ×0,5»** (`supplierDeferralMultiplier: 0.5`) — показывает удлинение финансового цикла `CCC` и просадку минимального остатка денег.
     3. **«Кредит 28 000 Br на 2-ю печь»** (`extraEquipmentLoanAmount: Money(2800000)`) — показывает падение фондоотдачи `Фо` и `ROA` при неизменном спросе.
   - Выведи эти 3 кнопки-пресета в `CustomScenarioSheet` (раздел «Учебные кейсы экономики организации») и в `ScenarioDefinition.custom(...)` добавь читаемые теги для новых модификаторов (`ФОТ +15%`, `Отсрочка ×0,5`, `Кредит +28 000 Br`).
   - В `ScenarioInsightCard` (для выбранного сценария) добавь компактную строку эффективности: `Rпрод`, `ROA (год.)`, `Фондоотдача`, `Зарплатоотдача` (если не `null`), с обязательной пометкой «Прогноз · Оценка модели, не гарантия».

3. Напиши тесты в `test/features/scenarios/e06_efficiency_scenarios_test.dart`:
   - Unit-тесты всех 3 новых модификаторов в `runForecast`:
     - `payrollChange: 0.15` снижает чистую прибыль, `productProfitabilityPct` и `wageProductivityTotal` относительно базового сценария;
     - `supplierDeferralMultiplier: 0.5` снижает `minCash` (или `endCash`) при тех же продажах;
     - `extraEquipmentLoanAmount: Money.fromByn(28000)` снижает `capitalProductivityAnnual` (фондоотдачу) и `roaAnnualizedPct` относительно базового;
     - исходная `simulation.stateHash` не меняется ни в одном из 3 кейсов!
   - Widget-тест `CustomScenarioSheet` / `ScenarioAnalysisPage`: отображаются 3 учебных кейса, тап по кейсу применяет его и пересчитывает сценарий без ошибок.

4. Проведи финальный сквозной аудит (`E01`–`E06`):
   - Проверь, что `git status` / `git diff` не затронул ни один защищённый файл из `AGENTS.md §4`.
   - Проверь, что в `lib/engine/` нет импортов `package:flutter`, `dart:io`, `DateTime.now()`, `Random()`.
   - Проверь, что в `lib/features/` нет захардкоженных `Color(0xFF...)`.
   - Выполни все проверки:
     dart format --set-exit-if-changed lib test
     flutter analyze
     flutter test
   - Обнови `docs/STATUS.md`, `docs/EFFICIENCY_PLAN.md` и `docs/EFFICIENCY_PROMPTS.md`.

Сделай коммит: «E06: учебные кейсы эффективности в сценарном анализе и финальный аудит» и выдай отчёт по шаблону AGENTS.md §8.
```

---

## Промт-ревью (запускать в новой сессии после каждого `Exx`)

```text
Ты проводишь строгий код-ревью последнего коммита (задачи Exx) в проекте «Экономическая лаборатория».

ОБЯЗАТЕЛЬНО прочитай:
1. AGENTS.md (§3 «Честность», §4 «Защищённые файлы», §5 «Правила кода»).
2. docs/EFFICIENCY_PLAN.md и docs/EFFICIENCY_PROMPTS.md (соответствующий раздел Exx).
3. Выполни `git show --stat HEAD` и `git diff HEAD~1..HEAD`.

Проверь по чеклисту:
1. Защищённые файлы из AGENTS.md §4 (`docs/ECONOMIC_MODEL.md`, `docs/BOOK.md`, `docs/book/**`, `docs/EVENTS.md`, `test/engine/reference/**` и др.) НЕ затронуты.
2. В `lib/engine/` нет `package:flutter`, `dart:io`, `DateTime.now()`, `Random()`, деньги только `Money`, деление на 0 и некорректные знаменатели возвращают `FormulaResult.undefined(...)`.
3. В `lib/features/` нет захардкоженных `Color(0xFF...)`, все суммы через `formatMoney`, все прогнозы помечены «Прогноз · Оценка модели, не гарантия», никакой экономической математики в виджетах.
4. Экономическая точность: `ROS` (опер.) ≠ `Net ROS` (чистая); ресурсные рентабельности (`ROA`, `ROE`, `Rоф`, `Rобс`, `Rпф`, `ЭФР`) аннуализируются и помечены явно; `DuPont` и `Фо = ПТ / Фв` сходятся.
5. Обратная совместимость: старые JSON-сохранения (`Enterprise`, `MonthlyReport`, `ForecastReport`) загружаются без ошибок; существующие тесты не удалены и не ослаблены.
6. Запусти:
   dart format --set-exit-if-changed lib test
   flutter analyze
   flutter test

Выдай вердикт: «ПРИНЯТО» или «НУЖНЫ ПРАВКИ» со списком конкретных замечаний и файлов.
```

---

## Единый мастер-промт для реализации всего комплекса целиком (`E01` → `E06`)

> Используйте этот промт, если хотите поручить агенту выполнить **все 6 задач (`E01`–`E06`) последовательно в одной сессии** (или в режиме `/goal`). Каждый этап завершается прогоном `dart format` + `flutter analyze` + `flutter test` и отдельным коммитом, чтобы прогресс был защищён на каждом шаге.

```text
Ты работаешь над проектом «Экономическая лаборатория» (Flutter / Android, учебный симулятор пекарни по дисциплине «Экономика организации», Республика Беларусь 2026, валюта Br).

Твоя цель — ПОЛНОСТЬЮ реализовать весь комплекс задач E01 → E06 по расширению системы показателей экономической эффективности, видов рентабельности, отдачи ресурсов, устойчивости РБ, учебной книги и сценарного анализа.

ОБЯЗАТЕЛЬНО перед началом работы прочитай:
1. AGENTS.md (все правила §1–§8, особенно §3 «Честность», §4 «Защищённые файлы», §5 «Правила кода», §6 «Проверка»).
2. docs/ECONOMIC_MODEL.md (§1, §2, §11, §12).
3. docs/EFFICIENCY_PLAN.md (весь документ).
4. docs/efficiency_content/E04_E05_book_content.md (все контрольные расчёты, тексты, формулы, мини-симуляции и 16 терминов).
5. docs/EFFICIENCY_PROMPTS.md (детальные спецификации этапов E01, E02, E03, E04, E05, E06).
6. docs/STATUS.md.

ЖЕСТКИЕ ОГРАНИЧЕНИЯ (нарушать запрещено):
1. НЕ изменяй защищённые файлы из AGENTS.md §4: `AGENTS.md`, `docs/ECONOMIC_MODEL.md`, `docs/ARCHITECTURE.md`, `docs/SCREENS.md`, `docs/BOOK.md`, `docs/book/**`, `docs/EVENTS.md`, `docs/source/**`, `mockups/**`, `test/engine/reference/**`.
2. НЕ удаляй, НЕ скипай и НЕ ослабляй существующие тесты (их сейчас 637). Единственные допустимые обновления старых тестов — обновление точных счётчиков каталога книги в `stage2_book_integrity_test.dart` (31→32 урока, 75→91 термин, 17→20 мини-симуляций) и `book_scaffold_test.dart` (75→91 термин) с обязательным отражением в отчёте.
3. НЕ меняй существующие бухгалтерские проводки, ставки налогов/взносов, формулы уже работающих функций и порядок подсистем в `Simulation.step()`.
4. В `lib/engine/` — строго чистый Dart (0 импортов `package:flutter`, `dart:io`, `dart:ui`; без `DateTime.now()`, `Random()`, таймеров; деньги только `Money`; деление на 0 и некорректные знаменатели → `FormulaResult.undefined`).
5. В `lib/features/` — 0 захардкоженных `Color(0xFF...)`, 0 экономической математики в виджетах (только вызовы `lib/engine/formulas/` и `lib/engine/reports/`), деньги через `formatMoney`, даты через `formatSimDate`/`formatSimMonthYear`, русская запятая в дробных числах, все прогнозы помечены «Прогноз · Оценка модели, не гарантия».
6. 100% обратная совместимость JSON-сериализации (`Enterprise`, `MonthlyReport`, `ForecastReport`) со старыми сохранениями.

ПОРЯДОК ВЫПОЛНЕНИЯ (строго этап за этапом, с проверками и коммитом после КАЖДОГО этапа!):

Этап 1 — `E01` (по секции E01 в `docs/EFFICIENCY_PROMPTS.md`):
- Добавить все новые чистые формулы в `costs.dart`, `labor.dart`, `working_capital.dart`, `fixed_assets.dart`, `liquidity.dart`.
- Добавить месячные счётчики по продуктам в `Enterprise` (`production_system`, `sales_system`, `day_start_system`) без нарушения детерминизма и `stateHash`.
- Реализовать полную JSON-сериализацию `MonthlyReport` (все поля `BalanceSheet` + операционные итоги месяца с fallback для старых JSON).
- Написать unit-тесты формул и `test/engine/monthly_report_serialization_test.dart`.
- Прогнать: `dart format --set-exit-if-changed lib test`, `flutter analyze`, `flutter test`.
- Обновить чеклист `E01` и сделать коммит: `E01: формулы эффективности, рентабельности и устойчивости РБ, полная сериализация MonthlyReport`.

Этап 2 — `E02` (по секции E02 в `docs/EFFICIENCY_PROMPTS.md`):
- Создать `lib/engine/reports/efficiency_report.dart` (`buildEfficiencyReport` + все 6 блоков метрик, средние остатки баланса, годовые эквиваленты, пирамида Дюпона, К1/К2/К3 РБ, ЭФР, эффективность 3 продуктов, дельта к прошлому месяцу).
- Написать комплексный тест `test/engine/efficiency_report_test.dart` (65-дневный прогон пекарни + проверка тождеств Дюпона и F080 + граничный День 0).
- Прогнать: `dart format --set-exit-if-changed lib test`, `flutter analyze`, `flutter test`.
- Обновить чеклист `E02` и сделать коммит: `E02: чистый движок отчёта эффективности efficiency_report.dart и unit-тесты`.

Этап 3 — `E03` (по секции E03 в `docs/EFFICIENCY_PROMPTS.md`):
- Добавить маршрут `AppRoutePaths.efficiency = '/analytics/efficiency'` в `lib/app/router.dart`.
- Создать `EfficiencyPage`, `DupontCard`, `ProductEfficiencyCard`.
- Обновить `AnalyticsPage` (плитка входа + операционная `ROS` по F163), `PnlReportTab` (`ROS`, `Rпрод`, `З1р`) и `BalanceReportTab` (быстрая/абсолютная ликвидность, `К2`, `D/E`).
- Написать widget-тесты `test/features/reports/efficiency_page_test.dart`.
- Прогнать: `dart format --set-exit-if-changed lib test`, `flutter analyze`, `flutter test`.
- Обновить чеклист `E03` и сделать коммит: `E03: экран Экономическая эффективность, пирамида Дюпона, анализ продуктов и расширение отчётов`.

Этап 4 — `E04` (по секции E04 в `docs/EFFICIENCY_PROMPTS.md` и `docs/efficiency_content/E04_E05_book_content.md`):
- Создать урок `8.4` (`l08_4_profitability_system.dart`), подключить в `book_sections.dart` и `lessons_catalog.dart`.
- Добавить мини-симуляцию `ms_profitability_dupont` и квиз `quiz_8_4` (5 вопросов + 2 числовые задачи `nt_8_4_dupont_roe`, `nt_8_4_productive_funds`).
- Дополнить `l04_fixed_assets.dart`, `l05_working_capital.dart`, `l06_labor_payroll.dart`, `l09_2_financial_stability.dart` без поломки существующих тестов.
- Написать `test/features/book/e04_profitability_lesson_test.dart` и обновить счётчики в `stage2_book_integrity_test.dart`.
- Прогнать: `dart format --set-exit-if-changed lib test`, `flutter analyze`, `flutter test`.
- Обновить чеклист `E04` и сделать коммит: `E04: урок 8.4 (виды рентабельности и модель Дюпона), мини-симуляция и дополнение уроков`.

Этап 5 — `E05` (по секции E05 в `docs/EFFICIENCY_PROMPTS.md` и `docs/efficiency_content/E04_E05_book_content.md`):
- Добавить мини-симуляции `ms_wc_turnover` (подключить в урок `3.1`) и `ms_resource_productivity` (подключить в урок `4.1`).
- Расширить `glossary_data.dart` с 75 до ровно 91 термина (все 16 новых терминов в строгом русском алфавитном порядке) и привязать их к урокам.
- Обновить контекстные ссылки `?` в `EfficiencyPage` (включая `8.4`).
- Обновить `stage2_book_integrity_test.dart` (32 урока, 91 термин, 20 мини-симуляций), `book_scaffold_test.dart` (91 термин) и написать `test/features/book/e05_sims_glossary_test.dart`.
- Прогнать: `dart format --set-exit-if-changed lib test`, `flutter analyze`, `flutter test`.
- Обновить чеклист `E05` и сделать коммит: `E05: мини-симуляции оборачиваемости и производительности, словарь 91 термин и ссылки ?`.

Этап 6 — `E06` (по секции E06 в `docs/EFFICIENCY_PROMPTS.md`):
- Расширить `ScenarioModifiers` (`payrollChange`, `supplierDeferralMultiplier`, `extraEquipmentLoanAmount`) и `ForecastReport` метриками эффективности с сохранением детерминизма `stateHash`.
- Добавить 3 учебных пресета в `ScenarioDefinition` / `CustomScenarioSheet` и блок метрик эффективности в `ScenarioInsightCard`.
- Написать `test/features/scenarios/e06_efficiency_scenarios_test.dart`.
- Провести финальный аудит чистоты кода (`lib/engine/` без Flutter/IO, `lib/features/` без `Color(0xFF`, защищённые файлы не тронуты).
- Прогнать финально: `dart format --set-exit-if-changed lib test`, `flutter analyze`, `flutter test`.
- Обновить `docs/STATUS.md`, `docs/EFFICIENCY_PLAN.md`, `docs/EFFICIENCY_PROMPTS.md` и сделать коммит: `E06: учебные кейсы эффективности в сценарном анализе и финальный аудит`.

Если на каком-то этапе тест падает — НЕ переходи к следующему этапу, пока не исправишь причину честно и полностью.
В конце выдай единый итоговый отчёт по шаблону AGENTS.md §8 со сводкой по всем 6 коммитам, точным выводом `dart format`, `flutter analyze` и `flutter test`, списком допущений и открытых вопросов.
```
