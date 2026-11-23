# Промты Stage 2 (полная экономическая книга) для Gemini 3.8 Flash (Antigravity)

> **Как работать с этим файлом:**
> 1. **1 задача (`B01`…`B08`) = 1 новая чистая сессия** в Antigravity. Не смешивайте две задачи в одном чате.
> 2. Выполняйте **строго по порядку `B01 → B08`** (`B01` добавляет формулы движка и разблокирует динамический показ новых уроков в `BookPage`, далее `B02`–`B07` наполняют все 22 урока, `B08` расширяет словарь, добавляет ссылки `?` и проверяет целостность всей книги).
> 3. Копируйте блок промта целиком. Все цифры и формулы уже проверены по `docs/ECONOMIC_MODEL.md` и записаны в файлах `docs/book_stage2/B02_*.md` … `B08_*.md` — не придумывайте ничего от себя.
> 4. После каждого коммита `Bxx: ...` можно запустить **Промт-ревью** (в конце файла) в новой сессии для контроля качества.
> 5. Общий чеклист и карта покрытия — в [`docs/BOOK_STAGE2_PLAN.md`](BOOK_STAGE2_PLAN.md).

---

## B01 — Новые формулы движка и динамическая разблокировка уроков в `BookPage`

```text
Ты работаешь над проектом «Экономическая лаборатория».
Твоя задача — B01 из docs/BOOK_STAGE2_PLAN.md (новые чистые формулы движка для закупок, узких мест и факторного снижения себестоимости + динамический показ уроков в BookPage).

ОБЯЗАТЕЛЬНО перед работой прочитай:
1. AGENTS.md (особенно §3 «Честность», §4 «Защищённые файлы», §5 «Правила кода»).
2. docs/ECONOMIC_MODEL.md (§11, §12).
3. docs/BOOK_STAGE2_PLAN.md (раздел B01).
4. Файлы кода:
   - lib/engine/formulas/working_capital.dart
   - lib/engine/formulas/production.dart
   - lib/engine/formulas/costs.dart
   - lib/features/book/view/book_page.dart
   - lib/content/book/lessons/lessons_catalog.dart
   - test/features/book/book_scaffold_test.dart
   - test/features/book/f07_book_test.dart

Разрешено менять ТОЛЬКО:
- lib/engine/formulas/working_capital.dart
- lib/engine/formulas/production.dart
- lib/engine/formulas/costs.dart
- lib/features/book/view/book_page.dart
- lib/content/book/lessons/lessons_catalog.dart (добавить список kAllLessons, объединяющий kAllMvpLessons и будущие уроки Stage 2, не удаляя kAllMvpLessons)
- unit-тесты в test/engine/formulas/ (НЕ трогай test/engine/reference/**)
- docs/BOOK_STAGE2_PLAN.md (только статус B01) и docs/STATUS.md.

НЕ трогай защищённые файлы из AGENTS.md §4 (docs/BOOK.md, docs/book/**, docs/ECONOMIC_MODEL.md и т.д.).

Что конкретно нужно сделать:

1. В lib/engine/formulas/working_capital.dart (чистый Dart, без flutter/dart:io, возвращать FormulaResult):
   - `/// ROP: точка заказа = (срок поставки + страховой запас) * дневной расход`
     `FormulaResult<double> reorderPoint({required double dailyConsumption, required double leadTimeDays, double safetyStockDays = 0})`
     Если dailyConsumption <= 0 || leadTimeDays < 0 || safetyStockDays < 0 -> FormulaResult.undefined(...).
   - `/// EOQ (формула Уилсона): оптимальный размер партии = sqrt(2 * D * S / H)`
     `FormulaResult<double> economicOrderQuantity({required double periodDemand, required Money orderCost, required Money holdingCostPerUnit})`
     Если periodDemand <= 0 || orderCost <= Money.zero || holdingCostPerUnit <= Money.zero -> FormulaResult.undefined(...).
     Считать через toByn() внутри sqrt(2 * D * S / H).
   - `/// CCC: продолжительность финансового цикла = DIO + DSO - DPO (в днях)`
     `FormulaResult<double> cashConversionCycleDays({required double dioDays, required double dsoDays, required double dpoDays})`
     Если dioDays < 0 || dsoDays < 0 || dpoDays < 0 -> FormulaResult.undefined(...).

2. В lib/engine/formulas/production.dart:
   - `/// Вклад (маржинальный доход) на единицу узкого ресурса = (P_без_НДС - v) / норма_ресурса`
     `FormulaResult<Money> marginPerBottleneckUnit({required Money unitPriceNet, required Money unitVariableCost, required double resourcePerUnit})`
     Если resourcePerUnit <= 0 -> FormulaResult.undefined(...). Возвращать Money.fromByn((unitPriceNet - unitVariableCost).toByn() / resourcePerUnit).
   - `/// Коэффициент использования материала = чистый расход / норма`
     `FormulaResult<double> materialUtilizationRatio({required double netWeight, required double normWeight})`
     Если normWeight <= 0 || netWeight < 0 -> FormulaResult.undefined(...).
   - `/// Доля отходов = 1 - K_им`
     `FormulaResult<double> wasteShare({required double netWeight, required double normWeight})`
   - `/// Материалоотдача = Выручка / Материальные затраты`
     `FormulaResult<double> materialProductivity({required Money revenue, required Money materialCosts})`
     Если materialCosts <= Money.zero -> FormulaResult.undefined(...).
   - `/// Материалоёмкость = Материальные затраты / Выручка`
     `FormulaResult<double> materialIntensity({required Money materialCosts, required Money revenue})`
     Если revenue <= Money.zero -> FormulaResult.undefined(...).
   - `/// Прибыльность (рентабельность) материальных затрат, % = Прибыль / МЗ * 100`
     `FormulaResult<double> returnOnMaterialCosts({required Money profit, required Money materialCosts})`
     Если materialCosts <= Money.zero -> FormulaResult.undefined(...).

3. В lib/engine/formulas/costs.dart:
   - `/// Снижение себестоимости за счёт норм и цен сырья, % = (1 - I_нр * I_ц) * d_м * 100`
     `FormulaResult<double> costReductionFromMaterialsPercent({required double normIndex, required double priceIndex, required double materialCostShare})`
     Здесь materialCostShare — доля единицы в [0..1] (если < 0 или > 1 или индексы <= 0 -> FormulaResult.undefined(...)).
   - `/// Снижение себестоимости за счёт производительности и зарплаты, % = (1 - I_зп / I_пт) * d_зп * 100`
     `FormulaResult<double> costReductionFromLaborPercent({required double wageIndex, required double productivityIndex, required double laborCostShare})`
     Если productivityIndex <= 0 || wageIndex <= 0 || laborCostShare < 0 || laborCostShare > 1 -> FormulaResult.undefined(...).
   - `/// Снижение себестоимости за счёт роста объёма (эффект масштаба), % = (1 - I_пост / I_Q) * d_пост * 100`
     `FormulaResult<double> costReductionFromVolumePercent({required double fixedCostIndex, required double volumeIndex, required double fixedCostShare})`
     Если volumeIndex <= 0 || fixedCostIndex <= 0 || fixedCostShare < 0 || fixedCostShare > 1 -> FormulaResult.undefined(...).

4. В lib/content/book/lessons/lessons_catalog.dart:
   - Сохрани `kAllMvpLessons` (для обратной совместимости).
   - Добавь `const List<Lesson> kStage2Lessons = [];` и `final List<Lesson> kAllLessons = [...kAllMvpLessons, ...kStage2Lessons];`.
   - Строй `kLessonsCatalog` и поиск `getLessonById` по `kAllLessons`.

5. В lib/features/book/view/book_page.dart:
   - Убери жёсткий `_mvpSectionIds`.
   - Определяй доступность раздела динамически:
     `final availableLessons = section.lessonIds.map((id) => kLessonsCatalog[id]).whereType<Lesson>().toList();`
     `final isAvailable = availableLessons.isNotEmpty;`
   - Используй `isAvailable` вместо `isMvp` (разделы, в которых пока 0 уроков в каталоге, всё ещё показывают бейдж «Скоро», поэтому book_scaffold_test.dart продолжит проходить!).
   - В карточке «Мой прогресс» используй `final totalLessons = kLessonsCatalog.length;` и показывай `'$readCount из $totalLessons'` и `(readCount / totalLessons).clamp(0.0, 1.0)`.
   - На кнопке словаря импортируй `kGlossaryTerms` и показывай `'Словарь (${kGlossaryTerms.length} терминов)'`.
   - Формат текста в ActionChip оставь `'${l.id.split('_').first}: ${l.title}'` (чтобы f07_book_test.dart продолжал находить 'L02').

6. Напиши unit-тесты для ВСЕХ новых формул (нормальные кейсы на цифрах «Пекарни „Успех“» + все граничные кейсы с FormulaResult.undefined).

Сначала выведи краткий план (какие файлы и тесты изменишь). Затем реализуй и ОБЯЗАТЕЛЬНО запусти:
dart format --set-exit-if-changed lib test
flutter analyze
flutter test

Сделай коммит: «B01: новые формулы движка (ROP, EOQ, CCC, узкие места, факторы) и динамическая BookPage» и выдай отчёт по шаблону AGENTS.md §8.
```

---

## B02 — Раздел 5: Производство, узкие места, порча и нормы расхода (`5.1`, `5.2`, `5.3`)

```text
Ты работаешь над проектом «Экономическая лаборатория».
Твоя задача — B02 из docs/BOOK_STAGE2_PLAN.md (Раздел 5 «Производство»: уроки 5.1, 5.2, 5.3 + 2 мини-симуляции + 3 квиза + 3 числовые задачи).

ОБЯЗАТЕЛЬНО перед работой прочитай:
1. AGENTS.md.
2. docs/ECONOMIC_MODEL.md (§11.1, §11.2, §11.4, §11.5, §11.8).
3. docs/BOOK_STAGE2_PLAN.md (раздел B02).
4. docs/book_stage2/B02_production.md — ГЛАВНЫЙ ИСТОЧНИК ТЕКСТА, ФОРМУЛ И ЦИФР ДЛЯ ЭТОЙ ЗАДАЧИ.
5. Образцы кода:
   - lib/content/book/lessons/l01_cost_price.dart
   - lib/content/book/lessons/lessons_catalog.dart
   - lib/content/book/mini_sims_catalog.dart (первые 130 строк)
   - lib/content/book/quizzes_catalog.dart (первые 130 строк и конец файла)

Разрешено создавать/менять ТОЛЬКО:
- создать lib/content/book/stage2/b02_production_lessons.dart (уроки kLesson5_1, kLesson5_2, kLesson5_3, список kB02Lessons)
- создать lib/content/book/stage2/b02_production_sims_quizzes.dart (мини-симуляции ms_bottleneck, ms_materials и квизы qz_5_1, qz_5_2, qz_5_3 + числовые задачи nt_5_1_spoilage, nt_5_2_bottleneck, nt_5_3_material_intensity)
- изменить lib/content/book/lessons/lessons_catalog.dart (подключить kB02Lessons в kStage2Lessons)
- изменить lib/content/book/mini_sims_catalog.dart (добавить ...kB02MiniSims в kMiniSimsCatalog)
- изменить lib/content/book/quizzes_catalog.dart (добавить ...kB02Quizzes в kQuizzesCatalog)
- добавить тесты в test/features/book/b02_production_book_test.dart
- обновить docs/BOOK_STAGE2_PLAN.md (статус B02) и docs/STATUS.md.

НЕ трогай защищённые файлы из AGENTS.md §4.

Требования к реализации:
1. Создай 3 полных урока (`id: '5.1'`, `'5.2'`, `'5.3'`, `sectionId: 'sec_05'`, `isMvp: false`) строго по docs/book_stage2/B02_production.md.
   Каждый урок обязан содержать блоки: TextBlock, DefinitionBlock, FormulaBlock (с валидным LaTeX для flutter_math_fork), ExampleBlock (с точными цифрами пекарни из B02_production.md), WhyBlock, MistakesBlock, AdviceBlock, MiniSimBlock (для 5.2 -> ms_bottleneck, для 5.3 -> ms_materials), QuizBlock (`qz_5_1`, `qz_5_2`, `qz_5_3`).
2. Мини-симуляции `ms_bottleneck` и `ms_materials` обязаны вызывать формулы из `lib/engine/formulas/production.dart` (`capacityUtilizationRate`, `marginPerBottleneckUnit`, `materialProductivity`, `materialIntensity`, `returnOnMaterialCosts`), НИКАКОЙ «экономики на коленке» в UI!
3. Числовые задачи (`nt_5_1_spoilage`, `nt_5_2_bottleneck`, `nt_5_3_material_intensity`) обязаны использовать детерминированный `Rng` и формулы из `lib/engine/formulas/` с пошаговым разбором `solutionSteps`.
4. В тесте `test/features/book/b02_production_book_test.dart` проверь:
   - `getLessonById('5.1')`, `getLessonById('5.2')`, `getLessonById('5.3')` возвращают уроки;
   - все 3 урока рендерятся в `LessonTheoryPage` без ошибок;
   - мини-симуляции `ms_bottleneck` и `ms_materials` корректно считают на дефолтных входах (проверь конкретные числа: загрузка печи ≈ 67,8%, загрузка пекарей ≈ 79,1%, вклад батона ≈ 1,10 Br/мин, материалоотдача ≈ 3,49);
   - все 3 числовые задачи инстанциируются через `Rng(42)` без ошибок.

Запусти проверки:
dart format --set-exit-if-changed lib test
flutter analyze
flutter test

Сделай коммит: «B02: Раздел 5 Производство (уроки 5.1–5.3, мини-симуляции узких мест и сырья, тесты)» и выдай отчёт по шаблону AGENTS.md §8.
```

---

## B03 — Раздел 3: Оборотные средства и управление закупками (`3.1`, `3.3`)

```text
Ты работаешь над проектом «Экономическая лаборатория».
Твоя задача — B03 из docs/BOOK_STAGE2_PLAN.md (Раздел 3 «Оборотные средства и закупки»: уроки 3.1, 3.3 + мини-симуляция ROP/EOQ + квизы + числовые задачи).

ОБЯЗАТЕЛЬНО перед работой прочитай:
1. AGENTS.md.
2. docs/ECONOMIC_MODEL.md (§11.2, §11.3, §11.7).
3. docs/BOOK_STAGE2_PLAN.md (раздел B03).
4. docs/book_stage2/B03_purchasing.md — ГЛАВНЫЙ ИСТОЧНИК ТЕКСТА, ФОРМУЛ И ЦИФР.
5. Созданные в B02 файлы stage2/ как образец структуры.

Разрешено создавать/менять ТОЛЬКО:
- создать lib/content/book/stage2/b03_purchasing_lessons.dart (kLesson3_1, kLesson3_3, kB03Lessons)
- создать lib/content/book/stage2/b03_purchasing_sims_quizzes.dart (ms_purchasing_rop_eoq, qz_3_1, qz_3_3, nt_3_3_rop, nt_3_3_eoq, nt_3_3_ccc)
- изменить lib/content/book/lessons/lessons_catalog.dart
- изменить lib/content/book/mini_sims_catalog.dart
- изменить lib/content/book/quizzes_catalog.dart
- создать test/features/book/b03_purchasing_book_test.dart
- обновить docs/BOOK_STAGE2_PLAN.md (статус B03) и docs/STATUS.md.

НЕ трогай защищённые файлы из AGENTS.md §4.

Требования:
1. Уроки `id: '3.1'` и `id: '3.3'` (`sectionId: 'sec_03'`, `isMvp: false`) строго по docs/book_stage2/B03_purchasing.md.
   Обязательно включи практический чек-лист Дня 1 (упаковка: старт 2 000 шт., расход 650 шт/день, доставка 3 дня -> ROP 3 250 шт., нужно заказывать в День 1; мука ROP 381,5 кг; масло — предоплата 396 Br).
2. Мини-симуляция `ms_purchasing_rop_eoq` обязана вызывать `reorderPoint` и `economicOrderQuantity` из `lib/engine/formulas/working_capital.dart`.
3. Числовые задачи `nt_3_3_rop`, `nt_3_3_eoq`, `nt_3_3_ccc` обязаны вызывать `reorderPoint`, `economicOrderQuantity`, `cashConversionCycleDays`.
4. В тесте `test/features/book/b03_purchasing_book_test.dart` проверь:
   - загрузку и рендер уроков 3.1 и 3.3;
   - расчёт `ms_purchasing_rop_eoq` на дефолтных данных муки (ROP ≈ 381,6 кг, EOQ ≈ 756 кг);
   - инстанциацию `nt_3_3_rop`, `nt_3_3_eoq`, `nt_3_3_ccc` через `Rng(42)`.

Запусти проверки:
dart format --set-exit-if-changed lib test
flutter analyze
flutter test

Сделай коммит: «B03: Раздел 3 Закупки и ОбС (уроки 3.1, 3.3, мини-симуляция ROP/EOQ, тесты)» и выдай отчёт по шаблону AGENTS.md §8.
```

---

## B04 — Разделы 6–7: Затраты, директ-костинг, калькуляция и ценообразование (`6.1`, `6.3`, `7.1`)

```text
Ты работаешь над проектом «Экономическая лаборатория».
Твоя задача — B04 из docs/BOOK_STAGE2_PLAN.md (Разделы 6–7: уроки 6.1, 6.3, 7.1 + 2 мини-симуляции + 3 квиза + числовые задачи).

ОБЯЗАТЕЛЬНО перед работой прочитай:
1. AGENTS.md.
2. docs/ECONOMIC_MODEL.md (§3, §11.1, §11.2, §11.8, §12).
3. docs/BOOK_STAGE2_PLAN.md (раздел B04 и §1 «исправленные ошибки»).
4. docs/book_stage2/B04_pricing_costs.md — ГЛАВНЫЙ ИСТОЧНИК ТЕКСТА, ФОРМУЛ И ЦИФР.

Разрешено создавать/менять ТОЛЬКО:
- создать lib/content/book/stage2/b04_pricing_costs_lessons.dart (kLesson6_1, kLesson6_3, kLesson7_1, kB04Lessons)
- создать lib/content/book/stage2/b04_pricing_costs_sims_quizzes.dart (ms_pricing_markup, ms_cost_factors, qz_6_1, qz_6_3, qz_7_1, nt_6_3_cost_reduction, nt_7_1_vat_markup)
- изменить lib/content/book/lessons/lessons_catalog.dart
- изменить lib/content/book/mini_sims_catalog.dart
- изменить lib/content/book/quizzes_catalog.dart
- создать test/features/book/b04_pricing_costs_book_test.dart
- обновить docs/BOOK_STAGE2_PLAN.md (статус B04) и docs/STATUS.md.

НЕ трогай защищённые файлы из AGENTS.md §4.

Требования:
1. Уроки `6.1` (`sec_06`), `6.3` (`sec_06`), `7.1` (`sec_07`) строго по docs/book_stage2/B04_pricing_costs.md.
   Обрати внимание на исправленные ошибки:
   - текущие затраты ≠ постоянные затраты;
   - в факторной формуле снижения себестоимости доля затрат `d` — в долях единицы (умножаем на 100 один раз);
   - выделение НДС 10% = `× 10/110` (через `Money.vatFromGross(1000)`), 20% = `× 20/120` (через `Money.vatFromGross(2000)`).
2. Мини-симуляция `ms_pricing_markup` использует `costPlusPrice`, `Money.vatOnNet`, `Money.vatFromGross`.
   Мини-симуляция `ms_cost_factors` использует `costReductionFromMaterialsPercent`, `costReductionFromLaborPercent`.
3. Числовые задачи `nt_6_3_cost_reduction` и `nt_7_1_vat_markup` используют формулы движка.
4. В тесте `test/features/book/b04_pricing_costs_book_test.dart` проверь рендер всех 3 уроков, выходы обеих мини-симуляций (включая проверку: цена 2,10 Br с НДС 10% -> НДС 0,19 Br, без НДС 1,91 Br) и инстанциацию числовых задач.

Запусти проверки:
dart format --set-exit-if-changed lib test
flutter analyze
flutter test

Сделай коммит: «B04: Разделы 6–7 Затраты, калькуляция и ценообразование (уроки 6.1, 6.3, 7.1, симуляции, тесты)» и выдай отчёт по шаблону AGENTS.md §8.
```

---

## B05 — Разделы 8–10: Налоги РБ 2026, Баланс/ДДС/Двойная запись и Кредиты (`8.3`, `9.2`, `10.2`)

```text
Ты работаешь над проектом «Экономическая лаборатория».
Твоя задача — B05 из docs/BOOK_STAGE2_PLAN.md (Разделы 8–10: уроки 8.3, 9.2, 10.2 + мини-симуляция аннуитета + квизы + числовые задачи).

ОБЯЗАТЕЛЬНО перед работой прочитай:
1. AGENTS.md.
2. docs/ECONOMIC_MODEL.md (§1–§8, §11.7, §11.8).
3. docs/BOOK_STAGE2_PLAN.md (раздел B05).
4. docs/book_stage2/B05_taxes_finance_accounting.md — ГЛАВНЫЙ ИСТОЧНИК ТЕКСТА, ФОРМУЛ И ЦИФР.

Разрешено создавать/менять ТОЛЬКО:
- создать lib/content/book/stage2/b05_taxes_finance_lessons.dart (kLesson8_3, kLesson9_2, kLesson10_2, kB05Lessons)
- создать lib/content/book/stage2/b05_taxes_finance_sims_quizzes.dart (ms_loan_annuity, qz_8_3, qz_9_2, qz_10_2, nt_8_3_vat_payable, nt_9_2_autonomy, nt_10_2_annuity)
- изменить lib/content/book/lessons/lessons_catalog.dart
- изменить lib/content/book/mini_sims_catalog.dart
- изменить lib/content/book/quizzes_catalog.dart
- создать test/features/book/b05_taxes_finance_book_test.dart
- обновить docs/BOOK_STAGE2_PLAN.md (статус B05) и docs/STATUS.md.

НЕ трогай защищённые файлы из AGENTS.md §4.

Требования:
1. Уроки `8.3` (`sec_08`), `9.2` (`sec_09`), `10.2` (`sec_10`) строго по docs/book_stage2/B05_taxes_finance_accounting.md.
   Все ставки и сроки — строго РБ 2026: НДС 10%/20% с вычетом по сч. 18, налог на прибыль 20% + перенос убытков, уплата 22-го числа после квартала, пеня 1/360 ставки рефинансирования (9,25%), кредит 30 000 Br / 14% / 36 мес / аннуитет 1 025,33 Br, овердрафт 10 000 Br / 16%.
2. Мини-симуляция `ms_loan_annuity` обязана использовать `monthlyAnnuityPayment` и `annuityLoanSchedule` из `lib/engine/formulas/investments.dart`.
3. Числовые задачи: `nt_8_3_vat_payable`, `nt_9_2_autonomy` (через `autonomyRatio`), `nt_10_2_annuity` (через `monthlyAnnuityPayment`).
4. В тесте `test/features/book/b05_taxes_finance_book_test.dart` проверь рендер всех 3 уроков, выходы `ms_loan_annuity` на стартовом кредите пекарни (30 000 Br, 14%, 36 мес -> аннуитет 1 025,33 Br ± 0,02 Br) и инстанциацию числовых задач.

Запусти проверки:
dart format --set-exit-if-changed lib test
flutter analyze
flutter test

Сделай коммит: «B05: Разделы 8–10 Налоги РБ 2026, баланс/ДДС и кредиты (уроки 8.3, 9.2, 10.2, симуляция аннуитета)» и выдай отчёт по шаблону AGENTS.md §8.
```

---

## B06 — Разделы 1, 2, 4: Основы организации, ОС/ТО и Персонал (`1.1`, `1.2`, `1.3`, `2.1`, `2.3`, `4.1`)

```text
Ты работаешь над проектом «Экономическая лаборатория».
Твоя задача — B06 из docs/BOOK_STAGE2_PLAN.md (Разделы 1, 2, 4: 6 уроков 1.1, 1.2, 1.3, 2.1, 2.3, 4.1 + мини-симуляция планового ТО + квизы + 2 числовые задачи).

ОБЯЗАТЕЛЬНО перед работой прочитай:
1. AGENTS.md.
2. docs/ECONOMIC_MODEL.md (§11.4, §11.5, §11.6).
3. docs/BOOK_STAGE2_PLAN.md (раздел B06 и §1 «исправленные ошибки»).
4. docs/book_stage2/B06_basics_assets_staff.md — ГЛАВНЫЙ ИСТОЧНИК ТЕКСТА, ФОРМУЛ И ЦИФР.

Разрешено создавать/менять ТОЛЬКО:
- создать lib/content/book/stage2/b06_basics_assets_staff_lessons.dart (kLesson1_1, kLesson1_2, kLesson1_3, kLesson2_1, kLesson2_3, kLesson4_1, kB06Lessons)
- создать lib/content/book/stage2/b06_basics_assets_staff_sims_quizzes.dart (ms_equipment_to, qz_1_1, qz_1_2, qz_1_3, qz_2_1, qz_2_3, qz_4_1, nt_2_3_utilization, nt_4_1_turnover)
- изменить lib/content/book/lessons/lessons_catalog.dart
- изменить lib/content/book/mini_sims_catalog.dart
- изменить lib/content/book/quizzes_catalog.dart
- создать test/features/book/b06_basics_assets_staff_book_test.dart
- обновить docs/BOOK_STAGE2_PLAN.md (статус B06) и docs/STATUS.md.

НЕ трогай защищённые файлы из AGENTS.md §4.

Требования:
1. Создай 6 уроков (`1.1`, `1.2`, `1.3` в `sec_01`; `2.1`, `2.3` в `sec_02`; `4.1` в `sec_04`) строго по docs/book_stage2/B06_basics_assets_staff.md.
   Обрати внимание на исправленные ошибки:
   - SWOT: O и T — внешняя среда, S и W — внутренняя;
   - реконструкция ОС относится к ПОЛНОМУ обновлению;
   - НЕ упоминать устаревшие 27-разрядную ЕТС и МПБ как действующее право РБ;
   - полная цена работника = Оклад × 1,346 (ФСЗН 34% + Белгосстрах 0,6%).
2. Мини-симуляция `ms_equipment_to` рассчитывает годовую цену ТО, ущерб одной поломки и матожидание потерь без ТО (с использованием `Money`).
3. Числовые задачи: `nt_2_3_utilization` (расчёт `K_э`, `K_и`, `K_инт`), `nt_4_1_turnover` (через `hiringRatio` и `churnRate` из `lib/engine/formulas/labor.dart`).
4. В тесте `test/features/book/b06_basics_assets_staff_book_test.dart` проверь все 6 уроков, мини-симуляцию `ms_equipment_to` и числовые задачи.
   Примечание: разделы 11 и 12 пока остаются без уроков, поэтому бейдж «Скоро» в BookPage ещё отображается и `book_scaffold_test.dart` проходит без правок.

Запусти проверки:
dart format --set-exit-if-changed lib test
flutter analyze
flutter test

Сделай коммит: «B06: Разделы 1, 2, 4 Основы организации, ОС/ТО и персонал (6 уроков, симуляция ТО, тесты)» и выдай отчёт по шаблону AGENTS.md §8.
```

---

## B07 — Разделы 11–12: Риски, антикризис и экономический анализ (`11.1`, `11.2`, `12.1`, `12.2`, `12.3`)

```text
Ты работаешь над проектом «Экономическая лаборатория».
Твоя задача — B07 из docs/BOOK_STAGE2_PLAN.md (Разделы 11–12: 5 уроков 11.1, 11.2, 12.1, 12.2, 12.3 + мини-симуляция стресс-теста + квизы + 2 числовые задачи).

ОБЯЗАТЕЛЬНО перед работой прочитай:
1. AGENTS.md.
2. docs/ECONOMIC_MODEL.md (§9, §11.8).
3. docs/BOOK_STAGE2_PLAN.md (раздел B07).
4. docs/book_stage2/B07_risks_analysis.md — ГЛАВНЫЙ ИСТОЧНИК ТЕКСТА, ФОРМУЛ И ЦИФР.
5. test/features/book/book_scaffold_test.dart (строки 90–105).

Разрешено создавать/менять ТОЛЬКО:
- создать lib/content/book/stage2/b07_risks_analysis_lessons.dart (kLesson11_1, kLesson11_2, kLesson12_1, kLesson12_2, kLesson12_3, kB07Lessons)
- создать lib/content/book/stage2/b07_risks_analysis_sims_quizzes.dart (ms_scenario_whatif, qz_11_1, qz_11_2, qz_12_1, qz_12_2, qz_12_3, nt_12_1_index, nt_12_2_factor_profit)
- изменить lib/content/book/lessons/lessons_catalog.dart
- изменить lib/content/book/mini_sims_catalog.dart
- изменить lib/content/book/quizzes_catalog.dart
- обновить test/features/book/book_scaffold_test.dart (ТОЛЬКО проверка бейджа «Скоро» на строке 102 — см. ниже)
- создать test/features/book/b07_risks_analysis_book_test.dart
- обновить docs/BOOK_STAGE2_PLAN.md (статус B07) и docs/STATUS.md.

НЕ трогай защищённые файлы из AGENTS.md §4.

Требования:
1. Создай 5 уроков (`11.1`, `11.2` в `sec_11`; `12.1`, `12.2`, `12.3` в `sec_12`) строго по docs/book_stage2/B07_risks_analysis.md.
   В уроке `11.2` обязательно используй актуальный Закон РБ от 13.12.2022 № 227-З «Об урегулировании неплатёжеспособности» (санация / ликвидационное производство).
   В уроке `12.3` обязательно укажи пометку «Прогноз · Оценка модели, не гарантия».
2. Мини-симуляция `ms_scenario_whatif` считает стресс-тест на базе месячных данных пекарни (выручка 36 535 Br, переменные 10 937 Br, постоянные 21 911 Br, ФОТ+взносы 15 344 Br) через `Money` и показывает новую выручку, МД, операционную прибыль и изменение прибыли в %.
3. Числовые задачи: `nt_12_1_index` (через `growthRate` и `increaseRate` из `lib/engine/formulas/pricing.dart`), `nt_12_2_factor_profit` (метод цепных подстановок с проверкой баланса `ΔВ_Q + ΔВ_P == ΔВ`).
4. После добавления уроков разделов 11 и 12 ВСЕ 12 разделов книги (и все 31 урок!) становятся доступными — бейдж «Скоро» больше нигде не отображается.
   В `test/features/book/book_scaffold_test.dart` замени устаревшую MVP-проверку `expect(find.text('Скоро'), findsWidgets);` на `expect(find.text('Скоро'), findsNothing);` (все 12 разделов открыты) и явно укажи это в отчёте!
5. В тесте `test/features/book/b07_risks_analysis_book_test.dart` проверь все 5 уроков, мини-симуляцию `ms_scenario_whatif` и обе числовые задачи.

Запусти проверки:
dart format --set-exit-if-changed lib test
flutter analyze
flutter test

Сделай коммит: «B07: Разделы 11–12 Риски, антикризис и анализ (5 уроков, симуляция what-if, все 12 разделов открыты)» и выдай отчёт по шаблону AGENTS.md §8.
```

---

## B08 — Словарь (+36 терминов), контекстные ссылки `?` в UI и полный аудит целостности Stage 2

```text
Ты работаешь над проектом «Экономическая лаборатория».
Твоя задача — B08 из docs/BOOK_STAGE2_PLAN.md (расширение словаря, контекстные кнопки помощи «?» со всех ключевых экранов в уроки и полный регрессионный тест целостности всей книги).

ОБЯЗАТЕЛЬНО перед работой прочитай:
1. AGENTS.md.
2. docs/BOOK_STAGE2_PLAN.md (раздел B08).
3. docs/book_stage2/B08_glossary_and_links.md — СПИСОК ТЕРМИНОВ И КОНТЕКСТНЫХ ССЫЛОК.
4. Файлы кода:
   - lib/content/book/glossary_data.dart
   - test/features/book/book_scaffold_test.dart (проверка количества терминов)
   - экраны в lib/features/management/, lib/features/finance/, lib/features/analysis/ (чтобы найти точные пути для кнопок «?»).

Разрешено менять ТОЛЬКО:
- lib/content/book/glossary_data.dart
- экраны UI из таблицы B08_glossary_and_links.md (ТОЛЬКО добавление аккуратных кнопок-ссылок `?` на уроки книги, без изменения бизнес-логики и существующих ключей!)
- test/features/book/book_scaffold_test.dart (обновить проверку количества терминов с 39 на актуальное число и явно указать в отчёте)
- создать test/features/book/stage2_book_integrity_test.dart
- обновить docs/BOOK_STAGE2_PLAN.md (статус B08) и docs/STATUS.md.

НЕ трогай защищённые файлы из AGENTS.md §4.

Что конкретно сделать:

1. Расширь `lib/content/book/glossary_data.dart`:
   - Сохрани все 39 исходных терминов (не меняя их `id` и текст).
   - Добавь все 36 новых терминов из `docs/book_stage2/B08_glossary_and_links.md`, плюс любые дополнительные `glossaryTermIds`, которые используются в уроках `B02`–`B07`, если их ещё нет в списке (чтобы НИ ОДИН урок не имел битой ссылки на словарь!).
   - Убедись, что все термины имеют уникальные `id`, отсортированы по алфавиту по полю `term` (на русском) и ссылаются на реальные `lessonId`.

2. Добавь компактные кнопки помощи `?` (`IconButton(icon: const Icon(Icons.help_outline_rounded, size: 20), ...)` с `context.go('/book/lesson?id=...')`) на экраны из таблицы `docs/book_stage2/B08_glossary_and_links.md`:
   - Производство -> урок `5.2`
   - Закупки -> урок `3.3`
   - Цены -> урок `7.1`
   - Финансы (налоги / баланс / кредиты) -> `8.3` / `9.2` / `10.2`
   - Сценарный анализ -> `12.3`
   - Антикризисные меры -> `11.2`
   Используй цвета только из `AppColors` (никаких хардкодных `Color(0xFF...)`).

3. Создай комплексный тест целостности `test/features/book/stage2_book_integrity_test.dart`, проверяющий:
   - Все 12 разделов `kBookSections` содержат 31 `lessonId`, и КАЖДЫЙ из 31 присутствует в `kLessonsCatalog` и открывается через `getLessonById`.
   - У каждого из 31 урока есть непустые `title`, `goal`, `blocks`, а также минимум `TextBlock`, `DefinitionBlock`, `ExampleBlock`, `MistakesBlock`, `AdviceBlock`.
   - У каждого урока все `relatedLessonIds` существуют в `kLessonsCatalog` (через `getLessonById`).
   - У каждого урока все `glossaryTermIds` существуют в `kGlossaryTerms`.
   - Все `MiniSimBlock.miniSimId` существуют в `kMiniSimsCatalog`, и КАЖДАЯ мини-симуляция в `kMiniSimsCatalog` успешно вычисляется на своих дефолтных входах без исключений.
   - Все `QuizBlock.quizId` существуют в `kQuizzesCatalog`, у каждого вопроса `0 <= correctIndex < options.length`, и КАЖДАЯ числовая задача `NumericTaskDefinition` успешно инстанциируется через `Rng(123)` без исключений.
   - Каждый термин из `kGlossaryTerms` имеет уникальный `id` и ссылается на существующий `lessonId` (через `getLessonById`).

Запусти проверки:
dart format --set-exit-if-changed lib test
flutter analyze
flutter test

Сделай коммит: «B08: словарь (+36 терминов), контекстные ссылки ? и полный тест целостности Stage 2» и выдай отчёт по шаблону AGENTS.md §8.
```

---

## Промт-ревью (запускать в новой сессии после каждого `Bxx`)

```text
Ты проводишь строгий код-ревью последнего коммита Stage 2 (задачи Bxx) в проекте «Экономическая лаборатория».

ОБЯЗАТЕЛЬНО прочитай:
1. AGENTS.md (особенно §3 «Честность», §4 «Защищённые файлы», §5 «Правила кода»).
2. docs/BOOK_STAGE2_PLAN.md (§1 «Контроль качества теории» и соответствующий раздел Bxx).
3. Выполни `git show --stat HEAD` и `git diff HEAD~1..HEAD`.

Проверь по чеклисту:
1. Защищённые файлы из AGENTS.md §4 (docs/ECONOMIC_MODEL.md, docs/BOOK.md, docs/book/**, docs/EVENTS.md, test/engine/reference/**) НЕ затронуты.
2. В lib/engine/ нет импортов flutter/dart:io, нет DateTime.now()/Random(), деньги только в Money, все деления на ноль возвращают FormulaResult.undefined.
3. В текстах и формулах Stage 2 нет ни одной из 9 исправленных ошибок учебников (PI = PV/I0, знак относительного высвобождения ОбС, текущие ≠ постоянные, доля `d` в факторном снижении без двойного ×100, SWOT O/T = внешняя среда, реконструкция = полное обновление, актуальные ставки РБ 2026: НДС 10/20%, прибыль 20%, ФСЗН 34%+1%, БГС 0,6%, МЗП 858 Br, реф. ставка 9,25%, Закон № 227-З).
4. Все числовые примеры совпадают с пресетом «Пекарня „Успех“» из docs/ECONOMIC_MODEL.md §11.
5. Ни один старый тест не ослаблен и не удалён безосновательно; `dart format --set-exit-if-changed lib test`, `flutter analyze`, `flutter test` проходят с 0 ошибок.

Выдай краткий вердикт: ПРИНЯТО или НУЖНЫ ПРАВКИ (со списком конкретных строк и файлов).
```
