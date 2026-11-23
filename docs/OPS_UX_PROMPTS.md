# План и промты UX-улучшений управления (`U01`–`U04`) для Gemini 3.8 Flash (Antigravity)

> **Цель:** сделать управление закупками, персоналом, производством и оборудованием полностью прозрачным и интерактивным:
> 1. Гибкая настройка поставок по каждому материалу (`Вручную` / `Авто по точке заказа ROP` / `По графику каждые N дней`) + **14-дневный календарь просадки сырья** + видимость заказов в пути.
> 2. **Шахматка смен персонала (`2/2` и `5/2`)**, прогноз простоя и потерь маржи до увольнения сотрудника + отображение кандидатов, ожидающих выхода (`pendingHires`).
> 3. Предупреждение о сырьевом узком месте на вкладке «Производство» и отображение последствий/риска поломки на вкладке «Оборудование».
>
> **Архитектурный принцип:** 100% обратная совместимость с [`docs/ECONOMIC_MODEL.md`](ECONOMIC_MODEL.md), старыми сохранениями и всеми 616 существующими тестами (включая эталонные `test/engine/reference/**`). По сменам персонала используется **Вариант А** (формула `ResourcesSystem` не ломается, а шахматка смен и точный прогноз просадки считаются чистым хелпером и показываются в UI).
>
> **Как работать:** `1 задача (U01…U04) = 1 новая чистая сессия` в Antigravity, строго по порядку `U01 → U04`. После каждой задачи можно запустить **Промт-ревью** в конце файла.

---

## Чеклист задач

- [x] `U01` — Модель `SupplyRule`, решение `SetSupplyRule`, обновление `DayStartSystem` и чистый движок 14-дневного прогноза просадки сырья (`supply_forecast.dart`)
- [x] `U02` — UI вкладки «Закупки»: 14-дневный календарь просадки, блок «Заказы в пути», диалог настройки поставок `SupplyRuleSheet` и исправления `OrderSheet`
- [ ] `U03` — Персонал: чистый расчёт смен/увольнения (`staff_shift_forecast.dart`), шахматка смен на 14 дней, блок «Ожидают выхода» в `StaffTab` и прогноз простоя/маржи в `FireEmployeeSheet`
- [ ] `U04` — «Слепые зоны» производства и оборудования: индикатор сырьевого узкого места в `ProductionTab`, роли и риск поломки в `EquipmentTab`

---

## U01 — Движок: гибкие правила поставок (`SupplyRule`) и 14-дневный прогноз просадки сырья

```text
Ты работаешь над проектом «Экономическая лаборатория».
Твоя задача — U01 из docs/OPS_UX_PROMPTS.md (гибкие правила поставок сырья SupplyRule + чистый 14-дневный прогноз просадки сырья в lib/engine/).

ОБЯЗАТЕЛЬНО перед работой прочитай:
1. AGENTS.md (особенно §3 «Честность», §4 «Защищённые файлы», §5 «Правила кода» — движок чистый Dart без flutter/dart:io, без DateTime.now()/Random()).
2. docs/ECONOMIC_MODEL.md (§8, §11.2, §11.3).
3. Файлы кода:
   - lib/engine/model/enterprise.dart (поля orders, isAutoOrderEnabled, orderMaterial, toJson/fromJson)
   - lib/engine/model/material_order.dart
   - lib/engine/systems/day_start_system.dart
   - lib/engine/decisions/decision.dart
   - lib/engine/decisions/decision_applier.dart
   - lib/features/reports/view/decision_history_page.dart (и все места со switch по Decision — найди через поиск по ToggleAutoOrder!)

Разрешено создавать/менять ТОЛЬКО:
- создать lib/engine/model/supply_rule.dart
- создать lib/engine/reports/supply_forecast.dart
- изменить lib/engine/model/enterprise.dart (добавить supplyRules с полной JSON-сериализацией и обратной совместимостью!)
- изменить lib/engine/decisions/decision.dart (добавить SetSupplyRule extends Decision)
- изменить lib/engine/decisions/decision_applier.dart (обработка SetSupplyRule)
- изменить lib/engine/systems/day_start_system.dart (учёт SupplyRule при полном сохранении дефолтного поведения)
- обновить исчерпывающие switch (Decision) в lib/features/ (например decision_history_page.dart, decision_detail_page.dart, если есть), чтобы проект компилировался с 0 ошибок
- создать test/engine/supply_rules_forecast_test.dart
- обновить docs/OPS_UX_PROMPTS.md (статус U01) и docs/STATUS.md.

НЕ трогай защищённые файлы из AGENTS.md §4 (docs/ECONOMIC_MODEL.md, test/engine/reference/** и др.).

Что конкретно нужно сделать:

1. Создай `lib/engine/model/supply_rule.dart` (чистый Dart):
   - `enum SupplyMode { autoRop, scheduled, manual }`
   - `class SupplyRule`:
     - `final String materialId;`
     - `final SupplyMode mode;`
     - `final int safetyDays;` (по умолчанию `2`, диапазон `0..10` — для `autoRop`)
     - `final int targetDays;` (по умолчанию `7`, диапазон `2..21` — для `autoRop`, если `orderQuantity == null`)
     - `final double? orderQuantity;` (если задано — фиксированный размер партии заказа, не меньше `minBatch`)
     - `final int intervalDays;` (по умолчанию `5`, диапазон `1..30` — для `scheduled`)
     - `final int? lastScheduledOrderDayIndex;` (день последнего планового заказа для `scheduled`)
     - методы `copyWith`, `toJson`, `factory SupplyRule.fromJson`, `==`, `hashCode`.

2. В `lib/engine/model/enterprise.dart`:
   - Добавь поле `final Map<String, SupplyRule> supplyRules;` (по умолчанию пустой словарь `{}`).
   - В `toJson()` сериализуй `'supplyRules': supplyRules.map((k, v) => MapEntry(k, v.toJson()))`.
   - В `fromJson()` читай безопасно: если ключа `'supplyRules'` нет в старом сохранении — подставляй `{}` (100% обратная совместимость!).
   - В методе `effectiveSupplyRule(String materialId)`:
     - Если в `supplyRules` есть правило для `materialId` — возвращай его.
     - Иначе: если `isAutoOrderEnabled == true`, возвращай дефолтный `SupplyRule(materialId: materialId, mode: SupplyMode.autoRop, safetyDays: 2, targetDays: 7)`.
     - Иначе (`isAutoOrderEnabled == false`) — возвращай `SupplyRule(materialId: materialId, mode: SupplyMode.manual)`.

3. В `lib/engine/decisions/decision.dart` и `decision_applier.dart`:
   - Добавь `class SetSupplyRule extends Decision` с полями `date` и `SupplyRule rule` (плюс `toJson` / `fromJson`, case `'SetSupplyRule'` в `Decision.fromJson`).
   - В `DecisionApplier.apply`: добавь `case final SetSupplyRule setRule:` → записывает `enterprise.supplyRules[setRule.rule.materialId] = setRule.rule;`.
   - Примечание по `ToggleAutoOrder`: когда пользователь переключает глобальный `ToggleAutoOrder(isEnabled: false)`, не затирай уже явно настроенные правила или, наоборот, — если `isEnabled == false`, очисти только правила с `mode == SupplyMode.autoRop`? ЛУЧШЕ и понятнее так:
     - `ToggleAutoOrder(isEnabled: false)` устанавливает `enterprise.isAutoOrderEnabled = false` и сбрасывает `supplyRules` (чтобы глобальное выключение автопоставки реально выключало все автозаказы!), а дальше пользователь может включить точечные правила через `SetSupplyRule` на нужные материалы!
     - `ToggleAutoOrder(isEnabled: true)` устанавливает `enterprise.isAutoOrderEnabled = true` и убирает правила `manual` (или очищает `supplyRules`, если хочешь единый сброс, либо оставляет кастомные `autoRop`/`scheduled`). Сделай прозрачно и задокументируй в doc-комментарии:
       - `ToggleAutoOrder(isEnabled: false)`: `enterprise.isAutoOrderEnabled = false; enterprise.supplyRules.removeWhere((_, r) => r.mode != SupplyMode.manual);`
       - `ToggleAutoOrder(isEnabled: true)`: `enterprise.isAutoOrderEnabled = true; enterprise.supplyRules.removeWhere((_, r) => r.mode == SupplyMode.manual);`
   - Обнови все `switch (decision)` в `lib/features/` (например в `decision_history_page.dart`), добавив читаемое русское описание для `SetSupplyRule` (например: «Настройка поставок: мука (по графику раз в 5 дн.)»).

4. В `lib/engine/systems/day_start_system.dart`:
   - Замени `if (enterprise.isAutoOrderEnabled) { _checkAutoOrders(enterprise); }` на `_processSupplyRules(enterprise, dayIndex)`.
   - Для каждого материала из `enterprise.preset.materials`:
     - Возьми `final rule = enterprise.effectiveSupplyRule(material.id);`.
     - Если `rule.mode == SupplyMode.manual` → пропусти.
     - Посчитай `dailyConsumption` (точно так же, как раньше, по `productionPlan`, + не меняй формулу для дефолта!).
     - Если `rule.mode == SupplyMode.autoRop`:
       - `rop = (material.deliveryDays + rule.safetyDays) * dailyConsumption`
       - `totalAvailable = currentStock + onOrder`
       - Если `totalAvailable <= rop`:
         - Если `rule.orderQuantity != null`: `orderQty = math.max(material.minBatch, rule.orderQuantity!)`
         - Иначе: `targetStock = rule.targetDays * dailyConsumption; deficit = targetStock - totalAvailable; orderQty = deficit > material.minBatch ? deficit : material.minBatch;`
         - `orderQty = (orderQty * 10).round() / 10.0;`
         - `enterprise.orderMaterial(materialId: material.id, quantity: orderQty);`
       - **ВАЖНО:** при дефолтном `isAutoOrderEnabled == true` и пустом `supplyRules` математика и порядок вызовов должны быть на 100% ПОБИТОВО идентичны старому `_checkAutoOrders`, чтобы НИ ОДИН существующий тест детерминизма или эталона не изменил `stateHash`!
     - Если `rule.mode == SupplyMode.scheduled`:
       - Проверь, пора ли заказывать: `lastDay == null || (dayIndex - lastDay) >= rule.intervalDays`.
       - Если пора: `orderQty = math.max(material.minBatch, rule.orderQuantity ?? material.minBatch)`, округлить до `0.1`, вызвать `enterprise.orderMaterial(...)` и обновить `enterprise.supplyRules[material.id] = rule.copyWith(lastScheduledOrderDayIndex: dayIndex)`.

5. Создай чистый хелпер `lib/engine/reports/supply_forecast.dart` (чистый Dart, без flutter):
   - `enum SupplyDayHealth { ok, belowRop, stockout }`
   - `class MaterialForecastDay`: `SimDate date`, `int dayOffset` (`0..13`), `double projectedStockEnd`, `double incomingQty`, `bool isOrderPlaced`, `SupplyDayHealth health`.
   - `class MaterialSupplyForecast`:
     - `String materialId`, `String materialName`, `String unit`
     - `double currentStock`, `double onOrderQty`, `double dailyConsumption`, `double rop`
     - `double daysOfCurrentStock`
     - `SimDate? nearestDeliveryDate`
     - `int? daysUntilStockout` (`null`, если за 14 дней не обнулится)
     - `SimDate? stockoutDate`
     - `Money dailyMarginAtRisk` (ориентировочная потеря дневного маржинального дохода по зависимым от этого материала продуктам при его обнулении!)
     - `SupplyRule effectiveRule`
     - `List<MaterialForecastDay> days` (ровно `horizonDays`, по умолчанию `14`)
   - Функция `List<MaterialSupplyForecast> buildSupplyForecast({required Enterprise enterprise, int horizonDays = 14, Map<String, int>? overridePlans, Map<String, SupplyRule>? overrideRules, bool? overrideAutoOrder})`:
     - Учитывает текущий план (или `overridePlans`) + активные B2B-контракты (`activeContracts` с `daysRemaining > dayOffset`).
     - Учитывает уже существующие недоставленные заказы `enterprise.orders` по их `deliveryDate`.
     - Если эффективное правило материала `autoRop` или `scheduled` — моделирует автоматические заказы внутри 14-дневного горизонта (с учётом `deliveryDays`), чтобы пользователь наглядно видел, как настройка правила убирает красные дни просадки!
     - Для каждого дня `d = 0..horizonDays-1`:
       1) сначала приходят заказы с `deliveryDate == dayDate` (`incomingQty`);
       2) затем моделируется правило поставки (если `autoRop`/`scheduled`), создавая виртуальную доставку на `d + deliveryDays`;
       3) затем списывается `dailyConsumption` дня;
       4) если `stock <= 0` → `health = SupplyDayHealth.stockout` (и фиксируем `daysUntilStockout` / `stockoutDate`, если ещё не зафиксированы);
       5) иначе если `stock <= rop` → `health = SupplyDayHealth.belowRop`;
       6) иначе `SupplyDayHealth.ok`.

6. Напиши подробные unit-тесты в `test/engine/supply_rules_forecast_test.dart`:
   - Дефолтный режим `isAutoOrderEnabled == true` с пустыми `supplyRules` даёт 100% воспроизводимый результат и не ломает баланс.
   - При выключенном автозаказе на 01.01.2026 `buildSupplyForecast` предсказывает просадку упаковки (`packaging`, запас 2000, расход 650/день → обнуление на 4-й день!) и отсутствие просадки после добавления ручного заказа на 2000 шт. (приедет на 3-й день).
   - Тест `SupplyMode.scheduled` (заказ строго каждые `N` дней).
   - Тест `SupplyMode.autoRop` с кастомными `safetyDays = 4` и `orderQuantity = 600`.
   - Тест JSON round-trip `Enterprise.toJson()` / `fromJson()` с `supplyRules` и обратной совместимости без поля `supplyRules`.

Сначала выведи краткий план. Затем реализуй и ОБЯЗАТЕЛЬНО выполни:
dart format --set-exit-if-changed lib test
flutter analyze
flutter test

Сделай коммит: «U01: правила поставок SupplyRule, SetSupplyRule и 14-дневный прогноз просадки сырья» и выдай отчёт по шаблону AGENTS.md §8.
```

---

## U02 — UI «Закупки и склад»: 14-дневный календарь просадки, заказы в пути, настройка поставок и фиксы `OrderSheet`

```text
Ты работаешь над проектом «Экономическая лаборатория».
Твоя задача — U02 из docs/OPS_UX_PROMPTS.md (UI-переработка вкладки «Закупки»: 14-дневная схема просадки сырья, блок «Заказы в пути», настройка поставок по каждому материалу и фиксы OrderSheet).

ОБЯЗАТЕЛЬНО перед работой прочитай:
1. AGENTS.md (§3, §4, §5 — никакой экономики в виджетах, только вызов buildSupplyForecast / формул движка; цвета только из AppColors; деньги через formatMoney; даты через formatSimDate; прогнозы помечать «Прогноз · Оценка модели, не гарантия»).
2. lib/engine/model/supply_rule.dart и lib/engine/reports/supply_forecast.dart (созданные в U01).
3. lib/features/management/widgets/purchases_tab.dart.
4. lib/features/management/widgets/order_sheet.dart.
5. lib/features/management/cubit/management_cubit.dart и management_state.dart.
6. test/features/management/ — проверь существующие тесты вкладки Закупки, чтобы НЕ сломать ключи и ожидания!

Разрешено создавать/менять ТОЛЬКО:
- создать lib/features/management/widgets/supply_calendar_card.dart (14-дневный календарь просадки по всем 6 материалам)
- создать lib/features/management/widgets/supply_rule_sheet.dart (модалка настройки правила поставки конкретного материала с живым 14-дневным превью)
- изменить lib/features/management/widgets/purchases_tab.dart
- изменить lib/features/management/widgets/order_sheet.dart
- при необходимости lib/features/management/cubit/management_cubit.dart / management_state.dart
- создать test/features/management/u02_purchases_ux_test.dart
- обновить docs/OPS_UX_PROMPTS.md (статус U02) и docs/STATUS.md.

НЕ трогай защищённые файлы из AGENTS.md §4.

Что конкретно нужно сделать:

1. Создай виджет `SupplyCalendarCard` (`lib/features/management/widgets/supply_calendar_card.dart`):
   - Принимает `List<MaterialSupplyForecast> forecasts`, колбэк `void Function(String materialId) onMaterialTap`, колбэк `void Function(String materialId) onQuickOrderTap`.
   - Заголовок: «Прогноз запасов на 14 дней» + компактный бейдж `ForecastBadge` («Прогноз · Оценка модели, не гарантия») + мини-легенда (🟢 Норма · 🟡 Точка заказа · 🔴 Просадка · 🚚 Поставка).
   - Если у любого материала есть `stockoutDate != null` — вверху карточки красный/янтарный баннер ближайшей просадки:
     «Ближайшая просадка: <Материал> — <дата> (через <N> дн.). Риск простоя: ~<dailyMarginAtRisk>/день» + кнопка «Заказать» (вызывает `onQuickOrderTap`).
   - Для каждого из 6 материалов:
     - Название, текущий режим поставки бейджем (`Авто ROP` / `Раз в N дн.` / `Вручную`), остаток в днях (или «Просадка DD.MM» красным), кнопка-иконка настройки (⚙) и быстрого заказа (`+`).
     - Полоса из 14 компактных цветных ячеек (день 1..14):
       - `ok` → `AppColors.primaryLight` (или `AppColors.primary`),
       - `belowRop` → `AppColors.warningLight` с рамкой `AppColors.warning`,
       - `stockout` → `AppColors.dangerLight` с рамкой `AppColors.danger`,
       - если `day.incomingQty > 0` — маленькая иконка грузовика / точка поставки поверх ячейки.
     - Тап по строке открывает настройку поставок этого материала (`onMaterialTap`).

2. Создай модалку `SupplyRuleSheet` (`lib/features/management/widgets/supply_rule_sheet.dart`) на базе `AppBottomSheet`:
   - Принимает `Simulation simulation` и `String materialId`.
   - Показывает название материала, поставщика, срок доставки `L` дн., условия оплаты (предоплата / отсрочка `N` дн.) и текущий суточный расход.
   - Переключатель режима (`SegmentedTabs` или `ChoiceChip` с читаемой темой):
     - `Вручную` (`SupplyMode.manual`)
     - `По точке заказа` (`SupplyMode.autoRop`)
     - `По графику` (`SupplyMode.scheduled`)
   - Поля настройки (`StepperField`):
     - Для `autoRop`: страховой запас (`1..7` дн.) и размер партии (опционально «Авто до 7 дн.» или фиксированный от `minBatch`).
     - Для `scheduled`: интервал (`2..14` дн.) и размер партии (от `minBatch`).
   - **Живой 14-дневный предпросмотр** (вызывает `buildSupplyForecast` с `overrideRules: {materialId: draftRule}`):
     - Рисует ту же 14-дневную цветную полосу для этого материала — сразу видно, пропадут ли красные дни просадки!
     - Если `stockoutDate != null` — предупреждение красным; если всё чисто — зелёная строка «Просадок за 14 дней не ожидается».
   - Главная кнопка «Сохранить правило» → отправляет `DecisionSubmitted(SetSupplyRule(date: enterprise.currentDate, rule: draftRule))` + показывает SnackBar.
   - Вторая кнопка (OutlinedButton) «Сделать разовый заказ сейчас» → открывает `OrderSheet(simulation: simulation, initialMaterialId: materialId)`.

3. Обнови `lib/features/management/widgets/purchases_tab.dart`:
   - Вызывай `buildSupplyForecast(enterprise: enterprise, overridePlans: state.draftPlans, overrideAutoOrder: state.draftAutoOrder)`.
   - Под карточкой тумблера «Автозаказ» добавь короткое пояснение, если тумблер изменён (черновик) или если автозаказ выключен: «Автозаказ выключен — настройте правила по материалам ниже или оформляйте заказы вручную».
   - Вставь **`SupplyCalendarCard`** (14-дневный календарь просадки).
   - Добавь секцию **«Заказы в пути»** (все недоставленные `enterprise.orders` где `!order.isDelivered` — проверь точное поле статуса в `material_order.dart`!): для каждого заказа показывать материал, количество, дату доставки (`formatSimDate`), сумму и статус оплаты (оплачено предоплатой / оплата до `paymentDueDate`). Если заказов в пути нет — компактная подпись «Сейчас активных доставок нет».
   - В таблице «Материалы» и в списке «Поставщики» сделай строки кликабельными (`InkWell` → открывает `SupplyRuleSheet` для этого материала) и рядом с остатком подписывай `(+X в пути)`, если `onOrderQty > 0`!
   - Сохрани существующий ключ `Key('order_material_button')` у кнопки «Оформить заказ», чтобы не сломать существующие тесты!

4. Почини 3 мелких бага в `lib/features/management/widgets/order_sheet.dart`:
   - В `_getSupplierName(String materialId)`: поддержи оба варианта `'egg'` и `'eggs'` → `'Птицефабрика'` (сейчас для `'egg'` выводится «БакалеяОпт»).
   - Учитывай инфляцию при расчёте цены: `final effectivePrice = mat.priceNet.multiplyRate(enterprise.inflationMultiplier);` (сверь формулу с `Enterprise.orderMaterial()` в `enterprise.dart`, чтобы сумма в `OrderSheet` до копейки совпадала с реальным списанием!).
   - Добавь блок проверки денег для предоплаты (`mat.isPrepayment`): покажи «Остаток на счёте после предоплаты: <formatMoney(enterprise.cashBalance - totalPayable)>». Если остаток уходит в минус (в овердрафт) или меньше `5 000 Br` — покажи предупреждающий баннер (`AppColors.warningLight` / `AppColors.dangerLight`).

5. Напиши widget-тесты в `test/features/management/u02_purchases_ux_test.dart`:
   - При выключенном автозаказе на 01.01.2026 `PurchasesTab` отображает `SupplyCalendarCard` и предупреждение о ближайшей просадке упаковки.
   - Тап по материалу открывает `SupplyRuleSheet`, переключение режима на «По графику» и сохранение отправляет `SetSupplyRule`.
   - Если есть заказ в пути, отображается блок «Заказы в пути» и бейдж «в пути».
   - В `OrderSheet` для `egg` отображается «Птицефабрика», а для `butter` — блок остатка на счёте после предоплаты.

Сначала выведи краткий план. Затем реализуй и ОБЯЗАТЕЛЬНО выполни:
dart format --set-exit-if-changed lib test
flutter analyze
flutter test

Сделай коммит: «U02: календарь просадки сырья на 14 дней, настройка поставок SupplyRuleSheet, заказы в пути и фиксы OrderSheet» и выдай отчёт по шаблону AGENTS.md §8.
```

---

## U03 — Персонал: шахматка смен на 14 дней, прогноз простоя при увольнении и «Ожидают выхода»

```text
Ты работаешь над проектом «Экономическая лаборатория».
Твоя задача — U03 из docs/OPS_UX_PROMPTS.md (шахматка рабочих смен персонала, точный прогноз простоя и потери маржи при увольнении сотрудника, отображение ожидающих выхода pendingHires).

ОБЯЗАТЕЛЬНО перед работой прочитай:
1. AGENTS.md (§3, §4, §5).
2. docs/ECONOMIC_MODEL.md (§5, §11.5).
3. Файлы кода:
   - lib/engine/systems/resources_system.dart (формула фонда труда пекарей — НЕ менять!)
   - lib/engine/model/pending_hire.dart и lib/engine/model/employee.dart
   - lib/features/management/widgets/staff_tab.dart
   - lib/features/management/widgets/fire_employee_sheet.dart
   - test/features/management/ — проверь существующие тесты персонала.

Разрешено создавать/менять ТОЛЬКО:
- создать lib/engine/reports/staff_shift_forecast.dart (чистый Dart!)
- создать lib/features/management/widgets/shift_schedule_card.dart
- изменить lib/features/management/widgets/staff_tab.dart
- изменить lib/features/management/widgets/fire_employee_sheet.dart
- создать test/features/management/u03_staff_shifts_test.dart
- обновить docs/OPS_UX_PROMPTS.md (статус U03) и docs/STATUS.md.

НЕ трогай `lib/engine/systems/resources_system.dart` и защищённые файлы из AGENTS.md §4!

Что конкретно нужно сделать:

1. Создай чистый Dart-модуль `lib/engine/reports/staff_shift_forecast.dart`:
   - `enum ShiftCoverageStatus { full, partial, empty }`
   - `class ShiftDaySlot`: `SimDate date`, `int dayOffset`, `int workersOnShift`, `int targetWorkersPerShift`, `ShiftCoverageStatus status`.
   - `class RoleShiftSchedule`: `String roleLabel` («Пекари · 2/2», «Продавцы · 2/2», «Управление · 5/2»), `int headcount`, `int targetPerShift`, `List<ShiftDaySlot> days` (на `horizonDays`, по умолчанию `14`), `int partialDaysCount`, `int emptyDaysCount`.
   - Логика шахматки смен (детерминированная, без Random):
     - Для графика `2/2` (цикл 4 дня: смена А работает дни 0,1; смена Б — дни 2,3):
       - Пекари (`targetPerShift = 2`): распределяем имеющихся пекарей чередованием по сменам А и Б (4 чел. → 2/2 каждый день → все 🟢; 3 чел. → 2 дня по 2, 2 дня по 1 → 🟡 просадка 7 дней из 14; 2 чел. → 1/1 → все 🟡; 1 чел. → 2 дня по 1, 2 дня по 0 → 🔴 простой; 0 чел. → все 🔴).
       - Продавцы-кассиры (`targetPerShift = 1`): 2 чел. → 1/1 каждый день → все 🟢; 1 чел. → 2 дня работает, 2 дня 0 → 🔴 простой смены 7 дней из 14; 0 чел. → все 🔴.
     - Для графика `5/2` (технолог, уборщик): пн–пт работают, сб–вс выходные (если 0 чел. — 🔴 в будни).
   - `class FireImpactAnalysis`:
     - `EmployeeState employee`
     - `Money monthlyPayrollSavings` (`salary + 34,6%` взносов)
     - `double laborMinutesBefore`, `double laborMinutesAfter`, `double requiredLaborMinutes`
     - `double utilizationBeforePct`, `double utilizationAfterPct`
     - `double estimatedOutputCutPct` (`0.0`, если `laborMinutesAfter >= requiredLaborMinutes`; иначе `(1 - laborMinutesAfter / requiredLaborMinutes) * 100`)
     - `Money estimatedMonthlyMarginLoss` (оценка потери месячной маржи при урезании выпуска на `estimatedOutputCutPct`, считая дневную маржу по текущему плану и ценам без НДС × 30.4)
     - `Money netMonthlyProfitEffect` (`monthlyPayrollSavings - estimatedMonthlyMarginLoss`)
     - `RoleShiftSchedule roleScheduleAfter` (14-дневная шахматка именно этой должности ПОСЛЕ увольнения!)
     - `String impactSummary` (короткий понятный вывод на русском).
   - Функции:
     - `List<RoleShiftSchedule> buildStaffShiftSchedule(Enterprise enterprise, {int horizonDays = 14})`
     - `FireImpactAnalysis analyzeFireImpact(Enterprise enterprise, String employeeId, {int horizonDays = 14})`

2. Создай виджет `ShiftScheduleCard` (`lib/features/management/widgets/shift_schedule_card.dart`):
   - Показывает компактную 14-дневную шахматку (7 дней в компактном режиме внутри модалки или 14 дней на вкладке) по ролям:
     - Подписи дней (например Пн/Вт/Ср… или числа `01..14`).
     - Цветные ячейки: 🟢 `AppColors.primaryLight` с числом людей на смене, 🟡 `AppColors.warningLight` (неполная смена), 🔴 `AppColors.dangerLight` (простой / 0 на смене).
     - Сводка под строкой, если есть `partialDaysCount > 0` или `emptyDaysCount > 0` (например: «Неполная смена: 7 из 14 дн.» или «Простой смены: 7 из 14 дн.»).

3. Обнови `lib/features/management/widgets/staff_tab.dart`:
   - Добавь блок **«Ожидают выхода на работу»** (показывать, если `enterprise.pendingHires.isNotEmpty`):
     - Карточка с иконкой часов, должностью, окладом, датой выхода (`formatSimDate(h.startDate)`) и бейджем «через N дн.» (`h.startDate.dayIndex - enterprise.currentDate.dayIndex`).
   - Вставь **`ShiftScheduleCard`** (шахматка смен на 14 дней из `buildStaffShiftSchedule(enterprise)`) между карточками должностей и «Стоимость персонала».
   - Добавь компактную кнопку-иконку помощи `?` рядом с заголовком «Штат» → `context.push('/book/lesson?id=4.1')`.

4. Обнови `lib/features/management/widgets/fire_employee_sheet.dart`:
   - Вызывай `final impact = analyzeFireImpact(enterprise, emp.id);`.
   - Под блоком «Экономия затрат предприятия» добавь карточку **«Влияние на производство и смены»** с `ForecastBadge` («Прогноз · Оценка модели, не гарантия»):
     - Если увольняется пекарь: покажи `Фонд труда: 1 320 → 990 мин/день`, `Нужно по плану: 1 044 мин/день`, `Загрузка: 79% → 105%`, `Снижение выпуска: ~5,2%`, `Оценка потери маржи: −X Br/мес`, `Итоговый эффект на прибыль: ±Y Br/мес`.
     - Встрой мини-шахматку `ShiftScheduleCard(schedules: [impact.roleScheduleAfter], compact: true)` прямо внутри диалога, чтобы игрок ДО нажатия «Уволить» глазами увидел жёлтые/красные дни просадки или простоя!
     - Для продавца при `samePositionCount <= 2`: явное предупреждение о графике `2/2` и 7 днях простоя за 14 дней.

5. Напиши тесты в `test/features/management/u03_staff_shifts_test.dart`:
   - Unit-тесты `buildStaffShiftSchedule` и `analyzeFireImpact`:
     - При 4 пекарях: 0 неполных и 0 пустых дней.
     - При увольнении 1 из 4 пекарей: `laborMinutesBefore == 1320`, `laborMinutesAfter == 990`, `estimatedOutputCutPct > 0`, в шахматке ровно 7 из 14 неполных дней.
     - При увольнении 1 из 2 продавцов: в шахматке ровно 7 из 14 пустых дней (`emptyDaysCount == 7`).
   - Widget-тесты `StaffTab` (показывает `pendingHires` и `ShiftScheduleCard`) и `FireEmployeeSheet` (показывает прогноз фонда труда, потери маржи и шахматку просадки).

Сначала выведи краткий план. Затем реализуй и ОБЯЗАТЕЛЬНО выполни:
dart format --set-exit-if-changed lib test
flutter analyze
flutter test

Сделай коммит: «U03: шахматка смен персонала, прогноз простоя при увольнении и список pendingHires» и выдай отчёт по шаблону AGENTS.md §8.
```

---

## U04 — «Слепые зоны» производства и оборудования: сырьевой лимит в `ProductionTab` и риски в `EquipmentTab`

```text
Ты работаешь над проектом «Экономическая лаборатория».
Твоя задача — U04 из docs/OPS_UX_PROMPTS.md (индикатор сырьевого узкого места в ProductionTab + роль, последствия и риск поломки на карточках EquipmentTab).

ОБЯЗАТЕЛЬНО перед работой прочитай:
1. AGENTS.md (§3, §4, §5).
2. docs/ECONOMIC_MODEL.md (§6, §11.4).
3. Файлы кода:
   - lib/features/management/widgets/production_tab.dart (особенно _buildCapacityUtilizationCard)
   - lib/features/management/widgets/equipment_tab.dart
   - lib/engine/formulas/fixed_assets.dart (equipmentBreakdownProbability)
   - lib/engine/reports/supply_forecast.dart (buildSupplyForecast)

Разрешено менять ТОЛЬКО:
- lib/features/management/widgets/production_tab.dart
- lib/features/management/widgets/equipment_tab.dart
- создать test/features/management/u04_production_equipment_ux_test.dart
- обновить docs/OPS_UX_PROMPTS.md (статус U04) и docs/STATUS.md.

НЕ трогай защищённые файлы из AGENTS.md §4.

Что конкретно нужно сделать:

1. В `lib/features/management/widgets/production_tab.dart`:
   - В `_buildCapacityUtilizationCard` (рядом с полосами загрузки «Печь» и «Пекари») добавь третий блок — **«Сырьё и упаковка (узкое место)»**:
     - Вызывай `buildSupplyForecast(enterprise: enterprise, overridePlans: state.draftPlans, horizonDays: 14)`.
     - Найди самый критичный материал (с минимальным `daysOfCurrentStock`).
     - Покажи строку: `<Материал> — хватит на <X.X> дн.` (при текущем/новом плане), с цветовой индикацией:
       - `daysOfCurrentStock < deliveryDays + 1` → красный (`AppColors.danger`, подпись «Риск остановки!»),
       - `daysOfCurrentStock < deliveryDays + 2` → янтарный (`AppColors.warning`, подпись «Ниже точки заказа»),
       - иначе → зелёный (`AppColors.primary`, подпись «В норме»).
     - Добавь компактную кнопку «В закупки →» (`onPressed: () => cubit.selectTab(2)`), чтобы при нехватке сырья перейти на вкладку «Закупки» в 1 клик.

2. В `lib/features/management/widgets/equipment_tab.dart`:
   - Проверь, чтобы отображался актуальный список оборудования предприятия (`enterprise.equipment`, сопоставляя с `preset.equipment` для описания роли), а не удалённые/проданные в кризисе позиции (если расстоечный шкаф продан — он не должен числиться работающим!).
   - На каждой карточке оборудования добавь 2 информативные строки:
     1. **Роль и последствие поломки** (строго по `docs/ECONOMIC_MODEL.md §11.4`):
        - `oven` (Печь конвекционная): «Мощность 660 ед./день · при поломке выпуск 0%»
        - `mixer` (Тестомес): «Критичный узел · при поломке выпуск 0%»
        - `proofer` (Расстоечный шкаф): «При поломке мощность печи падает на −50%»
        - `fridge` / `display` (Холодильник и витрина): «При поломке растут списания порчи»
        - `furniture` / прочее: «Вспомогательное оборудование · на выпуск напрямую не влияет»
     2. **Риск поломки** через `equipmentBreakdownProbability(condition: ...)` из `lib/engine/formulas/fixed_assets.dart`:
        - Ориентировочный шанс поломки за 30 дней: `1 - (1 - pDaily)^30` в процентах, с бейджем риска (зелёный `< 10%`, янтарный `10–30%`, красный `> 30%`) и пометкой «Прогноз · Оценка модели, не гарантия».
   - Добавь ссылку-подсказку «Экономика планового ТО →» на урок `2.3` (`context.push('/book/lesson?id=2.3')`) рядом с кнопкой ТО/ремонта.

3. Напиши widget-тесты в `test/features/management/u04_production_equipment_ux_test.dart`:
   - `ProductionTab` показывает блок «Сырьё и упаковка», отображает самый критичный материал и кнопку перехода в «Закупки» (при увеличении черновика плана количество дней запаса уменьшается).
   - `EquipmentTab` показывает роль/последствие поломки для печи, тестомеса, расстойки, а также ориентировочный риск поломки с пометкой «Прогноз · Оценка модели, не гарантия».

Сначала выведи краткий план. Затем реализуй и ОБЯЗАТЕЛЬНО выполни:
dart format --set-exit-if-changed lib test
flutter analyze
flutter test

Сделай коммит: «U04: индикатор сырьевого лимита в ProductionTab и роли/риски поломок в EquipmentTab» и выдай отчёт по шаблону AGENTS.md §8.
```

---

## Промт-ревью (запускать в новой сессии после каждого `Uxx`)

```text
Ты проводишь строгий код-ревью последнего коммита (задачи Uxx) в проекте «Экономическая лаборатория».

ОБЯЗАТЕЛЬНО прочитай:
1. AGENTS.md (§3 «Честность», §4 «Защищённые файлы», §5 «Правила кода»).
2. docs/OPS_UX_PROMPTS.md (соответствующий раздел Uxx).
3. Выполни `git show --stat HEAD` и `git diff HEAD~1..HEAD`.

Проверь по чеклисту:
1. Защищённые файлы из AGENTS.md §4 (включая `docs/ECONOMIC_MODEL.md` и `test/engine/reference/**`) НЕ затронуты.
2. В `lib/engine/` нет `package:flutter`, `dart:io`, `DateTime.now()`, `Random()`, деньги только в `Money`.
3. В `lib/features/` нет захардкоженных `Color(0xFF...)`, все прогнозы помечены «Прогноз · Оценка модели, не гарантия», вся экономика считается в `lib/engine/`, а не в виджетах.
4. Старые сохранения (без `supplyRules`) загружаются без ошибок; дефолтный автозаказ сохраняет 100% обратную совместимость с эталонными тестами.
5. `dart format --set-exit-if-changed lib test`, `flutter analyze`, `flutter test` проходят с 0 ошибок и 0 ослабленных тестов.

Выдай вердикт: ПРИНЯТО или НУЖНЫ ПРАВКИ (со списком конкретных файлов и строк).
```
